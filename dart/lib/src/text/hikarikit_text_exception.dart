import '../com_error_detail.dart';

/// JP Hikari Kit 文字モジュールの例外。
/// [index] で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
class HikariKitTextException implements Exception {
  /// 変換できなかった文字の位置（コードポイント単位・0 始まり）
  final int index;

  final String _message;

  /// 説明（日本語）。公開の関数の出入口で、末尾に「（引数 …）」が付くことがある
  String get message => _message + (lookTail[this] ?? '');

  /// エラー番号（`HK-TEXT-0001` など。一覧は docs/error-codes.md）。無ければ null。[message] の先頭にも `[番号] ` が付く
  final String? errorCode;

  /// 例外を作る
  HikariKitTextException(this.index, String message, [this.errorCode]) : _message = errorCode != null ? '[$errorCode] $message' : message;

  @override
  String toString() => 'HikariKitTextException: $message';
}
