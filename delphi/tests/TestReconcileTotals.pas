{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ reconcile_totals の単体テスト: 正解表（tests/vectors/reconcile_totals_*.tsv）を、実行役（RunnerReconcileTotals）の入口から全件照合する。 }
unit TestReconcileTotals;

interface

implementation

uses
  HikariKit.TestKit, HikariKit.WireVectors, RunnerReconcileTotals;

procedure TestVectors;
begin
  CheckWireVectors('reconcile_totals_');
end;

initialization
  RegisterTest('reconcile_totals 正解表', TestVectors);

end.
