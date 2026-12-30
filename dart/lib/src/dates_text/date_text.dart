import '../dates_calc/core.dart';
import '../com_error_codes.dart';
import '../dates/error_codes.dart';
import '../dates_calc/error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
///
/// 読み取りの誤りは、読めない形が [DateErrorKind.parse]、形は読めるが存在しない日・元号の期間外・曜日の食い違いが
/// [DateErrorKind.invalid]、範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が [DateErrorKind.range]。
/// 仕様は `説明書_日付の拡充モジュール.md`。関数 id は `dates.text.*`。文字はコードポイント単位で扱い、Unicode の正規化（NFKC）は使わない。
abstract final class DateText {
  // ---- format_range の書式
  /// 2026年4月1日〜2027年3月31日
  static const int rangeSeireki = 0;

  /// 2026年4月1日〜30日（同じ年・月を省く）
  static const int rangeSeirekiShort = 1;

  /// 令和8年4月1日〜令和9年3月31日
  static const int rangeWareki = 2;

  /// 令和8年4月1日〜30日
  static const int rangeWarekiShort = 3;

  // ---- format_year_month の書式
  /// 2026年12月
  static const int ymSeireki = 0;

  /// 令和8年12月
  static const int ymWareki = 1;

  /// R8.12
  static const int ymAbbr = 2;

  /// R08.12
  static const int ymAbbrZero = 3;

  static final List<int> _kPos = '〇一二三四五六七八九'.runes.toList();
  static final List<int> _kUnits = '十百千'.runes.toList();
  static final List<int> _kDigits19 = '一二三四五六七八九'.runes.toList();
  static final int _kSen = '千'.runes.first;
  static final int _kHyaku = '百'.runes.first;
  static final int _kJuu = '十'.runes.first;

  static int _c(String s) => s.runes.first;
  static final int _nen = _c('年');
  static final int _tsuki = _c('月');
  static final int _hi = _c('日');
  static final int _gan = _c('元');
  static final int _youbi = _c('曜');
  static final int _lparen = _c('(');
  static final int _rparen = _c(')');
  static final int _dot = _c('.');
  static final int _slash = _c('/');
  static final int _minus = _c('-');
  static final int _quote = _c('"');

  // ---------------------------------------------------------------- 文字の補助
  static bool _isWs(int c) => c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A || c == 0x3000;

  static bool _isDigit(int c) => c >= 0x30 && c <= 0x39;

  static bool _isKanjiNum(int c) => _kPos.contains(c) || _kUnits.contains(c);

  static bool _startsWith(List<int> s, List<int> p, int at) {
    if (at < 0 || at + p.length > s.length) return false;
    for (var k = 0; k < p.length; k++) {
      if (s[at + k] != p[k]) return false;
    }
    return true;
  }

  static List<int> _lowerAscii(List<int> s) => [for (final c in s) (c >= 65 && c <= 90) ? c + 32 : c];

  /// 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。
  static List<int> _norm(String text) =>
      [for (final c in text.runes) (c >= 0xFF01 && c <= 0xFF5E) ? c - 0xFEE0 : c];

  static List<int> _stripWs(List<int> s) {
    var i = 0, j = s.length;
    while (i < j && _isWs(s[i])) {
      i++;
    }
    while (j > i && _isWs(s[j - 1])) {
      j--;
    }
    return s.sublist(i, j);
  }

  /// 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば null
  static int? _weekdayToken(List<int> tok) {
    final wk = DatesCore.wdKanjiRunes;
    if (tok.length == 1) {
      final i = wk.indexOf(tok[0]);
      if (i >= 0) return i + 1;
    }
    if (tok.length == 3 && tok[1] == _youbi && tok[2] == _hi) {
      final i = wk.indexOf(tok[0]);
      if (i >= 0) return i + 1;
    }
    final low = _lowerAscii(tok);
    for (var i = 0; i < 7; i++) {
      if (_same(low, _lowerAscii(DatesCore.wdEn3[i].runes.toList())) ||
          _same(low, _lowerAscii(DatesCore.wdEn[i].runes.toList()))) {
        return i + 1;
      }
    }
    return null;
  }

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE。
  static List<int> _squeezeWs(List<int> s) {
    final out = <int>[];
    for (var i = 0; i < s.length; i++) {
      final c = s[i];
      if (_isWs(c)) {
        if (i > 0 && i < s.length - 1) {
          final a = s[i - 1];
          var j = i + 1;
          while (j < s.length && _isWs(s[j])) {
            j++;
          }
          final bNum = j >= s.length ? true : (_isDigit(s[j]) || _isKanjiNum(s[j]));
          if ((_isDigit(a) || _isKanjiNum(a)) && bNum) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
        }
        continue;
      }
      out.add(c);
    }
    return out;
  }

