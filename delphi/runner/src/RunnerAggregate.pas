{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: aggregate モジュール（HikariKit.Aggregate）の関数。python/runner/runner.py の _aggregate() と同じ表。 }
unit RunnerAggregate;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Aggregate;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TPeriod.PeriodOf(ArgStr(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TPeriod.ListPeriods(ArgStr(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgStr(A, 3)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TPeriod.ByPeriod(TBizTable(ArgTable(A, 0)), ArgLong(A, 1), ArgStr(A, 2))));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TAge.AgeBand(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TAge.ByAgeBand(ListStr(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgLong(A, 3))));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(THistogram.Bins(ListStr(A, 0), ArgStr(A, 1))));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(THistogram.ClassOf(ArgStr(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgLong(A, 3)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TCross.Crosstab(TBizTable(ArgTable(A, 0)), ArgStr(A, 1))));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TGroup.GroupBy(TBizTable(ArgTable(A, 0)), ArgStr(A, 1))));
end;

initialization
  RegisterFn('aggregate.period.period_of', 'string enum string', 'string', F0);
  RegisterFn('aggregate.period.list_periods', 'string string enum string', 'list:string', F1);
  RegisterFn('aggregate.period.by_period', 'table enum string', 'table', F2);
  RegisterFn('aggregate.age.age_band', 'int int int', 'string', F3);
  RegisterFn('aggregate.age.by_age_band', 'list:string string int int', 'table', F4);
  RegisterFn('aggregate.histogram.bins', 'list:string string', 'table', F5);
  RegisterFn('aggregate.histogram.class_of', 'string string string int', 'list:string', F6);
  RegisterFn('aggregate.cross.crosstab', 'table string', 'table', F7);
  RegisterFn('aggregate.group.group_by', 'table string', 'table', F8);

end.
