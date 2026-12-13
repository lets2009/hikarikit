{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: ratio モジュール（HikariKit.Ratio）の関数。python/runner/runner.py の _ratio() と同じ表。 }
unit RunnerRatio;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Ratio;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TRate.Percent(ArgStr(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TRate.Share(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TRate.ShareFit(ListStr(A, 0), ArgLong(A, 1)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TRate.Growth(ArgStr(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TRate.Achievement(ArgStr(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TRate.Contribution(ListStr(A, 0), ListStr(A, 1), ArgLong(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TRate.SeriesChange(TBizTable(ArgTable(A, 0)), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3))));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TSeries.MovingAverage(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TSeries.Cumulative(ListStr(A, 0)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TSeries.CumulativeShare(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TSeries.Index(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

initialization
  RegisterFn('ratio.rate.percent', 'string string enum int enum', 'string', F0);
  RegisterFn('ratio.rate.share', 'list:string int enum', 'list:string', F1);
  RegisterFn('ratio.rate.share_fit', 'list:string int', 'list:string', F2);
  RegisterFn('ratio.rate.growth', 'string string int enum', 'string', F3);
  RegisterFn('ratio.rate.achievement', 'string string string int enum', 'string', F4);
  RegisterFn('ratio.rate.contribution', 'list:string list:string enum int enum', 'list:string', F5);
  RegisterFn('ratio.rate.series_change', 'table int int enum', 'table', F6);
  RegisterFn('ratio.series.moving_average', 'list:string int int int enum', 'list:string', F7);
  RegisterFn('ratio.series.cumulative', 'list:string', 'list:string', F8);
  RegisterFn('ratio.series.cumulative_share', 'list:string int enum', 'list:string', F9);
  RegisterFn('ratio.series.index', 'list:string int int enum', 'list:string', F10);

end.
