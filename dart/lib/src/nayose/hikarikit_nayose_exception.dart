/// JP Hikari Kit 名寄せモジュールの例外（flags・corpMode が範囲外のとき）。
class HikariKitNayoseException implements Exception {
  /// 説明（日本語）
  final String message;

  /// エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。[message] の先頭にも `[番号] ` が付く
  final String? errorCode;

  /// 例外を作る
  HikariKitNayoseException(String message, [this.errorCode]) : message = errorCode != null ? '[$errorCode] $message' : message;

  @override
  String toString() => 'HikariKitNayoseException: $message';
}
