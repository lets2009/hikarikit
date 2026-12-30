import 'company_parts.dart';
import 'nayose_tables.dart';
import 'hikarikit_nayose_exception.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
///
/// 表（幅・互換・旧字体・法人格・カナ）は nayose_tables.dart に埋め込んである。
/// 文字は Unicode の符号位置（rune）で扱うので、𠮷 のような 4 バイトの文字も 1 文字。
/// 本体で dart:io は使わず、Web（dart2js）でも同じ結果になる。
class Nayose {
  Nayose._(); // インスタンスを作らせないための private コンストラクタ // coverage:ignore-line

  /// 英数字・記号は半角、カナは全角にそろえる
  static const int width = 1;

  /// 囲み文字・単位記号・互換漢字などを分解する
  static const int compat = 2;

  /// 旧字体・異体字を標準の字にする
  static const int kanji = 4;

  /// 空白を取り除く
  static const int space = 8;

  /// 英字を大文字にそろえる（Dart では `case` が予約語なので letterCase）
  static const int letterCase = 16;

  /// ハイフン・長音・ダッシュの類を 1 種類にそろえる
  static const int hyphen = 32;

  /// 中黒・読点・括弧などの区切り記号を取り除く
  static const int symbol = 64;

  /// カナのゆれを吸収する
  static const int kanaLoose = 128;

  /// width | compat | kanji | space | letterCase | hyphen
  static const int standard = 63;

  /// 全部
  static const int loose = 255;

  /// corpMode：法人格はそのまま
  static const int corpKeep = 0;

  /// corpMode：法人格を取り除く
  static const int corpRemove = 1;

  /// corpMode：法人格を正式名に統一する
  static const int corpUnify = 2;

  // ------------------------------------------------------------ 部品

  static void _checkFlags(int flags) {
    if (flags < 0 || flags > 255) {
      throw HikariKitNayoseException('flags は 0〜255', NayoseErrorCodes.badFlags);
    }
  }

  static String _str(List<int> cps) => String.fromCharCodes(cps);

  static bool _isKana(int c) =>
      (c >= 0x3041 && c <= 0x3096) ||
      (c >= 0x309D && c <= 0x309F) ||
      (c >= 0x30A1 && c <= 0x30FA) ||
      (c >= 0x30FC && c <= 0x30FF) ||
      (c >= 0x31F0 && c <= 0x31FF) ||
      (c >= 0xFF66 && c <= 0xFF9F);

  static bool _isKanji(int c) =>
      (c >= 0x3400 && c <= 0x4DBF) ||
      (c >= 0x4E00 && c <= 0x9FFF) ||
      (c >= 0xF900 && c <= 0xFAFF) ||
      (c >= 0x20000 && c <= 0x2FA1F) ||
      c == 0x3005;

  // ------------------------------------------------------------ 表

  static final _Tables _t = _Tables._load();

  // ------------------------------------------------------------ normalize_text

  static List<int> _compat(List<int> input) {
    final out = <int>[];
    for (final c in input) {
      final to = _t.compat[c];
      if (to != null) {
        out.addAll(to);
      } else {
        out.add(c);
      }
    }
    return out;
  }

  static List<int> _width(List<int> input) {
    final out = <int>[];
    for (final c in input) {
      final w = _t.wide[c];
      if (w != null) {
        out.add(w);
        continue;
      }
      final m = _t.narrow[c];
      if (m == null) {
        out.add(c);
        continue;
      }
      if (c == 0xFF9E || c == 0xFF9F) {
        final mark = c == 0xFF9E ? 0x3099 : 0x309A;
        if (out.isNotEmpty) {
          final comp = _t.compose[out.last * 0x10000 + mark];
          if (comp != null) {
            out[out.length - 1] = comp;
            continue;
          }
        }
      }
      out.add(m);
    }
    return out;
  }

  static List<int> _kanji(List<int> input) =>
      [for (final c in input) _t.kanji[c] ?? c];

  static List<int> _hyphen(List<int> input) {
    final out = <int>[];
    for (final c in input) {
      if (_t.hyphens.contains(c)) {
        out.add(out.isNotEmpty && _isKana(out.last) ? 0x30FC : 0x2D);
      } else {
        out.add(c);
      }
    }
    return out;
  }

