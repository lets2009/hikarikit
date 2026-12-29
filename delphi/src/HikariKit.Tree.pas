{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 階層（ツリー）モジュール（tree。Python 版 hikarikit.tree の Object Pascal 版）。
  親子の表 子|親|…（親が空なら根。3 列目は path なら表示名・rollup なら値）。再帰を使わない。
  読み込み（LoadTree）は階層コード（hiercode）も使う。 }
unit HikariKit.Tree;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  { 読み込んだ親子の表。節点の番号は id の昇順の順位（0 始まり）。ids は出てきた順の id（重複は最初の行だけ） }
  TTreeData = record
    Rows: TBizTable;
    G: TGrouping;             // 子の列のまとめ（Keys[節点] が id）
    N: Integer;
    Ids: TIntArray;           // 出てきた順の節点
    DupCount: TIntArray;      // 節点 → 出てきた回数
    HasDups: Boolean;
    RawPar: TUniStringArray;  // 節点 → 親の列の文字列
    Par: TIntArray;           // 節点 → 親の節点（根は -1）
    Orphans: TIntArray;       // 親が表に無い節点（出てきた順）
    Cyc: array of Boolean;    // 循環に含まれる節点
    HasCyc: Boolean;
    Kids: array of TIntArray; // 節点 → 子（表の順）
    Roots: TIntArray;         // 根（表の順）
  end;

{ 親子の表を読む。Tolerant なら重複・循環があっても読む（診断用）。そうでなければ !INVALID }
function LoadTree(const Rows: TBizTable; Tolerant: Boolean): TTreeData;
{ id の節点（無ければ -1） }
function TreeFind(const T: TTreeData; const Id: UnicodeString): Integer;

type
  TTree = class
  public
    class function Check(const Table: TBizTable): TBizTable;
    class function HasCycle(const Table: TBizTable): Boolean;
    class function CycleMembers(const Table: TBizTable): TUniStringArray;
    class function Roots(const Table: TBizTable): TUniStringArray;
    class function Orphans(const Table: TBizTable): TUniStringArray;
    class function Children(const Table: TBizTable; const Id: UnicodeString): TUniStringArray;
    class function Descendants(const Table: TBizTable; const Id: UnicodeString; IncludeSelf: Boolean): TUniStringArray;
    class function Ancestors(const Table: TBizTable; const Id: UnicodeString): TUniStringArray;
    class function Path(const Table: TBizTable; const Id, Sep: UnicodeString): UnicodeString;
    class function Depth(const Table: TBizTable; const Id: UnicodeString; Base: Int64): Int64;
    class function IsLeaf(const Table: TBizTable; const Id: UnicodeString): Boolean;
    class function Leaves(const Table: TBizTable): TUniStringArray;
    class function SubtreeSize(const Table: TBizTable; const Id: UnicodeString): Int64;
    class function IsDescendant(const Table: TBizTable; const Id, Ancestor: UnicodeString): Boolean;
    class function LowestCommonAncestor(const Table: TBizTable; const A, B: UnicodeString): UnicodeString;
    class function WouldCycle(const Table: TBizTable; const Id, NewParent: UnicodeString): Boolean;
    class function DfsOrder(const Table: TBizTable; Sort: Int64): TBizTable;
    class function Rollup(const Table: TBizTable; Agg: Int64): TBizTable;
  end;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Tree.ErrorCodes;

const
  OUTLINE_CHARS = 10000000;   // dfs_order の番号の長さの合計の上限

function LoadTree(const Rows: TBizTable; Tolerant: Boolean): TTreeData;
var
  I, K, P, N, J, U, V: Integer;
  Keys: TUniStringArray;
  State: TIntArray;
  Path: TIntArray;
  PathN, Cnt: Integer;
  Deg: TIntArray;
