// 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** 行の形が不正です */
export const BAD_ROW = 'HK-TREE-0001';

/** id の重複か循環があります */
export const DUP_OR_CYCLE = 'HK-TREE-0002';

/** 表に無い id です */
export const UNKNOWN_ID = 'HK-TREE-0003';

/** 番号が長すぎます */
export const OUTLINE_TOO_LONG = 'HK-TREE-0004';
