{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 突合モジュールのテスト（Java 版 TsugoVectorsTest と同じ内容）。
  全言語共通の正解表 tests/vectors の tsugo_*.tsv で照合する。 }
unit TestTsugo;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Tsugo, HikariKit.TestKit;

const
  INV = '!INVALID';

{ 表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う }
function SplitEsc(const S: UnicodeString; Sep: WideChar): TUniStringArray;
var
  Cur: UnicodeString;
  I: Integer;
begin
  Result := nil;
  Cur := '';
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '\') and (I < Length(S)) then
    begin
      Cur := Cur + Copy(S, I, 2);
      Inc(I, 2);
    end
    else if S[I] = Sep then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Cur;
      Cur := '';
      Inc(I);
    end
    else
    begin
      Cur := Cur + S[I];
      Inc(I);
    end;
  end;
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := Cur;
end;

function Unesc(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '\') and (I < Length(S)) then
    begin
      Result := Result + S[I + 1];
      Inc(I, 2);
    end
    else
    begin
      Result := Result + S[I];
      Inc(I);
    end;
  end;
end;

function ParseTable(const S: UnicodeString): TTsugoTable;
var
  Rs, Cs: TUniStringArray;
  R, C: Integer;
begin
  Result := nil;
  if S = '' then
    Exit;
  Rs := SplitEsc(S, ';');
  SetLength(Result, Length(Rs));
  for R := 0 to High(Rs) do
  begin
    Cs := SplitEsc(Rs[R], '|');
    Result[R] := nil;
    SetLength(Result[R], Length(Cs));
    for C := 0 to High(Cs) do
      Result[R][C] := Unesc(Cs[C]);
  end;
end;

function Fmt(const Rows: TMatchRowArray): UnicodeString;
var
  I: Integer;
  P: TUniStringArray;
begin
  Result := '';
  for I := 0 to High(Rows) do
  begin
    if I > 0 then
      Result := Result + ';';
    P := MatchRowToStrings(Rows[I]);
    Result := Result + P[0] + '|' + P[1] + '|' + P[2] + '|' + P[3];
  end;
end;

function RunReconcile(const L, R, Spec: UnicodeString): UnicodeString;
begin
  try
    Result := Fmt(TMatch.Reconcile(ParseTable(L), ParseTable(R), Spec));
  except
    on E: EHikariKitTsugoError do
      Result := INV;
  end;
end;

function RunSummary(const S: UnicodeString): UnicodeString;
var
  T: TTsugoTable;
  Rows: TMatchRowArray;
  I: Integer;
begin
  T := ParseTable(S);
  Rows := nil;
  SetLength(Rows, Length(T));
  for I := 0 to High(T) do
  begin
    Rows[I].Status := T[I][0];
    Rows[I].Left := 0;
    Rows[I].Right := 0;
    Rows[I].Columns := '';
  end;
  try
    Result := TMatch.Summary(Rows);
  except
    on E: EHikariKitTsugoError do
      Result := INV;
  end;
end;

function RunFind(const Amounts, Target, Spec: UnicodeString): UnicodeString;
var
  Parts: TUniStringArray;
  A: TTsugoInt64Array;
  Idx: TTsugoIntArray;
  I: Integer;
begin
  A := nil;
  if Amounts <> '' then
  begin
    Parts := SplitChar(Amounts, '|');
    SetLength(A, Length(Parts));
    for I := 0 to High(Parts) do
      A[I] := StrToInt64(string(Parts[I]));
  end;
  Result := '';
  try
    Idx := TCombination.Find(A, StrToInt64(string(Target)), Spec);
    for I := 0 to High(Idx) do
    begin
      if I > 0 then
        Result := Result + '|';
      Result := Result + IntStr(Idx[I]);
    end;
  except
    on E: EHikariKitTsugoError do
      Result := INV;
  end;
end;

procedure TestReconcile;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('tsugo_reconcile.tsv', #9, True);
  Check(Length(Rows) > 50, 'tsugo_reconcile.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][3], RunReconcile(Rows[R][0], Rows[R][1], Rows[R][2]), 'reconcile spec=' + Rows[R][2]);
end;

procedure TestSummary;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('tsugo_summary.tsv', #9, True);
  Check(Length(Rows) > 5, 'tsugo_summary.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][1], RunSummary(Rows[R][0]), 'summary [' + Rows[R][0] + ']');
end;

procedure TestFind;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('tsugo_find.tsv', #9, True);
  Check(Length(Rows) > 20, 'tsugo_find.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][3], RunFind(Rows[R][0], Rows[R][1], Rows[R][2]),
      'find ' + Rows[R][0] + ' -> ' + Rows[R][1] + ' spec=' + Rows[R][2]);
end;

procedure TestRows;
var
  L, R: TTsugoTable;
  Res: TMatchRowArray;
  P: TUniStringArray;
begin
  L := ParseTable('A|1');
  R := ParseTable('A|2;B|1');
  Res := TMatch.Reconcile(L, R, 'key=1:1;cmp=2:2:amount:0');
  CheckEqInt(2, Length(Res), '結果の件数');
  CheckEq('DIFF', Res[0].Status, '1 行目の状態');
  CheckEqInt(1, Res[0].Left, '1 行目の左');
  CheckEqInt(1, Res[0].Right, '1 行目の右');
  CheckEq('1', Res[0].Columns, '1 行目の違った列');
  CheckEq('RIGHT', Res[1].Status, '2 行目の状態');
  CheckEqInt(2, Res[1].Right, '2 行目の右');
  P := MatchRowToStrings(Res[0]);
  CheckEq('DIFF|1|1|1', P[0] + '|' + P[1] + '|' + P[2] + '|' + P[3], 'MatchRowToStrings');
end;

initialization
  RegisterTest('tsugo 突合', TestReconcile);
  RegisterTest('tsugo 件数', TestSummary);
  RegisterTest('tsugo 合算', TestFind);
  RegisterTest('tsugo 結果の行', TestRows);

end.
