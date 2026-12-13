{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ aggregate の単体テスト: 正解表（tests/vectors/aggregate_*.tsv）を、実行役（RunnerAggregate）の入口から全件照合する。 }
unit TestAggregate;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerAggregate;

procedure TestVectors;
begin
  CheckWireVectors('aggregate_');
end;

initialization
  RegisterTest('aggregate 正解表', TestVectors);

end.
