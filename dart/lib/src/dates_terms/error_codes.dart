// 締め・支払い・契約の期間のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 締め・支払い・契約の期間のエラー番号
abstract final class DatesTermsErrorCodes {
  /// 締め・支払い・期間・サイトの書き方が読み取れません
  static const String unreadable = 'HK-TERMS-0001';

  /// 一緒に使えない名前が書かれています
  static const String specKeyNotAllowed = 'HK-TERMS-0002';

  /// 締め日・支払日の日が範囲の外です
  static const String badClosingDay = 'HK-TERMS-0003';

  /// 期間・サイトの長さが不正です
  static const String badTermLength = 'HK-TERMS-0004';

  /// 期間・サイトが長すぎます
  static const String termTooLong = 'HK-TERMS-0005';

  /// 月度の名づけ方と締め日が合いません
  static const String namingClosingDay = 'HK-TERMS-0006';

  /// 月の一覧が 1,200 か月を超えます
  static const String tooManyMonths = 'HK-TERMS-0007';

  /// 回数・個数が不正です
  static const String badCount = 'HK-TERMS-0008';

  /// 更新の回数が 10,000 回を超えます
  static const String tooManyRenewals = 'HK-TERMS-0009';

  /// 調べる日が開始日より前です
  static const String onBeforeStart = 'HK-TERMS-0010';

  /// 金額が負です
  static const String negativeAmount = 'HK-TERMS-0011';

  /// 金額が 10^12 を超えます
  static const String amountTooLarge = 'HK-TERMS-0012';

  /// 開始と終了が同じ月ではありません
  static const String notSameMonth = 'HK-TERMS-0013';

  /// その月に営業日がありません
  static const String noBusinessDayInMonth = 'HK-TERMS-0014';

  /// 繰り返しの規則の種類か値が不正です
  static const String badRule = 'HK-TERMS-0015';

  /// 探す範囲が広すぎます
  static const String searchTooWide = 'HK-TERMS-0016';
}
