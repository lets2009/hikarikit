import '../dates_calc/core.dart';

/// 会社のカレンダーの定義などの誤り（種類は常に [DateErrorKind.invalid]）。
///
/// [where] に場所（`yearly:2` や `weekly` など）が入る（無ければ null）。実行役の取り決めでは `!INVALID@yearly:2` と書く
/// （場所が空文字でも `@` は付ける。null と空文字は区別する）。範囲外（RANGE）など定義の誤りでないエラーは
/// [HikariKitDateException] のまま投げる。[HikariKitDateException] の一種なので、まとめて受けることもできる。
class HikariKitCalendarException extends HikariKitDateException {
  /// 誤りの場所（名前か 名前:何番目）。無ければ null
  final String? where;

  /// 例外を作る
  HikariKitCalendarException(String message, [this.where, String? errorCode]) : super(DateErrorKind.invalid, message, errorCode);

  /// 場所つきの INVALID（内部用）
  static HikariKitCalendarException invalidAt([String? where, String? errorCode]) => HikariKitCalendarException(
      'カレンダーの定義が不正です${where != null && where.isNotEmpty ? '（$where）' : ''}',
      where,
      errorCode);

  @override
  String toString() => 'HikariKitCalendarException($kindName${where == null ? '' : '@$where'}): $message';
}
