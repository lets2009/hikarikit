"""日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。

読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は ``docs/dates-ext.md``。
"""

from ..dates_calc._core import (
    ERAS, WAREKI_MAX_ORD, WAREKI_MIN_ORD, WD_EN, WD_EN3, WD_KANJI, date_of, dim, era_parts, fmt_ym, from_ord,
    invalid, isdig, iso_wd, ord_of, parse_error, parse_ym, range_error, to_ord)

from .. import com_error_codes as com
from ..dates import error_codes as dec
from ..dates_calc import error_codes as cec
from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

_WS = " \t\r\n　"


def _norm(text):
    """全角の記号・英数（U+FF01〜U+FF5E）を半角にする。"""
    out = []
    for c in text:
        o = ord(c)
        if 0xFF01 <= o <= 0xFF5E:
            c = chr(o - 0xFEE0)
        out.append(c)
    return "".join(out)


def _strip_ws(s):
    i, j = 0, len(s)
    while i < j and s[i] in _WS:
        i += 1
    while j > i and s[j - 1] in _WS:
        j -= 1
    return s[i:j]


def _weekday_token(tok):
    """曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば None"""
    if len(tok) == 1 and tok in WD_KANJI:
        return WD_KANJI.index(tok) + 1
    if len(tok) == 3 and tok[0] in WD_KANJI and tok[1:] == "曜日":
        return WD_KANJI.index(tok[0]) + 1
    low = tok.lower()
    for i in range(7):
        if low == WD_EN3[i].lower() or low == WD_EN[i].lower():
            return i + 1
    return None


def _squeeze_ws(s):
    """語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば !PARSE。"""
    out = []
    for i, c in enumerate(s):
        if c in _WS:
            # 呼び出し側が前後の空白を取り除いてあるので、i は必ず途中
            a = s[i - 1]
            j = i + 1
            while j < len(s) and s[j] in _WS:
                j += 1
            b = s[j] if j < len(s) else ""
            if (("0" <= a <= "9") or a in _KALL) and (("0" <= b <= "9") or b in _KALL):
                raise parse_error("読み取れません", ec.UNREADABLE)
            continue
        out.append(c)
    return "".join(out)


def _strip_weekday(s):
    """末尾の曜日を取り除く。(残り, ISO の曜日 or None)。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
    かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。"""
    if s.endswith(")"):
        i = s.rfind("(")
        if i >= 0:
            w = _weekday_token(s[i + 1:-1])
            if w is not None:
                return _strip_ws(s[:i]), w
    if len(s) >= 3 and s.endswith("曜日") and s[-3] in WD_KANJI:
        return _strip_ws(s[:-3]), WD_KANJI.index(s[-3]) + 1
    return s, None


_KPOS = "〇一二三四五六七八九"
_KALL = _KPOS + "十百千"


def _kanji_value(tok):
    """漢数字の並びの値。(値, 形) 形は ('pos', 文字数) か ('place', 千があるか)。読めなければ None。
    位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない。"""
    if all(c in _KPOS for c in tok):
        v = 0
        for c in tok:
            v = v * 10 + _KPOS.index(c)
        return v, ("pos", len(tok))
    pos, total, has_sen = 0, 0, False
    for unit, mult in (("千", 1000), ("百", 100), ("十", 10)):
        if pos + 1 < len(tok) and tok[pos] in "一二三四五六七八九" and tok[pos + 1] == unit:
            total += (_KPOS.index(tok[pos])) * mult
            pos += 2
            has_sen = has_sen or unit == "千"
        elif pos < len(tok) and tok[pos] == unit:
            total += mult
            pos += 1
            has_sen = has_sen or unit == "千"
    if pos < len(tok) and tok[pos] in "一二三四五六七八九":
        total += _KPOS.index(tok[pos])
        pos += 1
    if pos != len(tok):
        return None
    return total, ("place", has_sen)


def _read_num(s, i):
    """数を読む。(種類 'a'|'k', 値, 形, 次の位置) か None（数でなければ）。漢数字の文法違反は !PARSE。"""
    if i >= len(s):
        return None
    c = s[i]
    if "0" <= c <= "9":
        j = i
        while j < len(s) and "0" <= s[j] <= "9":
            j += 1
        return ("a", int(s[i:j]), j - i, j)
    if c in _KALL:
        j = i
        while j < len(s) and s[j] in _KALL:
            j += 1
        r = _kanji_value(s[i:j])
        if r is None:
            raise parse_error("読み取れません", ec.UNREADABLE)
        return ("k", r[0], r[1], j)
    return None


