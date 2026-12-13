{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ hiercode の単体テスト: 正解表（tests/vectors/hiercode_*.tsv）を、実行役（RunnerHiercode）の入口から全件照合する。 }
unit TestHiercode;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerHiercode;

procedure TestVectors;
begin
  CheckWireVectors('hiercode_');
end;

initialization
  RegisterTest('hiercode 正解表', TestVectors);

end.
