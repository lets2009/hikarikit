{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ encoding の単体テスト: 正解表（tests/vectors/encoding_*.tsv）を、実行役（RunnerEncoding）の入口から全件照合する。 }
unit TestEncoding;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerEncoding;

procedure TestVectors;
begin
  CheckWireVectors('encoding_');
end;

initialization
  RegisterTest('encoding 正解表', TestVectors);

end.
