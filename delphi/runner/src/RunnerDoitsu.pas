{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: doitsu モジュール（HikariKit.Doitsu）の関数。 }
unit RunnerDoitsu;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Doitsu, RunnerCore;

{ list:string の引数は 1 行だけの表として届く }
function ArgRow(const A: TRunArgs; K: Integer): TUniStringArray;
begin
  Result := ArgTable(A, K)[0];
end;

function ToDoitsuTable(const T: TRunTable): TDoitsuTable;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(T));
  for I := 0 to High(T) do
    Result[I] := T[I];
end;

function FPair(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(PairScoreToString(TScore.Pair(ArgRow(A, 0), ArgRow(A, 1), ArgStr(A, 2))));
end;

function FGroup(const A: TRunArgs): TRunValue;
var
  Rows: TGroupRowArray;
  T: TRunTable;
  I: Integer;
begin
  Rows := TCluster.Group(ToDoitsuTable(ArgTable(A, 0)), ArgStr(A, 1));
  T := nil;
  SetLength(T, Length(Rows));
  for I := 0 to High(Rows) do
    T[I] := GroupRowToStrings(Rows[I]);
  Result := RvTable(T);
end;

function FPairs(const A: TRunArgs): TRunValue;
var
  Rows: TPairRowArray;
  T: TRunTable;
  I: Integer;
begin
  Rows := TCluster.Pairs(ToDoitsuTable(ArgTable(A, 0)), ArgStr(A, 1));
  T := nil;
  SetLength(T, Length(Rows));
  for I := 0 to High(Rows) do
    T[I] := PairRowToStrings(Rows[I]);
  Result := RvTable(T);
end;

initialization
  RegisterFn('doitsu.score.pair', 'list:string list:string string', 'string', FPair);
  RegisterFn('doitsu.cluster.group', 'table string', 'table', FGroup);
  RegisterFn('doitsu.cluster.pairs', 'table string', 'table', FPairs);

end.
