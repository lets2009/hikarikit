"""数値の読み書き（numtext）: 数字のゆれを読む・漢数字を読む・固定小数・単位（千円・万円）・負の金額の書き方。
設計書 docs/numtext-design.md・説明書 docs/numtext.md。

  ・``Parse``: 数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読んで金額・固定小数にする
  ・``Kanji``: 漢数字・大字を数にする・位取りの漢数字（二〇二六）にする
  ・``Format``: 固定小数の文字列・負の金額の書き方・3億5,000万 の形・千円などの単位の換算
  ・``Fixed``: 固定小数の桁数を変える

依存: bizcore（端数処理・全角の変換・エラー）だけ（漢数字・大字の「書き出し」は既存の money.KanjiNumbers。このモジュールは読み取りの側）。
金額（円）は絶対値 10^15 未満、固定小数は 10^18 未満。エラーは bizcore の HikariKitError（!RANGE・!INVALID・!PARSE）。
"""

import re

from hikarikit import com_error_codes as com
from hikarikit.bizcore import check_long_arg, fullwidth_ascii_to_half, invalid, parse_error, range_error, round_div
from hikarikit.bizcore import error_codes as bec

from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

AMOUNT_LIMIT = 10 ** 15       # 金額（円）の絶対値はこの値未満（既存の money と同じ）
FIXED_LIMIT = 10 ** 18        # 固定小数（整数）の絶対値はこの値未満

TEXT_MAX = 100          # 読み取りの文字列の長さの上限（コードポイント。超えたら !PARSE）
RUN_INT_MAX = 18        # 数字の並び 1 つの整数部の桁数の上限
RUN_FRAC_AMOUNT = 6     # parse_amount の数字の並び 1 つの小数部の桁数の上限
RUN_FRAC_FIXED = 18     # parse_fixed の小数部の桁数の上限
SPACES = " 　"
_NUM = re.compile(r"(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?")
_NEG_MARKS = "-▲△"
_SIGNS = "-+▲△"


def _check_mode(mode):
    if isinstance(mode, bool) or not isinstance(mode, int) or mode < 0 or mode > 3:
        raise invalid(message="端数処理の番号が不正です", code=com.BAD_ENUM)


def _check_enum(v, n):
    if isinstance(v, bool) or not isinstance(v, int) or v < 0 or v >= n:
        raise invalid(message="番号が不正です", code=com.BAD_ENUM)


def _to_half(s):
    """全角英数・記号（U+FF01〜U+FF5E）と全角の空白を半角にする。さらに `−`（U+2212）を `-`、`￥`（U+FFE5）を `¥` にする。"""
    return fullwidth_ascii_to_half(s).replace("−", "-").replace("￥", "¥")


def _strip_wrappers(text):
    """符号・かっこ・通貨記号・円 を取り除いて (本体, 負か) を返す。読めなければ !PARSE。"""
    if len(text) > TEXT_MAX:
        raise parse_error("文字列が長すぎます", code=ec.TEXT_TOO_LONG)
    t = _to_half(text).strip(SPACES)
    signs = []
    if t.startswith("(") and t.endswith(")") and len(t) >= 2:
        signs.append("(")
        t = t[1:-1].strip(SPACES)
    if t and t[0] in _SIGNS:
        signs.append(t[0])
        t = t[1:].lstrip(SPACES)
    cur = False
    if t.startswith("¥"):
        cur = True
        t = t[1:].lstrip(SPACES)
    if t and t[0] in _SIGNS:
        signs.append(t[0])
        t = t[1:].lstrip(SPACES)
    if t.endswith("円"):
        if cur:
            raise parse_error("¥ と 円 が両方あります", code=ec.CURRENCY_MARK_CONFLICT)
        t = t[:-1].rstrip(SPACES)
    if len(signs) > 1:
        raise parse_error("符号が 2 つあります", code=ec.TOO_MANY_SIGNS)
    neg = bool(signs) and signs[0] in ("(",) + tuple(_NEG_MARKS)
    return t, neg


