{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ numtext の単体テスト: 正解表（tests/vectors/numtext_*.tsv）を、実行役（RunnerNumtext）の入口から全件照合する。 }
unit TestNumtext;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerNumtext;

procedure TestVectors;
begin
  CheckWireVectors('numtext_');
end;

initialization
  RegisterTest('numtext 正解表', TestVectors);

end.
