/* 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_COM_ERRORS_H
#define UF_COM_ERRORS_H

/* 区分の番号が表にありません */
#define UF_COM_E_BAD_ENUM "HK-COM-0001"
/* 存在しない日付です */
#define UF_COM_E_NO_SUCH_DATE "HK-COM-0002"
/* 必要なポインタが NULL です */
#define UF_COM_E_NULL_ARGUMENT "HK-COM-0003"
/* 結果の置き場が足りません */
#define UF_COM_E_BUFFER_TOO_SMALL "HK-COM-0004"
/* 64 ビットの最小値は使えません */
#define UF_COM_E_INT64_MIN "HK-COM-0005"
/* UTF-8 として読めない文字列です */
#define UF_COM_E_INVALID_UTF8 "HK-COM-0006"

#endif