  /// 末尾の曜日を取り除く。(残り, ISO の曜日 or null)。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
  /// かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
  static (List<int>, int?) _stripWeekday(List<int> s) {
    if (s.isNotEmpty && s.last == _rparen) {
      final i = s.lastIndexOf(_lparen);
      if (i >= 0) {
        final w = _weekdayToken(s.sublist(i + 1, s.length - 1));
        if (w != null) return (_stripWs(s.sublist(0, i)), w);
      }
    }
    if (s.length >= 3 && s[s.length - 2] == _youbi && s[s.length - 1] == _hi) {
      final k = DatesCore.wdKanjiRunes.indexOf(s[s.length - 3]);
      if (k >= 0) return (_stripWs(s.sublist(0, s.length - 3)), k + 1);
    }
    return (s, null);
  }

  // ---------------------------------------------------------------- 数の読み取り
  /// 値が大きくなりすぎないための上限（これ以上は、どの検査でも範囲外になる）
  static const int _valueCap = 1000000000000;

  /// 漢数字の並びの値と形。読めなければ null。位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない。
  static _Num? _kanjiValue(List<int> tok, int next) {
    if (tok.every(_kPos.contains)) {
      var v = 0;
      for (final c in tok) {
        v = v * 10 + _kPos.indexOf(c);
        if (v > _valueCap) v = _valueCap;
      }
      return _Num(false, v, _Form.pos, tok.length, false, next);
    }
    var pos = 0, total = 0;
    var hasSen = false;
    for (final (unit, mult) in [(_kSen, 1000), (_kHyaku, 100), (_kJuu, 10)]) {
      if (pos + 1 < tok.length && _kDigits19.contains(tok[pos]) && tok[pos + 1] == unit) {
        total += _kPos.indexOf(tok[pos]) * mult;
        pos += 2;
        hasSen = hasSen || unit == _kSen;
      } else if (pos < tok.length && tok[pos] == unit) {
        total += mult;
        pos += 1;
        hasSen = hasSen || unit == _kSen;
      }
    }
    if (pos < tok.length && _kDigits19.contains(tok[pos])) {
      total += _kPos.indexOf(tok[pos]);
      pos += 1;
    }
    if (pos != tok.length) return null;
    return _Num(false, total, _Form.place, 0, hasSen, next);
  }

  /// 数を読む。数でなければ null。漢数字の文法違反は PARSE。
  static _Num? _readNum(List<int> s, int i) {
    if (i >= s.length) return null;
    final c = s[i];
    if (_isDigit(c)) {
      var j = i;
      var v = 0;
      while (j < s.length && _isDigit(s[j])) {
        v = v * 10 + (s[j] - 0x30);
        if (v > _valueCap) v = _valueCap;
        j++;
      }
      return _Num(true, v, _Form.digits, j - i, false, j);
    }
    if (_isKanjiNum(c)) {
      var j = i;
      while (j < s.length && _isKanjiNum(s[j])) {
        j++;
      }
      final r = _kanjiValue(s.sublist(i, j), j);
      if (r == null) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
      return r;
    }
    return null;
  }

  /// 元号の書き出し。(元号, 読んだ長さ) か (null, 0)
  static (EraRow?, int) _readEraPrefix(List<int> s) {
    for (final e in DatesCore.eras) {
      if (_startsWith(s, e.nameRunes, 0)) return (e, 2);
    }
    for (final e in DatesCore.eras) {
      if (s.isNotEmpty && s[0] == e.oneRune) return (e, 1);
    }
    if (s.isNotEmpty) {
      final c = s[0];
      if ((c >= 65 && c <= 90) || (c >= 97 && c <= 122)) {
        final up = c >= 97 ? c - 32 : c;
        for (final e in DatesCore.eras) {
          if (up == e.abbrRune) return (e, 1);
        }
      }
    }
    return (null, 0);
  }

  /// 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE）
  static bool _gregYearOk(_Num t) {
    switch (t.form) {
      case _Form.digits:
        return t.count == 4;
      case _Form.pos:
        return t.count == 4;
      case _Form.place:
        return t.hasSen;
    }
  }

  static int _digitCount(_Num t) => t.form == _Form.digits ? t.count : 0;

