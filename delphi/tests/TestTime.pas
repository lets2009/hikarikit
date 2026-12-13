{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ time の単体テスト: 正解表（tests/vectors/time_*.tsv）を、実行役（RunnerTime）の入口から全件照合する。 }
unit TestTime;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerTime;

procedure TestVectors;
begin
  CheckWireVectors('time_');
end;

initialization
  RegisterTest('time 正解表', TestVectors);

end.
