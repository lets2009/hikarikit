import 'dart:typed_data';

import 'kana.dart';
import 'hikarikit_text_exception.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 口座名義の略語の種類
enum ZenginCategory {
  /// 法人略語（株式会社 → ｶ など）。かっこを付ける
  corp,

  /// 営業所略語（営業所 → ｴｲ など）。かっこを付ける
  office,

  /// 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない
  business,
}

/// 略語表の 1 行
final class ZenginAbbreviation {
  /// 種類
  final ZenginCategory category;

  /// 正式名称（漢字）
  final String name;

  /// 略語（半角カナ）
  final String kana;

  const ZenginAbbreviation._(this.category, this.name, this.kana);
}

/// 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
///
/// 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
/// 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
/// `ext` を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
///
/// - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
/// - 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
/// - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
/// - それ以外の文字（漢字・、 。 , & など）は [HikariKitTextException]。位置は `index` で分かる。
abstract final class Zengin {
  static const String _smallFull = 'ァィゥェォッャュョヮヵヶヰヱ';
  static const String _largeFull = 'アイウエオツヤユヨワカケイエ';
  static const String _smallHalf = 'ｧｨｩｪｫｯｬｭｮ';
  static const String _largeHalf = 'ｱｲｳｴｵﾂﾔﾕﾖ';
  static final List<int> _dashes = 'ーｰ-‐‑–—―−'.runes.toList();
  static final List<int> _smallFullR = _smallFull.runes.toList();
  static final List<int> _largeFullR = _largeFull.runes.toList();

  /// 全銀フォーマット用の半角カナにする
  static String toZengin(String s, {bool ext = false}) {
    try {
      return _origToZengin(s, ext: ext);
    } catch (lookErr) {
      lookAt(lookErr, TextErrorLook.zenginToZengin, [s]);
      rethrow;
    }
  }

  static String _origToZengin(String s, {bool ext = false}) => _convert(s, ext, 0);

  /// 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す
  static Uint8List toZenginBytes(String s, {bool ext = false}) {
    try {
      return _origToZenginBytes(s, ext: ext);
    } catch (lookErr) {
      lookAt(lookErr, TextErrorLook.zenginToZenginBytes, [s]);
      rethrow;
    }
  }

  static Uint8List _origToZenginBytes(String s, {bool ext = false}) {
    final z = toZengin(s, ext: ext);
    final b = Uint8List(z.length);
    for (var i = 0; i < z.length; i++) {
      final c = z.codeUnitAt(i);
      b[i] = c < 0x80 ? c : c - 0xFF61 + 0xA1;
    }
    return b;
  }

  static String _convert(String s, bool ext, int offset) {
    final sb = StringBuffer();
    var idx = 0;
    for (var c in s.runes) {
      final at = offset + idx;
      idx++;
      if (c >= 0xFF01 && c <= 0xFF5E) {
        c -= 0xFEE0;
      } else if (c == 0x3000) {
        c = 0x20;
      }
      if (c >= 0x61 && c <= 0x7A) c -= 0x20;
      if (c < 0x10000) c = Kana.hiraToKata(c);
      if (_dashes.contains(c)) {
        sb.write('-');
        continue;
      }
      if (c == 0x30FB || c == 0xFF65) {
        sb.write('.');
        continue;
      }
      if (c == 0x5C || c == 0xA5 || c == 0xFFE5) {
        if (!ext) throw _invalid(at, c, TextErrorCodes.charNotZengin);
        sb.write('\\');
        continue;
      }
      if (c == 0x300C) {
        c = 0xFF62;
      } else if (c == 0x300D) {
        c = 0xFF63;
      }
      // 全角カナ: 大きい字にしてから半角へ
      String seq;
      if (c == 0x30F8) {
        seq = 'ｲﾞ'; // ヸ
      } else if (c == 0x30F9) {
        seq = 'ｴﾞ'; // ヹ
      } else {
        final k = c < 0x10000 ? _smallFullR.indexOf(c) : -1;
        if (k >= 0) c = _largeFullR[k];
        final h = c < 0x10000 ? Kana.halfKana(c) : null;
        seq = h ?? String.fromCharCode(c);
      }
      for (final xu in seq.codeUnits) {
        var x = xu;
        final k = _smallHalf.codeUnits.indexOf(x);
        if (k >= 0) x = _largeHalf.codeUnitAt(k);
        if (!_allowed(x, ext)) throw _invalid(at, c, TextErrorCodes.charNotZengin);
        sb.writeCharCode(x);
      }
    }
    return sb.toString();
  }