  /// 日付（年月日）か年月の書き方を読む。意味の検査はしない。(元号 or null, 年 or 元年を 1, 月, 日 or null)
  static (EraRow?, int, int, int?) _scan(List<int> s, bool withDay) {
    if (withDay && s.length == 8 && DatesCore.isdig(s)) {
      return (null, DatesCore.digVal(s, 0, 4), DatesCore.digVal(s, 4, 6), DatesCore.digVal(s, 6, 8));
    }
    if (!withDay && s.length == 6 && DatesCore.isdig(s)) {
      return (null, DatesCore.digVal(s, 0, 4), DatesCore.digVal(s, 4, 6), null);
    }
    final (era, k) = _readEraPrefix(s);
    var i = k;
    var gan = false;
    final int yv;
    final bool yArabic;
    if (era != null) {
      if (i < s.length && s[i] == _gan) {
        gan = true;
        yv = 1;
        yArabic = false;
        i += 1;
      } else {
        final t = _readNum(s, i);
        if (t == null) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
        if (t.arabic && _digitCount(t) > 3) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
        yArabic = t.arabic;
        yv = t.value;
        i = t.next;
      }
    } else {
      final t = _readNum(s, i);
      if (t == null || !_gregYearOk(t)) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
      yArabic = t.arabic;
      yv = t.value;
      i = t.next;
    }
    if (i >= s.length) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
    final sep = s[i];
    final bool marker;
    if (sep == _nen) {
      marker = true;
    } else if ((sep == _dot || sep == _slash || sep == _minus) && !gan && yArabic) {
      marker = false; // 記号の区切りは半角の数だけ
    } else {
      throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
    }
    i += 1;
    final tm = _readNum(s, i);
    if (tm == null || (tm.arabic && _digitCount(tm) > 2) || (!marker && !tm.arabic)) {
      throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
    }
    final mv = tm.value;
    i = tm.next;
    int? dv;
    if (marker) {
      if (!(i < s.length && s[i] == _tsuki)) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
      i += 1;
      if (withDay) {
        final td = _readNum(s, i);
        if (td == null || (td.arabic && _digitCount(td) > 2)) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
        dv = td.value;
        i = td.next;
        if (!(i < s.length && s[i] == _hi)) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
        i += 1;
      }
    } else if (withDay) {
      if (!(i < s.length && s[i] == sep)) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
      final td = _readNum(s, i + 1);
      if (td == null || !td.arabic || _digitCount(td) > 2) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
      dv = td.value;
      i = td.next;
    }
    if (i != s.length) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
    return (era, yv, mv, dv);
  }

