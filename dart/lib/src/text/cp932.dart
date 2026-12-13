import 'dart:convert';
import 'dart:typed_data';

import 'cp932_table.dart';

/// CP932（Windows の Shift_JIS）で表せない文字の検出。
///
/// 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
/// 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
/// Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
/// [toCp932Safe] で化けない字に置き換えられる。
abstract final class Cp932 {
  static final Uint8List _bits = base64Decode(cp932BitsBase64);

  /// 化けやすい 7 文字と、その置き換え先
  static const String _unsafe = '〜−‖¢£¬—';
  static const String _safe = '～－∥￠￡￢―';

  /// そのコードポイントを CP932 で表せるか
  static bool isCp932Char(int codePoint) {
    if (codePoint < 0 || codePoint > 0xFFFF) return false;
    return (_bits[codePoint >> 3] & (1 << (codePoint & 7))) != 0;
  }

  /// 全部 CP932 で表せるなら true
  static bool isCp932(String s) => findNonCp932(s) < 0;

  /// CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1
  static int findNonCp932(String s) {
    var idx = 0;
    for (final c in s.runes) {
      if (!isCp932Char(c)) return idx;
      idx++;
    }
    return -1;
  }

  /// 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
  static String toCp932Safe(String s) {
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final k = _unsafe.indexOf(s[i]);
      out.write(k >= 0 ? _safe[k] : s[i]);
    }
    return out.toString();
  }
}
