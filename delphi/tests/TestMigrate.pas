{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ migrate の単体テスト: 正解表（tests/vectors/migrate_*.tsv）を、実行役（RunnerMigrate）の入口から全件照合する。 }
unit TestMigrate;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerMigrate;

procedure TestVectors;
begin
  CheckWireVectors('migrate_');
end;

initialization
  RegisterTest('migrate 正解表', TestVectors);

end.