  static bool _allowed(int x, bool ext) {
    if ((x >= 0x30 && x <= 0x39) || (x >= 0x41 && x <= 0x5A)) return true;
    if (x == 0x20 || x == 0x28 || x == 0x29 || x == 0x2D || x == 0x2E) {
      return true;
    }
    if (x >= 0xFF66 && x <= 0xFF9F && x != 0xFF70) {
      return true; // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
    }
    return ext && (x == 0x5C || x == 0x2F || x == 0xFF62 || x == 0xFF63);
  }

  static HikariKitTextException _invalid(int index, int c, [String? errorCode]) => HikariKitTextException(
      index,
      '全銀フォーマットで使えない文字です: 位置 $index 「${String.fromCharCode(c)}」',
      errorCode);

  // ---- 口座名義の略語 --------------------------------------------------

  static const List<List<String>> _table = [
    ['C', '株式会社', 'カ'], ['C', '有限会社', 'ユ'], ['C', '合名会社', 'メ'],
    ['C', '合資会社', 'シ'], ['C', '合同会社', 'ド'], ['C', '医療法人', 'イ'],
    ['C', '医療法人社団', 'イ'], ['C', '医療法人財団', 'イ'],
    ['C', '社会医療法人', 'イ'], ['C', '財団法人', 'ザイ'],
    ['C', '一般財団法人', 'ザイ'], ['C', '公益財団法人', 'ザイ'],
    ['C', '社団法人', 'シヤ'], ['C', '一般社団法人', 'シヤ'],
    ['C', '公益社団法人', 'シヤ'], ['C', '宗教法人', 'シユウ'],
    ['C', '学校法人', 'ガク'], ['C', '社会福祉法人', 'フク'],
    ['C', '更生保護法人', 'ホゴ'], ['C', '相互会社', 'ソ'],
    ['C', '特定非営利活動法人', 'トクヒ'], ['C', '独立行政法人', 'ドク'],
    ['C', '地方独立行政法人', 'チドク'], ['C', '中期目標管理法人', 'モク'],
    ['C', '国立研究開発法人', 'ケン'], ['C', '行政執行法人', 'シツ'],
    ['C', '弁護士法人', 'ベン'], ['C', '有限責任中間法人', 'チユウ'],
    ['C', '無限責任中間法人', 'チユウ'], ['C', '行政書士法人', 'ギヨ'],
    ['C', '司法書士法人', 'シホウ'], ['C', '税理士法人', 'ゼイ'],
    ['C', '国立大学法人', 'ダイ'], ['C', '公立大学法人', 'ダイ'],
    ['C', '農事組合法人', 'ノウ'], ['C', '管理組合法人', 'カンリ'],
    ['C', '社会保険労務士法人', 'ロウム'],
    ['O', '営業所', 'エイ'], ['O', '出張所', 'シユツ'],
    ['B', '連合会', 'レン'], ['B', '共済組合', 'キヨウサイ'],
    ['B', '協同組合', 'キヨウクミ'], ['B', '生命保険', 'セイメイ'],
    ['B', '海上火災保険', 'カイジヨウ'], ['B', '火災海上保険', 'カサイ'],
    ['B', '健康保険組合', 'ケンポ'], ['B', '国民健康保険組合', 'コクホ'],
    ['B', '国民健康保険団体連合会', 'コクホレン'],
    ['B', '社会保険診療報酬支払基金', 'シヤホ'], ['B', '厚生年金基金', 'コウネン'],
    ['B', '従業員組合', 'ジユウクミ'], ['B', '労働組合', 'ロウクミ'],
    ['B', '生活協同組合', 'セイキヨウ'], ['B', '食糧販売協同組合', 'シヨクハンキヨウ'],
    ['B', '国家公務員共済組合連合会', 'コクキヨウレン'],
    ['B', '農業協同組合連合会', 'ノウキヨウレン'],
    ['B', '経済農業協同組合連合会', 'ケイザイレン'],
    ['B', '共済農業協同組合連合会', 'キヨウサイレン'],
    ['B', '漁業協同組合', 'ギヨキヨウ'], ['B', '漁業協同組合連合会', 'ギヨレン'],
    ['B', '公共職業安定所', 'シヨクアン'], ['B', '社会福祉協議会', 'シヤキヨウ'],
    ['B', '特別養護老人ホーム', 'トクヨウ'], ['B', '有限責任事業組合', 'ユウクミ'],
  ];