def _num_value(m, frac_max, flags):
    """数字の並び（桁区切り・小数点あり）→ (整数部と小数部をつなげた整数, 小数部の桁数)。桁数の上限超過は flags に記録（あとで !RANGE）。"""
    s = m.group(0).replace(",", "")
    ip, _, fp = s.partition(".")
    if len(ip) > RUN_INT_MAX or len(fp) > frac_max:
        flags.append(True)
        return 0, 0
    return int(ip + fp), len(fp)


_SMALL = {"千": 3, "百": 2, "十": 1}
_BIG = {"兆": 3, "億": 2, "万": 1}
_K = 10 ** RUN_FRAC_AMOUNT


class Parse(object):
    """数字のゆれを読む。"""

    @staticmethod
    @look(ek.LOOK_PARSE_FIXED)
    def fixed(text, scale, rounding):
        """数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。形が読めなければ !PARSE、scale が 0〜9 の外は !INVALID、
        10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は !RANGE。例: ``¥1,234.567``・scale 2・四捨五入 → 123457。
        途中の最大は 10^18 × 10^9（約 10^27）。"""
        _check_mode(rounding)
        if scale < 0 or scale > 9:
            raise invalid(message="小数点以下の桁数が 0〜9 の外です", code=bec.BAD_DIGITS)
        body, neg = _strip_wrappers(text)
        m = _NUM.fullmatch(body)
        if not m:
            raise parse_error("数字として読めません", code=ec.NOT_A_NUMBER)
        flags = []
        u, f = _num_value(m, RUN_FRAC_FIXED, flags)
        if flags:
            raise range_error("桁数が多すぎます", ec.TOO_MANY_DIGITS)
        v = round_div(u * 10 ** scale, 10 ** f, rounding)
        if v >= FIXED_LIMIT:
            raise range_error("範囲の外です", ec.VALUE_OUT_OF_RANGE)
        return -v if neg else v

    @staticmethod
    @look(ek.LOOK_PARSE_AMOUNT)
    def amount(text, rounding):
        """数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
        読めなければ !PARSE。10^15 以上・桁数の上限超過は !RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで。
        途中の最大は約 10^39（130 ビット）なので、128 ビットで移すときは足し込みの途中の値が 10^22 を超えたら印をつけて読み取りを続け、
        最後に !RANGE にする（値は増える一方で、10^22 を超えると結果は必ず 10^15 以上）。"""
        _check_mode(rounding)
        body, neg = _strip_wrappers(text)
        if body == "":
            raise parse_error("数字がありません", code=ec.NOT_A_NUMBER)
        flags = []

        def num_at(pos):
            m = _NUM.match(body, pos)
            if not m:
                return None, pos
            u, f = _num_value(m, RUN_FRAC_AMOUNT, flags)
            return u * 10 ** (RUN_FRAC_AMOUNT - f), m.end()

        pos, n = 0, len(body)
        last_big = 4
        total = 0
        while True:
            sec, last_small, any_term = 0, 4, False
            while True:
                num, pos = num_at(pos)
                if pos < n and body[pos] in _SMALL:
                    o = _SMALL[body[pos]]
                    if o >= last_small:
                        raise parse_error("単位の順序が不正です", code=ec.BAD_UNIT_ORDER)
                    sec += (_K if num is None else num) * 10 ** o
                    last_small = o
                    pos += 1
                    any_term = True
                    continue
                if num is not None:
                    sec += num
                    any_term = True
                break
            if not any_term:
                raise parse_error("数字がありません", code=ec.NOT_A_NUMBER)
            if pos < n and body[pos] in _BIG:
                o = _BIG[body[pos]]
                if o >= last_big:
                    raise parse_error("単位の順序が不正です", code=ec.BAD_UNIT_ORDER)
                total += sec * 10 ** (4 * o)
                last_big = o
                pos += 1
                if pos == n:
                    break
                continue
            total += sec
            if pos != n:
                raise parse_error("読めない文字があります", code=ec.NOT_A_NUMBER)
            break
        if flags:
            raise range_error("桁数が多すぎます", ec.TOO_MANY_DIGITS)
        v = round_div(total, _K, rounding)
        if v >= AMOUNT_LIMIT:
            raise range_error("範囲の外です", ec.VALUE_OUT_OF_RANGE)
        return -v if neg else v


