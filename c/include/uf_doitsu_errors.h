/* 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_DOITSU_ERRORS_H
#define UF_DOITSU_ERRORS_H

/* spec の書き方が不正です */
#define UF_DOITSU_E_SPEC_SYNTAX "HK-DOITSU-0001"
/* spec の名前が不正です */
#define UF_DOITSU_E_BAD_SPEC_NAME "HK-DOITSU-0002"
/* spec に fields がありません */
#define UF_DOITSU_E_MISSING_FIELDS "HK-DOITSU-0003"
/* fields の書き方が不正です */
#define UF_DOITSU_E_BAD_FIELDS "HK-DOITSU-0004"
/* fields が多すぎます */
#define UF_DOITSU_E_TOO_MANY_FIELDS "HK-DOITSU-0005"
/* threshold が 1〜100 の外です */
#define UF_DOITSU_E_BAD_THRESHOLD "HK-DOITSU-0006"
/* block の書き方が不正です */
#define UF_DOITSU_E_BAD_BLOCK "HK-DOITSU-0007"
/* block が多すぎます */
#define UF_DOITSU_E_TOO_MANY_BLOCKS "HK-DOITSU-0008"
/* max_pairs が 1〜10000000 の外です */
#define UF_DOITSU_E_BAD_MAX_PAIRS "HK-DOITSU-0009"
/* 比べる組の数が上限を超えています */
#define UF_DOITSU_E_TOO_MANY_PAIRS "HK-DOITSU-0010"
/* 列の番号が表の幅を超えています */
#define UF_DOITSU_E_COLUMN_BEYOND_WIDTH "HK-DOITSU-0011"

#endif
