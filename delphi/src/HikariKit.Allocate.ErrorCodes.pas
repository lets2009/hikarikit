{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Allocate.ErrorCodes;

interface

const
  // 数量の小数点以下が 3 桁を超えています
  ALLOCATE_E_QTY_TOO_MANY_DECIMALS = 'HK-ALLOC-0001';

  // 負の値は使えません
  ALLOCATE_E_NEGATIVE_VALUE = 'HK-ALLOC-0002';

  // 数量が 0 以下です
  ALLOCATE_E_QTY_NOT_POSITIVE = 'HK-ALLOC-0003';

  // 金額が 0 以上の整数ではありません
  ALLOCATE_E_AMOUNT_NOT_NONNEG_INTEGER = 'HK-ALLOC-0004';

  // 表が空です
  ALLOCATE_E_TABLE_EMPTY = 'HK-ALLOC-0005';

  // 受払の行の形が正しくありません
  ALLOCATE_E_BAD_LEDGER_ROW = 'HK-ALLOC-0006';

  // 加重平均の件数・桁数が正しくありません
  ALLOCATE_E_WEIGHTED_ARGS_INVALID = 'HK-ALLOC-0007';

  // 数量の合計が 0 です
  ALLOCATE_E_QTY_TOTAL_ZERO = 'HK-ALLOC-0008';

  // 平均単価の桁数が 0〜6 の外です
  ALLOCATE_E_PRICE_SCALE_OUT_OF_RANGE = 'HK-ALLOC-0009';

  // 払出が在庫より多いです
  ALLOCATE_E_ISSUE_MORE_THAN_STOCK = 'HK-ALLOC-0010';

  // 払出数量が正しくありません
  ALLOCATE_E_ISSUE_QTY_INVALID = 'HK-ALLOC-0011';

  // 値引きの率が 100 を超えています
  ALLOCATE_E_DISCOUNT_RATE_OVER_100 = 'HK-ALLOC-0012';

  // 値引きの額が正しくありません
  ALLOCATE_E_DISCOUNT_AMOUNT_INVALID = 'HK-ALLOC-0013';

  // 利益率（または桁数）が正しくありません
  ALLOCATE_E_MARGIN_INVALID = 'HK-ALLOC-0014';

  // 値入率（または桁数）が正しくありません
  ALLOCATE_E_MARKUP_INVALID = 'HK-ALLOC-0015';

  // 重みが正しくありません
  ALLOCATE_E_WEIGHTS_INVALID = 'HK-ALLOC-0016';

  // 人数が 1 より小さいです
  ALLOCATE_E_PEOPLE_LESS_THAN_1 = 'HK-ALLOC-0017';

  // 明細・値引きが正しくありません
  ALLOCATE_E_LINES_DISCOUNT_INVALID = 'HK-ALLOC-0018';

  // 明細・税率が正しくありません
  ALLOCATE_E_LINES_TAX_INVALID = 'HK-ALLOC-0019';

  // 金額が扱える範囲の外です
  ALLOCATE_E_AMOUNT_OUT_OF_RANGE = 'HK-ALLOC-0020';

  // 結果が扱える範囲の外です
  ALLOCATE_E_RESULT_OUT_OF_RANGE = 'HK-ALLOC-0021';

  // 在庫の数量・金額が扱える範囲の外です
  ALLOCATE_E_STOCK_OUT_OF_RANGE = 'HK-ALLOC-0022';

  // 合計が扱える範囲の外です
  ALLOCATE_E_SUM_OUT_OF_RANGE = 'HK-ALLOC-0023';

  // 調整した値が負になります
  ALLOCATE_E_ADJUSTED_NEGATIVE = 'HK-ALLOC-0024';

  // 人数が多すぎます
  ALLOCATE_E_PEOPLE_TOO_MANY = 'HK-ALLOC-0025';

implementation

end.
