"""項目の値の変換: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し（仕様は ``説明書_データ移行モジュール.md``）。"""

from .. import com_error_codes as com
from ..bizcore import invalid, range_error
from . import error_codes as ec
from ._core import (MAX_DIGITS, MAX_LEN, _surrogate_free, char_len, fmt_dec, is_blank, ndigits, parse_bool,
    read_number, rescale, text_length)
from . import error_codes as ek
from ..com_error_detail import look


def _need_mode4(m):
    if m not in (0, 1, 2, 3):
        raise invalid(code=com.BAD_ENUM)


class MigrateValue:
    """項目の値 1 つの変換（関数 id ``migrate.value.*``）。"""

    @staticmethod
    def is_blank(t):
        """空のゆれ（空・NULL・-・n/a など）かどうか調べる"""
        return is_blank(t)

    @staticmethod
    @look(ek.LOOK_VALUE_PARSE_BOOL)
    def parse_bool(t):
        """真偽のゆれ（1・Y・有・○ など）を真偽にする"""
        return parse_bool(t)

    @staticmethod
    @look(ek.LOOK_VALUE_PARSE_NUMBER)
    def parse_number(t, mode):
        """数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする"""
        if mode not in (0, 1, 2):
            raise invalid(code=com.BAD_ENUM)
        v, s = read_number(t, mode)
        return fmt_dec(v, s)

    @staticmethod
    @look(ek.LOOK_VALUE_SET_SCALE)
    def set_scale(t, scale, mode):
        """小数点以下の桁数をそろえる（端数処理を選ぶ）"""
        if scale < 0 or scale > 18:
            raise invalid(code=ec.BAD_ARGUMENT)
        _need_mode4(mode)
        v, s = read_number(t, 0)
        r = rescale(v, s, scale, mode)
        if ndigits(r) > MAX_DIGITS:
            raise range_error(code=ec.NUMBER_TOO_LONG)
        return fmt_dec(r, scale)

    @staticmethod
    @look(ek.LOOK_VALUE_FIT_DECIMAL)
    def fit_decimal(t, prec, scale, mode):
        """DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）"""
        if prec < 1 or prec > MAX_DIGITS or scale < 0 or scale > prec:
            raise invalid(code=ec.BAD_ARGUMENT)
        _need_mode4(mode)
        v, s = read_number(t, 0)
        r = rescale(v, s, scale, mode)
        # 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
        ip = abs(r) // 10 ** scale
        if (len(str(ip)) if ip else 0) > prec - scale:
            raise range_error(code=ec.DECIMAL_OVERFLOW)
        return fmt_dec(r, scale)

    @staticmethod
    @look(ek.LOOK_VALUE_FIT_INT)
    def fit_int(t, bits, signed):
        """整数の型（8・16・32・64 ビット）に収まるか確かめる"""
        if bits not in (8, 16, 32, 64):
            raise invalid(code=com.BAD_ENUM)
        v, s = read_number(t, 1)
        lo, hi = (-(1 << (bits - 1)), (1 << (bits - 1)) - 1) if signed else (0, (1 << bits) - 1)
        if v < lo or v > hi:
            raise range_error(code=ec.INT_OVERFLOW)
        return str(v)

    @staticmethod
    @look(ek.LOOK_VALUE_LENGTH)
    def length(t, unit):
        """文字列の長さを数える（文字数・CP932 のバイト数・UTF-8 のバイト数）"""
        if unit not in (0, 1, 2):
            raise invalid(code=com.BAD_ENUM)
        _surrogate_free(t)
        return text_length(t, unit)

    @staticmethod
    @look(ek.LOOK_VALUE_FIT_TEXT)
    def fit_text(t, mx, unit, mode):
        """文字列を上限の長さに切る／誤りにする"""
        if mx < 1:
            raise invalid(code=ec.BAD_ARGUMENT)
        if mx > MAX_LEN:
            raise range_error(code=ec.VALUE_TOO_LARGE)
        if unit not in (0, 1, 2) or mode not in (0, 1):
            raise invalid(code=com.BAD_ENUM)
        _surrogate_free(t)
        lens = [char_len(c, unit) for c in t]       # CP932 で表せない文字があれば、長さの判定より先に !INVALID
        total, k = 0, 0
        while k < len(t) and total + lens[k] <= mx:
            total += lens[k]
            k += 1
        if k < len(t) and mode == 1:
            raise range_error(code=ec.TEXT_TOO_LONG)
        return t[:k]

    @staticmethod
    @look(ek.LOOK_VALUE_PAD)
    def pad(t, w, fill, side):
        """決まった幅まで詰める（ゼロ埋めなど）"""
        if w < 0:
            raise invalid(code=ec.BAD_ARGUMENT)
        if w > MAX_LEN:
            raise range_error(code=ec.VALUE_TOO_LARGE)
        if len(fill) != 1 or side not in (0, 1):
            raise invalid(code=ec.BAD_ARGUMENT)
        n = len(t)
        if n >= w:
            return t
        return fill * (w - n) + t if side == 0 else t + fill * (w - n)

    @staticmethod
    @look(ek.LOOK_VALUE_SUBSTR)
    def substr(t, start, ln):
        """文字列を切り出す（1 始まり・文字単位）"""
        if start < 1 or ln < 0:
            raise invalid(code=ec.BAD_ARGUMENT)
        if start > MAX_LEN or ln > MAX_LEN:
            raise range_error(code=ec.VALUE_TOO_LARGE)
        return t[start - 1:start - 1 + ln]

    @staticmethod
    @look(ek.LOOK_VALUE_SPLIT_PART)
    def split_part(t, delim, idx):
        """区切り文字で分けて n 番目を取る"""
        if delim == "" or idx < 1:
            raise invalid(code=ec.BAD_ARGUMENT)
        if idx > MAX_LEN:
            raise range_error(code=ec.VALUE_TOO_LARGE)
        parts = t.split(delim)
        return parts[idx - 1] if idx <= len(parts) else ""
