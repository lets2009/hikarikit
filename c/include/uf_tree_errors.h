/* 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_TREE_ERRORS_H
#define UF_TREE_ERRORS_H

/* 行の形が不正です */
#define UF_TREE_E_BAD_ROW "HK-TREE-0001"
/* id の重複か循環があります */
#define UF_TREE_E_DUP_OR_CYCLE "HK-TREE-0002"
/* 表に無い id です */
#define UF_TREE_E_UNKNOWN_ID "HK-TREE-0003"
/* 番号が長すぎます */
#define UF_TREE_E_OUTLINE_TOO_LONG "HK-TREE-0004"

#endif
