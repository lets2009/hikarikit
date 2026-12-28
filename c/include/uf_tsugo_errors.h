/* 突合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_TSUGO_ERRORS_H
#define UF_TSUGO_ERRORS_H

/* spec の書き方が不正です */
#define UF_TSUGO_E_SPEC_SYNTAX "HK-TSUGO-0001"
/* spec の名前が不正です */
#define UF_TSUGO_E_BAD_SPEC_NAME "HK-TSUGO-0002"
/* spec に key がありません */
#define UF_TSUGO_E_MISSING_KEY "HK-TSUGO-0003"
/* key の列の組が不正です */
#define UF_TSUGO_E_BAD_KEY "HK-TSUGO-0004"
/* cmp の指定が不正です */
#define UF_TSUGO_E_BAD_CMP "HK-TSUGO-0005"
/* norm が 0〜255 の外です */
#define UF_TSUGO_E_BAD_NORM "HK-TSUGO-0006"
/* match が不正です */
#define UF_TSUGO_E_BAD_MATCH_MODE "HK-TSUGO-0007"
/* 列の番号が表の幅を超えています */
#define UF_TSUGO_E_COLUMN_BEYOND_WIDTH "HK-TSUGO-0008"
/* 状態が不正です */
#define UF_TSUGO_E_BAD_STATUS "HK-TSUGO-0009"
/* 組み合わせ探索の spec が不正です */
#define UF_TSUGO_E_BAD_FIND_SPEC "HK-TSUGO-0010"
/* max が 100 を超えています */
#define UF_TSUGO_E_MAX_TOO_LARGE "HK-TSUGO-0011"
/* 金額が範囲の外です */
#define UF_TSUGO_E_AMOUNT_OUT_OF_RANGE "HK-TSUGO-0012"

#endif
