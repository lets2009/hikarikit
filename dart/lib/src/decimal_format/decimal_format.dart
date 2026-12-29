// 10 進数の形式（decimal_format）: パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）。
// 設計書 docs/decimal_format-design.md・説明書 docs/decimal_format.md。
// COBOL・汎用機のデータとの変換。値は 64 ビットの整数で、**小数点の位置（`V`）は持たない**。バイト列は `List<int>`。
// エラーは bizcore の [HikariKitError]（!RANGE・!INVALID・!PARSE）。
import 'dart:typed_data';

import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/error_codes.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const int _maxDigits = 18;
const int _maxPackedBytes = 16;
const int _maxZonedBytes = 31;

void _checkDigits(int digits) {
  if (digits < 1 || digits > _maxDigits) throw invalid(null, '桁数が 1〜18 の外です', DecimalFormatErrorCodes.badDigitCount);
}

void _checkEnum(int v, int n) {
  if (v < 0 || v >= n) throw invalid(null, '番号が不正です', ComErrorCodes.badEnum);
}

/// 書き込む値 → (絶対値, 負か)。overflow 0 は入らなければ !RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）。
(BigInt, bool) _storeMagnitude(int value, int digits, bool signed, int overflow) {
  if (overflow != 0 && overflow != 1) throw invalid(null, 'あふれの扱いの番号が不正です', ComErrorCodes.badEnum);
  final lim = bigTenPow(digits);
  var neg = value < 0;
  var a = BigInt.from(value).abs();
  if (overflow == 0) {
    if (a >= lim || (neg && !signed)) throw rangeError('桁があふれます', DecimalFormatErrorCodes.digitsOverflow);
    return (a, neg);
  }
  a = a % lim;
  if (!signed) neg = false;
  if (a == BigInt.zero) neg = false;
  return (a, neg);
}

String _hex(List<int> d) => d.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _fromHex(String h) => Uint8List.fromList([for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);

// ---------------------------------------------------------------- パック 10 進（COMP-3）
/// 符号の半バイト → 負なら true・正なら false。有効でなければ null。
bool? _packedSign(int sign, int style, bool signed) {
  if (style == 2) return sign == 0xD; // GnuCOBOL: D なら負、それ以外はすべて正
  if (!signed) return sign == 0xF ? false : null; // 符号なし: F だけ
  if (style == 0) {
    return const {0xC: false, 0xD: true, 0xF: false}[sign]; // IBM NOPFD: C・D・F
  }
  return const {0xA: false, 0xB: true, 0xC: false, 0xD: true, 0xE: false, 0xF: false}[sign]; // IBM ALT: A〜F
}

/// (絶対値の桁の文字列, 負か)。形が読めなければ !PARSE。
(String, bool) _packedRead(String h, int style, bool signed) {
  if (h == '') throw parseError('空です', null, DecimalFormatErrorCodes.emptyData);
  final nib = [for (var i = 0; i < h.length; i++) int.parse(h[i], radix: 16)];
  if (nib.sublist(0, nib.length - 1).any((d) => d > 9)) throw parseError('桁に 0〜9 以外があります', null, DecimalFormatErrorCodes.badDigitByte);
  final neg = _packedSign(nib.last, style, signed);
  if (neg == null) throw parseError('符号の半バイトが不正です', null, DecimalFormatErrorCodes.badSign);
  return (nib.sublist(0, nib.length - 1).join(), neg);
}

/// パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す。
abstract final class DecimalFormatPacked {
  /// 値をパック 10 進にする。positivesign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。
  static Uint8List encode(int value, int digits, bool signed, int positiveSign, int overflow) {
    try {
      return _origEncode(value, digits, signed, positiveSign, overflow);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.packedEncode, [value, digits, null, positiveSign, overflow]);
      rethrow;
    }
  }

  static Uint8List _origEncode(int value, int digits, bool signed, int positiveSign, int overflow) {
    _checkEnum(positiveSign, 2);
    _checkEnum(overflow, 2);
    checkLongArg(value);
    _checkDigits(digits);
    final (a, neg) = _storeMagnitude(value, digits, signed, overflow);
    int sign;
    if (!signed) {
      sign = 0xF;
    } else if (neg) {
      sign = 0xD;
    } else {
      sign = positiveSign == 0 ? 0xC : 0xF;
    }
    var nibbles = a.toString().padLeft(digits, '0');
    if (digits % 2 == 0) nibbles = '0$nibbles';
    return _fromHex(nibbles + sign.toRadixString(16));
  }

  /// パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
  /// 読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE。
  static int decode(List<int> data, int style, bool signed) {
    try {
      return _origDecode(data, style, signed);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.packedDecode, [lookBytes(data), style]);
      rethrow;
    }
  }

  static int _origDecode(List<int> data, int style, bool signed) {
    _checkEnum(style, 3);
    final h = _hex(data);
    final (digits, neg) = _packedRead(h, style, signed);
    if (h.length ~/ 2 > _maxPackedBytes) throw rangeError('バイト数が多すぎます', DecimalFormatErrorCodes.tooManyBytes);
    final v = digits.isNotEmpty ? BigInt.parse(digits) : BigInt.zero;
    if (v >= bigTenPow(18)) throw rangeError('18 桁を超えます', DecimalFormatErrorCodes.valueTooManyDigits);
    return neg ? -v.toInt() : v.toInt();
  }

  /// パック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID。
  static bool isValid(List<int> data, int style, bool signed) {
    try {
      return _origIsValid(data, style, signed);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.packedIsValid, [null, style]);
      rethrow;
    }
  }

  static bool _origIsValid(List<int> data, int style, bool signed) {
    _checkEnum(style, 3);
    try {
      _packedRead(_hex(data), style, signed);
    } on HikariKitError catch (e) {
      if (e.kind == ErrorKind.parse) return false;
      rethrow;
    }
    return true;
  }
}

