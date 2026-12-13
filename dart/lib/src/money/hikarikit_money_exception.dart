/// 範囲外の金額・不正な税率や端数処理の指定
class HikariKitMoneyException implements Exception {
  /// 説明（日本語）
  final String message;

  /// 例外を作る
  HikariKitMoneyException(this.message);

  @override
  String toString() => 'HikariKitMoneyException: $message';
}
