/// JP Hikari Kit 突合モジュールの例外（spec・列・金額が不正のとき。正解表の `!INVALID`）。
class HikariKitTsugoException implements Exception {
  /// 説明（日本語）
  final String message;

  /// 例外を作る
  HikariKitTsugoException(this.message);

  @override
  String toString() => 'HikariKitTsugoException: $message';
}
