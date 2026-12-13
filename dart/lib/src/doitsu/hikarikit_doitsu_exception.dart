/// JP Hikari Kit 同一判定モジュールの例外（spec・列・比べる組の数が不正のとき。正解表の `!INVALID`）。
class HikariKitDoitsuException implements Exception {
  /// 説明（日本語）
  final String message;

  /// 例外を作る
  HikariKitDoitsuException(this.message);

  @override
  String toString() => 'HikariKitDoitsuException: $message';
}
