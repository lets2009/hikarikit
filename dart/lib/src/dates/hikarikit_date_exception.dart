import '../com_error_detail.dart';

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

  final String _message;

  /// 説明（日本語）。公開の関数の出入口で、末尾に「（引数 …）」が付くことがある
  String get message => _message + (lookTail[this] ?? '');

  /// エラー番号（`HK-DATE-0001` など。一覧は docs/error-codes.md）。無ければ null。[message] の先頭にも `[番号] ` が付く
  final String? errorCode;

  /// 例外を作る
  HikariKitDateException(this.kind, String message, [this.errorCode]) : _message = errorCode != null ? '[$errorCode] $message' : message;

  /// 正解表の表記（RANGE / INVALID / PARSE）
  String get kindName => kind.name.toUpperCase();

  @override
  String toString() => 'HikariKitDateException($kindName): $message';
}
