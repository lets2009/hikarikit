/* 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_ENCODING_ERRORS_H
#define UF_ENCODING_ERRORS_H

/* 置き換え表の書き方が不正です */
#define UF_ENCODING_E_BAD_REPLACE_TABLE "HK-ENC-0001"
/* 表の項目が多すぎます */
#define UF_ENCODING_E_TABLE_TOO_LARGE "HK-ENC-0002"
/* UTF-8 として読めないバイトがあります */
#define UF_ENCODING_E_BAD_UTF8 "HK-ENC-0003"
/* UTF-16 として読めないバイトがあります */
#define UF_ENCODING_E_BAD_UTF16 "HK-ENC-0004"
/* 先頭に BOM がありません */
#define UF_ENCODING_E_NO_BOM "HK-ENC-0005"
/* 変換できない文字があります */
#define UF_ENCODING_E_CHAR_NOT_CONVERTIBLE "HK-ENC-0006"
/* 読めないバイトがあります */
#define UF_ENCODING_E_BAD_BYTES "HK-ENC-0007"
/* 変換表の書き方が不正です */
#define UF_ENCODING_E_BAD_CONVERSION_TABLE "HK-ENC-0008"

#endif
