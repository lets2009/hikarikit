{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ allocate の単体テスト: 正解表（tests/vectors/allocate_*.tsv）を、実行役（RunnerAllocate）の入口から全件照合する。 }
unit TestAllocate;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerAllocate;

procedure TestVectors;
begin
  CheckWireVectors('allocate_');
end;

initialization
  RegisterTest('allocate 正解表', TestVectors);

end.
