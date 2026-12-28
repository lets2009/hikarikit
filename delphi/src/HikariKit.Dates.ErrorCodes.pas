{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Dates.ErrorCodes;

interface

const
  // 祝日の表にない年です
  DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE = 'HK-DATE-0001';

  // 日付が扱える範囲の外です
  DATES_E_DATE_OUT_OF_RANGE = 'HK-DATE-0002';

  // 和暦で扱えない年です
  DATES_E_WAREKI_OUT_OF_RANGE = 'HK-DATE-0003';

  // その元号の期間にない日です
  DATES_E_OUTSIDE_ERA = 'HK-DATE-0004';

  // 和暦の年が不正です
  DATES_E_BAD_ERA_YEAR = 'HK-DATE-0005';

  // 和暦として読めません
  DATES_E_WAREKI_UNREADABLE = 'HK-DATE-0006';

  // 基準日が生年月日より前です
  DATES_E_BASE_BEFORE_BIRTH = 'HK-DATE-0007';

  // 営業日が見つかりません
  DATES_E_NO_BUSINESS_DAY = 'HK-DATE-0008';

  // 締め日・支払日の指定が不正です
  DATES_E_BAD_PAYMENT_TERMS = 'HK-DATE-0009';

  // 何番目か、月の指定が不正です
  DATES_E_BAD_NTH_OR_MONTH = 'HK-DATE-0010';

  // 年が 1〜9999 の外です
  DATES_E_YEAR_OUT_OF_RANGE = 'HK-DATE-0011';

  // その月に、指定した番目の営業日はありません
  DATES_E_NOT_ENOUGH_BUSINESS_DAYS = 'HK-DATE-0012';

implementation

end.
