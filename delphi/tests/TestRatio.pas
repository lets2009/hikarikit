{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ ratio の単体テスト: 正解表（tests/vectors/ratio_*.tsv）を、実行役（RunnerRatio）の入口から全件照合する。 }
unit TestRatio;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerRatio;

procedure TestVectors;
begin
  CheckWireVectors('ratio_');
end;

initialization
  RegisterTest('ratio 正解表', TestVectors);

end.
