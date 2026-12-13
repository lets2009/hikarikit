{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ text_check の単体テスト: 正解表（tests/vectors/text_check_*.tsv）を、実行役（RunnerTextCheck）の入口から全件照合する。 }
unit TestTextCheck;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerTextCheck;

procedure TestVectors;
begin
  CheckWireVectors('text_check_');
end;

initialization
  RegisterTest('text_check 正解表', TestVectors);

end.
