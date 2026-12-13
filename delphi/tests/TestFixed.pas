{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ fixed の単体テスト: 正解表（tests/vectors/fixed_*.tsv）を、実行役（RunnerFixed）の入口から全件照合する。 }
unit TestFixed;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerFixed;

procedure TestVectors;
begin
  CheckWireVectors('fixed_');
end;

initialization
  RegisterTest('fixed 正解表', TestVectors);

end.