begin
  for I := 0 to High(Rows) do
    if (Length(Rows[I]) < 2) or (Rows[I][0] = '') then
      RaiseInvalid('行の形が不正です（子|親|…）', TREE_E_BAD_ROW);
  Result.Rows := Rows;
  Keys := nil;
  SetLength(Keys, Length(Rows));
  for I := 0 to High(Rows) do
    Keys[I] := Rows[I][0];
  Result.G := GroupKeys(Keys);
  N := Result.G.Count;
  Result.N := N;
  Result.Ids := Result.G.FirstOrder;
  Result.DupCount := nil;
  SetLength(Result.DupCount, N);
  for K := 0 to N - 1 do
    Result.DupCount[K] := 0;
  for I := 0 to High(Rows) do
    Inc(Result.DupCount[Result.G.GroupOf[I]]);
  Result.HasDups := False;
  for K := 0 to N - 1 do
    if Result.DupCount[K] > 1 then
      Result.HasDups := True;
  Result.RawPar := nil;
  SetLength(Result.RawPar, N);
  Result.Par := nil;
  SetLength(Result.Par, N);
  Result.Orphans := nil;
  Cnt := 0;
  for J := 0 to N - 1 do
  begin
    K := Result.Ids[J];
    Result.RawPar[K] := Rows[Result.G.FirstIdx[K]][1];
  end;
  for J := 0 to N - 1 do
  begin
    K := Result.Ids[J];
    if Result.RawPar[K] = '' then
      Result.Par[K] := -1
    else
    begin
      P := FindKey(Result.G.Keys, Result.RawPar[K]);
      Result.Par[K] := P;
      if P < 0 then
      begin
        SetLength(Result.Orphans, Cnt + 1);
        Result.Orphans[Cnt] := K;
        Inc(Cnt);
      end;
    end;
  end;
  // 循環（親をたどる辺でできる循環に含まれる節点）
  Result.Cyc := nil;
  SetLength(Result.Cyc, N);
  State := nil;
  SetLength(State, N);
  for K := 0 to N - 1 do
  begin
    State[K] := 0;
    Result.Cyc[K] := False;
  end;
  Path := nil;
  SetLength(Path, N + 1);
  Result.HasCyc := False;
  for J := 0 to N - 1 do
  begin
    K := Result.Ids[J];
    if State[K] <> 0 then
      Continue;
    PathN := 0;
    U := K;
    while (U >= 0) and (State[U] = 0) do
    begin
      State[U] := 1;
      Path[PathN] := U;
      Inc(PathN);
      U := Result.Par[U];
    end;
    if (U >= 0) and (State[U] = 1) then
    begin
      V := 0;
      while Path[V] <> U do
        Inc(V);
      while V < PathN do
      begin
        Result.Cyc[Path[V]] := True;
        Result.HasCyc := True;
        Inc(V);
      end;
    end;
    for V := 0 to PathN - 1 do
      State[Path[V]] := 2;
  end;
  if (not Tolerant) and (Result.HasDups or Result.HasCyc) then
    RaiseInvalid('id の重複か循環があります', TREE_E_DUP_OR_CYCLE);
  // 子と根（表の順）
  Deg := nil;
  SetLength(Deg, N);
  for K := 0 to N - 1 do
    Deg[K] := 0;
  for J := 0 to N - 1 do
  begin
    K := Result.Ids[J];
    if Result.Par[K] >= 0 then
      Inc(Deg[Result.Par[K]]);
  end;
  Result.Kids := nil;
  SetLength(Result.Kids, N);
  for K := 0 to N - 1 do
  begin
    Result.Kids[K] := nil;
    SetLength(Result.Kids[K], Deg[K]);
    Deg[K] := 0;
  end;
  Result.Roots := nil;
  Cnt := 0;
  for J := 0 to N - 1 do
  begin
    K := Result.Ids[J];
    P := Result.Par[K];
    if P < 0 then
    begin
      SetLength(Result.Roots, Cnt + 1);
      Result.Roots[Cnt] := K;
      Inc(Cnt);
    end
    else
    begin
      Result.Kids[P][Deg[P]] := K;
      Inc(Deg[P]);
    end;
  end;
end;

function TreeFind(const T: TTreeData; const Id: UnicodeString): Integer;
begin
  Result := FindKey(T.G.Keys, Id);
end;

function LoadStrict(const Table: TBizTable): TTreeData;
begin
  NeedRows(Length(Table));
  Result := LoadTree(Table, False);
end;

procedure Need(const T: TTreeData; const Id: UnicodeString; out K: Integer);
begin
  K := TreeFind(T, Id);
  if K < 0 then
    RaiseInvalid('表に無い id です', TREE_E_UNKNOWN_ID);
end;

function KeyList(const T: TTreeData; const L: TIntArray; N: Integer): TUniStringArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, N);
  for I := 0 to N - 1 do
    Result[I] := T.G.Keys[L[I]];
end;

{ 子孫（k を含まない）を深さ優先で }
function Descend(const T: TTreeData; K: Integer; out N: Integer): TIntArray;
var
  Stack: TIntArray;
  Sp, U, I: Integer;