  static int _looseOne(int c) {
    final hira = (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E;
    if (hira) c += 0x60;
    c = _t.kanaFirst[c] ?? c;
    c = _t.kanaSmall[c] ?? c;
    c = _t.kanaVoice[c] ?? c;
    if (hira) c -= 0x60;
    return c;
  }

  static List<int> _loose(List<int> input) {
    final out = <int>[];
    for (final c in input) {
      if (c == 0x30FC || (c >= 0x3099 && c <= 0x309C)) continue;
      out.add(_looseOne(c));
    }
    return out;
  }

  static List<int> _upper(List<int> input) => [
        for (final c in input)
          ((c >= 0x61 && c <= 0x7A) || (c >= 0xFF41 && c <= 0xFF5A))
              ? c - 0x20
              : c
      ];

  static List<int> _remove(List<int> input, Set<int> set) => [
        for (final c in input)
          if (!set.contains(c)) c
      ];

  static List<int> _normalizeCps(List<int> cps, int flags) {
    if ((flags & compat) != 0) cps = _compat(cps);
    if ((flags & width) != 0) cps = _width(cps);
    if ((flags & kanji) != 0) cps = _kanji(cps);
    if ((flags & hyphen) != 0) cps = _hyphen(cps);
    if ((flags & kanaLoose) != 0) cps = _loose(cps);
    if ((flags & symbol) != 0) cps = _remove(cps, _t.symbols);
    if ((flags & space) != 0) cps = _remove(cps, _t.spaces);
    if ((flags & letterCase) != 0) cps = _upper(cps);
    return cps;
  }

  /// 汎用のそろえ。順番は compat → width → kanji → hyphen → kanaLoose → symbol → space → letterCase。
  ///
  /// flags が 0〜255 でないときは [HikariKitNayoseException]。
  static String normalizeText(String s, int flags) {
    try {
      return _origNormalizeText(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, NayoseErrorLook.nayoseNormalizeText, [null, flags]);
      rethrow;
    }
  }

  static String _origNormalizeText(String s, int flags) {
    _checkFlags(flags);
    return _str(_normalizeCps(s.runes.toList(), flags));
  }

  /// 旧字体・異体字を標準の字に置き換えるだけ
  static String standardKanji(String s) => _str(_kanji(s.runes.toList()));

  static List<int> _trim(List<int> input) {
    var a = 0;
    var b = input.length;
    while (a < b && _t.spaces.contains(input[a])) {
      a++;
    }
    while (b > a && _t.spaces.contains(input[b - 1])) {
      b--;
    }
    return input.sublist(a, b);
  }

  // ------------------------------------------------------------ 会社・法人

  static bool _startsWith(List<int> s, List<int> p) {
    if (p.length > s.length) return false;
    for (var i = 0; i < p.length; i++) {
      if (s[i] != p[i]) return false;
    }
    return true;
  }

  static bool _endsWith(List<int> s, List<int> p) {
    if (p.length > s.length) return false;
    final off = s.length - p.length;
    for (var i = 0; i < p.length; i++) {
      if (s[off + i] != p[i]) return false;
    }
    return true;
  }

  /// 法人格の種類・位置・本体を返す。本体は compat・width・kanji をかけ、前後の空白を取り除いた形。
  static CompanyParts companyParts(String s) {
    final d = _trim(_normalizeCps(s.runes.toList(), compat | width | kanji));
    var bestLen = -1;
    var bestId = 0;
    for (final v in _t.corpVariants) {
      if ((v.pos == 0x41 || v.pos == 0x46) && _startsWith(d, v.text)) {
        if (v.text.length > bestLen ||
            (v.text.length == bestLen && v.id < bestId)) {
          bestLen = v.text.length;
          bestId = v.id;
        }
      }
    }
    if (bestLen >= 0) {
      return CompanyParts(
          bestId, CompanyParts.positionFront, _str(_trim(d.sublist(bestLen))));
    }
    for (final v in _t.corpVariants) {
      if ((v.pos == 0x41 || v.pos == 0x42) && _endsWith(d, v.text)) {
        if (v.text.length > bestLen ||
            (v.text.length == bestLen && v.id < bestId)) {
          bestLen = v.text.length;
          bestId = v.id;
        }
      }
    }
    if (bestLen >= 0) {
      return CompanyParts(bestId, CompanyParts.positionBack,
          _str(_trim(d.sublist(0, d.length - bestLen))));
    }
    return CompanyParts(0, CompanyParts.positionNone, _str(d));
  }

  /// 会社・法人名のそろえ。corpMode が 1・2 のときは、法人格の検出のために先に
  /// compat・width・kanji をかける（flags に含まれていなくても本体に反映される）。
  ///
  /// corpMode: 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）。
  /// flags・corpMode が範囲外のときは [HikariKitNayoseException]。
  static String normalizeCompany(String s, int flags, int corpMode) {
    try {
      return _origNormalizeCompany(s, flags, corpMode);
    } catch (lookErr) {
      lookAt(lookErr, NayoseErrorLook.nayoseNormalizeCompany, [null, flags, corpMode]);
      rethrow;
    }
  }

  static String _origNormalizeCompany(String s, int flags, int corpMode) {
    _checkFlags(flags);
    if (corpMode < 0 || corpMode > 2) {
      throw HikariKitNayoseException('corp_mode は 0〜2', ComErrorCodes.badEnum);
    }
    if (corpMode == corpKeep) return normalizeText(s, flags);
    final p = companyParts(s);
    var body = p.body;
    if (corpMode == corpUnify && p.type != 0) {
      final formal = _str(_t.corpFormal[p.type]!);
      body = p.position == CompanyParts.positionFront
          ? formal + body
          : body + formal;
    }
    return normalizeText(body, flags);
  }

  // ------------------------------------------------------------ 個人・カナ・住所

  /// 個人の氏名のそろえ。前後の空白を取り除いてから [normalizeText]。
  static String normalizePerson(String s, int flags) {
    try {
      return _origNormalizePerson(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, NayoseErrorLook.nayoseNormalizePerson, [null, flags]);
      rethrow;
    }
  }

  static String _origNormalizePerson(String s, int flags) {
    _checkFlags(flags);
    return _str(_normalizeCps(_trim(s.runes.toList()), flags));
  }

  /// 読みのカナのそろえ。ひらがな→カタカナを行い、width を必ず付けて [normalizeText]。
  static String normalizeKana(String s, int flags) {
    try {
      return _origNormalizeKana(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, NayoseErrorLook.nayoseNormalizeKana, [null, flags]);
      rethrow;
    }
  }

  static String _origNormalizeKana(String s, int flags) {
    _checkFlags(flags);
    final cps = s.runes.toList();
    for (var i = 0; i < cps.length; i++) {
      final c = cps[i];
      if ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E) {
        cps[i] = c + 0x60;
      }
    }
    return _str(_normalizeCps(cps, flags | width));
  }

