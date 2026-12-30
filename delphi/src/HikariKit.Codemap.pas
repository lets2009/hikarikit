{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit コード変換表モジュール（codemap。Python 版 hikarikit.codemap の Object Pascal 版）。
  旧コード→新コードの適用（ゆれの吸収・見つからないとき・1 対多の扱い）・検査（空・重複・1 対多・循環・連鎖）・
  ひっくり返す・つなぐ。移行・変換モジュール（HikariKit.Migrate）の部品を使う。仕様は 説明書_データ移行モジュール.md。 }
unit HikariKit.Codemap;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TCodeMap = class
  public
    class function NormalizeKey(const Code: UnicodeString; Fold: Int64): UnicodeString;
    class function Apply(const Code: UnicodeString; const Mp: TBizTable; const Options: UnicodeString): UnicodeString;
    class function ApplyAll(const Codes: TUniStringArray; const Mp: TBizTable; const Options: UnicodeString): TUniStringArray;
    class function ApplyColumn(const Table: TBizTable; Col: Int64; const Mp: TBizTable;
      const Options: UnicodeString): TBizTable;
    class function Check(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
    class function FindCycles(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
    class function ManyToOne(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
    class function OneToMany(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
    class function Invert(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
    class function Unmapped(const Codes: TUniStringArray; const Mp: TBizTable; const Options: UnicodeString): TUniStringArray;
    class function Unused(const Codes: TUniStringArray; const Mp: TBizTable; const Options: UnicodeString): TUniStringArray;
    class function Compose(const A, B: TBizTable; const Options: UnicodeString): TBizTable;
  end;

implementation

uses
  HikariKit.Migrate, HikariKit.Codemap.ErrorCodes, HikariKit.ComErrorCodes;

const
  REASONS: array[1..7] of UnicodeString = (
    '旧コードが空です', '新コードが空です', '同じ行が重複しています',
    '同じ旧コードに別の新コードがあります（1対多）', '旧コードと新コードが同じです', '循環しています',
    '連鎖しています（新コードがさらに別のコードに変わります）');

type
  TMapOpts = record
    Missing, Dup, Fold, Header, Blank, Unmatched: Int64;
    Default_: UnicodeString;
    HasDefault: Boolean;
  end;

  TEntry = record
    Row: Integer;
    Old, New_: UnicodeString;
  end;
  TEntries = array of TEntry;

function MapOpts(const Options: UnicodeString; const Allowed: array of UnicodeString): TMapOpts;
var
  O: TSpec;
begin
  O := ParseSpec(Options, Allowed, []);
  Result.Missing := MigOptInt(O, 'missing', 0, 3, 0);
  Result.Dup := MigOptInt(O, 'dup', 0, 2, 0);
  Result.Fold := MigOptInt(O, 'fold', 0, 7, 0);
  Result.Header := MigOptInt(O, 'header', 0, 1, 0);
  Result.Blank := MigOptInt(O, 'blank', 0, 1, 0);
  Result.Unmatched := MigOptInt(O, 'unmatched', 0, 2, 0);
  Result.HasDefault := SpecHas(O, 'default');
  Result.Default_ := SpecGet(O, 'default');
  if (Result.Missing = 3) and not Result.HasDefault then
    RaiseInvalidAt('default', '不正な値です', CODEMAP_E_MISSING_DEFAULT);
end;

function LoadMap(const Table: TBizTable; Header: Boolean; const LabelStr: UnicodeString): TEntries;
var
  I, N: Integer;
begin
  MigCheckTable(Table);
  Result := nil;
  SetLength(Result, Length(Table));
  N := 0;
  for I := 1 to Length(Table) do
  begin
    if Header and (I = 1) then
      Continue;
    if Length(Table[I - 1]) < 2 then
      RaiseInvalidAt(LabelStr + ':' + IntStr(I), '不正な値です', CODEMAP_E_SHORT_MAP_ROW);
    Result[N].Row := I;
    Result[N].Old := Table[I - 1][0];
    Result[N].New_ := Table[I - 1][1];
    Inc(N);
  end;
  SetLength(Result, N);
end;

type
  { 折りたたんだキー → 新コードの並び }
  TIndex = class
  public
    Keys: TStrIndex;
    News: array of TUniStringArray;
    constructor Create;
    destructor Destroy; override;
  end;

constructor TIndex.Create;
begin
  inherited Create;
  Keys := TStrIndex.Create;
end;

destructor TIndex.Destroy;
begin
  Keys.Free;
  inherited Destroy;
end;

function BuildIndex(const Ent: TEntries; Fold: Int64): TIndex;
var
  I, K: Integer;
  Added: Boolean;
begin
  Result := TIndex.Create;
  for I := 0 to High(Ent) do
  begin
    K := Result.Keys.Add(MigFoldKey(Ent[I].Old, Integer(Fold)), Added);
    if Added then
      SetLength(Result.News, K + 1);
    SetLength(Result.News[K], Length(Result.News[K]) + 1);
    Result.News[K][High(Result.News[K])] := Ent[I].New_;
  end;
end;

function DistinctCount(const A: TUniStringArray): Integer;
var
  I, J: Integer;
  Dup: Boolean;
begin
  Result := 0;
  for I := 0 to High(A) do
  begin
    Dup := False;
    for J := 0 to I - 1 do
      if A[J] = A[I] then
      begin
        Dup := True;
        Break;
      end;
    if not Dup then
      Inc(Result);
  end;
end;

function Lookup(const Code: UnicodeString; Idx: TIndex; const O: TMapOpts): UnicodeString;
var
  K: Integer;
  News: TUniStringArray;
begin
  if (O.Blank <> 0) and (MigStrip(Code) = '') then
  begin
    Result := Code;
    Exit;
  end;
  K := Idx.Keys.Find(MigFoldKey(Code, Integer(O.Fold)));
  if K < 0 then
  begin
    case O.Missing of
      0: RaiseInvalid('不正な値です', CODEMAP_E_CODE_NOT_FOUND);
      1: Result := Code;
      2: Result := '';
    else
      Result := O.Default_;
    end;
    Exit;
  end;
  News := Idx.News[K];
  if DistinctCount(News) > 1 then
  begin
    if O.Dup = 0 then
      RaiseInvalid('不正な値です', CODEMAP_E_CONFLICTING_MAPPING);
    if O.Dup = 1 then
      Result := News[0]
    else
      Result := News[High(News)];
    Exit;
  end;
  Result := News[0];
end;

const
  APPLY_OPTS: array[0..5] of UnicodeString = ('missing', 'default', 'dup', 'fold', 'header', 'blank');
  FOLD_HEADER: array[0..1] of UnicodeString = ('fold', 'header');

class function TCodeMap.NormalizeKey(const Code: UnicodeString; Fold: Int64): UnicodeString;
begin
  try
    if (Fold < 0) or (Fold > 7) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    Result := MigFoldKey(Code, Integer(Fold));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_NORMALIZE_KEY, [Code, Fold]);
      raise;
    end;
  end;
end;

class function TCodeMap.Apply(const Code: UnicodeString; const Mp: TBizTable; const Options: UnicodeString): UnicodeString;
var
  O: TMapOpts;
  Idx: TIndex;
begin
  try
    O := MapOpts(Options, APPLY_OPTS);
    Idx := BuildIndex(LoadMap(Mp, O.Header <> 0, 'map'), O.Fold);
    try
      Result := Lookup(Code, Idx, O);
    finally
      Idx.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_APPLY, [Code, LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.ApplyAll(const Codes: TUniStringArray; const Mp: TBizTable; const Options: UnicodeString): TUniStringArray;
var
  O: TMapOpts;
  Idx: TIndex;
  I: Integer;
begin
  try
    O := MapOpts(Options, APPLY_OPTS);
    if Length(Codes) > MIG_MAX_LIST then
      RaiseRange('範囲の外です', CODEMAP_E_LIST_TOO_LONG);
    Idx := BuildIndex(LoadMap(Mp, O.Header <> 0, 'map'), O.Fold);
    try
      Result := nil;
      SetLength(Result, Length(Codes));
      for I := 1 to Length(Codes) do
      begin
        try
          Result[I - 1] := Lookup(Codes[I - 1], Idx, O);
        except
          on E: Exception do
            if MigIsCatch(E) then
              MigRaiseAt(E, IntStr(I))
            else
              raise;
        end;
      end;
    finally
      Idx.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_APPLY_ALL, [LkCount(Length(Codes)), LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.ApplyColumn(const Table: TBizTable; Col: Int64; const Mp: TBizTable;
  const Options: UnicodeString): TBizTable;
var
  O: TMapOpts;
  Idx: TIndex;
  RI: Integer;
  Row: TUniStringArray;
  V: UnicodeString;
begin
  try
    O := MapOpts(Options, APPLY_OPTS);
    MigNeedCol(Col);
    Idx := BuildIndex(LoadMap(Mp, False, 'map'), O.Fold);
    try
      MigCheckTable(Table);
      Result := nil;
      SetLength(Result, Length(Table));
      for RI := 1 to Length(Table) do
      begin
        Row := Copy(Table[RI - 1], 0, Length(Table[RI - 1]));
        if not ((O.Header <> 0) and (RI = 1)) then
        begin
          try
            V := Lookup(MigCell(Row, Integer(Col)), Idx, O);
          except
            on E: Exception do
              if MigIsCatch(E) then
                MigRaiseAt(E, IntStr(RI) + ':' + IntStr(Col))
              else
                raise;
          end;
          if Col > Length(Row) then
            SetLength(Row, Col);
          Row[Col - 1] := V;
        end;
        Result[RI - 1] := Row;
      end;
    finally
      Idx.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_APPLY_COLUMN, [LkCount(Length(Table)), Col, LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

{ ---- グラフ（強連結成分） ---- }

type
  TEdge = record
    Row: Integer;
    A, B: Integer;      // ノード番号
  end;
  TEdges = array of TEdge;

  TGraph = class
  public
    Nodes: TStrIndex;       // 折りたたんだキー → ノード番号
    Edges: TEdges;
    Adj: array of TIntList;
    Comp: TIntList;
    Sizes: TIntList;
    Outgoing: array of Boolean;
    constructor Create;
    destructor Destroy; override;
    procedure Build(const Ent: TEntries; Fold: Integer);
    procedure Scc;
  end;

constructor TGraph.Create;
begin
  inherited Create;
  Nodes := TStrIndex.Create;
end;

destructor TGraph.Destroy;
begin
  Nodes.Free;
  inherited Destroy;
end;

procedure TGraph.Build(const Ent: TEntries; Fold: Integer);
var
  I, NE, Ka, Kb: Integer;
  A, B: UnicodeString;
  Added: Boolean;
begin
  NE := 0;
  SetLength(Edges, Length(Ent));
  for I := 0 to High(Ent) do
  begin
    A := MigFoldKey(Ent[I].Old, Fold);
    B := MigFoldKey(Ent[I].New_, Fold);
    if (MigStrip(Ent[I].Old) <> '') and (MigStrip(Ent[I].New_) <> '') and (A <> B) then
    begin
      Ka := Nodes.Add(A, Added);
      if Added then
        SetLength(Adj, Ka + 1);
      Kb := Nodes.Add(B, Added);
      if Added then
        SetLength(Adj, Kb + 1);
      Edges[NE].Row := Ent[I].Row;
      Edges[NE].A := Ka;
      Edges[NE].B := Kb;
      SetLength(Adj[Ka], Length(Adj[Ka]) + 1);
      Adj[Ka][High(Adj[Ka])] := Kb;
      Inc(NE);
    end;
  end;
  SetLength(Edges, NE);
  SetLength(Outgoing, Nodes.Count);
  for I := 0 to NE - 1 do
    Outgoing[Edges[I].A] := True;
end;

function CmpNodeKeys(Ctx: Pointer; A, B: Integer): Integer;
begin
  Result := CmpStr(TStrIndex(Ctx).Key(A), TStrIndex(Ctx).Key(B));
end;

procedure TGraph.Scc;
var
  N, I, Root, V, W, U, Pi, NComp, Counter, SP, WP, Cnt: Integer;
  Order: TIntList;
  Index, Low, Stack, WorkV, WorkP: TIntList;
  OnSt: array of Boolean;
begin
  N := Nodes.Count;
  Index := nil; Low := nil; Stack := nil; WorkV := nil; WorkP := nil;
  SetLength(Index, N);
  SetLength(Low, N);
  SetLength(Stack, N + 1);
  SetLength(WorkV, N + 1);
  SetLength(WorkP, N + 1);
  SetLength(OnSt, N);
  SetLength(Comp, N);
  SetLength(Sizes, N);
  for I := 0 to N - 1 do
    Index[I] := -1;
  Order := IdentityList(N);
  StableSort(Order, Nodes, CmpNodeKeys);
  Counter := 0;
  NComp := 0;
  SP := 0;
  for I := 0 to N - 1 do
  begin
    Root := Order[I];
    if Index[Root] >= 0 then
      Continue;
    WP := 0;
    WorkV[0] := Root;
    WorkP[0] := 0;
    WP := 1;
    Index[Root] := Counter;
    Low[Root] := Counter;
    Inc(Counter);
    Stack[SP] := Root;
    Inc(SP);
    OnSt[Root] := True;
    while WP > 0 do
    begin
      V := WorkV[WP - 1];
      Pi := WorkP[WP - 1];
      if Pi < Length(Adj[V]) then
      begin
        WorkP[WP - 1] := Pi + 1;
        W := Adj[V][Pi];
        if Index[W] < 0 then
        begin
          Index[W] := Counter;
          Low[W] := Counter;
          Inc(Counter);
          Stack[SP] := W;
          Inc(SP);
          OnSt[W] := True;
          WorkV[WP] := W;
          WorkP[WP] := 0;
          Inc(WP);
        end
        else if OnSt[W] then
        begin
          if Index[W] < Low[V] then
            Low[V] := Index[W];
        end;
      end
      else
      begin
        Dec(WP);
        if WP > 0 then
        begin
          U := WorkV[WP - 1];
          if Low[V] < Low[U] then
            Low[U] := Low[V];
        end;
        if Low[V] = Index[V] then
        begin
          Cnt := 0;
          repeat
            Dec(SP);
            W := Stack[SP];
            OnSt[W] := False;
            Comp[W] := NComp;
            Inc(Cnt);
          until W = V;
          Sizes[NComp] := Cnt;
          Inc(NComp);
        end;
      end;
    end;
  end;
end;

type
  TProblem = record
    Row, Code: Integer;
    Old, New_: UnicodeString;
  end;

function CmpProblem(Ctx: Pointer; A, B: Integer): Integer;
type
  PProb = ^TProblemArr;
  TProblemArr = array of TProblem;
var
  P: ^TProblemArr;
begin
  P := Ctx;
  if P^[A].Row <> P^[B].Row then
    Result := P^[A].Row - P^[B].Row
  else
    Result := P^[A].Code - P^[B].Code;
end;

class function TCodeMap.Check(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TMapOpts;
  Ent: TEntries;
  Fold, I, NP, K, Ko, Kn: Integer;
  G: TGraph;
  NewsOf: TStrIndex;
  NewsSets: array of TUniStringArray;
  Seen: TStrIndex;
  Probs: array of TProblem;
  Order: TIntList;
  Added: Boolean;
  BlankO, BlankN: Boolean;
  KoS, KnS: UnicodeString;
  Dup: Boolean;
  J: Integer;

  procedure Prob(Row, Code: Integer; const Old, New_: UnicodeString);
  begin
    if NP >= Length(Probs) then
      SetLength(Probs, NP * 2 + 8);
    Probs[NP].Row := Row;
    Probs[NP].Code := Code;
    Probs[NP].Old := Old;
    Probs[NP].New_ := New_;
    Inc(NP);
  end;

begin
  try
    O := MapOpts(Options, FOLD_HEADER);
    Ent := LoadMap(Mp, O.Header <> 0, 'map');
    Fold := Integer(O.Fold);
    NP := 0;
    Probs := nil;
    NewsOf := TStrIndex.Create;
    Seen := TStrIndex.Create;
    G := TGraph.Create;
    try
      for I := 0 to High(Ent) do
      begin
        K := NewsOf.Add(MigFoldKey(Ent[I].Old, Fold), Added);
        if Added then
          SetLength(NewsSets, K + 1);
        KnS := MigFoldKey(Ent[I].New_, Fold);
        Dup := False;
        for J := 0 to High(NewsSets[K]) do
          if NewsSets[K][J] = KnS then
            Dup := True;
        if not Dup then
        begin
          SetLength(NewsSets[K], Length(NewsSets[K]) + 1);
          NewsSets[K][High(NewsSets[K])] := KnS;
        end;
      end;
      G.Build(Ent, Fold);
      G.Scc;
      for I := 0 to High(Ent) do
      begin
        KoS := MigFoldKey(Ent[I].Old, Fold);
        KnS := MigFoldKey(Ent[I].New_, Fold);
        BlankO := MigStrip(Ent[I].Old) = '';
        BlankN := MigStrip(Ent[I].New_) = '';
        if BlankO then
          Prob(Ent[I].Row, 1, Ent[I].Old, Ent[I].New_);
        if BlankN then
          Prob(Ent[I].Row, 2, Ent[I].Old, Ent[I].New_);
        if not BlankO then
        begin
          Seen.Add(KoS + #0 + KnS, Added);
          if not Added then
            Prob(Ent[I].Row, 3, Ent[I].Old, Ent[I].New_);
          if Length(NewsSets[NewsOf.Find(KoS)]) > 1 then
            Prob(Ent[I].Row, 4, Ent[I].Old, Ent[I].New_);
        end;
        if (not BlankO) and (not BlankN) and (KoS = KnS) then
          Prob(Ent[I].Row, 5, Ent[I].Old, Ent[I].New_);
        if (not BlankO) and (not BlankN) and (KoS <> KnS) then
        begin
          Ko := G.Nodes.Find(KoS);
          Kn := G.Nodes.Find(KnS);
          if (G.Sizes[G.Comp[Ko]] >= 2) and (G.Comp[Ko] = G.Comp[Kn]) then
            Prob(Ent[I].Row, 6, Ent[I].Old, Ent[I].New_)
          else if G.Outgoing[Kn] then
            Prob(Ent[I].Row, 7, Ent[I].Old, Ent[I].New_);
        end;
      end;
      SetLength(Probs, NP);
      Order := IdentityList(NP);
      StableSort(Order, @Probs, CmpProblem);
      Result := nil;
      SetLength(Result, NP);
      for I := 0 to NP - 1 do
      begin
        SetLength(Result[I], 5);
        Result[I][0] := IntStr(Probs[Order[I]].Row);
        Result[I][1] := Probs[Order[I]].Old;
        Result[I][2] := Probs[Order[I]].New_;
        Result[I][3] := IntStr(Probs[Order[I]].Code);
        Result[I][4] := REASONS[Probs[Order[I]].Code];
      end;
    finally
      G.Free;
      NewsOf.Free;
      Seen.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_CHECK, [LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.FindCycles(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TMapOpts;
  G: TGraph;
  I, J, NG, C, Cnt, N: Integer;
  GroupOf: TIntList;     // 成分番号 → グループ番号（サイズ 2 以上だけ）
  Members: array of TUniStringArray;
  Order: TIntList;
  FirstKey: TUniStringArray;
begin
  try
    O := MapOpts(Options, FOLD_HEADER);
    G := TGraph.Create;
    try
      G.Build(LoadMap(Mp, O.Header <> 0, 'map'), Integer(O.Fold));
      G.Scc;
      SetLength(GroupOf, Length(G.Sizes));
      for I := 0 to High(GroupOf) do
        GroupOf[I] := -1;
      NG := 0;
      for I := 0 to G.Nodes.Count - 1 do
      begin
        C := G.Comp[I];
        if G.Sizes[C] >= 2 then
        begin
          if GroupOf[C] < 0 then
          begin
            GroupOf[C] := NG;
            SetLength(Members, NG + 1);
            Inc(NG);
          end;
          SetLength(Members[GroupOf[C]], Length(Members[GroupOf[C]]) + 1);
          Members[GroupOf[C]][High(Members[GroupOf[C]])] := G.Nodes.Key(I);
        end;
      end;
      FirstKey := nil;
      SetLength(FirstKey, NG);
      for I := 0 to NG - 1 do
      begin
        SortStrings(Members[I]);
        FirstKey[I] := Members[I][0];
      end;
      Order := IdentityList(NG);
      StableSort(Order, @FirstKey, CmpStrIdx);
      Result := nil;
      N := 0;
      for I := 0 to NG - 1 do
      begin
        Cnt := Length(Members[Order[I]]);
        SetLength(Result, N + Cnt);
        for J := 0 to Cnt - 1 do
        begin
          SetLength(Result[N + J], 2);
          Result[N + J][0] := IntStr(I + 1);
          Result[N + J][1] := Members[Order[I]][J];
        end;
        Inc(N, Cnt);
      end;
    finally
      G.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_FIND_CYCLES, [LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

{ キー（折りたたんだ文字列）→ 値の集合（重複を除く。追加順） }
type
  TSetMap = class
  public
    Keys: TStrIndex;
    Vals: array of TUniStringArray;
    constructor Create;
    destructor Destroy; override;
    procedure Put(const K, V: UnicodeString);
  end;

constructor TSetMap.Create;
begin
  inherited Create;
  Keys := TStrIndex.Create;
end;

destructor TSetMap.Destroy;
begin
  Keys.Free;
  inherited Destroy;
end;

procedure TSetMap.Put(const K, V: UnicodeString);
var
  I, J: Integer;
  Added: Boolean;
begin
  I := Keys.Add(K, Added);
  if Added then
    SetLength(Vals, I + 1);
  for J := 0 to High(Vals[I]) do
    if Vals[I][J] = V then
      Exit;
  SetLength(Vals[I], Length(Vals[I]) + 1);
  Vals[I][High(Vals[I])] := V;
end;

{ 2 列の表: キーの並び（コードポイント順）と、キーごとの値（コードポイント順）のうち 2 件以上のものを並べる }
function PairsOfMulti(M: TSetMap): TBizTable;
var
  Ks: TUniStringArray;
  Order: TIntList;
  I, J, N, K: Integer;
  Vs: TUniStringArray;
begin
  Ks := nil;
  SetLength(Ks, M.Keys.Count);
  for I := 0 to M.Keys.Count - 1 do
    Ks[I] := M.Keys.Key(I);
  Order := IdentityList(Length(Ks));
  StableSort(Order, @Ks, CmpStrIdx);
  Result := nil;
  N := 0;
  for I := 0 to High(Order) do
  begin
    K := Order[I];
    if Length(M.Vals[K]) >= 2 then
    begin
      Vs := Copy(M.Vals[K], 0, Length(M.Vals[K]));
      SortStrings(Vs);
      SetLength(Result, N + Length(Vs));
      for J := 0 to High(Vs) do
      begin
        SetLength(Result[N + J], 2);
        Result[N + J][0] := Ks[K];
        Result[N + J][1] := Vs[J];
      end;
      Inc(N, Length(Vs));
    end;
  end;
end;

class function TCodeMap.ManyToOne(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TMapOpts;
  Ent: TEntries;
  M: TSetMap;
  I: Integer;
begin
  try
    O := MapOpts(Options, FOLD_HEADER);
    Ent := LoadMap(Mp, O.Header <> 0, 'map');
    M := TSetMap.Create;
    try
      for I := 0 to High(Ent) do
        M.Put(Ent[I].New_, MigFoldKey(Ent[I].Old, Integer(O.Fold)));
      Result := PairsOfMulti(M);
    finally
      M.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_MANY_TO_ONE, [LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.OneToMany(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TMapOpts;
  Ent: TEntries;
  M: TSetMap;
  I: Integer;
begin
  try
    O := MapOpts(Options, FOLD_HEADER);
    Ent := LoadMap(Mp, O.Header <> 0, 'map');
    M := TSetMap.Create;
    try
      for I := 0 to High(Ent) do
        M.Put(MigFoldKey(Ent[I].Old, Integer(O.Fold)), Ent[I].New_);
      Result := PairsOfMulti(M);
    finally
      M.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_ONE_TO_MANY, [LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.Invert(const Mp: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TMapOpts;
  Opt: TSpec;
  Ent: TEntries;
  Olds: TSetMap;
  I, K, J: Integer;
  Added, Has: Boolean;
begin
  try
    Opt := ParseSpec(Options, ['dup', 'header'], []);
    O.Dup := MigOptInt(Opt, 'dup', 0, 2, 0);
    O.Header := MigOptInt(Opt, 'header', 0, 1, 0);
    Ent := LoadMap(Mp, O.Header <> 0, 'map');
    Olds := TSetMap.Create;
    try
      for I := 0 to High(Ent) do
      begin
        if (MigStrip(Ent[I].Old) = '') or (MigStrip(Ent[I].New_) = '') then
          RaiseInvalidAt('map:' + IntStr(Ent[I].Row), '不正な値です', CODEMAP_E_BLANK_CODE_IN_MAP);
        K := Olds.Keys.Add(Ent[I].New_, Added);
        if Added then
          SetLength(Olds.Vals, K + 1);
        Has := False;
        for J := 0 to High(Olds.Vals[K]) do
          if Olds.Vals[K][J] = Ent[I].Old then
            Has := True;
        if not Has then
        begin
          SetLength(Olds.Vals[K], Length(Olds.Vals[K]) + 1);
          Olds.Vals[K][High(Olds.Vals[K])] := Ent[I].Old;
          if (Length(Olds.Vals[K]) > 1) and (O.Dup = 0) then
            RaiseInvalidAt('map:' + IntStr(Ent[I].Row), '不正な値です', CODEMAP_E_CONFLICTING_MAPPING);
        end;
      end;
      Result := nil;
      SetLength(Result, Olds.Keys.Count);
      for K := 0 to Olds.Keys.Count - 1 do
      begin
        SetLength(Result[K], 2);
        Result[K][0] := Olds.Keys.Key(K);
        if O.Dup <> 2 then
          Result[K][1] := Olds.Vals[K][0]
        else
          Result[K][1] := Olds.Vals[K][High(Olds.Vals[K])];
      end;
    finally
      Olds.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_INVERT, [LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.Unmapped(const Codes: TUniStringArray; const Mp: TBizTable; const Options: UnicodeString): TUniStringArray;
var
  O: TMapOpts;
  Ent: TEntries;
  Keys, Seen: TStrIndex;
  I, N: Integer;
  K: UnicodeString;
  Added: Boolean;
begin
  try
    O := MapOpts(Options, FOLD_HEADER);
    if Length(Codes) > MIG_MAX_LIST then
      RaiseRange('範囲の外です', CODEMAP_E_LIST_TOO_LONG);
    Ent := LoadMap(Mp, O.Header <> 0, 'map');
    Keys := TStrIndex.Create;
    Seen := TStrIndex.Create;
    try
      for I := 0 to High(Ent) do
        Keys.Add(MigFoldKey(Ent[I].Old, Integer(O.Fold)), Added);
      Result := nil;
      SetLength(Result, Length(Codes));
      N := 0;
      for I := 0 to High(Codes) do
      begin
        K := MigFoldKey(Codes[I], Integer(O.Fold));
        if Keys.Find(K) < 0 then
        begin
          Seen.Add(K, Added);
          if Added then
          begin
            Result[N] := K;
            Inc(N);
          end;
        end;
      end;
      SetLength(Result, N);
    finally
      Keys.Free;
      Seen.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_UNMAPPED, [LkCount(Length(Codes)), LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.Unused(const Codes: TUniStringArray; const Mp: TBizTable; const Options: UnicodeString): TUniStringArray;
var
  O: TMapOpts;
  Ent: TEntries;
  Used, Seen: TStrIndex;
  I, N: Integer;
  K: UnicodeString;
  Added: Boolean;
begin
  try
    O := MapOpts(Options, FOLD_HEADER);
    if Length(Codes) > MIG_MAX_LIST then
      RaiseRange('範囲の外です', CODEMAP_E_LIST_TOO_LONG);
    Used := TStrIndex.Create;
    Seen := TStrIndex.Create;
    try
      for I := 0 to High(Codes) do
        Used.Add(MigFoldKey(Codes[I], Integer(O.Fold)), Added);
      Ent := LoadMap(Mp, O.Header <> 0, 'map');
      Result := nil;
      SetLength(Result, Length(Ent));
      N := 0;
      for I := 0 to High(Ent) do
      begin
        K := MigFoldKey(Ent[I].Old, Integer(O.Fold));
        if Used.Find(K) < 0 then
        begin
          Seen.Add(K, Added);
          if Added then
          begin
            Result[N] := K;
            Inc(N);
          end;
        end;
      end;
      SetLength(Result, N);
    finally
      Used.Free;
      Seen.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_UNUSED, [LkCount(Length(Codes)), LkCount(Length(Mp)), Options]);
      raise;
    end;
  end;
end;

class function TCodeMap.Compose(const A, B: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TMapOpts;
  EntA, EntB: TEntries;
  Idx: TIndex;
  I, K, N: Integer;
  News: TUniStringArray;
begin
  try
    O := MapOpts(Options, ['unmatched', 'dup', 'fold']);
    EntB := LoadMap(B, False, 'b');
    Idx := BuildIndex(EntB, O.Fold);
    try
      EntA := LoadMap(A, False, 'a');
      Result := nil;
      SetLength(Result, Length(EntA));
      N := 0;
      for I := 0 to High(EntA) do
      begin
        K := Idx.Keys.Find(MigFoldKey(EntA[I].New_, Integer(O.Fold)));
        if K < 0 then
        begin
          if O.Unmatched = 0 then
            Continue;
          if O.Unmatched = 1 then
          begin
            SetLength(Result[N], 2);
            Result[N][0] := EntA[I].Old;
            Result[N][1] := EntA[I].New_;
            Inc(N);
            Continue;
          end;
          RaiseInvalidAt('a:' + IntStr(EntA[I].Row), '不正な値です', CODEMAP_E_UNMATCHED_MIDDLE);
        end;
        News := Idx.News[K];
        SetLength(Result[N], 2);
        Result[N][0] := EntA[I].Old;
        if DistinctCount(News) > 1 then
        begin
          if O.Dup = 0 then
            RaiseInvalidAt('a:' + IntStr(EntA[I].Row), '不正な値です', CODEMAP_E_CONFLICTING_MAPPING);
          if O.Dup = 1 then
            Result[N][1] := News[0]
          else
            Result[N][1] := News[High(News)];
        end
        else
          Result[N][1] := News[0];
        Inc(N);
      end;
      SetLength(Result, N);
    finally
      Idx.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MAP_COMPOSE, [LkCount(Length(A)), LkCount(Length(B)), Options]);
      raise;
    end;
  end;
end;

end.
