import 'hikarikit_date_exception.dart';
import '../com_error_codes.dart';

/// 休みの日を営業日に寄せる方法
enum Adjust {
  /// 寄せない
  none,

  /// 翌営業日
  following,

  /// 前営業日
  preceding,

  /// 翌営業日。ただし月をまたぐなら前営業日
  modifiedFollowing,

  /// 前営業日。ただし月をまたぐなら翌営業日
  modifiedPreceding;

  /// 番号（0〜4）から。範囲外は [DateErrorKind.invalid]
  static Adjust ofCode(int code) {
    if (code < 0 || code >= values.length) {
      throw HikariKitDateException(DateErrorKind.invalid, '寄せ方の番号が不正です: $code', ComErrorCodes.badEnum);
    }
    return values[code];
  }
}
