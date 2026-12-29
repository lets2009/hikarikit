import '../com_error_detail.dart';

/// 検査用数字を計算できない入力（桁数違い・数字以外を含む など）
class HikariKitNumberException implements Exception {
  final String _message;

  /// 説明（日本語）。公開の関数の出入口で、末尾に「（引数 …）」が付くことがある
  String get message => _message + (lookTail[this] ?? '');

  /// エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。[message] の先頭にも `[番号] ` が付く
  final String? errorCode;

  /// 例外を作る
  HikariKitNumberException(String message, [this.errorCode]) : _message = errorCode != null ? '[$errorCode] $message' : message;

  @override
  String toString() => 'HikariKitNumberException: $message';
}
