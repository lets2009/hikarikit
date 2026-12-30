"""値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（仕様は ``説明書_入力の検査モジュール.md``）。"""

from ..dates_text import DateText
from ..dates_calc._core import dim
from .. import com_error_codes as com
from ..bizcore import invalid
from . import error_codes as ec
from ..migrate._core import (CATCH, _isdig, dec_cmp, read_number)
from . import error_codes as ek
from ..com_error_detail import look


# ---------------------------------------------------------------- 型の検査（1 つの値）
def _date_parts(t, sep):
    if sep:
        if len(t) != 10 or t[4] != sep or t[7] != sep:
            return None
        y, m, d = t[:4], t[5:7], t[8:]
    else:
        if len(t) != 8:
            return None
        y, m, d = t[:4], t[4:6], t[6:]
    if not (_isdig(y) and _isdig(m) and _isdig(d)):
        return None
    y, m, d = int(y), int(m), int(d)
    if y < 1 or m < 1 or m > 12 or d < 1 or d > dim(y, m):
        return None
    return y, m, d


_ATEXT = set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-")

_ALNUM = set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")


_CLASSES = (
    (1, lambda o: 0x30 <= o <= 0x39),
    (2, lambda o: 0x41 <= o <= 0x5A),
    (4, lambda o: 0x61 <= o <= 0x7A),
    (8, lambda o: 0x21 <= o <= 0x7E and not (0x30 <= o <= 0x39 or 0x41 <= o <= 0x5A or 0x61 <= o <= 0x7A)),
    (16, lambda o: o == 0x20),
    (32, lambda o: 0x30A1 <= o <= 0x30F6 or o in (0x30FB, 0x30FC)),
    (64, lambda o: 0x3041 <= o <= 0x3096 or o == 0x30FC),
    (128, lambda o: 0xFF61 <= o <= 0xFF9F),
    (256, lambda o: o == 0x3000),
    (512, lambda o: 0xFF10 <= o <= 0xFF19 or 0xFF21 <= o <= 0xFF3A or 0xFF41 <= o <= 0xFF5A),
    (1024, lambda o: 0x4E00 <= o <= 0x9FFF or 0x3400 <= o <= 0x4DBF or o in (0x3005, 0x3006)),
)


def _mask_parse(mask):
    out, i = [], 0
    while i < len(mask):
        c = mask[i]
        if c == "\\":
            if i + 1 >= len(mask):
                raise invalid(code=ec.BAD_MASK)
            out.append(("lit", mask[i + 1]))
            i += 2
        else:
            out.append(("cls", c) if c in "9AaZN*K" else ("lit", c))
            i += 1
    return out


def _mask_ok(kind, ch, c):
    o = ord(c)
    if kind == "lit":
        return c == ch
    return {
        "9": 0x30 <= o <= 0x39,
        "A": 0x41 <= o <= 0x5A,
        "a": 0x61 <= o <= 0x7A,
        "Z": 0x41 <= o <= 0x5A or 0x61 <= o <= 0x7A,
        "N": 0x30 <= o <= 0x39 or 0x41 <= o <= 0x5A or 0x61 <= o <= 0x7A,
        "*": True,
        "K": 0x30A1 <= o <= 0x30F6 or o in (0x30FB, 0x30FC),
    }[ch]


def _date_ok(t):
    """日付の読み取り（和暦・漢数字なども）で読めるか。"""
    try:
        DateText.parse_date(t)
    except CATCH:
        return False
    return True


