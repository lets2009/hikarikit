import 'check_digits.dart';
import 'phone_area_table.dart';
import 'hikarikit_number_exception.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 電話番号・郵便番号の整形。
///
/// 電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
/// 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
/// （まだ使われていない番号の範囲など）はエラーにする。
abstract final class PhoneNumbers {
  static final Map<String, int> _rules = () {
    final m = <String, int>{};
    for (final r in phoneAreaRules.split(';')) {
      final eq = r.indexOf('=');
      m[r.substring(0, eq)] = int.parse(r.substring(eq + 1));
    }
    return m;
  }();

  /// 電話番号をハイフン区切りにする。
  ///
  /// - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
  ///   （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
  /// - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
  /// - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
  /// - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
  ///
  /// 上のどれにも当たらないものは [HikariKitNumberException]。
  static String formatPhone(String? s) {
    try {
      return _origFormatPhone(s);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.phoneNumbersFormatPhone, [s]);
      rethrow;
    }
  }

  static String _origFormatPhone(String? s) {
    final d = _phoneDigits(s);
    if (d == null || !d.startsWith('0')) throw _invalid(s, NumberErrorCodes.cannotFormatPhone);
    final n = d.length;
    if (n == 11 && d.startsWith('0800')) {
      return '${d.substring(0, 4)}-${d.substring(4, 7)}-${d.substring(7)}';
    }
    if (n == 11) {
      final p3 = d.substring(0, 3);
      if (const ['070', '080', '090', '060', '050', '020'].contains(p3)) {
        return '$p3-${d.substring(3, 7)}-${d.substring(7)}';
      }
    }
    if (n == 10) {
      final p4 = d.substring(0, 4);
      if (const ['0120', '0570', '0990', '0180'].contains(p4)) {
        return '$p4-${d.substring(4, 7)}-${d.substring(7)}';
      }
      if (d[1] != '0') {
        for (var k = 6; k >= 2; k--) {
          final len = _rules[d.substring(0, k)];
          if (len != null) {
            return '${d.substring(0, len)}-${d.substring(len, 6)}-${d.substring(6)}';
          }
        }
      }
    }
    throw _invalid(s, NumberErrorCodes.cannotFormatPhone);
  }

  /// 電話番号として整形できれば true
  static bool isValidPhone(String? s) {
    try {
      formatPhone(s);
      return true;
    } on HikariKitNumberException {
      return false;
    }
  }

  static const String _ignored = ' 　-‐−ー－―()（）.';

  /// 数字だけにする（+81 は 0 に）。使えない文字があれば null
  static String? _phoneDigits(String? s) {
    if (s == null) return null;
    final sb = StringBuffer();
    for (var c in s.codeUnits) {
      if (c >= 0xFF10 && c <= 0xFF19) {
        c -= 0xFEE0;
      } else if (c == 0xFF0B) {
        c = 0x2B; // ＋
      }
      if ((c >= 0x30 && c <= 0x39) || c == 0x2B) {
        sb.writeCharCode(c);
      } else if (!_ignored.codeUnits.contains(c)) {
        return null;
      }
    }
    var d = sb.toString();
    if (d.startsWith('+81')) d = '0${d.substring(3)}';
    return d.contains('+') ? null : d;
  }

  /// 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
  /// 7 桁でなければ [HikariKitNumberException]（実在するかは確かめない）。
  static String formatPostalCode(String? s) {
    try {
      return _origFormatPostalCode(s);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.phoneNumbersFormatPostalCode, [s]);
      rethrow;
    }
  }

  static String _origFormatPostalCode(String? s) {
    if (s == null) throw _invalid(null, NumberErrorCodes.cannotFormatPostal);
    var a = 0;
    var b = s.length;
    while (a < b && (s[a] == ' ' || s[a] == '　')) {
      a++;
    }
    while (b > a && (s[b - 1] == ' ' || s[b - 1] == '　')) {
      b--;
    }
    var t = s.substring(a, b);
    if (t.startsWith('〒')) t = t.substring(1);
    t = CheckDigits.normalize(t)!;
    if (t.length != 7) throw _invalid(s, NumberErrorCodes.cannotFormatPostal);
    for (var i = 0; i < 7; i++) {
      final c = t.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) throw _invalid(s, NumberErrorCodes.cannotFormatPostal);
    }
    return '${t.substring(0, 3)}-${t.substring(3)}';
  }

  static HikariKitNumberException _invalid(String? s, [String? errorCode]) =>
      HikariKitNumberException('整形できない番号です', errorCode);
}
