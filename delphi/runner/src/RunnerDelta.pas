{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: delta モジュールの関数。python/runner/runner.py の _delta() と同じ表。 }
unit RunnerDelta;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  RunnerMigrate, HikariKit.Delta;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TDiff.Added(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TDiff.ChangedColumns(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TDiff.ChangedRows(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TDiff.Deleted(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TDiff.Diff(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TDiff.IsSame(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TDiff.Summary(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

initialization
  RegisterFn('delta.diff.added', 'table table string', 'table', F0);
  RegisterFn('delta.diff.changed_columns', 'table table string', 'table', F1);
  RegisterFn('delta.diff.changed_rows', 'table table string', 'table', F2);
  RegisterFn('delta.diff.deleted', 'table table string', 'table', F3);
  RegisterFn('delta.diff.diff', 'table table string', 'table', F4);
  RegisterFn('delta.diff.is_same', 'table table string', 'bool', F5);
  RegisterFn('delta.diff.summary', 'table table string', 'list:int', F6);

end.
