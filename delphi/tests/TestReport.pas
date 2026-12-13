{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ report の単体テスト: 正解表（tests/vectors/report_*.tsv）を、実行役（RunnerReport）の入口から全件照合する。 }
unit TestReport;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerReport;

procedure TestVectors;
begin
  CheckWireVectors('report_');
end;

initialization
  RegisterTest('report 正解表', TestVectors);

end.
