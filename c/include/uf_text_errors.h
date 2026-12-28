/* 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_TEXT_ERRORS_H
#define UF_TEXT_ERRORS_H

/* 全銀フォーマットで使えない文字です */
#define UF_TEXT_E_CHAR_NOT_ZENGIN "HK-TEXT-0001"
/* 同じ種類の略語が 2 回あります */
#define UF_TEXT_E_DUPLICATE_ABBREVIATION "HK-TEXT-0002"

#endif
