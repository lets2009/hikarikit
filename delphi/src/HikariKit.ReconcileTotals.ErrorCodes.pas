{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.ReconcileTotals.ErrorCodes;

interface

const
  // 空のセルがあります
  RECONCILE_TOTALS_E_BLANK_NUMBER = 'HK-RECON-0001';

  // コントロールトータルの指定が不正です
  RECONCILE_TOTALS_E_BAD_CONTROL_SPEC = 'HK-RECON-0002';

  // 行の列数が多すぎます
  RECONCILE_TOTALS_E_ROW_TOO_WIDE = 'HK-RECON-0003';

  // コントロールトータルの列が数字ではありません
  RECONCILE_TOTALS_E_BAD_TOTAL_COLUMN = 'HK-RECON-0004';

  // 区間の行数が 1 未満です
  RECONCILE_TOTALS_E_BAD_BLOCK_SIZE = 'HK-RECON-0005';

  // 区間の行数が多すぎます
  RECONCILE_TOTALS_E_BLOCK_SIZE_TOO_LARGE = 'HK-RECON-0006';

implementation

end.
