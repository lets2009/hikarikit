/// 全角⇔半角、ひらがな⇔カタカナの変換。
///
/// どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。
abstract final class Kana {
  /// 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）
  static const int alnum = 1;

  /// 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）
  static const int symbol = 2;

  /// 空白（全角空白 U+3000 ⇔ 半角空白）
  static const int space = 4;

  /// カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）
  static const int kana = 8;

  /// 全部
  static const int all = alnum | symbol | space | kana;

  /// U+FF61〜U+FF9D の半角カナに対応する全角の文字
  static const String fullOfHalf =
      '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
  static final List<int> _fullOfHalf = fullOfHalf.runes.toList();
  static const int halfDakuten = 0xFF9E; // ﾞ
  static const int halfHandakuten = 0xFF9F; // ﾟ

  /// 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0（内部用）
  static int halfOf(int full) {
    final i = _fullOfHalf.indexOf(full);
    return i < 0 ? 0 : 0xFF61 + i;
  }

  /// 全角カナを半角にする。濁点つきは 2 文字。変換できなければ null（内部用）
  static String? halfKana(int c) {
    final h = halfOf(c);
    if (h != 0) return String.fromCharCode(h);
    switch (c) {
      case 0x30F4:
        return 'ｳﾞ'; // ヴ
      case 0x30F7:
        return 'ﾜﾞ'; // ヷ
      case 0x30FA:
        return 'ｦﾞ'; // ヺ
      case 0x309B: // ゛
      case 0x3099: // 結合用の濁点
        return 'ﾞ';
      case 0x309C: // ゜
      case 0x309A: // 結合用の半濁点
        return 'ﾟ';
      default:
        break;
    }
    // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
    if (c >= 0x30AC && c <= 0x30C9 && _isVoicedKa(c)) {
      return '${String.fromCharCode(halfOf(c - 1))}ﾞ';
    }
    if (c >= 0x30CF && c <= 0x30DD) {
      final k = (c - 0x30CF) % 3;
      final base = c - k;
      if (k == 1) return '${String.fromCharCode(halfOf(base))}ﾞ';
      if (k == 2) return '${String.fromCharCode(halfOf(base))}ﾟ';
    }
    return null;
  }

  /// カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
  static bool _isVoicedKa(int c) {
    if (c <= 0x30C2) return (c - 0x30AB) % 2 == 1;
    return c == 0x30C5 || c == 0x30C7 || c == 0x30C9;
  }

  /// 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0（内部用）
  static int combine(int half, int mark) {
    final i = half - 0xFF61;
    if (i < 0 || i >= _fullOfHalf.length) return 0;
    final full = _fullOfHalf[i];
    if (mark == halfDakuten) {
      if (full == 0x30A6) return 0x30F4; // ウ → ヴ
      if (full == 0x30EF) return 0x30F7; // ワ → ヷ
      if (full == 0x30F2) return 0x30FA; // ヲ → ヺ
      if ((full >= 0x30AB && full <= 0x30C1 && (full - 0x30AB) % 2 == 0) ||
          full == 0x30C4 ||
          full == 0x30C6 ||
          full == 0x30C8) {
        return full + 1;
      }
      if (full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0) {
        return full + 1;
      }
    } else if (mark == halfHandakuten) {
      if (full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0) {
        return full + 2;
      }
    }
    return 0;
  }

  /// ASCII の英数字か（Java の Character.isLetterOrDigit を ASCII 範囲で）
  static bool _isAsciiAlnum(int a) =>
      (a >= 0x30 && a <= 0x39) || (a >= 0x41 && a <= 0x5A) || (a >= 0x61 && a <= 0x7A);

  /// 全角 → 半角。[flags] は [alnum]・[symbol]・[space]・[kana] の組み合わせ
  static String toHankaku(String s, [int flags = all]) {
    final sb = StringBuffer();
    for (final c in s.runes) {
      if (c >= 0xFF01 && c <= 0xFF5E) {
        final a = c - 0xFEE0;
        final isAl = _isAsciiAlnum(a);
        if ((isAl && (flags & alnum) != 0) || (!isAl && (flags & symbol) != 0)) {
          sb.writeCharCode(a);
          continue;
        }
      } else if (c == 0x3000) {
        if ((flags & space) != 0) {
          sb.write(' ');
          continue;
        }
      } else if ((flags & kana) != 0) {
        final h = halfKana(c);
        if (h != null) {
          sb.write(h);
          continue;
        }
      }
      sb.writeCharCode(c);
    }
    return sb.toString();
  }

  /// 半角 → 全角。[flags] は [alnum]・[symbol]・[space]・[kana] の組み合わせ。ｶﾞ のような 2 文字は 1 文字にまとめる
  static String toZenkaku(String s, [int flags = all]) {
    final cs = s.runes.toList();
    final sb = StringBuffer();
    for (var i = 0; i < cs.length;) {
      final c = cs[i];
      i++;
      if (c >= 0x21 && c <= 0x7E) {
        final isAl = _isAsciiAlnum(c);
        if ((isAl && (flags & alnum) != 0) || (!isAl && (flags & symbol) != 0)) {
          sb.writeCharCode(c + 0xFEE0);
          continue;
        }
      } else if (c == 0x20) {
        if ((flags & space) != 0) {
          sb.write('　');
          continue;
        }
      } else if ((flags & kana) != 0 && c >= 0xFF61 && c <= 0xFF9D) {
        if (i < cs.length) {
          final m = cs[i];
          if (m == halfDakuten || m == halfHandakuten) {
            final comb = combine(c, m);
            if (comb != 0) {
              sb.writeCharCode(comb);
              i++;
              continue;
            }
          }
        }
        sb.writeCharCode(_fullOfHalf[c - 0xFF61]);
        continue;
      } else if ((flags & kana) != 0 && c == halfDakuten) {
        sb.write('゛');
        continue;
      } else if ((flags & kana) != 0 && c == halfHandakuten) {
        sb.write('゜');
        continue;
      }
      sb.writeCharCode(c);
    }
    return sb.toString();
  }

  /// ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない
  static String hiraganaToKatakana(String s) =>
      String.fromCharCodes(s.codeUnits.map(hiraToKata));

  /// カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
  static String katakanaToHiragana(String s) =>
      String.fromCharCodes(s.codeUnits.map((c) {
        if ((c >= 0x30A1 && c <= 0x30F6) || c == 0x30FD || c == 0x30FE) {
          return c - 0x60;
        }
        return c;
      }));

  /// ひらがな 1 文字をカタカナに（内部用）
  static int hiraToKata(int c) {
    if ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E) {
      return c + 0x60;
    }
    return c;
  }
}
