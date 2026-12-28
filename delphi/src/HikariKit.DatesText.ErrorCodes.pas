{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.DatesText.ErrorCodes;

interface

const
  // 日付・年月の書き方が読み取れません
  DATES_TEXT_E_UNREADABLE = 'HK-DTEXT-0001';

  // 日付と曜日が合いません
  DATES_TEXT_E_WEEKDAY_MISMATCH = 'HK-DTEXT-0002';

  // 表示形式の引用符が閉じていません
  DATES_TEXT_E_UNCLOSED_QUOTE = 'HK-DTEXT-0003';

implementation

end.
