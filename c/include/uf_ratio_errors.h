/* 比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_RATIO_ERRORS_H
#define UF_RATIO_ERRORS_H

/* 負の値は使えません */
#define UF_RATIO_E_NEGATIVE_VALUE "HK-RATIO-0001"
/* 2 つの一覧の件数が違います */
#define UF_RATIO_E_COUNT_MISMATCH "HK-RATIO-0002"
/* 表の行の列が足りません */
#define UF_RATIO_E_ROW_TOO_SHORT "HK-RATIO-0003"
/* 期の書き方が正しくありません */
#define UF_RATIO_E_BAD_PERIOD_TEXT "HK-RATIO-0004"
/* 期の月が 1〜12 の外です */
#define UF_RATIO_E_BAD_PERIOD_MONTH "HK-RATIO-0005"
/* 期の書き方がそろっていません */
#define UF_RATIO_E_PERIOD_STYLE_MIXED "HK-RATIO-0006"
/* 同じ期が 2 回あります */
#define UF_RATIO_E_DUPLICATE_PERIOD "HK-RATIO-0007"
/* 遡る期数が 1〜1200 の外です */
#define UF_RATIO_E_BAD_LAG "HK-RATIO-0008"
/* 移動平均の窓が 1〜100000 の外です */
#define UF_RATIO_E_BAD_WINDOW "HK-RATIO-0009"
/* 基準の位置が正しくありません */
#define UF_RATIO_E_BAD_BASE_POSITION "HK-RATIO-0010"
/* 0000 年は扱えません */
#define UF_RATIO_E_YEAR_ZERO "HK-RATIO-0011"

#endif
