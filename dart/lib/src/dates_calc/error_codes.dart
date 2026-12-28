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