// ---------------------------------------------------------------- ゾーン 10 進
const String _posLetters = '{ABCDEFGHI';
const String _negLetters = '}JKLMNOPQR';

(String, bool) _zonedRead(List<int> bs, int style, bool signed) {
  if (bs.isEmpty) throw parseError('空です', null, DecimalFormatErrorCodes.emptyData);
  final digs = <int>[];
  var neg = false;
  for (var i = 0; i < bs.length; i++) {
    final b = bs[i];
    final last = i == bs.length - 1;
    int d;
    if (style == 0 || style == 1) {
      final z = b >> 4;
      d = b & 15;
      if (d > 9) throw parseError('桁に 0〜9 以外があります', null, DecimalFormatErrorCodes.badDigitByte);
      if (!last || !signed) {
        if (z != 0xF) throw parseError('ゾーンが F ではありません', null, DecimalFormatErrorCodes.badDigitByte);
      } else {
        final allowed = style == 0
            ? const {0xC: false, 0xD: true, 0xF: false}
            : const {0xA: false, 0xB: true, 0xC: false, 0xD: true, 0xE: false, 0xF: false};
        if (!allowed.containsKey(z)) throw parseError('符号のゾーンが不正です', null, DecimalFormatErrorCodes.badSign);
        neg = allowed[z]!;
      }
    } else if (style == 2) {
      if (b >= 0x30 && b <= 0x39) {
        d = b - 0x30;
      } else if (last && signed && b >= 0x70 && b <= 0x79) {
        d = b - 0x70;
        neg = true;
      } else {
        throw parseError('桁が不正です', null, DecimalFormatErrorCodes.badDigitByte);
      }
    } else {
      if (last && signed) {
        final ch = b < 128 ? String.fromCharCode(b) : '';
        if (ch != '' && _posLetters.contains(ch)) {
          d = _posLetters.indexOf(ch);
        } else if (ch != '' && _negLetters.contains(ch)) {
          d = _negLetters.indexOf(ch);
          neg = true;
        } else {
          throw parseError('符号の文字が不正です', null, DecimalFormatErrorCodes.badSign);
        }
      } else if (b >= 0x30 && b <= 0x39) {
        d = b - 0x30;
      } else {
        throw parseError('桁が不正です', null, DecimalFormatErrorCodes.badDigitByte);
      }
    }
    digs.add(d);
  }
  return (digs.join(), neg);
}

/// ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）。
abstract final class DecimalFormatZoned {
  /// 値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
  /// 3 ASCII の文字の符号（正 `{` A〜I・負 `}` J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）。
  static Uint8List encode(int value, int digits, bool signed, int style, int positiveSign, int overflow) {
    try {
      return _origEncode(value, digits, signed, style, positiveSign, overflow);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.zonedEncode, [value, digits, null, style, positiveSign, overflow]);
      rethrow;
    }
  }

  static Uint8List _origEncode(int value, int digits, bool signed, int style, int positiveSign, int overflow) {
    _checkEnum(style, 4);
    _checkEnum(positiveSign, 2);
    _checkEnum(overflow, 2);
    checkLongArg(value);
    _checkDigits(digits);
    final (a, neg) = _storeMagnitude(value, digits, signed, overflow);
    final ds = [for (final c in a.toString().padLeft(digits, '0').codeUnits) c - 0x30];
    final out = <int>[];
    final ebcdic = style == 0 || style == 1;
    for (var i = 0; i < ds.length; i++) {
      final d = ds[i];
      final last = i == digits - 1;
      if (ebcdic) {
        var zone = 0xF;
        if (last && signed) zone = neg ? 0xD : (positiveSign == 0 ? 0xC : 0xF);
        out.add(zone * 16 + d);
      } else if (style == 2) {
        out.add((last && signed && neg ? 0x70 : 0x30) + d);
      } else {
        if (last && signed) {
          out.add((neg ? _negLetters : _posLetters).codeUnitAt(d));
        } else {
          out.add(0x30 + d);
        }
      }
    }
    return Uint8List.fromList(out);
  }

  /// ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE。
  static int decode(List<int> data, int style, bool signed) {
    try {
      return _origDecode(data, style, signed);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.zonedDecode, [lookBytes(data), style]);
      rethrow;
    }
  }

  static int _origDecode(List<int> data, int style, bool signed) {
    _checkEnum(style, 4);
    final (digits, neg) = _zonedRead(data, style, signed);
    if (data.length > _maxZonedBytes) throw rangeError('バイト数が多すぎます', DecimalFormatErrorCodes.tooManyBytes);
    final v = BigInt.parse(digits);
    if (v >= bigTenPow(18)) throw rangeError('18 桁を超えます', DecimalFormatErrorCodes.valueTooManyDigits);
    return neg ? -v.toInt() : v.toInt();
  }

  /// ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID。
  static bool isValid(List<int> data, int style, bool signed) {
    try {
      return _origIsValid(data, style, signed);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.zonedIsValid, [null, style]);
      rethrow;
    }
  }

  static bool _origIsValid(List<int> data, int style, bool signed) {
    _checkEnum(style, 4);
    try {
      _zonedRead(data, style, signed);
    } on HikariKitError catch (e) {
      if (e.kind == ErrorKind.parse) return false;
      rethrow;
    }
    return true;
  }
}