def _read_era_prefix(s):
    """元号の書き出し。(元号, 読んだ長さ) か (None, 0)"""
    for e in ERAS:
        if s.startswith(e[0]):
            return e, 2
    for e in ERAS:
        if s.startswith(e[2]):
            return e, 1
    if s and s[0].isascii() and s[0].isalpha():
        for e in ERAS:
            if s[0].upper() == e[1]:
                return e, 1
    return None, 0


def _greg_year_ok(tok):
    """西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → !PARSE）"""
    kind, _, form, _ = tok
    if kind == "a":
        return form == 4
    return (form[0] == "pos" and form[1] == 4) or (form[0] == "place" and form[1])


def _scan(s, with_day):
    """日付（年月日）か年月の書き方を読む。意味の検査はしない。(元号 or None, 年 or 元年を 1, 月, 日 or None)"""
    if with_day and len(s) == 8 and isdig(s):
        return None, int(s[:4]), int(s[4:6]), int(s[6:])
    if not with_day and len(s) == 6 and isdig(s):
        return None, int(s[:4]), int(s[4:]), None
    era, k = _read_era_prefix(s)
    i = k
    gan = False
    if era is not None:
        if s.startswith("元", i):
            gan = True
            yv, ykind = 1, "g"
            i += 1
        else:
            t = _read_num(s, i)
            if t is None:
                raise parse_error("読み取れません", ec.UNREADABLE)
            if t[0] == "a" and t[2] > 3:
                raise parse_error("読み取れません", ec.UNREADABLE)
            ykind, yv, i = t[0], t[1], t[3]
    else:
        t = _read_num(s, i)
        if t is None or not _greg_year_ok(t):
            raise parse_error("読み取れません", ec.UNREADABLE)
        ykind, yv, i = t[0], t[1], t[3]
    if i >= len(s):
        raise parse_error("読み取れません", ec.UNREADABLE)
    sep = s[i]
    if sep == "年":
        marker = True
    elif sep in "./-" and not gan and ykind == "a":
        marker = False                    # 記号の区切りは半角の数だけ
    else:
        raise parse_error("読み取れません", ec.UNREADABLE)
    i += 1
    t = _read_num(s, i)
    if t is None or (t[0] == "a" and t[2] > 2) or (not marker and t[0] != "a"):
        raise parse_error("読み取れません", ec.UNREADABLE)
    mv, i = t[1], t[3]
    dv = None
    if marker:
        if not s.startswith("月", i):
            raise parse_error("読み取れません", ec.UNREADABLE)
        i += 1
        if with_day:
            t = _read_num(s, i)
            if t is None or (t[0] == "a" and t[2] > 2):
                raise parse_error("読み取れません", ec.UNREADABLE)
            dv, i = t[1], t[3]
            if not s.startswith("日", i):
                raise parse_error("読み取れません", ec.UNREADABLE)
            i += 1
    elif with_day:
        if not s.startswith(sep, i):
            raise parse_error("読み取れません", ec.UNREADABLE)
        t = _read_num(s, i + 1)
        if t is None or t[0] != "a" or t[2] > 2:
            raise parse_error("読み取れません", ec.UNREADABLE)
        dv, i = t[1], t[3]
    if i != len(s):
        raise parse_error("読み取れません", ec.UNREADABLE)
    return era, yv, mv, dv


def _resolve_date(era, yv, m, d):
    if era is None:
        if m < 1 or m > 12 or d < 1 or d > dim(yv, m):
            raise invalid("存在しない日付です", com.NO_SUCH_DATE)
        if yv < 1 or yv > 9999:
            raise range_error("年は 1〜9999 です", dec.YEAR_OUT_OF_RANGE)
        return to_ord(yv, m, d)
    if yv < 1:
        raise invalid("和暦の年は 1 以上です", dec.BAD_ERA_YEAR)
    gy = from_ord(era[3])[0] + yv - 1
    if m < 1 or m > 12 or d < 1 or d > dim(gy, m):
        raise invalid("存在しない日付です", com.NO_SUCH_DATE)
    n = to_ord(gy, m, d)
    if n < WAREKI_MIN_ORD:
        raise range_error("和暦は 1873-01-01〜2099-12-31 だけです", dec.WAREKI_OUT_OF_RANGE)
    if n < era[3] or (era[4] is not None and n > era[4]):
        raise invalid("その元号の期間にない日です", dec.OUTSIDE_ERA)
    if n > WAREKI_MAX_ORD:
        raise range_error("和暦は 1873-01-01〜2099-12-31 だけです", dec.WAREKI_OUT_OF_RANGE)
    return n


