import 'hikarikit_number_exception.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
///
/// `isValid*` は形式の検査だけ（実在するかは分からない）。不正な入力は false。
/// `*CheckDigit` は不正な入力に [HikariKitNumberException]。
abstract final class PublicCodes {
  static const List<String> _prefectures = [
    '北海道', '青森県', '岩手県', '宮城県', '秋田県', '山形県', '福島県', '茨城県', '栃木県', '群馬県',
    '埼玉県', '千葉県', '東京都', '神奈川県', '新潟県', '富山県', '石川県', '福井県', '山梨県', '長野県',
    '岐阜県', '静岡県', '愛知県', '三重県', '滋賀県', '京都府', '大阪府', '兵庫県', '奈良県', '和歌山県',
    '鳥取県', '島根県', '岡山県', '広島県', '山口県', '徳島県', '香川県', '愛媛県', '高知県', '福岡県',
    '佐賀県', '長崎県', '熊本県', '大分県', '宮崎県', '鹿児島県', '沖縄県',
  ];
  static const String _schoolKinds = 'A1A2B1C1C2D1D2E1F1F2G1H1H2';

  // ---- 都道府県コード ---------------------------------------------------

  /// 都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら null
  static String? prefectureName(String? code) {
    if (!_isDigits(code, 2)) return null;
    final n = int.parse(code!);
    return n >= 1 && n <= 47 ? _prefectures[n - 1] : null;
  }

  // ---- 全国地方公共団体コード -------------------------------------------

  /// 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。
  /// [body] は第 1〜5 桁
  static int localGovernmentCodeCheckDigit(String body) {
    try {
      return _origLocalGovernmentCodeCheckDigit(body);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.publicCodesLocalGovernmentCodeCheckDigit, [body]);
      rethrow;
    }
  }

  static int _origLocalGovernmentCodeCheckDigit(String body) {
    if (!_isDigits(body, 5)) {
      throw HikariKitNumberException(
          '地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください', NumberErrorCodes.badPublicCodeBody);
    }
    const w = [6, 5, 4, 3, 2];
    var sum = 0;
    for (var i = 0; i < 5; i++) {
      sum += (body.codeUnitAt(i) - 0x30) * w[i];
    }
    return (11 - sum % 11) % 10;
  }

  /// 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
  static bool isValidLocalGovernmentCode(String? code) {
    if (!_isDigits(code, 6) || prefectureName(code!.substring(0, 2)) == null) {
      return false;
    }
    return localGovernmentCodeCheckDigit(code.substring(0, 5)) ==
        code.codeUnitAt(5) - 0x30;
  }

  // ---- 学校コード -------------------------------------------------------

  /// 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
  /// 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
  /// [body] は先頭 12 桁（例 "B14821234567"）
  static int schoolCodeCheckDigit(String? body) {
    try {
      return _origSchoolCodeCheckDigit(body);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.publicCodesSchoolCodeCheckDigit, [body]);
      rethrow;
    }
  }

  static int _origSchoolCodeCheckDigit(String? body) {
    if (body == null ||
        body.length != 12 ||
        body.codeUnitAt(0) < 0x41 ||
        body.codeUnitAt(0) > 0x48 ||
        !_isDigits(body.substring(1), 11)) {
      throw HikariKitNumberException('学校コードの先頭 12 桁が不正です', NumberErrorCodes.badPublicCodeBody);
    }
    return _schoolCd(body, true);
  }

  /// 学校コード（13 桁）として正しいか。
  ///
  /// [lenient] が false なら文部科学省の資料どおりの計算だけを正しいとする。
  /// true なら「積の桁を足さない計算」の検査数字も正しいとする
  /// （文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある。2023〜2026 年設定）。
  static bool isValidSchoolCode(String? code, {bool lenient = false}) {
    if (code == null || code.length != 13 || !_schoolBodyOk(code.substring(0, 12))) {
      return false;
    }
    final c = code.codeUnitAt(12);
    if (c < 0x30 || c > 0x39) return false;
    final cd = c - 0x30;
    return cd == _schoolCd(code, true) || (lenient && cd == _schoolCd(code, false));
  }

  /// 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
  static bool _schoolBodyOk(String b) {
    if (b.length != 12) return false;
    final k = _schoolKinds.indexOf(b.substring(0, 2));
    if (k < 0 || k % 2 != 0) return false;
    if (prefectureName(b.substring(2, 4)) == null) return false;
    final div = b.codeUnitAt(4);
    if (div < 0x31 || div > 0x33) return false;
    return _isDigits(b.substring(5, 12), 7) && b[5] != '0';
  }

  static int _schoolCd(String code, bool split) {
    final digits =
        '${(code.codeUnitAt(0) - 0x41 + 1).toString().padLeft(2, '0')}${code.substring(1, 12)}';
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      final p = (digits.codeUnitAt(i) - 0x30) * (i % 2 == 0 ? 1 : 2);
      sum += split ? p ~/ 10 + p % 10 : p;
    }
    return (10 - sum % 10) % 10;
  }

  // ---- 保険者番号 -------------------------------------------------------

  /// 保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。
  /// [body] は検証番号を除いた 7 桁（国民健康保険は 5 桁）
  static int insurerNumberCheckDigit(String body) {
    try {
      return _origInsurerNumberCheckDigit(body);
    } catch (lookErr) {
      lookAt(lookErr, NumberErrorLook.publicCodesInsurerNumberCheckDigit, [body]);
      rethrow;
    }
  }

  static int _origInsurerNumberCheckDigit(String body) {
    if (!_isDigits(body, 7) && !_isDigits(body, 5)) {
      throw HikariKitNumberException(
          '保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください', NumberErrorCodes.badPublicCodeBody);
    }
    var sum = 0;
    for (var n = 1; n <= body.length; n++) {
      final p = (body.codeUnitAt(body.length - n) - 0x30) * (n % 2 == 1 ? 2 : 1);
      sum += p ~/ 10 + p % 10;
    }
    return (10 - sum % 10) % 10;
  }

  /// 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
  static bool isValidInsurerNumber(String? code) {
    if (!_isDigits(code, 8) && !_isDigits(code, 6)) return false;
    return insurerNumberCheckDigit(code!.substring(0, code.length - 1)) ==
        code.codeUnitAt(code.length - 1) - 0x30;
  }

  static bool _isDigits(String? s, int len) {
    if (s == null || s.length != len) return false;
    for (var i = 0; i < len; i++) {
      final c = s.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) return false;
    }
    return true;
  }
}