  static int _resolveDate(EraRow? era, int yv, int m, int d) {
    if (era == null) {
      if (m < 1 || m > 12 || d < 1 || d > DatesCore.dim(yv, m)) throw DatesCore.invalid('不正な値です', ComErrorCodes.noSuchDate);
      if (yv < 1 || yv > 9999) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.yearOutOfRange);
      return DatesCore.toOrd(yv, m, d);
    }
    if (yv < 1) throw DatesCore.invalid('不正な値です', DatesErrorCodes.badEraYear);
    final gy = DatesCore.fromOrd(era.start).$1 + yv - 1;
    if (m < 1 || m > 12 || d < 1 || d > DatesCore.dim(gy, m)) throw DatesCore.invalid('不正な値です', ComErrorCodes.noSuchDate);
    final n = DatesCore.toOrd(gy, m, d);
    if (n < DatesCore.warekiMinOrd) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.warekiOutOfRange);
    if (n < era.start || (era.end != null && n > era.end!)) throw DatesCore.invalid('不正な値です', DatesErrorCodes.outsideEra);
    if (n > DatesCore.warekiMaxOrd) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.warekiOutOfRange);
    return n;
  }

  static int _parseDateOrd(String text) {
    final (s0, wd) = _stripWeekday(_stripWs(_norm(text)));
    if (s0.isEmpty) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
    final s = _squeezeWs(s0);
    final (era, yv, m, d) = _scan(s, true);
    final n = _resolveDate(era, yv, m, d!);
    if (wd != null && DatesCore.isoWd(n) != wd) throw DatesCore.invalid('不正な値です', DatesTextErrorCodes.weekdayMismatch); // 曜日が日付と合わない
    return n;
  }

  // ---------------------------------------------------------------- 書く
  static String _fmtEraYear(int ey, bool gan) => (gan && ey == 1) ? '元' : '$ey';

  static final List<List<int>> _tokens = ([
    'yyyy', 'yy', 'mm', 'm', 'dddd', 'ddd', 'dd', 'd', 'ggg', 'gg', 'g', 'ee', 'e', 'E', 'aaaa', 'aaa'
  ].map((t) => t.runes.toList()).toList()
        ..sort((a, b) => b.length.compareTo(a.length)));

  static String _formatDateOrd(int n, String pattern) {
    final p = pattern.runes.toList();
    final (y, m, d) = DatesCore.fromOrd(n);
    final wd = DatesCore.isoWd(n) - 1;
    final out = StringBuffer();
    var i = 0;
    while (i < p.length) {
      final c = p[i];
      if (c == _quote) {
        var j = i + 1;
        while (j < p.length && p[j] != _quote) {
          j++;
        }
        if (j >= p.length) throw DatesCore.invalid('不正な値です', DatesTextErrorCodes.unclosedQuote); // 決め: 閉じていない引用符は INVALID
        out.write(String.fromCharCodes(p.sublist(i + 1, j)));
        i = j + 1;
        continue;
      }
      String? tok;
      for (final t in _tokens) {
        if (_startsWith(p, t, i)) {
          tok = String.fromCharCodes(t);
          i += t.length;
          break;
        }
      }
      if (tok == null) {
        out.writeCharCode(c);
        i += 1;
        continue;
      }
      switch (tok) {
        case 'yyyy':
          out.write(DatesCore.zpad(y, 4));
        case 'yy':
          out.write(DatesCore.zpad(y % 100, 2));
        case 'm':
          out.write('$m');
        case 'mm':
          out.write(DatesCore.zpad(m, 2));
        case 'd':
          out.write('$d');
        case 'dd':
          out.write(DatesCore.zpad(d, 2));
        case 'dddd':
          out.write(DatesCore.wdEn[wd]);
        case 'ddd':
          out.write(DatesCore.wdEn3[wd]);
        case 'aaaa':
          out.write('${String.fromCharCode(DatesCore.wdKanjiRunes[wd])}曜日');
        case 'aaa':
          out.writeCharCode(DatesCore.wdKanjiRunes[wd]);
        default:
          final (e, ey) = DatesCore.eraParts(n);
          switch (tok) {
            case 'ggg':
              out.write(e.name);
            case 'gg':
              out.write(e.one);
            case 'g':
              out.write(e.abbr);
            case 'e':
              out.write('$ey');
            case 'ee':
              out.write(DatesCore.zpad(ey, 2));
            default:
              out.write(_fmtEraYear(ey, true));
          }
      }
    }
    return out.toString();
  }

  static String _formatRangeOrd(int a, int b, int style) {
    if (style < 0 || style > 3) throw DatesCore.invalid('不正な値です', ComErrorCodes.badEnum);
    if (a > b) throw DatesCore.invalid('不正な値です', DatesCalcErrorCodes.endBeforeStart);
    if (style == 0 || style == 1) {
      final (ay, am, ad) = DatesCore.fromOrd(a);
      final (by, bm, bd) = DatesCore.fromOrd(b);
      final left = '$ay年$am月$ad日';
      if (style == 1 && a == b) return left; // 同じ日なら日付 1 つだけ
      final String right;
      if (style == 0 || ay != by) {
        right = '$by年$bm月$bd日';
      } else if (am != bm) {
        right = '$bm月$bd日';
      } else {
        right = '$bd日';
      }
      return '$left〜$right';
    }
    final (ea, eya) = DatesCore.eraParts(a);
    final (eb, eyb) = DatesCore.eraParts(b);
    final (_, am, ad) = DatesCore.fromOrd(a);
    final (_, bm, bd) = DatesCore.fromOrd(b);
    final left = '${ea.name}${_fmtEraYear(eya, true)}年$am月$ad日';
    if (style == 3 && a == b) return left;
    final String right;
    if (style == 2 || ea.index != eb.index || eya != eyb) {
      right = '${eb.name}${_fmtEraYear(eyb, true)}年$bm月$bd日';
    } else if (am != bm) {
      right = '$bm月$bd日';
    } else {
      right = '$bd日';
    }
    return '$left〜$right';
  }

  static String _parseYearMonthText(String text) {
    var s = _squeezeWs(_stripWs(_norm(text)));
    // 決め: `分` `度` はどの書き方の後ろにもつけてよい
    if (s.length > 1 && (s.last == _c('分') || s.last == _c('度'))) s = s.sublist(0, s.length - 1);
    if (s.isEmpty) throw DatesCore.parseError('読み取れません', DatesTextErrorCodes.unreadable);
    final (era, yv, m, _) = _scan(s, false);
    if (m < 1 || m > 12) throw DatesCore.invalid('不正な値です', DatesCalcErrorCodes.badMonth);
    if (era == null) {
      if (yv < 1 || yv > 9999) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.yearOutOfRange);
      return DatesCore.fmtYm(yv, m);
    }
    if (yv < 1) throw DatesCore.invalid('不正な値です', DatesErrorCodes.badEraYear);
    final gy = DatesCore.fromOrd(era.start).$1 + yv - 1;
    final first = DatesCore.toOrd(gy, m, 1), last = DatesCore.toOrd(gy, m, DatesCore.dim(gy, m));
    if (last < DatesCore.warekiMinOrd) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.warekiOutOfRange);
    // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
    if (last < era.start || (era.end != null && first > era.end!)) throw DatesCore.invalid('不正な値です', DatesErrorCodes.outsideEra);
    if (first > DatesCore.warekiMaxOrd) throw DatesCore.rangeError('日付が範囲外です', DatesErrorCodes.warekiOutOfRange);
    return DatesCore.fmtYm(gy, m);
  }

  // ---------------------------------------------------------------- 公開
  /// 西暦・和暦・漢数字・曜日つきの日付を読んで [Ymd] にする。
  static Ymd parseDate(String text) {
    try {
      return _origParseDate(text);
    } catch (lookErr) {
      lookAt(lookErr, DatesTextErrorLook.textParseDate, [text]);
      rethrow;
    }
  }

  static Ymd _origParseDate(String text) => DatesCore.dateOf(_parseDateOrd(text));

  /// Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。
  static String formatDate(Ymd date, String pattern) {
    try {
      return _origFormatDate(date, pattern);
    } catch (lookErr) {
      lookAt(lookErr, DatesTextErrorLook.textFormatDate, [lookDate(date)]);
      rethrow;
    }
  }

  static String _origFormatDate(Ymd date, String pattern) => _formatDateOrd(DatesCore.ordOf(date), pattern);

  /// 期間を文字にする。[from] が後なら INVALID。
  static String formatRange(Ymd from, Ymd to, [int style = 0]) {
    try {
      return _origFormatRange(from, to, style);
    } catch (lookErr) {
      lookAt(lookErr, DatesTextErrorLook.textFormatRange, [lookDate(from), lookDate(to), style]);
      rethrow;
    }
  }

  static String _origFormatRange(Ymd from, Ymd to, [int style = 0]) =>
      _formatRangeOrd(DatesCore.ordOf(from), DatesCore.ordOf(to), style);

  /// 年月を読んで `YYYY-MM` にする。
  static String parseYearMonth(String text) {
    try {
      return _origParseYearMonth(text);
    } catch (lookErr) {
      lookAt(lookErr, DatesTextErrorLook.textParseYearMonth, [text]);
      rethrow;
    }
  }

  static String _origParseYearMonth(String text) => _parseYearMonthText(text);

  /// `YYYY-MM` を文字にする（元号をまたぐ月は月末の日の元号）。
  static String formatYearMonth(String ym, [int style = 0]) {
    try {
      return _origFormatYearMonth(ym, style);
    } catch (lookErr) {
      lookAt(lookErr, DatesTextErrorLook.textFormatYearMonth, [ym, style]);
      rethrow;
    }
  }

  static String _origFormatYearMonth(String ym, [int style = 0]) {
    final (y, m) = DatesCore.parseYm(ym);
    if (style == 0) return '$y年$m月';
    if (style < 1 || style > 3) throw DatesCore.invalid('不正な値です', ComErrorCodes.badEnum);
    final last = DatesCore.toOrd(y, m, DatesCore.dim(y, m)); // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
    final (e, ey) = DatesCore.eraParts(last);
    if (style == 1) return '${e.name}${_fmtEraYear(ey, true)}年$m月';
    if (style == 2) return '${e.abbr}$ey.$m';
    return '${e.abbr}${DatesCore.zpad(ey, 2)}.${DatesCore.zpad(m, 2)}';
  }
}

/// 数の形。digits は半角の桁数、pos は 〇 の並べ書き（文字数）、place は位取り（千があるか）
enum _Form { digits, pos, place }

class _Num {
  final bool arabic;
  final int value;
  final _Form form;

  /// digits・pos のときの桁数・文字数
  final int count;

  /// place のとき、千の位があるか
  final bool hasSen;
  final int next;

  _Num(this.arabic, this.value, this.form, this.count, this.hasSen, this.next);
}
