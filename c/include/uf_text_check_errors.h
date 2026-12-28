/* 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_TEXT_CHECK_ERRORS_H
#define UF_TEXT_CHECK_ERRORS_H

/* flags の値が範囲の外です */
#define UF_TEXT_CHECK_E_BAD_FLAGS "HK-TCHK-0001"
/* 1 文字ではありません */
#define UF_TEXT_CHECK_E_NOT_ONE_CHAR "HK-TCHK-0002"
/* 水準が 1・2 以外です */
#define UF_TEXT_CHECK_E_BAD_LEVEL "HK-TCHK-0003"
/* 郵便番号の形ではありません */
#define UF_TEXT_CHECK_E_BAD_POSTAL_FORMAT "HK-TCHK-0004"

#endif
