{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ codemap の単体テスト: 正解表（tests/vectors/codemap_*.tsv）を、実行役（RunnerCodemap）の入口から全件照合する。 }
unit TestCodemap;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerCodemap;

procedure TestVectors;
begin
  CheckWireVectors('codemap_');
end;

initialization
  RegisterTest('codemap 正解表', TestVectors);

end.
