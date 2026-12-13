/// JP Hikari Kit 名寄せモジュールの例外（flags・corpMode が範囲外のとき）。
class HikariKitNayoseException implements Exception {
  /// 説明（日本語）
  final String message;

  /// 例外を作る
  HikariKitNayoseException(this.message);

  @override
  String toString() => 'HikariKitNayoseException: $message';
}
