// 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** 列番号の指定が不正です */
export const BAD_COLUMN_LIST = 'HK-REPORT-0001';

/** 行の列数がそろっていません */
export const RAGGED_ROWS = 'HK-REPORT-0002';

/** 列がありません */
export const NO_COLUMNS = 'HK-REPORT-0003';

/** 列番号が列数を超えています */
export const COLUMN_OUT_OF_TABLE = 'HK-REPORT-0004';

/** キーが多すぎます */
export const TOO_MANY_KEYS = 'HK-REPORT-0005';

/** 見出しの列の指定が不正です */
export const BAD_LABEL_COLUMN = 'HK-REPORT-0006';

/** キーの列は合計できません */
export const SUM_KEY_OVERLAP = 'HK-REPORT-0007';

/** 合計の列は 1 つです */
export const BAD_SUM_COUNT = 'HK-REPORT-0008';

/** キーの数より大きい段の見出しです */
export const BAD_LEVEL_LABEL = 'HK-REPORT-0009';

/** 行の種類が不正です */
export const BAD_ROW_KIND = 'HK-REPORT-0010';

/** 見出しの行数が多すぎます */
export const HEAD_TOO_LARGE = 'HK-REPORT-0011';

/** 1 ページの行数が 1 未満です */
export const PER_PAGE_TOO_SMALL = 'HK-REPORT-0012';

/** 1 ページの行数が多すぎます */
export const PER_PAGE_TOO_LARGE = 'HK-REPORT-0013';

/** 件数が違います */
export const COUNT_MISMATCH = 'HK-REPORT-0014';

/** ページ番号の並びが不正です */
export const BAD_PAGE_NUMBERS = 'HK-REPORT-0015';

/** 制御文字は幅を決められません */
export const CONTROL_CHAR = 'HK-REPORT-0016';

/** 幅の指定が範囲の外です */
export const BAD_WIDTH = 'HK-REPORT-0017';

/** 幅に入りません */
export const TEXT_TOO_WIDE = 'HK-REPORT-0018';
