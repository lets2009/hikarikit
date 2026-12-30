{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 差分の抽出モジュール（delta。Python 版 hikarikit.delta の Object Pascal 版）。
  前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出。仕様は 説明書_データ移行モジュール.md。 }
unit HikariKit.Delta;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TDiff = class
  public
    class function Diff(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
    class function Added(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
    class function Deleted(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
    class function ChangedRows(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
    class function Summary(const Before, After: TBizTable; const Spec: UnicodeString): TI64Array;
    class function ChangedColumns(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
    class function IsSame(const Before, After: TBizTable; const Spec: UnicodeString): Boolean;
  end;

implementation

uses
  HikariKit.Migrate, HikariKit.Delta.ErrorCodes;

type
  TItem = record
    Key: TUniStringArray;
    Row: Integer;      // 0 始まりの行の添字
  end;
  TItems = array of TItem;

  TEvent = record
    Kind: WideChar;      // A 追加・D 削除・C 変更・U 変更なし
    Ra, Rb: Integer;     // 行の添字（無ければ -1）
    Ch: TIntList;        // 変わった列
  end;
  TEvents = array of TEvent;

  TDeltaSpec = record
    Key: TIntList;
    Cols: TIntList;
    HasCols: Boolean;
    Header, Trim: Boolean;
    DupKey: Int64;
    Num: TIntList;
  end;

function ParseDeltaSpec(const Spec: UnicodeString): TDeltaSpec;
var
  O: TSpec;
  HasNum: Boolean;
  I, J: Integer;
begin
  O := ParseSpec(Spec, ['key', 'cols', 'header', 'dupkey', 'trim', 'num'], ['key']);
  Result.Key := MigParseCols(SpecGet(O, 'key'), 'key', 20);
  Result.Cols := MigOptCols(O, 'cols', MIG_MAX_COLS, Result.HasCols);
  if Result.HasCols then
    for I := 0 to High(Result.Cols) do
      for J := 0 to High(Result.Key) do
        if Result.Cols[I] = Result.Key[J] then
          RaiseInvalidAt('cols', '不正な値です', DELTA_E_COLS_OVERLAP_KEY);
  Result.Num := MigOptCols(O, 'num', MIG_MAX_COLS, HasNum);
  Result.Header := MigOptInt(O, 'header', 0, 1, 0) = 1;
  Result.DupKey := MigOptInt(O, 'dupkey', 0, 2, 0);
  Result.Trim := MigOptInt(O, 'trim', 0, 1, 0) = 1;
end;

function CmpKeys(const A, B: TUniStringArray): Integer;
var
  I: Integer;
begin
  for I := 0 to High(A) do
  begin
    Result := CmpStr(A[I], B[I]);
    if Result <> 0 then
      Exit;
  end;
  Result := 0;
end;

function CmpItem(Ctx: Pointer; X, Y: Integer): Integer;
var
  P: ^TItems;
begin
  P := Ctx;
  Result := CmpKeys(P^[X].Key, P^[Y].Key);
end;

{ キーの順に並べた行（同じキーは dupkey: 0 INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定） }
function LoadKeyed(const Table: TBizTable; const Key: TIntList; Header, Trim: Boolean; DupKey: Int64;
  const LabelStr: UnicodeString): TItems;
var
  Items: TItems;
  I, K, N, MinDup, C: Integer;
  Order: TIntList;
  Cell: UnicodeString;
begin
  MigCheckTable(Table);
  Items := nil;
  SetLength(Items, Length(Table));
  N := 0;
  for I := 1 to Length(Table) do
  begin
    if Header and (I = 1) then
      Continue;
    SetLength(Items[N].Key, Length(Key));
    for K := 0 to High(Key) do
    begin
      Cell := MigCell(Table[I - 1], Key[K]);
      if Trim then
        Cell := MigStrip(Cell);
      Items[N].Key[K] := Cell;
    end;
    Items[N].Row := I - 1;
    Inc(N);
  end;
  SetLength(Items, N);
  Order := IdentityList(N);
  StableSort(Order, @Items, CmpItem);
  Result := nil;
  SetLength(Result, N);
  C := 0;
  MinDup := 0;
  for I := 0 to N - 1 do
  begin
    if (C > 0) and (CmpKeys(Result[C - 1].Key, Items[Order[I]].Key) = 0) then
    begin
      if (MinDup = 0) or (Items[Order[I]].Row + 1 < MinDup) then
        MinDup := Items[Order[I]].Row + 1;
      if DupKey = 2 then
        Result[C - 1] := Items[Order[I]];
      Continue;
    end;
    Result[C] := Items[Order[I]];
    Inc(C);
  end;
  SetLength(Result, C);
  if (MinDup > 0) and (DupKey = 0) then
    RaiseInvalidAt(LabelStr + ':' + IntStr(MinDup), '不正な値です', DELTA_E_DUPLICATE_KEY);
end;

function CellsEqual(const A0, B0: UnicodeString; Trim, Numeric: Boolean): Boolean;
var
  A, B: UnicodeString;
  Va, Vb: TBig;
  Sa, Sb: Integer;
begin
  A := A0;
  B := B0;
  if Trim then
  begin
    A := MigStrip(A);
    B := MigStrip(B);
  end;
  if Numeric then
  begin
    if (A = '') and (B = '') then
    begin
      Result := True;
      Exit;
    end;
    try
      MigReadNumber(A, 0, Va, Sa);
      MigReadNumber(B, 0, Vb, Sb);
      Result := MigDecCmp(Va, Sa, Vb, Sb) = 0;
    except
      on E: Exception do
        if MigIsCatch(E) then
          Result := A = B
        else
          raise;
    end;
    Exit;
  end;
  Result := A = B;
end;

function InList(const L: TIntList; V: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(L) do
    if L[I] = V then
    begin
      Result := True;
      Exit;
    end;
end;

function DeltaEvents(const Before, After: TBizTable; const Spec: UnicodeString; out Key: TIntList): TEvents;
var
  S: TDeltaSpec;
  A, B: TItems;
  W, I, J, N, C, Cmp: Integer;
  CmpCols, Ch: TIntList;
  Ra, Rb: TUniStringArray;
begin
  S := ParseDeltaSpec(Spec);
  Key := S.Key;
  A := LoadKeyed(Before, S.Key, S.Header, S.Trim, S.DupKey, 'before');
  B := LoadKeyed(After, S.Key, S.Header, S.Trim, S.DupKey, 'after');
  W := MigWidth(Before);
  if MigWidth(After) > W then
    W := MigWidth(After);
  CmpCols := nil;
  if S.HasCols then
    CmpCols := S.Cols
  else
    for C := 1 to W do
      if not InList(S.Key, C) then
      begin
        SetLength(CmpCols, Length(CmpCols) + 1);
        CmpCols[High(CmpCols)] := C;
      end;
  Result := nil;
  SetLength(Result, Length(A) + Length(B));
  N := 0;
  I := 0;
  J := 0;
  while (I < Length(A)) or (J < Length(B)) do
  begin
    if J >= Length(B) then
      Cmp := -1
    else if I >= Length(A) then
      Cmp := 1
    else
      Cmp := CmpKeys(A[I].Key, B[J].Key);
    if Cmp < 0 then
    begin
      Result[N].Kind := 'D';
      Result[N].Ra := A[I].Row;
      Result[N].Rb := -1;
      Result[N].Ch := nil;
      Inc(I);
    end
    else if Cmp > 0 then
    begin
      Result[N].Kind := 'A';
      Result[N].Ra := -1;
      Result[N].Rb := B[J].Row;
      Result[N].Ch := nil;
      Inc(J);
    end
    else
    begin
      Ra := Before[A[I].Row];
      Rb := After[B[J].Row];
      Ch := nil;
      for C := 0 to High(CmpCols) do
        if not CellsEqual(MigCell(Ra, CmpCols[C]), MigCell(Rb, CmpCols[C]), S.Trim, InList(S.Num, CmpCols[C])) then
        begin
          SetLength(Ch, Length(Ch) + 1);
          Ch[High(Ch)] := CmpCols[C];
        end;
      if Length(Ch) > 0 then
        Result[N].Kind := 'C'
      else
        Result[N].Kind := 'U';
      Result[N].Ra := A[I].Row;
      Result[N].Rb := B[J].Row;
      Result[N].Ch := Ch;
      Inc(I);
      Inc(J);
    end;
    Inc(N);
  end;
  SetLength(Result, N);
end;

class function TDiff.Diff(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Ev: TEvents;
  Key: TIntList;
  I, K, C, N: Integer;
  Src: TUniStringArray;
  Row: TUniStringArray;
  Ra, Rb: TUniStringArray;

  procedure Emit(const Pre: array of UnicodeString);
  var
    X: Integer;
  begin
    SetLength(Result, N + 1);
    SetLength(Row, Length(Pre) + Length(Key));
    for X := 0 to High(Pre) do
      Row[X] := Pre[X];
    for X := 0 to High(Key) do
      Row[Length(Pre) + X] := MigCell(Src, Key[X]);
    Result[N] := Row;
    Row := nil;
    Inc(N);
  end;

begin
  try
    Ev := DeltaEvents(Before, After, Spec, Key);
    Result := nil;
    N := 0;
    for I := 0 to High(Ev) do
    begin
      if Ev[I].Kind in ['A', 'D'] then
      begin
        if Ev[I].Rb >= 0 then
          Src := After[Ev[I].Rb]
        else
          Src := Before[Ev[I].Ra];
        Emit([UnicodeString(Ev[I].Kind), '0', '', '']);
      end
      else if Ev[I].Kind = 'C' then
      begin
        Ra := Before[Ev[I].Ra];
        Rb := After[Ev[I].Rb];
        Src := Rb;
        for K := 0 to High(Ev[I].Ch) do
        begin
          C := Ev[I].Ch[K];
          Emit(['C', IntStr(C), MigCell(Ra, C), MigCell(Rb, C)]);
        end;
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DIFF_DIFF, [LkCount(Length(Before)), LkCount(Length(After)), Spec]);
      raise;
    end;
  end;
end;

class function TDiff.Added(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Ev: TEvents;
  Key: TIntList;
  I, N: Integer;
begin
  try
    Ev := DeltaEvents(Before, After, Spec, Key);
    Result := nil;
    SetLength(Result, Length(Ev));
    N := 0;
    for I := 0 to High(Ev) do
      if Ev[I].Kind = 'A' then
      begin
        Result[N] := After[Ev[I].Rb];
        Inc(N);
      end;
    SetLength(Result, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DIFF_ADDED, [LkCount(Length(Before)), LkCount(Length(After)), Spec]);
      raise;
    end;
  end;
end;

class function TDiff.Deleted(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Ev: TEvents;
  Key: TIntList;
  I, N: Integer;
begin
  try
    Ev := DeltaEvents(Before, After, Spec, Key);
    Result := nil;
    SetLength(Result, Length(Ev));
    N := 0;
    for I := 0 to High(Ev) do
      if Ev[I].Kind = 'D' then
      begin
        Result[N] := Before[Ev[I].Ra];
        Inc(N);
      end;
    SetLength(Result, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DIFF_DELETED, [LkCount(Length(Before)), LkCount(Length(After)), Spec]);
      raise;
    end;
  end;
end;

class function TDiff.ChangedRows(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Ev: TEvents;
  Key: TIntList;
  I, N: Integer;
begin
  try
    Ev := DeltaEvents(Before, After, Spec, Key);
    Result := nil;
    SetLength(Result, Length(Ev));
    N := 0;
    for I := 0 to High(Ev) do
      if Ev[I].Kind = 'C' then
      begin
        Result[N] := After[Ev[I].Rb];
        Inc(N);
      end;
    SetLength(Result, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DIFF_CHANGED_ROWS, [LkCount(Length(Before)), LkCount(Length(After)), Spec]);
      raise;
    end;
  end;
end;

class function TDiff.Summary(const Before, After: TBizTable; const Spec: UnicodeString): TI64Array;
var
  Ev: TEvents;
  Key: TIntList;
  I: Integer;
  Na, Nc, Nd, Nu: Int64;
begin
  try
    Ev := DeltaEvents(Before, After, Spec, Key);
    Na := 0; Nc := 0; Nd := 0; Nu := 0;
    for I := 0 to High(Ev) do
      case Ev[I].Kind of
        'A': Inc(Na);
        'C': Inc(Nc);
        'D': Inc(Nd);
      else
        Inc(Nu);
      end;
    Result := nil;
    SetLength(Result, 4);
    Result[0] := Na;
    Result[1] := Nc;
    Result[2] := Nd;
    Result[3] := Nu;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DIFF_SUMMARY, [LkCount(Length(Before)), LkCount(Length(After)), Spec]);
      raise;
    end;
  end;
end;

class function TDiff.ChangedColumns(const Before, After: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Ev: TEvents;
  Key: TIntList;
  I, K, C, N: Integer;
  Cnt: array of Integer;
  W: Integer;
begin
  try
    Ev := DeltaEvents(Before, After, Spec, Key);
    W := MigWidth(Before);
    if MigWidth(After) > W then
      W := MigWidth(After);
    if W < MIG_MAX_COLS then
      W := MIG_MAX_COLS;
    SetLength(Cnt, W + 1);
    for I := 0 to High(Ev) do
      for K := 0 to High(Ev[I].Ch) do
        Inc(Cnt[Ev[I].Ch[K]]);
    Result := nil;
    N := 0;
    for C := 1 to W do
      if Cnt[C] > 0 then
      begin
        SetLength(Result, N + 1);
        SetLength(Result[N], 2);
        Result[N][0] := IntStr(C);
        Result[N][1] := IntStr(Cnt[C]);
        Inc(N);
      end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DIFF_CHANGED_COLUMNS, [LkCount(Length(Before)), LkCount(Length(After)), Spec]);
      raise;
    end;
  end;
end;

class function TDiff.IsSame(const Before, After: TBizTable; const Spec: UnicodeString): Boolean;
var
  Ev: TEvents;
  Key: TIntList;
  I: Integer;
begin
  try
    Ev := DeltaEvents(Before, After, Spec, Key);
    Result := True;
    for I := 0 to High(Ev) do
      if Ev[I].Kind <> 'U' then
      begin
        Result := False;
        Exit;
      end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DIFF_IS_SAME, [LkCount(Length(Before)), LkCount(Length(After)), Spec]);
      raise;
    end;
  end;
end;

end.