begin
  Result := nil;
  SetLength(Result, T.N);
  Stack := nil;
  SetLength(Stack, T.N + 1);
  N := 0;
  Sp := 0;
  for I := High(T.Kids[K]) downto 0 do
  begin
    Stack[Sp] := T.Kids[K][I];
    Inc(Sp);
  end;
  while Sp > 0 do
  begin
    Dec(Sp);
    U := Stack[Sp];
    Result[N] := U;
    Inc(N);
    for I := High(T.Kids[U]) downto 0 do
    begin
      Stack[Sp] := T.Kids[U][I];
      Inc(Sp);
    end;
  end;
end;

{ 親をたどって根まで（k を含まない）。近い順 }
function Up(const T: TTreeData; K: Integer; out N: Integer): TIntArray;
var
  P: Integer;
begin
  Result := nil;
  SetLength(Result, T.N);
  N := 0;
  P := T.Par[K];
  while P >= 0 do
  begin
    Result[N] := P;
    Inc(N);
    P := T.Par[P];
  end;
end;

type
  TPre = record
    N: Integer;
    Node: TIntArray;
    Depth: TIntArray;
    Num: TUniStringArray;
  end;

{ 深さ優先（先に親）。Sort=1 なら根も子も id の昇順。Nums なら番号 1.2.3 を作る }
function Preorder(const T: TTreeData; Sort: Integer; Nums: Boolean): TPre;
var
  Roots: TIntArray;
  Kids: array of TIntArray;
  K, I, Sp, U, Dep, Used: Integer;
  StN: TIntArray;
  StD: TIntArray;
  StS: TUniStringArray;
  Num, Nn: UnicodeString;
  Cap: Integer;

  function SortedCopy(const A: TIntArray): TIntArray;
  var
    J: Integer;
    Keys: TI64Array;
    Ix: TIntArray;
  begin
    Result := nil;
    SetLength(Result, Length(A));
    if Length(A) = 0 then
      Exit;
    Keys := nil;
    SetLength(Keys, Length(A));
    for J := 0 to High(A) do
      Keys[J] := A[J];
    Ix := SortedIdx(Keys, False);
    for J := 0 to High(A) do
      Result[J] := A[Ix[J]];
  end;

begin
  if Sort = 0 then
  begin
    Roots := T.Roots;
    Kids := T.Kids;
  end
  else
  begin
    Roots := SortedCopy(T.Roots);
    SetLength(Kids, T.N);
    for K := 0 to T.N - 1 do
      Kids[K] := SortedCopy(T.Kids[K]);
  end;
  Result.N := 0;
  Result.Node := nil;
  Result.Depth := nil;
  Result.Num := nil;
  SetLength(Result.Node, T.N);
  SetLength(Result.Depth, T.N);
  if Nums then
    SetLength(Result.Num, T.N);
  Cap := T.N + 1;
  StN := nil;
  StD := nil;
  StS := nil;
  SetLength(StN, Cap);
  SetLength(StD, Cap);
  if Nums then
    SetLength(StS, Cap);
  Sp := 0;
  Used := 0;
  for I := High(Roots) downto 0 do
  begin
    StN[Sp] := Roots[I];
    StD[Sp] := 1;
    if Nums then
      StS[Sp] := IntStr(I + 1);
    Inc(Sp);
  end;
  while Sp > 0 do
  begin
    Dec(Sp);
    U := StN[Sp];
    Dep := StD[Sp];
    if Nums then
      Num := StS[Sp]
    else
      Num := '';
    Result.Node[Result.N] := U;
    Result.Depth[Result.N] := Dep;
    if Nums then
      Result.Num[Result.N] := Num;
    Inc(Result.N);
    for I := High(Kids[U]) downto 0 do
    begin
      Nn := '';
      if Nums then
      begin
        Nn := Num + '.' + IntStr(I + 1);
        Inc(Used, Length(Nn));
        if Used > OUTLINE_CHARS then
          RaiseRange('番号が長すぎます', TREE_E_OUTLINE_TOO_LONG);
      end;
      StN[Sp] := Kids[U][I];
      StD[Sp] := Dep + 1;
      if Nums then
        StS[Sp] := Nn;
      Inc(Sp);
    end;
  end;
end;

procedure Need01(V: Int64);
begin
  if (V < 0) or (V > 1) then
    RaiseInvalid('0 か 1 です', COM_E_BAD_ENUM);
