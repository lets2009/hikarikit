/* 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_DATES_TEXT_ERRORS_H
#define UF_DATES_TEXT_ERRORS_H

/* 日付・年月の書き方が読み取れません */
#define UF_DATES_TEXT_E_UNREADABLE "HK-DTEXT-0001"
/* 日付と曜日が合いません */
#define UF_DATES_TEXT_E_WEEKDAY_MISMATCH "HK-DTEXT-0002"
/* 表示形式の引用符が閉じていません */
#define UF_DATES_TEXT_E_UNCLOSED_QUOTE "HK-DTEXT-0003"

#endif
