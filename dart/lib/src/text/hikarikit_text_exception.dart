/// JP Hikari Kit 文字モジュールの例外。
/// [index] で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
class HikariKitTextException implements Exception {
  /// 変換できなかった文字の位置（コードポイント単位・0 始まり）
  final int index;

  /// 説明（日本語）
  final String message;

  /// 例外を作る
  HikariKitTextException(this.index, this.message);

  @override
  String toString() => 'HikariKitTextException: $message';
}