end;

class function TTree.Check(const Table: TBizTable): TBizTable;
var
  T: TTreeData;
  J, K: Integer;
  Buf: TRowBuf;
begin
  try
    NeedRows(Length(Table));
    T := LoadTree(Table, True);
    Buf.N := 0;
    Buf.A := nil;
    for J := 0 to T.N - 1 do
    begin
      K := T.Ids[J];
      if T.DupCount[K] > 1 then
        RowAdd(Buf, Cells(['DUPLICATE', T.G.Keys[K], IntStr(T.DupCount[K])]));
    end;
    for J := 0 to High(T.Orphans) do
      RowAdd(Buf, Cells(['ORPHAN', T.G.Keys[T.Orphans[J]], T.RawPar[T.Orphans[J]]]));
    for J := 0 to T.N - 1 do
    begin
      K := T.Ids[J];
      if T.Cyc[K] then
        RowAdd(Buf, Cells(['CYCLE', T.G.Keys[K], '']));
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_CHECK, [LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

class function TTree.HasCycle(const Table: TBizTable): Boolean;
begin
  try
    NeedRows(Length(Table));
    Result := LoadTree(Table, True).HasCyc;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_HAS_CYCLE, [LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

class function TTree.CycleMembers(const Table: TBizTable): TUniStringArray;
var
  T: TTreeData;
  J, K: Integer;
  Buf: TStrBuf;
begin
  try
    NeedRows(Length(Table));
    T := LoadTree(Table, True);
    Buf.N := 0;
    Buf.A := nil;
    for J := 0 to T.N - 1 do
    begin
      K := T.Ids[J];
      if T.Cyc[K] then
        StrAdd(Buf, T.G.Keys[K]);
    end;
    Result := StrDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_CYCLE_MEMBERS, [LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

class function TTree.Roots(const Table: TBizTable): TUniStringArray;
var
  T: TTreeData;
begin
  try
    T := LoadStrict(Table);
    Result := KeyList(T, T.Roots, Length(T.Roots));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_ROOTS, [LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

class function TTree.Orphans(const Table: TBizTable): TUniStringArray;
var
  T: TTreeData;
begin
  try
    T := LoadStrict(Table);
    Result := KeyList(T, T.Orphans, Length(T.Orphans));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_ORPHANS, [LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

class function TTree.Children(const Table: TBizTable; const Id: UnicodeString): TUniStringArray;
var
  T: TTreeData;
  K: Integer;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    Result := KeyList(T, T.Kids[K], Length(T.Kids[K]));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_CHILDREN, [LkCount(Length(Table)), Id]);
      raise;
    end;
  end;
end;

class function TTree.Descendants(const Table: TBizTable; const Id: UnicodeString; IncludeSelf: Boolean): TUniStringArray;
var
  T: TTreeData;
  K, N, I, Off: Integer;
  D: TIntArray;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    D := Descend(T, K, N);
    Result := nil;
    Off := 0;
    if IncludeSelf then
      Off := 1;
    SetLength(Result, N + Off);
    if IncludeSelf then
      Result[0] := T.G.Keys[K];
    for I := 0 to N - 1 do
      Result[Off + I] := T.G.Keys[D[I]];
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_DESCENDANTS, [LkCount(Length(Table)), Id, IncludeSelf]);
      raise;
    end;
  end;
end;

class function TTree.Ancestors(const Table: TBizTable; const Id: UnicodeString): TUniStringArray;
var
  T: TTreeData;
  K, N: Integer;
  U: TIntArray;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    U := Up(T, K, N);
    Result := KeyList(T, U, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_ANCESTORS, [LkCount(Length(Table)), Id]);
      raise;
    end;
  end;
end;

class function TTree.Path(const Table: TBizTable; const Id, Sep: UnicodeString): UnicodeString;
var
  T: TTreeData;
  K, N, I, Node: Integer;
  U: TIntArray;
  R: TUniStringArray;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    U := Up(T, K, N);
    R := nil;
    SetLength(R, N + 1);
    for I := 0 to N do
    begin
      // 位置 0 が根、位置 N が k
      if I = N then
        Node := K
      else
        Node := U[N - 1 - I];
      if (Length(T.Rows[T.G.FirstIdx[Node]]) >= 3) and (T.Rows[T.G.FirstIdx[Node]][2] <> '') then
        R[I] := T.Rows[T.G.FirstIdx[Node]][2]
      else
        R[I] := T.G.Keys[Node];
    end;
    Result := '';
    for I := 0 to N do
    begin
      if I > 0 then
        Result := Result + Sep;
      Result := Result + R[I];
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_PATH, [LkCount(Length(Table)), Id, Sep]);
      raise;
    end;
  end;
end;

class function TTree.Depth(const Table: TBizTable; const Id: UnicodeString; Base: Int64): Int64;
var
  T: TTreeData;
  K, N: Integer;
begin
  try
    T := LoadStrict(Table);
    Need01(Base);
    Need(T, Id, K);
    Up(T, K, N);
    Result := N + Base;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_DEPTH, [LkCount(Length(Table)), Id, Base]);
      raise;
    end;
  end;
end;

class function TTree.IsLeaf(const Table: TBizTable; const Id: UnicodeString): Boolean;
var
  T: TTreeData;
  K: Integer;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    Result := Length(T.Kids[K]) = 0;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_IS_LEAF, [LkCount(Length(Table)), Id]);
      raise;
    end;
  end;
