/// 範囲外の金額・不正な税率や端数処理の指定
class HikariKitMoneyException implements Exception {
  /// 説明（日本語）
  final String message;

  /// エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。[message] の先頭にも `[番号] ` が付く
  final String? errorCode;

  /// 例外を作る
  HikariKitMoneyException(String message, [this.errorCode]) : message = errorCode != null ? '[$errorCode] $message' : message;

  @override
  String toString() => 'HikariKitMoneyException: $message';
}