def _parse_date_ord(text):
    s = _strip_ws(_norm(text))
    s, wd = _strip_weekday(s)
    if s == "":
        raise parse_error("読み取れません", ec.UNREADABLE)
    s = _squeeze_ws(s)
    era, yv, m, d = _scan(s, True)
    n = _resolve_date(era, yv, m, d)
    if wd is not None and iso_wd(n) != wd:
        raise invalid("曜日が日付と合いません", ec.WEEKDAY_MISMATCH)   # 曜日が日付と合わない
    return n


def _fmt_era_year(ey, gan):
    return "元" if (gan and ey == 1) else str(ey)


_TOKENS = sorted(["yyyy", "yy", "mm", "m", "dddd", "ddd", "dd", "d", "ggg", "gg", "g", "ee", "e", "E",
                  "aaaa", "aaa"], key=lambda t: -len(t))


def _format_date_ord(n, pattern):
    y, m, d = from_ord(n)
    wd = iso_wd(n) - 1
    out = []
    i = 0
    while i < len(pattern):
        c = pattern[i]
        if c == '"':
            j = pattern.find('"', i + 1)
            if j < 0:
                raise invalid("引用符が閉じていません", ec.UNCLOSED_QUOTE)   # 決め: 閉じていない引用符は !INVALID
            out.append(pattern[i + 1:j])
            i = j + 1
            continue
        tok = None
        for t in _TOKENS:
            if pattern.startswith(t, i):
                tok = t
                break
        if tok is None:
            out.append(c)
            i += 1
            continue
        i += len(tok)
        if tok == "yyyy":
            out.append("%04d" % y)
        elif tok == "yy":
            out.append("%02d" % (y % 100))
        elif tok == "m":
            out.append(str(m))
        elif tok == "mm":
            out.append("%02d" % m)
        elif tok == "d":
            out.append(str(d))
        elif tok == "dd":
            out.append("%02d" % d)
        elif tok == "dddd":
            out.append(WD_EN[wd])
        elif tok == "ddd":
            out.append(WD_EN3[wd])
        elif tok == "aaaa":
            out.append(WD_KANJI[wd] + "曜日")
        elif tok == "aaa":
            out.append(WD_KANJI[wd])
        else:
            e, ey = era_parts(n)
            if tok == "ggg":
                out.append(e[0])
            elif tok == "gg":
                out.append(e[2])
            elif tok == "g":
                out.append(e[1])
            elif tok == "e":
                out.append(str(ey))
            elif tok == "ee":
                out.append("%02d" % ey)
            else:
                out.append(_fmt_era_year(ey, True))
    return "".join(out)


def _format_range_ord(a, b, style):
    if style not in (0, 1, 2, 3):
        raise invalid("書式の番号が不正です", com.BAD_ENUM)
    if a > b:
        raise invalid("終了日が開始日より前です", cec.END_BEFORE_START)
    if style in (0, 1):
        ay, am, ad = from_ord(a)
        by, bm, bd = from_ord(b)
        left = "%d年%d月%d日" % (ay, am, ad)
        if style == 1 and a == b:
            return left                      # 同じ日なら日付 1 つだけ
        if style == 0 or ay != by:
            right = "%d年%d月%d日" % (by, bm, bd)
        elif am != bm:
            right = "%d月%d日" % (bm, bd)
        else:
            right = "%d日" % bd
        return left + "〜" + right
    ea, eya = era_parts(a)
    eb, eyb = era_parts(b)
    am, ad = from_ord(a)[1:]
    bm, bd = from_ord(b)[1:]
    left = "%s%s年%d月%d日" % (ea[0], _fmt_era_year(eya, True), am, ad)
    if style == 3 and a == b:
        return left
    if style == 2 or ea is not eb or eya != eyb:
        right = "%s%s年%d月%d日" % (eb[0], _fmt_era_year(eyb, True), bm, bd)
    elif am != bm:
        right = "%d月%d日" % (bm, bd)
    else:
        right = "%d日" % bd
    return left + "〜" + right