end;

class function TTree.Leaves(const Table: TBizTable): TUniStringArray;
var
  T: TTreeData;
  P: TPre;
  I: Integer;
  Buf: TStrBuf;
begin
  try
    T := LoadStrict(Table);
    P := Preorder(T, 0, False);
    Buf.N := 0;
    Buf.A := nil;
    for I := 0 to P.N - 1 do
      if Length(T.Kids[P.Node[I]]) = 0 then
        StrAdd(Buf, T.G.Keys[P.Node[I]]);
    Result := StrDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_LEAVES, [LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

class function TTree.SubtreeSize(const Table: TBizTable; const Id: UnicodeString): Int64;
var
  T: TTreeData;
  K, N: Integer;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    Descend(T, K, N);
    Result := 1 + N;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_SUBTREE_SIZE, [LkCount(Length(Table)), Id]);
      raise;
    end;
  end;
end;

class function TTree.IsDescendant(const Table: TBizTable; const Id, Ancestor: UnicodeString): Boolean;
var
  T: TTreeData;
  K, A, N, I: Integer;
  U: TIntArray;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    Need(T, Ancestor, A);
    U := Up(T, K, N);
    Result := False;
    for I := 0 to N - 1 do
      if U[I] = A then
        Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_IS_DESCENDANT, [LkCount(Length(Table)), Id, Ancestor]);
      raise;
    end;
  end;
end;

class function TTree.LowestCommonAncestor(const Table: TBizTable; const A, B: UnicodeString): UnicodeString;
var
  T: TTreeData;
  Ka, Kb, Na, Nb, I: Integer;
  Ua, Ub: TIntArray;
  InA: array of Boolean;
  Cur: Integer;
begin
  try
    T := LoadStrict(Table);
    Need(T, A, Ka);
    Need(T, B, Kb);
    Ua := Up(T, Ka, Na);
    Ub := Up(T, Kb, Nb);
    SetLength(InA, T.N);
    for I := 0 to T.N - 1 do
      InA[I] := False;
    InA[Ka] := True;
    for I := 0 to Na - 1 do
      InA[Ua[I]] := True;
    Result := NULL_STR;
    if InA[Kb] then
    begin
      Result := T.G.Keys[Kb];
      Exit;
    end;
    for I := 0 to Nb - 1 do
    begin
      Cur := Ub[I];
      if InA[Cur] then
      begin
        Result := T.G.Keys[Cur];
        Exit;
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_LOWEST_COMMON_ANCESTOR, [LkCount(Length(Table)), A, B]);
      raise;
    end;
  end;
end;

class function TTree.WouldCycle(const Table: TBizTable; const Id, NewParent: UnicodeString): Boolean;
var
  T: TTreeData;
  K, P, N, I: Integer;
  U: TIntArray;
begin
  try
    T := LoadStrict(Table);
    Need(T, Id, K);
    if NewParent = '' then
    begin
      Result := False;
      Exit;
    end;
    Need(T, NewParent, P);
    if P = K then
    begin
      Result := True;
      Exit;
    end;
    U := Up(T, P, N);
    Result := False;
    for I := 0 to N - 1 do
      if U[I] = K then
        Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_WOULD_CYCLE, [LkCount(Length(Table)), Id, NewParent]);
      raise;
    end;
  end;
end;

