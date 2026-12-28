/* 共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_BIZCORE_ERRORS_H
#define UF_BIZCORE_ERRORS_H

/* 答えが 64 ビットの整数に入りません */
#define UF_BIZCORE_E_INT64_OVERFLOW "HK-BIZ-0001"
/* 割る数が 0 以下です */
#define UF_BIZCORE_E_BAD_DIVISOR "HK-BIZ-0002"
/* 答えが扱える範囲の外です */
#define UF_BIZCORE_E_ANSWER_OUT_OF_RANGE "HK-BIZ-0003"
/* 負の数の平方根は求められません */
#define UF_BIZCORE_E_NEGATIVE_SQRT "HK-BIZ-0004"
/* 整数として読めません */
#define UF_BIZCORE_E_NOT_INTEGER "HK-BIZ-0005"
/* 整数が決められた範囲の外です */
#define UF_BIZCORE_E_INTEGER_NOT_ALLOWED "HK-BIZ-0006"
/* 整数が大きすぎます */
#define UF_BIZCORE_E_INTEGER_TOO_LARGE "HK-BIZ-0007"
/* 小数として読めません */
#define UF_BIZCORE_E_NOT_DECIMAL "HK-BIZ-0008"
/* 小数点以下の桁が多すぎます */
#define UF_BIZCORE_E_TOO_MANY_DECIMALS "HK-BIZ-0009"
/* 整数部の桁が多すぎます */
#define UF_BIZCORE_E_TOO_MANY_INT_DIGITS "HK-BIZ-0010"
/* 小数の桁が多すぎます */
#define UF_BIZCORE_E_DECIMAL_TOO_LONG "HK-BIZ-0011"
/* spec の小数の指定が不正です */
#define UF_BIZCORE_E_BAD_DECIMAL_SPEC "HK-BIZ-0012"
/* 値が大きすぎます */
#define UF_BIZCORE_E_VALUE_TOO_LARGE "HK-BIZ-0013"
/* 件数が多すぎます */
#define UF_BIZCORE_E_TOO_MANY_ITEMS "HK-BIZ-0014"
/* 表の行が多すぎます */
#define UF_BIZCORE_E_TOO_MANY_ROWS "HK-BIZ-0015"
/* 小数点以下の桁数の指定が 0〜9 の外です */
#define UF_BIZCORE_E_BAD_DIGITS "HK-BIZ-0016"
/* spec の書き方が不正です */
#define UF_BIZCORE_E_SPEC_SYNTAX "HK-BIZ-0017"
/* spec の名前が不正です */
#define UF_BIZCORE_E_SPEC_UNKNOWN_NAME "HK-BIZ-0018"
/* spec に必要な名前がありません */
#define UF_BIZCORE_E_SPEC_MISSING_NAME "HK-BIZ-0019"

#endif
