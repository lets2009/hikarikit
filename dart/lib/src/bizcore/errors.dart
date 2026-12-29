import '../com_error_detail.dart';

// 拡充の新しいモジュールのエラー（内部の共通部品 bizcore。docs/porting-guide-4.md §3）。
// 種類は range・invalid・parse（と表の形の protocol）。場所（where）を持てる。

/// エラーの種類。[code] は実行役の書き方（`!` の後ろ）。
enum ErrorKind {
  /// 扱える範囲の外（金額・件数・日付など）
  range('RANGE'),

  /// 値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など）
  invalid('INVALID'),

  /// 文字列を読み取れない（書き方の誤り。時刻・数の文字の読み取りなど）
  parse('PARSE'),

  /// 表（table）の引数の行の列の数が、関数の決まった形と違う（実行役では !PROTOCOL）
  protocol('PROTOCOL');

  /// 実行役の書き方
  final String code;
  const ErrorKind(this.code);
}

/// 拡充の新しいモジュールの例外。[where] が場所（無ければ null。空文字と null を区別する）。
///
/// [errorCode] がエラー番号（`HK-CSV-0001` など。一覧は docs/error-codes.md。無ければ null）。[message] の先頭にも `[番号] ` が付く。
class HikariKitError implements Exception {
  final ErrorKind kind;

  final String _message;

  /// 説明（日本語）。公開の関数の出入口で、末尾に「（引数 …）」が付くことがある
  String get message => _message + (lookTail[this] ?? '');
  final String? where;

  /// エラー番号（`HK-CSV-0001` など）。無ければ null
  final String? errorCode;

  const HikariKitError(this.kind, [String message = '', this.where, this.errorCode])
      : _message = errorCode != null ? '[$errorCode] $message' : message;

  /// 実行役の書き方（`!RANGE`・`!INVALID@spec` など）
  String get code => '!${kind.code}${where != null ? '@$where' : ''}';

  @override
  String toString() => 'HikariKitError($code): ${message.isEmpty ? kind.code : message}';
}

/// 範囲の外。**場所は付けない**（場所 @ は !INVALID だけ）。
HikariKitError rangeError([String message = '範囲の外です', String? errorCode]) =>
    HikariKitError(ErrorKind.range, message, null, errorCode);

/// 不正な値。[where] が場所。
HikariKitError invalid([String? where, String message = '不正な値です', String? errorCode]) =>
    HikariKitError(ErrorKind.invalid, where != null && where.isNotEmpty ? '$message（$where）' : message, where, errorCode);

/// 読み取れない。
HikariKitError parseError([String message = '読み取れません', String? where, String? errorCode]) =>
    HikariKitError(ErrorKind.parse, message, where, errorCode);

/// 表の形の誤り（実行役では !PROTOCOL）。
HikariKitError shapeError([String message = '表の列の数が違います', String? errorCode]) =>
    HikariKitError(ErrorKind.protocol, message, null, errorCode);
