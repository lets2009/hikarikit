/* 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_DECIMAL_FORMAT_ERRORS_H
#define UF_DECIMAL_FORMAT_ERRORS_H

/* 桁数が 1〜18 の外です */
#define UF_DECIMAL_FORMAT_E_BAD_DIGIT_COUNT "HK-DEC-0001"
/* 値が桁数に入りません */
#define UF_DECIMAL_FORMAT_E_DIGITS_OVERFLOW "HK-DEC-0002"
/* データが空です */
#define UF_DECIMAL_FORMAT_E_EMPTY_DATA "HK-DEC-0003"
/* 桁の部分が読めません */
#define UF_DECIMAL_FORMAT_E_BAD_DIGIT_BYTE "HK-DEC-0004"
/* 符号が読めません */
#define UF_DECIMAL_FORMAT_E_BAD_SIGN "HK-DEC-0005"
/* バイト数が多すぎます */
#define UF_DECIMAL_FORMAT_E_TOO_MANY_BYTES "HK-DEC-0006"
/* 18 桁を超えます */
#define UF_DECIMAL_FORMAT_E_VALUE_TOO_MANY_DIGITS "HK-DEC-0007"
/* バイト数が桁数と合いません */
#define UF_DECIMAL_FORMAT_E_BYTE_LENGTH_MISMATCH "HK-DEC-0008"
/* 値が PICTURE の桁数に収まりません */
#define UF_DECIMAL_FORMAT_E_PICTURE_OVERFLOW "HK-DEC-0009"

#endif