  static const String _kNum = '〇一二三四五六七八九十百千';

  static bool _isKNum(int c) => c < 0x10000 && _kNum.runes.contains(c);

  static bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

  /// t の i 番目から文字列 lit（BMP のみ）が続くか
  static bool _has(List<int> t, int i, String lit) {
    final l = lit.codeUnits;
    if (i + l.length > t.length) return false;
    for (var k = 0; k < l.length; k++) {
      if (t[i + k] != l[k]) return false;
    }
    return true;
  }

  static int _kdigit(int c) => '〇一二三四五六七八九'.runes.toList().indexOf(c);

  static int _kunit(int c) => c == 0x5341
      ? 10
      : c == 0x767E
          ? 100
          : c == 0x5343
              ? 1000
              : 0;

  /// 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ null。
  static String? _kanjiNumber(List<int> t, int from, int to) {
    var pos = false;
    for (var i = from; i < to; i++) {
      if (_kunit(t[i]) != 0) pos = true;
    }
    if (!pos) {
      final sb = StringBuffer();
      for (var i = from; i < to; i++) {
        sb.write(_kdigit(t[i]));
      }
      return sb.toString();
    }
    var total = 0;
    var cur = -1;
    var last = 10000;
    for (var i = from; i < to; i++) {
      final c = t[i];
      final u = _kunit(c);
      if (u == 0) {
        if (cur != -1) return null;
        cur = _kdigit(c);
      } else {
        if (u >= last) return null;
        total += (cur == -1 ? 1 : cur) * u;
        cur = -1;
        last = u;
      }
    }
    if (cur != -1) total += cur;
    return total.toString();
  }

  static bool _afterHyphen(List<int> out) {
    var k = out.length;
    while (k > 0 && _isDigit(out[k - 1])) {
      k--;
    }
    return k > 0 && out[k - 1] == 0x2D;
  }

  static bool _isNoChar(int c) =>
      c == 0x306E || c == 0x30CE || c == 0x4E4B; // の ノ 之

