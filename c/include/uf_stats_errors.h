/* 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_STATS_ERRORS_H
#define UF_STATS_ERRORS_H

/* 分位の位置が正しくありません */
#define UF_STATS_E_BAD_QUANTILE_POSITION "HK-STATS-0001"
/* 2 つの一覧の件数が違います */
#define UF_STATS_E_COUNT_MISMATCH "HK-STATS-0002"
/* 重みが負です */
#define UF_STATS_E_NEGATIVE_WEIGHT "HK-STATS-0003"

#endif