class ValueCheck:
    """値 1 つの形の検査（関数 id ``validate.value.*``）。"""

    @staticmethod
    def is_integer(t):
        """整数の形か調べる"""
        body = t[1:] if t[:1] in ("+", "-") else t
        return _isdig(body) and len(body) <= 38

    @staticmethod
    @look(ek.LOOK_VALUE_IS_DECIMAL)
    def is_decimal(t, prec, scale):
        """DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる"""
        if prec < 1 or prec > 38 or scale < 0 or scale > prec:
            raise invalid(code=ec.BAD_DECIMAL_SPEC)
        body = t[1:] if t[:1] in ("+", "-") else t
        ip, dot, fp = body.partition(".")
        if not _isdig(ip) or (dot and not _isdig(fp)):
            return False
        ip = ip.lstrip("0")
        return len(fp) <= scale and len(ip) <= prec - scale

    @staticmethod
    @look(ek.LOOK_VALUE_IS_DATE)
    def is_date(t, mode):
        """日付の形か調べる"""
        if mode not in (0, 1, 2):
            raise invalid(code=com.BAD_ENUM)
        if mode == 2:
            return _date_ok(t)
        if _date_parts(t, "-"):
            return True
        return mode == 1 and bool(_date_parts(t, "/") or _date_parts(t, ""))

    @staticmethod
    @look(ek.LOOK_VALUE_IS_TIME)
    def is_time(t, mode):
        """時刻の形か調べる"""
        if mode not in (0, 1, 2):
            raise invalid(code=com.BAD_ENUM)
        n = 8 if mode == 2 else 5
        if len(t) != n or t[2] != ":" or (mode == 2 and t[5] != ":"):
            return False
        hh, mm = t[:2], t[3:5]
        ss = t[6:] if mode == 2 else "00"
        if not (_isdig(hh) and _isdig(mm) and _isdig(ss)):
            return False
        h, m, s = int(hh), int(mm), int(ss)
        if mode == 1 and h == 24:
            return m == 0
        return h <= 23 and m <= 59 and s <= 59

    @staticmethod
    def is_year_month(t):
        """年月（YYYY-MM）の形か調べる"""
        if len(t) != 7 or t[4] != "-" or not _isdig(t[:4]) or not _isdig(t[5:]):
            return False
        return int(t[:4]) >= 1 and 1 <= int(t[5:]) <= 12

    @staticmethod
    @look(ek.LOOK_VALUE_IS_POSTAL)
    def is_postal(t, mode):
        """郵便番号の形か調べる（存在は調べない）"""
        if mode not in (0, 1):
            raise invalid(code=com.BAD_ENUM)
        if len(t) == 8 and t[3] == "-":
            return _isdig(t[:3]) and _isdig(t[4:])
        return mode == 1 and len(t) == 7 and _isdig(t)

    @staticmethod
    @look(ek.LOOK_VALUE_IS_EMAIL)
    def is_email(t, mode):
        """メールアドレスの形か調べる"""
        if mode not in (0, 1):
            raise invalid(code=com.BAD_ENUM)
        if len(t) > 254 or t.count("@") != 1:
            return False
        local, _, domain = t.partition("@")
        if not 1 <= len(local) <= 64 or any(c not in _ATEXT for c in local):
            return False
        if mode == 0 and (local[0] == "." or local[-1] == "." or ".." in local):
            return False
        labels = domain.split(".")
        if len(labels) < 2:
            return False
        for lb in labels:
            if not 1 <= len(lb) <= 63 or lb[0] == "-" or lb[-1] == "-" or any(c not in _ALNUM and c != "-" for c in lb):
                return False
        return not _isdig(labels[-1])

    @staticmethod
    @look(ek.LOOK_VALUE_IS_CHARSET)
    def is_charset(t, classes):
        """使える文字の種類だけでできているか調べる"""
        if classes < 1 or classes > 2047:
            raise invalid(code=ec.BAD_CHARSET_CLASSES)
        fs = [f for bit, f in _CLASSES if classes & bit]
        return all(any(f(ord(c)) for f in fs) for c in t)

    @staticmethod
    @look(ek.LOOK_VALUE_MATCHES_MASK)
    def matches_mask(t, mask):
        """型（マスク）に合うか調べる（999-9999 など）"""
        m = _mask_parse(mask)
        if len(m) == 0:
            raise invalid(code=ec.BAD_MASK)
        if len(t) != len(m):
            return False
        return all(_mask_ok(k, ch, c) for (k, ch), c in zip(m, t))

    @staticmethod
    @look(ek.LOOK_VALUE_COMPARE_DECIMAL)
    def compare_decimal(a, b):
        """2 つの数を比べる（-1・0・1）"""
        return dec_cmp(read_number(a, 0), read_number(b, 0))
