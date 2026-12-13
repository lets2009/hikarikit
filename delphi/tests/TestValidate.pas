{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ validate の単体テスト: 正解表（tests/vectors/validate_*.tsv）を、実行役（RunnerValidate）の入口から全件照合する。 }
unit TestValidate;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerValidate;

procedure TestVectors;
begin
  CheckWireVectors('validate_');
end;

initialization
  RegisterTest('validate 正解表', TestVectors);

end.
