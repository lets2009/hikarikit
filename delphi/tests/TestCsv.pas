{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ csv の単体テスト: 正解表（tests/vectors/csv_*.tsv）を、実行役（RunnerCsv）の入口から全件照合する。 }
unit TestCsv;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerCsv;

procedure TestVectors;
begin
  CheckWireVectors('csv_');
end;

initialization
  RegisterTest('csv 正解表', TestVectors);

end.
