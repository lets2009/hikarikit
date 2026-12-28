"""和暦（元号）の変換。

対応範囲は 1873-01-01（明治 6 年＝グレゴリオ暦の採用）から。
「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。
"""

import datetime
from enum import Enum

from ._util import days_in_month, to_date
from .era import Era
from .. import com_error_codes as com
from . import error_codes as ec
from .errors import DateErrorKind, HikariKitDateError

_ERAS = list(Era)
_SHORT_KANJI = ["明", "大", "昭", "平", "令"]


class WarekiStyle(Enum):
    """書式。"""

    #: 令和元年5月1日
    KANJI = 0
    #: 令和1年5月1日
    KANJI_NUM = 1
    #: R1.5.1
    ALPHA = 2
    #: R01.05.01
    ALPHA_PAD = 3


def _invalid(message, code):
    return HikariKitDateError(DateErrorKind.INVALID, message, code)


def _parse_error(text):
    return HikariKitDateError(DateErrorKind.PARSE, "和暦として読めません: %s" % (text,), ec.WAREKI_UNREADABLE)


class Wareki:
    """和暦の変換。"""

    #: 書式（Java の ``Wareki.Style``）
    Style = WarekiStyle

    #: 扱う最初の日
    MIN_DATE = datetime.date(1873, 1, 1)

    @staticmethod
    def era_of(date):
        """日付の元号。範囲外（1873-01-01 より前）は RANGE。"""
        date = to_date(date)
        if date < Wareki.MIN_DATE:
            raise HikariKitDateError(DateErrorKind.RANGE, "1873-01-01 より前は扱えません: %s" % date.isoformat(), ec.WAREKI_OUT_OF_RANGE)
        for e in reversed(_ERAS):
            if date >= e.start:
                return e
        raise AssertionError("到達しない")

    @staticmethod
    def era_year(date):
        """和暦の年（元年は 1）。"""
        date = to_date(date)
        return date.year - Wareki.era_of(date).start.year + 1

    @staticmethod
    def to_date(era, era_year, month, day):
        """元号・和暦年・月・日 → 日付。

        その元号の期間に無い日付（平成31年5月1日 など）は INVALID。
        """
        if not isinstance(era, Era):
            raise TypeError("era は Era で指定してください: %r" % (era,))
        if era_year < 1 or era_year > 9999 - era.start.year + 1:
            raise _invalid("和暦の年が不正です: %s" % era_year, ec.BAD_ERA_YEAR)
        y = era.start.year + era_year - 1
        if month < 1 or month > 12 or day < 1 or day > days_in_month(y, month):
            raise _invalid("存在しない日付です: %s%s年%s月%s日" % (era.kanji, era_year, month, day), com.NO_SUCH_DATE)
        d = datetime.date(y, month, day)
        if d < Wareki.MIN_DATE:
            raise HikariKitDateError(DateErrorKind.RANGE, "1873-01-01 より前は扱えません: %s" % d.isoformat(), ec.WAREKI_OUT_OF_RANGE)
        if Wareki.era_of(d) is not era:
            raise _invalid("%sの期間外です: %s%s年%s月%s日" % (era.kanji, era.kanji, era_year, month, day), ec.OUTSIDE_ERA)
        return d

    @staticmethod
    def format(date, style=WarekiStyle.KANJI):
        """和暦の文字列にする（既定は ``Style.KANJI``）。"""
        if not isinstance(style, WarekiStyle):
            raise TypeError("style は Wareki.Style で指定してください: %r" % (style,))
        date = to_date(date)
        era = Wareki.era_of(date)
        ey = Wareki.era_year(date)
        m = date.month
        d = date.day
        if style is WarekiStyle.KANJI:
            return "%s%s年%d月%d日" % (era.kanji, "元" if ey == 1 else str(ey), m, d)
        if style is WarekiStyle.KANJI_NUM:
            return "%s%d年%d月%d日" % (era.kanji, ey, m, d)
        if style is WarekiStyle.ALPHA:
            return "%s%d.%d.%d" % (era.letter, ey, m, d)
        return "%s%02d.%02d.%02d" % (era.letter, ey, m, d)

    @staticmethod
    def parse(text):
        """和暦の文字列を読む。

        令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日 /
        R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）/
        5010501（元号の番号つきの 7 けた。1 明治〜5 令和）

        読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
        """
        if text is None:
            raise _parse_error(None)
        s = _normalize(text)
        if len(s) == 7 and "1" <= s[0] <= "5" and all("0" <= c <= "9" for c in s):
            # 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
            s = "%s%s.%s.%s" % (_ERAS[int(s[0]) - 1].letter, s[1:3], s[3:5], s[5:7])
        pos = [0]

        era = None
        for e in _ERAS:
            if s.startswith(e.kanji):
                era = e
                pos[0] = len(e.kanji)
                break
        for i in range(len(_ERAS)):
            if era is not None:
                break
            if s.startswith(_SHORT_KANJI[i]):
                era = _ERAS[i]
                pos[0] = 1
        if era is None and s:
            if ord(s[0]) < 0x80:
                c = s[0].upper()
                for e in _ERAS:
                    if c == e.letter:
                        era = e
                        pos[0] = 1
                        break
        if era is None:
            raise _parse_error(text)

        if s.startswith("元", pos[0]):
            ey = 1
            pos[0] += 1
        else:
            ey = _read_number(s, pos, text)
        sep1 = _read_separator(s, pos, "年")
        if sep1 == 0:
            raise _parse_error(text)
        m = _read_number(s, pos, text)
        sep2 = _read_separator(s, pos, "月")
        if sep2 == 0 or sep1 != sep2:
            raise _parse_error(text)
        d = _read_number(s, pos, text)
        if sep1 == 1 and s.startswith("日", pos[0]):
            pos[0] += 1
        if pos[0] != len(s):
            raise _parse_error(text)
        return Wareki.to_date(era, ey, m, d)


def _normalize(text):
    """全角英数記号→半角、空白を除く。"""
    out = []
    for c in text:
        if c in (" ", "\t", "\r", "\n", "　"):
            continue
        if "！" <= c <= "～":
            c = chr(ord(c) - 0xFF01 + 0x21)
        out.append(c)
    return "".join(out)


def _read_number(s, pos, original):
    p = pos[0]
    v = 0
    n = 0
    while p < len(s) and "0" <= s[p] <= "9":
        if n >= 4:
            raise _parse_error(original)
        v = v * 10 + (ord(s[p]) - 0x30)
        p += 1
        n += 1
    if n == 0:
        raise _parse_error(original)
    pos[0] = p
    return v


def _read_separator(s, pos, kanji):
    """1=漢字, 2=記号, 0=なし。"""
    if pos[0] >= len(s):
        return 0
    c = s[pos[0]]
    if c == kanji:
        pos[0] += 1
        return 1
    if c in (".", "/", "-"):
        pos[0] += 1
        return 2
    return 0