# ---------------------------------------------------------------- 漢数字・大字の読み取り
_KD = {"〇": 0, "一": 1, "二": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9, "壱": 1, "弐": 2, "参": 3}
_KS = {"十": 1, "拾": 1, "百": 2, "千": 3}
_KB = {"万": 1, "億": 2, "兆": 3}
KANJI_MAX = 60
KANJI_VALUE_LIMIT = 10 ** 16


class Kanji(object):
    """漢数字・大字。"""

    @staticmethod
    @look(ek.LOOK_KANJI_PARSE)
    def parse(text):
        """漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ !PARSE（60 文字まで）。
        位取りの書き方（二〇二六）は 16 桁を超えると !RANGE。"""
        if len(text) > KANJI_MAX:
            raise parse_error("文字列が長すぎます", code=ec.TEXT_TOO_LONG)
        t = text
        if t.startswith("金"):
            t = t[1:]
        if t.endswith("円也"):
            t = t[:-2]
        elif t.endswith("円"):
            t = t[:-1]
        if t == "":
            raise parse_error("数字がありません", code=ec.NOT_A_NUMBER)
        if t == "零":
            return 0
        if all(c in _KD for c in t):               # 位取りの書き方（二〇二六）。一桁だけ（一）もここ
            if len(t) > 16:
                raise range_error("桁数が多すぎます", ec.TOO_MANY_DIGITS)
            v = 0
            for c in t:
                v = v * 10 + _KD[c]
            return v
        pos, n = 0, len(t)
        last_big = 4
        total = 0
        while True:
            sec, last_small, any_term = 0, 4, False
            while True:
                d = None
                if pos < n and t[pos] in _KD and t[pos] != "〇":
                    d = _KD[t[pos]]
                    pos += 1
                if pos < n and t[pos] in _KS:
                    o = _KS[t[pos]]
                    if o >= last_small:
                        raise parse_error("単位の順序が不正です", code=ec.BAD_UNIT_ORDER)
                    sec += (1 if d is None else d) * 10 ** o
                    last_small = o
                    pos += 1
                    any_term = True
                    continue
                if d is not None:
                    sec += d
                    any_term = True
                break
            if not any_term:
                raise parse_error("数字がありません", code=ec.NOT_A_NUMBER)
            if pos < n and t[pos] in _KB:
                o = _KB[t[pos]]
                if o >= last_big:
                    raise parse_error("単位の順序が不正です", code=ec.BAD_UNIT_ORDER)
                total += sec * 10 ** (4 * o)
                last_big = o
                pos += 1
                if pos == n:
                    break
                continue
            total += sec
            if pos != n:
                raise parse_error("読めない文字があります", code=ec.NOT_A_NUMBER)
            break
        return total

    @staticmethod
    @look(ek.LOOK_KANJI_TO_POSITIONAL)
    def to_positional(number):
        """数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE。"""
        check_long_arg(number)
        if number < 0 or number >= KANJI_VALUE_LIMIT:
            raise range_error("範囲の外です", ec.VALUE_OUT_OF_RANGE)
        return "".join("〇一二三四五六七八九"[int(c)] for c in str(number))


# ---------------------------------------------------------------- 書き出し
UNIT_FACTOR = (1, 10 ** 3, 10 ** 4, 10 ** 6, 10 ** 7, 10 ** 8)   # 円・千円・万円・百万円・千万円・億円


