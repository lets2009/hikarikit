{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ tree の単体テスト: 正解表（tests/vectors/tree_*.tsv）を、実行役（RunnerTree）の入口から全件照合する。 }
unit TestTree;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerTree;

procedure TestVectors;
begin
  CheckWireVectors('tree_');
end;

initialization
  RegisterTest('tree 正解表', TestVectors);

end.
