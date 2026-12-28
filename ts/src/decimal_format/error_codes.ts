// 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** 桁数が 1〜18 の外です */
export const BAD_DIGIT_COUNT = 'HK-DEC-0001';

/** 値が桁数に入りません */
export const DIGITS_OVERFLOW = 'HK-DEC-0002';

/** データが空です */
export const EMPTY_DATA = 'HK-DEC-0003';

/** 桁の部分が読めません */
export const BAD_DIGIT_BYTE = 'HK-DEC-0004';

/** 符号が読めません */
export const BAD_SIGN = 'HK-DEC-0005';

/** バイト数が多すぎます */
export const TOO_MANY_BYTES = 'HK-DEC-0006';

/** 18 桁を超えます */
export const VALUE_TOO_MANY_DIGITS = 'HK-DEC-0007';

/** バイト数が桁数と合いません */
export const BYTE_LENGTH_MISMATCH = 'HK-DEC-0008';

/** 値が PICTURE の桁数に収まりません */
export const PICTURE_OVERFLOW = 'HK-DEC-0009';
