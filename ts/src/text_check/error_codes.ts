// 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** flags の値が範囲の外です */
export const BAD_FLAGS = 'HK-TCHK-0001';

/** 1 文字ではありません */
export const NOT_ONE_CHAR = 'HK-TCHK-0002';

/** 水準が 1・2 以外です */
export const BAD_LEVEL = 'HK-TCHK-0003';

/** 郵便番号の形ではありません */
export const BAD_POSTAL_FORMAT = 'HK-TCHK-0004';
