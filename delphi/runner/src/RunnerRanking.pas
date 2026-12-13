{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: ranking モジュール（HikariKit.Ranking）の関数。python/runner/runner.py の _ranking() と同じ表。 }
unit RunnerRanking;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Ranking;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TRank.Rank(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TRank.RankTable(TBizTable(ArgTable(A, 0)), ArgLong(A, 1), ArgLong(A, 2))));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TRank.TopN(TBizTable(ArgTable(A, 0)), ArgLong(A, 1), ArgLong(A, 2), ArgBool(A, 3))));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TRank.PercentRank(ListStr(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TRank.DeviationScore(ListStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TAbc.Classify(TBizTable(ArgTable(A, 0)), ArgStr(A, 1))));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TAbc.Summary(TBizTable(ArgTable(A, 0)), ArgLong(A, 1), ArgLong(A, 2))));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvIntN(TAbc.ParetoCount(ListStr(A, 0), ArgStr(A, 1)));
end;

initialization
  RegisterFn('ranking.rank.rank', 'list:string enum enum', 'list:string', F0);
  RegisterFn('ranking.rank.rank_table', 'table enum enum', 'table', F1);
  RegisterFn('ranking.rank.top_n', 'table int enum bool', 'table', F2);
  RegisterFn('ranking.rank.percent_rank', 'list:string string int enum', 'string', F3);
  RegisterFn('ranking.rank.deviation_score', 'list:string int enum', 'list:string', F4);
  RegisterFn('ranking.abc.classify', 'table string', 'table', F5);
  RegisterFn('ranking.abc.summary', 'table int enum', 'table', F6);
  RegisterFn('ranking.abc.pareto_count', 'list:string string', 'int', F7);

end.
