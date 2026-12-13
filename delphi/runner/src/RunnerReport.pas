{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: report モジュール（HikariKit.Report）の関数。python/runner/runner.py の _report() と同じ表。 }
unit RunnerReport;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Report;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TBreak.InsertTotals(TBizTable(ArgTable(A, 0)), ArgStr(A, 1))));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TRunLongArray(TBreak.BreakLevels(TBizTable(ArgTable(A, 0)), ArgStr(A, 1))));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TBreak.RunningTotal(TBizTable(ArgTable(A, 0)), ArgStr(A, 1)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TRunLongArray(TPage.Breaks(ListStr(A, 0), ArgLong(A, 1), ArgStr(A, 2))));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TRunLongArray(TPage.Numbers(ListStr(A, 0), ArgLong(A, 1), ArgStr(A, 2))));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TPage.Carry(ListStr(A, 0), TI64Array(ArgLongs(A, 1)))));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TFormat.BlankRepeats(TBizTable(ArgTable(A, 0)), ArgStr(A, 1))));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvIntN(TFormat.DisplayWidth(ArgStr(A, 0)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TFormat.Fit(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TFormat.Amount(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgBool(A, 3), ArgBool(A, 4)));
end;

initialization
  RegisterFn('report.break.insert_totals', 'table string', 'table', F0);
  RegisterFn('report.break.break_levels', 'table string', 'list:int', F1);
  RegisterFn('report.break.running_total', 'table string', 'list:string', F2);
  RegisterFn('report.page.breaks', 'list:string int string', 'list:int', F3);
  RegisterFn('report.page.numbers', 'list:string int string', 'list:int', F4);
  RegisterFn('report.page.carry', 'list:string list:int', 'table', F5);
  RegisterFn('report.format.blank_repeats', 'table string', 'table', F6);
  RegisterFn('report.format.display_width', 'string', 'int', F7);
  RegisterFn('report.format.fit', 'string int enum enum', 'string', F8);
  RegisterFn('report.format.amount', 'string int enum bool bool', 'string', F9);

end.
