{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ ranking の単体テスト: 正解表（tests/vectors/ranking_*.tsv）を、実行役（RunnerRanking）の入口から全件照合する。 }
unit TestRanking;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerRanking;

procedure TestVectors;
begin
  CheckWireVectors('ranking_');
end;

initialization
  RegisterTest('ranking 正解表', TestVectors);

end.