class Format(object):
    """固定小数・負の金額・万億の形・単位の書き出しと換算。"""

    @staticmethod
    @look(ek.LOOK_FORMAT_FIXED)
    def fixed(value, scale, with_comma):
        """固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。with_comma なら整数部を 3 桁区切り。
        -123450・scale 2・区切りあり → ``-1,234.50``。"""
        check_long_arg(value)
        if scale < 0 or scale > 18:
            raise invalid(message="小数点以下の桁数が 0〜18 の外です", code=ec.SCALE_OUT_OF_RANGE)
        neg = value < 0
        s = str(abs(value)).rjust(scale + 1, "0")
        ip, fp = (s[:-scale], s[-scale:]) if scale else (s, "")
        if with_comma:
            ip = "{:,}".format(int(ip))
        return ("-" if neg else "") + ip + ("." + fp if scale else "")

    @staticmethod
    @look(ek.LOOK_FORMAT_NEGATIVE)
    def negative(amount, style):
        """負の金額の書き方（3 桁区切りつき）。style: 0 ``-1,234``・1 ``▲1,234``・2 ``△1,234``・3 ``(1,234)``。0 以上は符号なし。"""
        _check_enum(style, 4)
        check_long_arg(amount)
        s = "{:,}".format(abs(amount))
        if amount >= 0:
            return s
        return ("-" + s, "▲" + s, "△" + s, "(" + s + ")")[style]

    @staticmethod
    @look(ek.LOOK_FORMAT_MAN_OKU)
    def man_oku(amount, style):
        """``3億5,000万`` の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）。"""
        _check_enum(style, 2)
        check_long_arg(amount)
        a = abs(amount)
        if a >= KANJI_VALUE_LIMIT:
            raise range_error("範囲の外です", ec.VALUE_OUT_OF_RANGE)
        parts = ((a // 10 ** 12, "兆"), (a // 10 ** 8 % 10 ** 4, "億"), (a // 10 ** 4 % 10 ** 4, "万"), (a % 10 ** 4, ""))
        s = "".join("{:,}".format(v) + u for v, u in parts if v)
        if s == "":
            s = "0"
        if style == 1:
            s += "円"
        return ("-" if amount < 0 else "") + s

    @staticmethod
    @look(ek.LOOK_FORMAT_TO_UNIT)
    def to_unit(amount, unit, scale, rounding):
        """金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。
        |amount| ≥ 10^15・結果 ≥ 10^18 は !RANGE。途中の最大は 10^15 × 10^9。"""
        _check_enum(unit, 6)
        _check_mode(rounding)
        check_long_arg(amount)
        if scale < 0 or scale > 9:
            raise invalid(message="小数点以下の桁数が 0〜9 の外です", code=bec.BAD_DIGITS)
        if abs(amount) >= AMOUNT_LIMIT:
            raise range_error("金額が範囲の外です", ec.VALUE_OUT_OF_RANGE)
        v = round_div(amount * 10 ** scale, UNIT_FACTOR[unit], rounding)
        if abs(v) >= FIXED_LIMIT:
            raise range_error("結果が範囲の外です", ec.VALUE_OUT_OF_RANGE)
        return v

    @staticmethod
    @look(ek.LOOK_FORMAT_FROM_UNIT)
    def from_unit(value, scale, unit, rounding):
        """単位つきの固定小数（value・小数点以下 scale 桁）を円にする。to_unit の逆。|value| ≥ 10^18・結果 ≥ 10^15 は !RANGE。"""
        _check_enum(unit, 6)
        _check_mode(rounding)
        check_long_arg(value)
        if scale < 0 or scale > 9:
            raise invalid(message="小数点以下の桁数が 0〜9 の外です", code=bec.BAD_DIGITS)
        if abs(value) >= FIXED_LIMIT:
            raise range_error("値が範囲の外です", ec.VALUE_OUT_OF_RANGE)
        v = round_div(value * UNIT_FACTOR[unit], 10 ** scale, rounding)
        if abs(v) >= AMOUNT_LIMIT:
            raise range_error("結果が範囲の外です", ec.VALUE_OUT_OF_RANGE)
        return v


class Fixed(object):
    """固定小数。"""

    @staticmethod
    @look(ek.LOOK_FIXED_RESCALE)
    def rescale(value, from_scale, to_scale, rounding):
        """固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE。途中の最大は 10^18 × 10^18。"""
        _check_mode(rounding)
        check_long_arg(value)
        if from_scale < 0 or from_scale > 18 or to_scale < 0 or to_scale > 18:
            raise invalid(message="小数点以下の桁数が 0〜18 の外です", code=ec.SCALE_OUT_OF_RANGE)
        if abs(value) >= FIXED_LIMIT:
            raise range_error("値が範囲の外です", ec.VALUE_OUT_OF_RANGE)
        if to_scale >= from_scale:
            v = value * 10 ** (to_scale - from_scale)
        else:
            v = round_div(value, 10 ** (from_scale - to_scale), rounding)
        if abs(v) >= FIXED_LIMIT:
            raise range_error("結果が範囲の外です", ec.VALUE_OUT_OF_RANGE)
        return v


__all__ = ["Fixed", "Format", "Kanji", "Parse"]
