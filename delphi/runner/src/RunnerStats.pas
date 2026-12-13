{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: stats モジュール（HikariKit.Stats）の関数。python/runner/runner.py の _stats() と同じ表。 }
unit RunnerStats;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Stats;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvIntN(TStats.Count(ListStr(A, 0)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Sum(ListStr(A, 0)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Min(ListStr(A, 0)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Max(ListStr(A, 0)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Range(ListStr(A, 0)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Mean(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Median(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Mode(ListStr(A, 0), ArgLong(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TStats.Modes(ListStr(A, 0)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Quantile(ListStr(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Iqr(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Variance(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Stddev(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Covariance(ListStr(A, 0), ListStr(A, 1), ArgLong(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.WeightedMean(ListStr(A, 0), ListStr(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Sqrt(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TStats.Round(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

initialization
  RegisterFn('stats.basic.count', 'list:string', 'int', F0);
  RegisterFn('stats.basic.sum', 'list:string', 'string', F1);
  RegisterFn('stats.basic.min', 'list:string', 'string', F2);
  RegisterFn('stats.basic.max', 'list:string', 'string', F3);
  RegisterFn('stats.basic.range', 'list:string', 'string', F4);
  RegisterFn('stats.basic.mean', 'list:string int enum', 'string', F5);
  RegisterFn('stats.basic.median', 'list:string int enum', 'string', F6);
  RegisterFn('stats.basic.mode', 'list:string enum', 'string', F7);
  RegisterFn('stats.basic.modes', 'list:string', 'list:string', F8);
  RegisterFn('stats.basic.quantile', 'list:string string enum int enum', 'string', F9);
  RegisterFn('stats.basic.iqr', 'list:string enum int enum', 'string', F10);
  RegisterFn('stats.basic.variance', 'list:string enum int enum', 'string', F11);
  RegisterFn('stats.basic.stddev', 'list:string enum int enum', 'string', F12);
  RegisterFn('stats.basic.covariance', 'list:string list:string enum int enum', 'string', F13);
  RegisterFn('stats.basic.weighted_mean', 'list:string list:string int enum', 'string', F14);
  RegisterFn('stats.basic.sqrt', 'string int enum', 'string', F15);
  RegisterFn('stats.basic.round', 'string int enum', 'string', F16);

end.
