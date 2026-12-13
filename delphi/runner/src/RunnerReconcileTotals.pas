{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: reconcile_totals モジュールの関数。python/runner/runner.py の _reconcile_totals() と同じ表。 }
unit RunnerReconcileTotals;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  RunnerMigrate, HikariKit.ReconcileTotals;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTotals.BlockHashes(ArgTable(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTotals.ColumnHash(ArgTable(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTotals.ColumnHashOrdered(ArgTable(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTotals.ColumnSum(ArgTable(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTotals.CompareTotals(ArgTable(A, 0), ArgTable(A, 1)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTotals.ControlTotals(ArgTable(A, 0), ArgStr(A, 1), ArgStr(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTotals.GroupTotals(ArgTable(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgStr(A, 3)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTotals.RowHash(ListStr(A, 0), ArgStr(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTotals.Sha256Hex(ArgStr(A, 0)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTotals.TableHash(ArgTable(A, 0), ArgStr(A, 1)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTotals.TableHashOrdered(ArgTable(A, 0), ArgStr(A, 1)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTotals.UnmatchedRows(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

initialization
  RegisterFn('reconcile_totals.total.block_hashes', 'table int string', 'table', F0);
  RegisterFn('reconcile_totals.total.column_hash', 'table int string', 'string', F1);
  RegisterFn('reconcile_totals.total.column_hash_ordered', 'table int string', 'string', F2);
  RegisterFn('reconcile_totals.total.column_sum', 'table int string', 'string', F3);
  RegisterFn('reconcile_totals.total.compare_totals', 'table table', 'table', F4);
  RegisterFn('reconcile_totals.total.control_totals', 'table string string', 'table', F5);
  RegisterFn('reconcile_totals.total.group_totals', 'table int int string', 'table', F6);
  RegisterFn('reconcile_totals.total.row_hash', 'list:string string', 'string', F7);
  RegisterFn('reconcile_totals.total.sha256_hex', 'string', 'string', F8);
  RegisterFn('reconcile_totals.total.table_hash', 'table string', 'string', F9);
  RegisterFn('reconcile_totals.total.table_hash_ordered', 'table string', 'string', F10);
  RegisterFn('reconcile_totals.total.unmatched_rows', 'table table string', 'table', F11);

end.
