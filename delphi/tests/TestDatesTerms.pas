{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ dates_terms の単体テスト: 正解表（tests/vectors/dates_terms_*.tsv）を、実行役（RunnerDatesTerms）の入口から全件照合する。 }
unit TestDatesTerms;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerDatesTerms;

procedure TestVectors;
begin
  CheckWireVectors('dates_terms_');
end;

initialization
  RegisterTest('dates_terms 正解表', TestVectors);

end.
