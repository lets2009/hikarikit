/// 検査用数字を計算できない入力（桁数違い・数字以外を含む など）
class HikariKitNumberException implements Exception {
  /// 説明（日本語）
  final String message;

  /// 例外を作る
  HikariKitNumberException(this.message);

  @override
  String toString() => 'HikariKitNumberException: $message';
}
