import 'hikarikit_date_exception.dart';
import 'ymd.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 年齢・学年
abstract final class Ages {
  /// 基準日 [on] 時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
  /// 基準日が生年月日より前なら [DateErrorKind.invalid]。
  static int age(Ymd birth, Ymd on) {
    try {
      return _origAge(birth, on);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.agesAge, [lookDate(birth), lookDate(on)]);
      rethrow;
    }
  }

  static int _origAge(Ymd birth, Ymd on) {
    if (on.isBefore(birth)) {
      throw HikariKitDateException(DateErrorKind.invalid, '基準日が生年月日より前です', DatesErrorCodes.baseBeforeBirth);
    }
    var age = on.year - birth.year;
    if (on.month * 100 + on.day < birth.month * 100 + birth.day) {
      age--;
    }
    return age;
  }

  /// 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる
  static int schoolEntryYear(Ymd birth) {
    try {
      return _origSchoolEntryYear(birth);
    } catch (lookErr) {
      lookAt(lookErr, DatesErrorLook.agesSchoolEntryYear, [lookDate(birth)]);
      rethrow;
    }
  }

  static int _origSchoolEntryYear(Ymd birth) {
    final md = birth.month * 100 + birth.day;
    return md <= 401 ? birth.year + 6 : birth.year + 7;
  }
}