  static List<int> _addressRules(List<int> t) {
    // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
    var out = <int>[];
    var i = 0;
    while (i < t.length) {
      if (_isKNum(t[i])) {
        var j = i;
        while (j < t.length && _isKNum(t[j])) {
          j++;
        }
        String? conv;
        final n = out.length;
        final afterNo = n >= 2 &&
            _isNoChar(out[n - 1]) &&
            (out[n - 2] == 0x756A || // 番
                (n >= 3 &&
                    out[n - 3] == 0x4E01 &&
                    out[n - 2] == 0x76EE) || // 丁目
                (n >= 3 && out[n - 3] == 0x756A && out[n - 2] == 0x5730)); // 番地
        if (afterNo) {
          conv = _kanjiNumber(t, i, j);
        } else if (_has(t, j, '丁目') ||
            _has(t, j, '番地') ||
            _has(t, j, '号') ||
            _has(t, j, '階')) {
          conv = _kanjiNumber(t, i, j);
        } else if (_has(t, j, '番') && !(j - i == 1 && t[i] == 0x5341)) {
          if (j + 1 < t.length && (_isDigit(t[j + 1]) || _isKNum(t[j + 1]))) {
            conv = _kanjiNumber(t, i, j);
          }
        }
        if (conv != null) {
          out.addAll(conv.codeUnits);
        } else {
          for (var k = i; k < j; k++) {
            out.add(t[k]);
          }
        }
        i = j;
      } else {
        out.add(t[i]);
        i++;
      }
    }
    t = out;
    // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
    out = <int>[];
    i = 0;
    while (i < t.length) {
      final c = t[i];
      if (i > 0 && _isDigit(t[i - 1])) {
        String? unit;
        if (_has(t, i, '丁目')) {
          unit = '丁目';
        } else if (_has(t, i, '番地')) {
          unit = '番地';
        } else if (_has(t, i, '番')) {
          unit = '番';
        }
        if (unit != null) {
          final k = i + unit.length;
          if (k < t.length && _isDigit(t[k])) {
            out.add(0x2D);
            i = k;
            continue;
          }
          if (k + 1 < t.length && _isNoChar(t[k]) && _isDigit(t[k + 1])) {
            out.add(0x2D);
            i = k + 1;
            continue;
          }
        }
        if (_isNoChar(c) && i + 1 < t.length && _isDigit(t[i + 1])) {
          out.add(0x2D);
          i++;
          continue;
        }
        if (c == 0x53F7 &&
            (i + 1 == t.length || (t[i + 1] != 0x5BA4 && _afterHyphen(out)))) {
          i++; // 号（室が続かないとき）
          continue;
        }
      }
      out.add(c);
      i++;
    }
    t = out;
    // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
    out = <int>[];
    for (i = 0; i < t.length; i++) {
      final c = t[i];
      final prevK = i > 0 && _isKanji(t[i - 1]);
      final nextK = i + 1 < t.length && _isKanji(t[i + 1]);
      if (c == 0x30F6 || c == 0x3096) {
        out.add(0x30B1); // ヶ ゖ → ケ
      } else if (c == 0x304C && prevK && nextK) {
        out.add(0x30B1); // が → ケ
      } else if (_isNoChar(c) && prevK && nextK) {
        out.add(0x30CE); // ノ
      } else {
        out.add(c);
      }
    }
    return out;
  }

  /// 住所のそろえ。compat・width・hyphen を必ず付けて [normalizeText] し、
  /// 漢数字・丁目番地号・ヶ・ノ をそろえる。
  static String normalizeAddress(String s, int flags) {
    try {
      return _origNormalizeAddress(s, flags);
    } catch (lookErr) {
      lookAt(lookErr, NayoseErrorLook.nayoseNormalizeAddress, [null, flags]);
      rethrow;
    }
  }

  static String _origNormalizeAddress(String s, int flags) {
    _checkFlags(flags);
    return _str(_addressRules(
        _normalizeCps(s.runes.toList(), flags | width | compat | hyphen)));
  }
}

/// 法人格の検出に使う 1 つの形（pos: 0x41 'A' 前後どちらも、0x46 'F' 前だけ、0x42 'B' 後ろだけ）
class _CorpVariant {
  final List<int> text;
  final int id;
  final int pos;
  _CorpVariant(this.text, this.id, this.pos);
}

/// 埋め込みの表を読んだ結果
class _Tables {
  final Map<int, List<int>> compat = {};
  final Map<int, int> wide = {};
  final Map<int, int> narrow = {};
  final Map<int, int> compose = {};
  final Map<int, int> kanji = {};
  final Map<int, int> kanaFirst = {};
  final Map<int, int> kanaSmall = {};
  final Map<int, int> kanaVoice = {};
  final Set<int> symbols = {};
  final Set<int> hyphens = {};
  final Set<int> spaces = {};
  final List<_CorpVariant> corpVariants = [];
  final Map<int, List<int>> corpFormal = {};

  _Tables._();

