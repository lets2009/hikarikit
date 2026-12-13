{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: tsugo モジュール（HikariKit.Tsugo）の関数。 }
unit RunnerTsugo;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Tsugo, RunnerCore;

function ToTsugoTable(const T: TRunTable): TTsugoTable;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(T));
  for I := 0 to High(T) do
    Result[I] := T[I];
end;

function FReconcile(const A: TRunArgs): TRunValue;
var
  Rows: TMatchRowArray;
  T: TRunTable;
  I: Integer;
begin
  Rows := TMatch.Reconcile(ToTsugoTable(ArgTable(A, 0)), ToTsugoTable(ArgTable(A, 1)), ArgStr(A, 2));
  T := nil;
  SetLength(T, Length(Rows));
  for I := 0 to High(Rows) do
    T[I] := MatchRowToStrings(Rows[I]);
  Result := RvTable(T);
end;

function FSummary(const A: TRunArgs): TRunValue;
var
  Src: TRunTable;
  Rows: TMatchRowArray;
  I: Integer;
begin
  Src := ArgTable(A, 0);
  Rows := nil;
  SetLength(Rows, Length(Src));
  for I := 0 to High(Src) do
  begin
    Rows[I].Status := Src[I][0];
    Rows[I].Left := 0;
    Rows[I].Right := 0;
    Rows[I].Columns := '';
  end;
  Result := RvStr(TMatch.Summary(Rows));
end;

function FFind(const A: TRunArgs): TRunValue;
var
  Amounts: TRunLongArray;
  Amts: TTsugoInt64Array;
  Idx: TTsugoIntArray;
  I: Integer;
  S: UnicodeString;
begin
  Amounts := ArgLongs(A, 0);
  Amts := nil;
  SetLength(Amts, Length(Amounts));
  for I := 0 to High(Amounts) do
    Amts[I] := Amounts[I];
  Idx := TCombination.Find(Amts, ArgLong(A, 1), ArgStr(A, 2));
  S := '';
  for I := 0 to High(Idx) do
  begin
    if I > 0 then
      S := S + '|';
    S := S + IntStr(Idx[I]);
  end;
  Result := RvStr(S);
end;

initialization
  RegisterFn('tsugo.match.reconcile', 'table table string', 'table', FReconcile);
  RegisterFn('tsugo.match.summary', 'table', 'string', FSummary);
  RegisterFn('tsugo.combination.find', 'list:long long string', 'string', FFind);

end.