  static final List<ZenginAbbreviation> _abbreviations = List.unmodifiable([
    for (final r in _table)
      ZenginAbbreviation._(
          r[0] == 'C'
              ? ZenginCategory.corp
              : r[0] == 'O'
                  ? ZenginCategory.office
                  : ZenginCategory.business,
          r[1],
          _convert(r[2], false, 0)),
  ]);

  /// 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）。同じ長さは表の順
  static final List<ZenginAbbreviation> _byLength = () {
    final idx = List<int>.generate(_abbreviations.length, (i) => i);
    idx.sort((a, b) {
      final d = _abbreviations[b].name.length - _abbreviations[a].name.length;
      return d != 0 ? d : a - b;
    });
    return List<ZenginAbbreviation>.unmodifiable(
        idx.map((i) => _abbreviations[i]));
  }();

  /// 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）
  static List<ZenginAbbreviation> get abbreviations => _abbreviations;

  /// 正式名称（漢字）から略語を探す。無ければ null
  static ZenginAbbreviation? findAbbreviation(String name) {
    for (final a in _abbreviations) {
      if (a.name == name) return a;
    }
    return null;
  }

  static bool _isSpace(int c) => c == 0x20 || c == 0x3000;

  /// 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
  ///
  /// ```text
  /// 株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
  /// ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
  /// ```
  ///
  /// 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
  /// 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら [HikariKitTextException]。
  /// 漢字の名称（商事 など）が残っていても [HikariKitTextException]（名称部分はカナで渡す）。
  static String accountName(String s, {bool ext = false}) {
    try {
      return _origAccountName(s, ext: ext);
    } catch (lookErr) {
      lookAt(lookErr, TextErrorLook.zenginAccountName, [s]);
      rethrow;
    }
  }

  static String _origAccountName(String s, {bool ext = false}) {
    final cps = s.runes.toList();
    var start = 0;
    var end = cps.length;
    while (start < end && _isSpace(cps[start])) {
      start++;
    }
    while (end > start && _isSpace(cps[end - 1])) {
      end--;
    }
    final out = StringBuffer();
    final used = <ZenginCategory>{};
    var bufStart = start;
    var afterAbbrev = false;
    var i = start;
    while (i < end) {
      ZenginAbbreviation? hit;
      for (final a in _byLength) {
        if (_matches(cps, i, end, a.name)) {
          hit = a;
          break;
        }
      }
      if (hit == null) {
        i++;
        continue;
      }
      if (!used.add(hit.category)) {
        throw HikariKitTextException(i, '同じ種類の略語が 2 回あります: 位置 $i 「${hit.name}」', TextErrorCodes.duplicateAbbreviation);
      }
      _appendText(out, cps, bufStart, i, afterAbbrev, true, ext);
      final len = hit.name.runes.length;
      final head = i == start;
      final tail = i + len == end;
      if (hit.category == ZenginCategory.business) {
        out.write(hit.kana);
      } else if (head) {
        out
          ..write(hit.kana)
          ..write(')');
      } else if (tail) {
        out
          ..write('(')
          ..write(hit.kana);
      } else {
        out
          ..write('(')
          ..write(hit.kana)
          ..write(')');
      }
      i += len;
      bufStart = i;
      afterAbbrev = true;
    }
    _appendText(out, cps, bufStart, end, afterAbbrev, false, ext);
    return out.toString();
  }

  static bool _matches(List<int> cps, int at, int end, String word) {
    final w = word.runes.toList();
    if (at + w.length > end) return false;
    for (var k = 0; k < w.length; k++) {
      if (cps[at + k] != w[k]) return false;
    }
    return true;
  }

  /// cps[from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
  static void _appendText(StringBuffer out, List<int> cps, int from, int to,
      bool afterAbbrev, bool beforeAbbrev, bool ext) {
    if (afterAbbrev) {
      while (from < to && _isSpace(cps[from])) {
        from++;
      }
    }
    if (beforeAbbrev) {
      while (to > from && _isSpace(cps[to - 1])) {
        to--;
      }
    }
    out.write(_convert(String.fromCharCodes(cps.sublist(from, to)), ext, from));
  }
}