def _parse_year_month(text):
    s = _strip_ws(_norm(text))
    s = _squeeze_ws(s)
    if len(s) > 1 and s[-1] in "分度":       # 決め: `分` `度` はどの書き方の後ろにもつけてよい
        s = s[:-1]
    if s == "":
        raise parse_error("読み取れません", ec.UNREADABLE)
    era, yv, m, _ = _scan(s, False)
    if m < 1 or m > 12:
        raise invalid("月は 1〜12 です", cec.BAD_MONTH)
    if era is None:
        if yv < 1 or yv > 9999:
            raise range_error("年は 1〜9999 です", dec.YEAR_OUT_OF_RANGE)
        return fmt_ym(yv, m)
    if yv < 1:
        raise invalid("和暦の年は 1 以上です", dec.BAD_ERA_YEAR)
    gy = from_ord(era[3])[0] + yv - 1
    first, last = to_ord(gy, m, 1), to_ord(gy, m, dim(gy, m))
    if last < WAREKI_MIN_ORD:
        raise range_error("和暦は 1873-01-01〜2099-12-31 だけです", dec.WAREKI_OUT_OF_RANGE)
    if last < era[3] or (era[4] is not None and first > era[4]):
        raise invalid("その元号の期間にない月です", dec.OUTSIDE_ERA)                  # 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
    if first > WAREKI_MAX_ORD:
        raise range_error("和暦は 1873-01-01〜2099-12-31 だけです", dec.WAREKI_OUT_OF_RANGE)
    return fmt_ym(gy, m)


def _format_year_month(ym, style):
    y, m = parse_ym(ym)
    if style == 0:
        return "%d年%d月" % (y, m)
    if style not in (1, 2, 3):
        raise invalid("書式の番号が不正です", com.BAD_ENUM)
    last = to_ord(y, m, dim(y, m))        # 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
    e, ey = era_parts(last)
    if style == 1:
        return "%s%s年%d月" % (e[0], _fmt_era_year(ey, True), m)
    if style == 2:
        return "%s%d.%d" % (e[1], ey, m)
    return "%s%02d.%02d" % (e[1], ey, m)




class DateText:
    """日付の読み書き（関数 id ``dates.text.*``）。"""

    #: format_range の書式
    RANGE_SEIREKI = 0           # 2026年4月1日〜2027年3月31日
    RANGE_SEIREKI_SHORT = 1     # 2026年4月1日〜30日（同じ年・月を省く）
    RANGE_WAREKI = 2            # 令和8年4月1日〜令和9年3月31日
    RANGE_WAREKI_SHORT = 3
    #: format_year_month の書式
    YM_SEIREKI = 0              # 2026年12月
    YM_WAREKI = 1               # 令和8年12月
    YM_ABBR = 2                 # R8.12
    YM_ABBR_ZERO = 3            # R08.12

    @staticmethod
    @look(ek.LOOK_TEXT_PARSE_DATE)
    def parse_date(text):
        """西暦・和暦・漢数字・曜日つきの日付を読んで ``datetime.date`` にする。"""
        return date_of(_parse_date_ord(text))

    @staticmethod
    @look(ek.LOOK_TEXT_FORMAT_DATE)
    def format_date(date, pattern):
        """Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。"""
        return _format_date_ord(ord_of(date), pattern)

    @staticmethod
    @look(ek.LOOK_TEXT_FORMAT_RANGE)
    def format_range(from_date, to_date, style=0):
        """期間を文字にする。from が後なら INVALID。"""
        return _format_range_ord(ord_of(from_date, "from"), ord_of(to_date, "to"), style)

    @staticmethod
    @look(ek.LOOK_TEXT_PARSE_YEAR_MONTH)
    def parse_year_month(text):
        """年月を読んで ``YYYY-MM`` にする。"""
        return _parse_year_month(text)

    @staticmethod
    @look(ek.LOOK_TEXT_FORMAT_YEAR_MONTH)
    def format_year_month(ym, style=0):
        """``YYYY-MM`` を文字にする（元号をまたぐ月は月末の日の元号）。"""
        return _format_year_month(ym, style)
