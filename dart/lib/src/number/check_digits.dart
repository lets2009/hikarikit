import 'hikarikit_number_exception.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 番号の検査用数字（チェックデジット）。
///
/// `isValid*` は形式の検査だけを行う（実在する番号かどうかは分からない）。
/// 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
/// 必要なら先に [normalize] を通す。
///
/// `*CheckDigit` は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
/// 不正な入力は [HikariKitNumberException]。
abstract final class CheckDigits {
  // ---- 個人番号（マイナンバー） ------------------------------------------

  /// 個人番号の検査用数字（番号法施行令 第 8 条）。[body] は先頭 11 桁
  static int myNumberCheckDigit(String body) {
    try {
      return _origMyNumberCheckDigit(body);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.checkDigitsMyNumberCheckDigit, [body]);
      rethrow;
    }
  }

  static int _origMyNumberCheckDigit(String body) {
    _requireDigits(body, 11, '個人番号の先頭 11 桁');
    var sum = 0;
    for (var n = 1; n <= 11; n++) {
      final p = body.codeUnitAt(11 - n) - 0x30;
      final q = n <= 6 ? n + 1 : n - 5;
      sum += p * q;
    }
    final r = sum % 11;
    return r <= 1 ? 0 : 11 - r;
  }

  /// 個人番号（12 桁）として正しいか
  static bool isValidMyNumber(String? s) =>
      _isDigits(s, 12) &&
      myNumberCheckDigit(s!.substring(0, 11)) == s.codeUnitAt(11) - 0x30;

  // ---- 法人番号 -----------------------------------------------------------

  /// 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
  /// [body] は基礎番号 12 桁
  static int corporateNumberCheckDigit(String body) {
    try {
      return _origCorporateNumberCheckDigit(body);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.checkDigitsCorporateNumberCheckDigit, [body]);
      rethrow;
    }
  }

  static int _origCorporateNumberCheckDigit(String body) {
    _requireDigits(body, 12, '法人番号の基礎番号 12 桁');
    var sum = 0;
    for (var n = 1; n <= 12; n++) {
      final p = body.codeUnitAt(12 - n) - 0x30;
      sum += p * (n % 2 == 1 ? 1 : 2);
    }
    return 9 - sum % 9;
  }

  /// 法人番号（13 桁）として正しいか
  static bool isValidCorporateNumber(String? s) =>
      _isDigits(s, 13) &&
      corporateNumberCheckDigit(s!.substring(1)) == s.codeUnitAt(0) - 0x30;

  /// 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ
  static bool isValidInvoiceNumber(String? s) =>
      s != null &&
      s.length == 14 &&
      s.codeUnitAt(0) == 0x54 &&
      isValidCorporateNumber(s.substring(1));

  // ---- GTIN（JAN など） ----------------------------------------------------

  /// GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
  /// [body] は検査用数字を除いた 7・11・12・13 桁
  static int gtinCheckDigit(String body) {
    try {
      return _origGtinCheckDigit(body);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.checkDigitsGtinCheckDigit, [body]);
      rethrow;
    }
  }

  static int _origGtinCheckDigit(String body) {
    _requireDigits(body, -1, 'GTIN');
    final len = body.length;
    if (len != 7 && len != 11 && len != 12 && len != 13) {
      throw HikariKitNumberException(
          'GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）: $len', NumberErrorCodes.badGtinLength);
    }
    var sum = 0;
    for (var n = 1; n <= len; n++) {
      final p = body.codeUnitAt(len - n) - 0x30;
      sum += p * (n % 2 == 1 ? 3 : 1);
    }
    return (10 - sum % 10) % 10;
  }

  /// GTIN（8・12・13・14 桁）として正しいか
  static bool isValidGtin(String? s) {
    if (!_isDigits(s, -1)) return false;
    final len = s!.length;
    if (len != 8 && len != 12 && len != 13 && len != 14) return false;
    return gtinCheckDigit(s.substring(0, len - 1)) ==
        s.codeUnitAt(len - 1) - 0x30;
  }

  // ---- Luhn ---------------------------------------------------------------

  /// Luhn（クレジットカード番号など）の検査用数字。[body] は 1 桁以上
  static int luhnCheckDigit(String body) {
    try {
      return _origLuhnCheckDigit(body);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.checkDigitsLuhnCheckDigit, [body]);
      rethrow;
    }
  }

  static int _origLuhnCheckDigit(String body) {
    _requireDigits(body, -1, 'Luhn');
    final len = body.length;
    var sum = 0;
    for (var n = 1; n <= len; n++) {
      var x = body.codeUnitAt(len - n) - 0x30;
      if (n % 2 == 1) {
        x *= 2;
        if (x > 9) x -= 9;
      }
      sum += x;
    }
    return (10 - sum % 10) % 10;
  }

  /// Luhn で正しいか（2 桁以上）
  static bool isValidLuhn(String? s) {
    if (!_isDigits(s, -1) || s!.length < 2) return false;
    return luhnCheckDigit(s.substring(0, s.length - 1)) ==
        s.codeUnitAt(s.length - 1) - 0x30;
  }

  // ---- 正規化 ---------------------------------------------------------------

  /// 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。null は null
  static String? normalize(String? s) {
    if (s == null) return null;
    final out = <int>[];
    for (var c in s.codeUnits) {
      switch (c) {
        case 0x20: // 半角空白
        case 0x3000: // 全角空白
        case 0x2D: // -
        case 0x2010: // ‐
        case 0x2212: // −
        case 0x30FC: // ー
        case 0xFF0D: // －
        case 0x2015: // ―
          continue;
        default:
          break;
      }
      if ((c >= 0xFF10 && c <= 0xFF19) ||
          (c >= 0xFF21 && c <= 0xFF3A) ||
          (c >= 0xFF41 && c <= 0xFF5A)) {
        c -= 0xFEE0;
      }
      out.add(c);
    }
    return String.fromCharCodes(out);
  }

  // ---- 内部 -----------------------------------------------------------------

  /// 半角数字だけで、len 桁（len<0 なら 1 桁以上）
  static bool _isDigits(String? s, int len) {
    if (s == null || s.isEmpty || (len >= 0 && s.length != len)) return false;
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) return false;
    }
    return true;
  }

  static void _requireDigits(String? s, int len, String what) {
    if (!_isDigits(s, len)) {
      throw HikariKitNumberException(
          '$whatは半角数字${len >= 0 ? '$len 桁' : ''}で指定してください', NumberErrorCodes.badDigits);
    }
  }
}
