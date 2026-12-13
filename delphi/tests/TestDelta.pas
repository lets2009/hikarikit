{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ delta の単体テスト: 正解表（tests/vectors/delta_*.tsv）を、実行役（RunnerDelta）の入口から全件照合する。 }
unit TestDelta;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerDelta;

procedure TestVectors;
begin
  CheckWireVectors('delta_');
end;

initialization
  RegisterTest('delta 正解表', TestVectors);

end.