class function TTree.DfsOrder(const Table: TBizTable; Sort: Int64): TBizTable;
var
  T: TTreeData;
  P: TPre;
  I: Integer;
begin
  try
    T := LoadStrict(Table);
    Need01(Sort);
    P := Preorder(T, Integer(Sort), True);
    Result := nil;
    SetLength(Result, P.N);
    for I := 0 to P.N - 1 do
      Result[I] := Cells([P.Num[I], T.G.Keys[P.Node[I]], IntStr(P.Depth[I])]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_DFS_ORDER, [LkCount(Length(Table)), Sort]);
      raise;
    end;
  end;
end;

class function TTree.Rollup(const Table: TBizTable; Agg: Int64): TBizTable;
var
  T: TTreeData;
  P: TPre;
  Rows: TBizTable;
  J, K, I, Pn: Integer;
  HasVal: array of Boolean;
  Ms: TI64Array;
  Scs: TIntArray;
  Vals, MxV, MnV: TI64Array;
  HasMx, HasMn: array of Boolean;
  Cnt: TIntArray;
  Tot: TBigArray;
  S: Integer;
  R: TUniStringArray;
  D: TDec;
  Own, Tv: UnicodeString;
begin
  try
    Rows := Table;
    NeedRows(Length(Rows));
    if (Agg < 0) or (Agg > 3) then
      RaiseInvalid('集計は 0〜3 です', COM_E_BAD_ENUM);
    T := LoadTree(Rows, False);
    SetLength(HasVal, T.N);
    SetLength(Ms, T.N);
    SetLength(Scs, T.N);
    SetLength(Vals, T.N);
    S := 0;
    for K := 0 to T.N - 1 do
      HasVal[K] := False;
    for J := 0 to T.N - 1 do
    begin
      K := T.Ids[J];
      R := Rows[T.G.FirstIdx[K]];
      if (Length(R) >= 3) and (R[2] <> '') then
      begin
        D := ParseDec(R[2]);
        HasVal[K] := True;
        Ms[K] := D.M;
        Scs[K] := D.Sc;
        if D.Sc > S then
          S := D.Sc;
      end;
    end;
    for K := 0 to T.N - 1 do
      if HasVal[K] then
        Vals[K] := Rescale(Ms[K], Scs[K], S)
      else
        Vals[K] := 0;
    P := Preorder(T, 0, False);
    SetLength(Cnt, T.N);
    SetLength(Tot, T.N);
    SetLength(MxV, T.N);
    SetLength(MnV, T.N);
    SetLength(HasMx, T.N);
    SetLength(HasMn, T.N);
    for K := 0 to T.N - 1 do
    begin
      if HasVal[K] then
        Cnt[K] := 1
      else
        Cnt[K] := 0;
      Tot[K] := BigOf(Vals[K]);
      HasMx[K] := HasVal[K];
      HasMn[K] := HasVal[K];
      MxV[K] := Vals[K];
      MnV[K] := Vals[K];
    end;
    for I := P.N - 1 downto 0 do
    begin
      K := P.Node[I];
      Pn := T.Par[K];
      if Pn < 0 then
        Continue;
      Cnt[Pn] := Cnt[Pn] + Cnt[K];
      Tot[Pn] := Tot[Pn] + Tot[K];
      if HasMx[K] and ((not HasMx[Pn]) or (MxV[K] > MxV[Pn])) then
      begin
        MxV[Pn] := MxV[K];
        HasMx[Pn] := True;
      end;
      if HasMn[K] and ((not HasMn[Pn]) or (MnV[K] < MnV[Pn])) then
      begin
        MnV[Pn] := MnV[K];
        HasMn[Pn] := True;
      end;
    end;
    Result := nil;
    SetLength(Result, P.N);
    for I := 0 to P.N - 1 do
    begin
      K := P.Node[I];
      if HasVal[K] then
        Own := FmtDec(Vals[K], S)
      else
        Own := '';
      case Agg of
        0: Tv := FmtDec(Ck(Tot[K]), S);
        1: Tv := IntStr(Cnt[K]);
        2: if HasMx[K] then Tv := FmtDec(MxV[K], S) else Tv := '';
      else
        if HasMn[K] then Tv := FmtDec(MnV[K], S) else Tv := '';
      end;
      Result[I] := Cells([T.G.Keys[K], Own, Tv]);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TREE_ROLLUP, [LkCount(Length(Table)), Agg]);
      raise;
    end;
  end;
end;

end.
