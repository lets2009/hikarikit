/// 日付モジュールのエラーの種類（Java 版の `HikariKitDateException.Kind` と同じ）
enum DateErrorKind {
  /// 対応範囲の外
  range,

  /// 存在しない日付・元号の期間外・不正な引数
  invalid,

  /// 文字列を読み取れない
  parse,
}

/// JP Hikari Kit 日付モジュールの例外。[kind] で原因の種類が分かる。
class HikariKitDateException implements Exception {
  /// 原因の種類
  final DateErrorKind kind;

  /// 説明（日本語）
  final String message;

  /// 例外を作る
  HikariKitDateException(this.kind, this.message);

  /// 正解表の表記（RANGE / INVALID / PARSE）
  String get kindName => kind.name.toUpperCase();

  @override
  String toString() => 'HikariKitDateException($kindName): $message';
}
