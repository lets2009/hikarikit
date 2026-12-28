{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Stats.ErrorCodes;

interface

const
  // 分位の位置が正しくありません
  STATS_E_BAD_QUANTILE_POSITION = 'HK-STATS-0001';

  // 2 つの一覧の件数が違います
  STATS_E_COUNT_MISMATCH = 'HK-STATS-0002';

  // 重みが負です
  STATS_E_NEGATIVE_WEIGHT = 'HK-STATS-0003';

implementation

end.