// ---------------------------------------------------------------- バイナリ（COMP）
int _binSize(int digits, int table) {
  if (table == 0) return digits <= 4 ? 2 : (digits <= 9 ? 4 : 8); // 2-4-8（GnuCOBOL の ibm-strict と同じ）
  return digits <= 2 ? 1 : (digits <= 4 ? 2 : (digits <= 9 ? 4 : 8)); // 1-2-4-8（GnuCOBOL の既定）
}

/// バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）。
abstract final class DecimalFormatBinary {
  /// 桁数 → バイト数。
  static int size(int digits, int table) {
    try {
      return _origSize(digits, table);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.binarySize, [digits, table]);
      rethrow;
    }
  }

  static int _origSize(int digits, int table) {
    _checkEnum(table, 2);
    _checkDigits(digits);
    return _binSize(digits, table);
  }

  /// 値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・
  /// 2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）。
  static Uint8List encode(int value, int digits, bool signed, int endian, int table, int overflow) {
    try {
      return _origEncode(value, digits, signed, endian, table, overflow);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.binaryEncode, [value, digits, null, endian, table, overflow]);
      rethrow;
    }
  }

  static Uint8List _origEncode(int value, int digits, bool signed, int endian, int table, int overflow) {
    _checkEnum(endian, 2);
    _checkEnum(table, 2);
    _checkEnum(overflow, 3);
    checkLongArg(value);
    _checkDigits(digits);
    final size = _binSize(digits, table);
    final mod = BigInt.one << (size * 8);
    BigInt v;
    if (overflow == 2) {
      v = BigInt.from(value) % mod;
    } else {
      final (a, neg) = _storeMagnitude(value, digits, signed, overflow);
      v = (neg ? -a : a) % mod;
    }
    final bytes = <int>[];
    var x = v;
    for (var i = 0; i < size; i++) {
      bytes.add((x & BigInt.from(0xFF)).toInt());
      x >>= 8;
    }
    return Uint8List.fromList(endian == 0 ? bytes.reversed.toList() : bytes);
  }

  /// バイナリを読む。長さが合わなければ !PARSE。[check] なら PICTURE の桁数に収まらない値は !RANGE。
  static int decode(List<int> data, int digits, bool signed, int endian, int table, bool check) {
    try {
      return _origDecode(data, digits, signed, endian, table, check);
    } catch (lookErr) {
      lookAt(lookErr, DecimalFormatErrorLook.binaryDecode, [lookBytes(data), digits, null, endian, table]);
      rethrow;
    }
  }

  static int _origDecode(List<int> data, int digits, bool signed, int endian, int table, bool check) {
    _checkEnum(endian, 2);
    _checkEnum(table, 2);
    _checkDigits(digits);
    final size = _binSize(digits, table);
    if (data.length != size) throw parseError('バイト数が合いません', null, DecimalFormatErrorCodes.byteLengthMismatch);
    final bytes = endian == 0 ? data.reversed.toList() : data;
    var v = BigInt.zero;
    for (var i = bytes.length - 1; i >= 0; i--) {
      v = (v << 8) | BigInt.from(bytes[i]);
    }
    if (signed && v >= (BigInt.one << (size * 8 - 1))) v -= BigInt.one << (size * 8);
    if (v.abs() > bigInt64Max) throw rangeError('64 ビットに入りません', BizcoreErrorCodes.int64Overflow);
    if (check && v.abs() >= bigTenPow(digits)) throw rangeError('PICTURE の桁数に収まりません', DecimalFormatErrorCodes.pictureOverflow);
    return bigToInt(v);
  }
}
