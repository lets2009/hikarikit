{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ decimal_format の単体テスト: 正解表（tests/vectors/decimal_format_*.tsv）を、実行役（RunnerDecimalFormat）の入口から全件照合する。 }
unit TestDecimalFormat;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerDecimalFormat;

procedure TestVectors;
begin
  CheckWireVectors('decimal_format_');
end;

initialization
  RegisterTest('decimal_format 正解表', TestVectors);

end.
