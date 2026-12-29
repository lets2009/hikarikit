// 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 同一判定のエラー番号
abstract final class DoitsuErrorCodes {
  /// spec の書き方が不正です
  static const String specSyntax = 'HK-DOITSU-0001';

  /// spec の名前が不正です
  static const String badSpecName = 'HK-DOITSU-0002';

  /// spec に fields がありません
  static const String missingFields = 'HK-DOITSU-0003';

  /// fields の書き方が不正です
  static const String badFields = 'HK-DOITSU-0004';

  /// fields が多すぎます
  static const String tooManyFields = 'HK-DOITSU-0005';

  /// threshold が 1〜100 の外です
  static const String badThreshold = 'HK-DOITSU-0006';

  /// block の書き方が不正です
  static const String badBlock = 'HK-DOITSU-0007';

  /// block が多すぎます
  static const String tooManyBlocks = 'HK-DOITSU-0008';

  /// max_pairs が 1〜10000000 の外です
  static const String badMaxPairs = 'HK-DOITSU-0009';

  /// 比べる組の数が上限を超えています
  static const String tooManyPairs = 'HK-DOITSU-0010';

  /// 列の番号が表の幅を超えています
  static const String columnBeyondWidth = 'HK-DOITSU-0011';
}

/// エラーの文に足す引数の指定（内部用。公開しない。lib/hikarikit.dart の export で hide する。com_error_detail.dart の lookAt に渡す）
abstract final class DoitsuErrorLook {
  static const String scorePair = 'a,b,spec|HK-DOITSU-0001=2 HK-DOITSU-0002=2 HK-DOITSU-0004=2';
  static const String clusterGroup = 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';
  static const String clusterPairs = 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';
}
