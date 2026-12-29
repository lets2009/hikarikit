// 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付の計算のエラー番号
abstract final class DatesCalcErrorCodes {
  /// 日付が YYYY-MM-DD の形ではありません
  static const String dateFormat = 'HK-CALC-0001';

  /// 年月が YYYY-MM の形ではありません
  static const String yearMonthFormat = 'HK-CALC-0002';

  /// 月が 1〜12 の外です
  static const String badMonth = 'HK-CALC-0003';

  /// 年度の始まりの月が 1〜12 の外です
  static const String badFiscalStartMonth = 'HK-CALC-0004';

  /// 何番目か、曜日の指定が不正です
  static const String badNthOrWeekday = 'HK-CALC-0005';

  /// その月に該当の曜日がありません
  static const String noSuchWeekdayInMonth = 'HK-CALC-0006';

  /// 終了日が開始日より前です
  static const String endBeforeStart = 'HK-CALC-0007';

  /// 期間の始めが終わりより後です
  static const String periodReversed = 'HK-CALC-0008';

  /// 一覧が 3,700 個を超えます
  static const String listTooLong = 'HK-CALC-0009';

  /// 曜日の組み合わせが 1〜127 の外です
  static const String badWeekdayMask = 'HK-CALC-0010';

  /// 元号の名前か年が不正です
  static const String badEraNameOrYear = 'HK-CALC-0011';

  /// その元号にない年です
  static const String noSuchEraYear = 'HK-CALC-0012';

  /// 決まった桁数の半角数字ではありません
  static const String codeDigits = 'HK-CALC-0013';

  /// 元号の番号か年が不正です
  static const String badEraNumberOrYear = 'HK-CALC-0014';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DatesCalcErrorLook {
  static const String calcWeekday = 'date,style=|HK-COM-0001=1 HK-COM-0002=0';
  static const String calcWeekdayName = 'date,style=|HK-COM-0001=1 HK-COM-0002=0';
  static const String calcIsWeekend = 'date|HK-COM-0002=0';
  static const String calcNextWeekday = 'date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0';
  static const String calcPrevWeekday = 'date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0';
  static const String calcNthWeekday = 'year=,month=,n=,weekday=|HK-CALC-0003=1 HK-CALC-0005=2.3 HK-DATE-0011=0';
  static const String calcAddDays = 'date,n=|HK-COM-0002=0 HK-DATE-0002=0.1';
  static const String calcAddWeeks = 'date,n=|HK-COM-0002=0 HK-DATE-0002=0.1';
  static const String calcAddMonths = 'date,n=,end_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0.1';
  static const String calcAddYears = 'date,n=,leap_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0011=0.1';
  static const String calcAddYmd = 'date,years=,months=,days=,end_mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0002=0.1.2.3';
  static const String calcDiffDays = 'from,to|HK-COM-0002=0.1';
  static const String calcDiffWeeks = 'from,to|HK-COM-0002=0.1';
  static const String calcDiffMonths = 'from,to|HK-COM-0002=0.1';
  static const String calcDiffYears = 'from,to|HK-COM-0002=0.1';
  static const String calcDiffYmd = 'from,to|HK-CALC-0007=0.1 HK-COM-0002=0.1';
  static const String calcFirstOfMonth = 'date|HK-COM-0002=0';
  static const String calcEndOfMonth = 'date|HK-COM-0002=0';
  static const String calcDaysInMonth = 'year=,month=|HK-CALC-0003=1 HK-DATE-0011=0';
  static const String calcIsLeapYear = 'year=|HK-DATE-0011=0';
  static const String calcDayOfYear = 'date|HK-COM-0002=0';
  static const String calcAddYearMonth = 'ym,n=|HK-CALC-0002=0 HK-DATE-0002=1';
  static const String calcDiffYearMonth = 'from_ym,to_ym|HK-CALC-0002=0.1';
  static const String calcListYearMonths = 'from_ym,to_ym|HK-CALC-0002=0.1';
  static const String calcWeekStart = 'date,start=|HK-COM-0001=1 HK-COM-0002=0';
  static const String calcWeekEnd = 'date,start=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0';
  static const String calcIsoWeek = 'date|HK-COM-0002=0';
  static const String calcIsoWeekYear = 'date|HK-COM-0002=0';
  static const String calcWeekOfMonth = 'date,start=|HK-COM-0001=1 HK-COM-0002=0';
  static const String calcFiscalYear = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
  static const String calcFiscalYearStart = 'fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0';
  static const String calcFiscalYearEnd = 'fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0';
  static const String calcFiscalQuarter = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
  static const String calcQuarterStart = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
  static const String calcQuarterEnd = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0 HK-DATE-0002=0';
  static const String calcFiscalHalf = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
  static const String calcOverlaps = 'a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3';
  static const String calcOverlapDays = 'a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3';
  static const String calcListDays = 'from,to,weekdays=|HK-CALC-0009=0.1 HK-CALC-0010=2 HK-COM-0002=0.1';
  static const String warekiEraOf = 'date|HK-COM-0002=0 HK-DATE-0003=0';
  static const String warekiEraYear = 'date|HK-COM-0002=0 HK-DATE-0003=0';
  static const String warekiToSeireki = 'era,year=|HK-CALC-0011=0.1 HK-CALC-0012=1 HK-DATE-0003=1';
  static const String warekiYearFromCode = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
  static const String warekiFromCode = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
  static const String warekiToCode = 'date,rule=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0';
  static const String warekiCodeToYmd = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
  static const String warekiYmdToCode = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
  static const String warekiFormatWithRule = 'date,style=,rule=|HK-COM-0001=1.2 HK-COM-0002=0 HK-DATE-0003=0';
  static const String calcEtoOfYear = 'year=|HK-DATE-0011=0';
  static const String calcEtoOfDay = 'date|HK-COM-0002=0';
  static const String agesSchoolGrade = 'birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1';
}