  static List<int> _hexList(String s) => s.isEmpty
      ? <int>[]
      : [for (final p in s.split(' ')) int.parse(p, radix: 16)];

  static List<int> _wrap(int before, List<int> mid, int after) =>
      [if (before >= 0) before, ...mid, if (after >= 0) after];

  static Iterable<List<String>> _rows(List<String> chunks) sync* {
    for (final chunk in chunks) {
      for (final line in chunk.split('\n')) {
        if (line.isEmpty) continue;
        yield line.split(';');
      }
    }
  }

  factory _Tables._load() {
    final t = _Tables._();
    for (final f in _rows(nayoseCompatTable)) {
      final cp = int.parse(f[0], radix: 16);
      final to = _hexList(f[2]);
      switch (f[1]) {
        case 'wide':
          t.wide[cp] = to[0];
        case 'narrow':
          t.narrow[cp] = to[0];
        case 'compose':
          t.compose[to[0] * 0x10000 + to[1]] = cp;
        default:
          t.compat[cp] = to;
      }
    }
    for (final f in _rows(nayoseKanjiTable)) {
      t.kanji[int.parse(f[0], radix: 16)] = int.parse(f[1], radix: 16);
    }
    for (final f in _rows(nayoseKanaTable)) {
      final m = f[0] == 'first'
          ? t.kanaFirst
          : f[0] == 'small'
              ? t.kanaSmall
              : t.kanaVoice;
      m[int.parse(f[1], radix: 16)] = int.parse(f[2], radix: 16);
    }
    final raw = <_CorpVariant>[];
    for (final f in _rows(nayoseCorpTable)) {
      // 空の列も保つため、区切りで分けた結果をそのまま使う（末尾の空は split が残す）
      final id = int.parse(f[0]);
      final formal = _hexList(f[1]);
      t.corpFormal[id] = formal;
      final shorts = f.length > 2 ? f[2] : '';
      final zengin = f.length > 3 ? f[3] : '';
      raw.add(_CorpVariant(formal, id, 0x41));
      if (shorts.isNotEmpty) {
        for (final sh in shorts.split('|')) {
          raw.add(_CorpVariant(_wrap(0x28, _hexList(sh), 0x29), id, 0x41));
        }
      }
      if (zengin.isNotEmpty) {
        final z = _hexList(zengin);
        raw.add(_CorpVariant(_wrap(-1, z, 0x29), id, 0x46));
        raw.add(_CorpVariant(_wrap(0x28, z, -1), id, 0x42));
      }
    }
    // 検出に使う形（compat | width | kanji をかけたもの）。幅・互換の表を先に読み終えてから行う
    for (final v in raw) {
      t.corpVariants
          .add(_CorpVariant(t._normalizeForCorp(v.text), v.id, v.pos));
    }
    for (final c in '・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》'.runes) {
      t.symbols.add(c);
    }
    t.hyphens.addAll(const [
      0x2D,
      0x2010,
      0x2011,
      0x2012,
      0x2013,
      0x2014,
      0x2015,
      0x2212,
      0xFF0D,
      0x30FC,
      0xFF70,
      0x2500,
      0x2501,
      0xFE58,
      0xFE63
    ]);
    t.spaces.addAll(const [
      0x09,
      0x0A,
      0x0B,
      0x0C,
      0x0D,
      0x20,
      0xA0,
      0x1680,
      0x2028,
      0x2029,
      0x202F,
      0x205F,
      0x3000
    ]);
    for (var c = 0x2000; c <= 0x200A; c++) {
      t.spaces.add(c);
    }
    return t;
  }

  /// compat → width → kanji（法人格の表の形を、検出のときの入力と同じ形にそろえる）
  List<int> _normalizeForCorp(List<int> input) {
    final a = <int>[];
    for (final c in input) {
      final to = compat[c];
      if (to != null) {
        a.addAll(to);
      } else {
        a.add(c);
      }
    }
    final b = <int>[];
    for (final c in a) {
      final w = wide[c];
      if (w != null) {
        b.add(w);
        continue;
      }
      final m = narrow[c];
      if (m == null) {
        b.add(c);
        continue;
      }
      if (c == 0xFF9E || c == 0xFF9F) {
        final mark = c == 0xFF9E ? 0x3099 : 0x309A;
        if (b.isNotEmpty) {
          final comp = compose[b.last * 0x10000 + mark];
          if (comp != null) {
            b[b.length - 1] = comp;
            continue;
          }
        }
      }
      b.add(m);
    }
    return [for (final c in b) kanji[c] ?? c];
  }
}
