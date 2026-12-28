/// JP Hikari Kit 同一判定モジュールの例外（spec・列・比べる組の数が不正のとき。正解表の `!INVALID`）。
class HikariKitDoitsuException implements Exception {
  /// 説明（日本語）
  final String message;

  /// エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。[message] の先頭にも `[番号] ` が付く
  final String? errorCode;

  /// 例外を作る
  HikariKitDoitsuException(String message, [this.errorCode]) : message = errorCode != null ? '[$errorCode] $message' : message;

  @override
  String toString() => 'HikariKitDoitsuException: $message';
}
