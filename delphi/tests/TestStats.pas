{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ stats の単体テスト: 正解表（tests/vectors/stats_*.tsv）を、実行役（RunnerStats）の入口から全件照合する。 }
unit TestStats;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerStats;

procedure TestVectors;
begin
  CheckWireVectors('stats_');
end;

initialization
  RegisterTest('stats 正解表', TestVectors);

end.
