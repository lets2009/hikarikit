/* コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_CODEMAP_ERRORS_H
#define UF_CODEMAP_ERRORS_H

/* default が指定されていません */
#define UF_CODEMAP_E_MISSING_DEFAULT "HK-CMAP-0001"
/* 変換表の行が 2 列ありません */
#define UF_CODEMAP_E_SHORT_MAP_ROW "HK-CMAP-0002"
/* 変換表にないコードです */
#define UF_CODEMAP_E_CODE_NOT_FOUND "HK-CMAP-0003"
/* 同じコードに別のコードが対応しています */
#define UF_CODEMAP_E_CONFLICTING_MAPPING "HK-CMAP-0004"
/* 空のコードがあります */
#define UF_CODEMAP_E_BLANK_CODE_IN_MAP "HK-CMAP-0005"
/* つなぐ相手がありません */
#define UF_CODEMAP_E_UNMATCHED_MIDDLE "HK-CMAP-0006"
/* コードの一覧が多すぎます */
#define UF_CODEMAP_E_LIST_TOO_LONG "HK-CMAP-0007"

#endif
