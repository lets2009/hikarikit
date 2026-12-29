"""電話番号・郵便番号の整形。

電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
（まだ使われていない番号の範囲など）はエラーにする。
"""

from ._phone_area_table import RULES as _RULES_TEXT
from .check_digits import CheckDigits
from . import error_codes as ec
from .errors import HikariKitNumberError
from . import error_codes as ek
from ..com_error_detail import look

_RULES = {}
for _r in _RULES_TEXT.split(";"):
    _k, _v = _r.split("=")
    _RULES[_k] = int(_v)

_IGNORED = " 　-‐−ー－―()（）."


def _invalid(s, code):
    return HikariKitNumberError("整形できない番号です", code)


def _phone_digits(s):
    """数字だけにする（+81 は 0 に）。使えない文字があれば None。"""
    if s is None:
        return None
    out = []
    for c in s:
        if "０" <= c <= "９":
            c = chr(ord(c) - 0xFEE0)
        elif c == "＋":
            c = "+"
        if ("0" <= c <= "9") or c == "+":
            out.append(c)
        elif c not in _IGNORED:
            return None
    d = "".join(out)
    if d.startswith("+81"):
        d = "0" + d[3:]
    return None if "+" in d else d


class PhoneNumbers:
    """電話番号・郵便番号の整形。"""

    @staticmethod
    @look(ek.LOOK_PHONE_NUMBERS_FORMAT_PHONE)
    def format_phone(s):
        """電話番号をハイフン区切りにする。

        - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
          （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
        - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
        - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
        - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567

        上のどれにも当たらないものは :class:`HikariKitNumberError`。
        """
        d = _phone_digits(s)
        if d is None or not d.startswith("0"):
            raise _invalid(s, ec.CANNOT_FORMAT_PHONE)
        n = len(d)
        if n == 11 and d.startswith("0800"):
            return d[0:4] + "-" + d[4:7] + "-" + d[7:]
        if n == 11:
            p3 = d[0:3]
            if p3 in ("070", "080", "090", "060", "050", "020"):
                return p3 + "-" + d[3:7] + "-" + d[7:]
        if n == 10:
            p4 = d[0:4]
            if p4 in ("0120", "0570", "0990", "0180"):
                return p4 + "-" + d[4:7] + "-" + d[7:]
            if d[1] != "0":
                for k in range(6, 1, -1):
                    length = _RULES.get(d[0:k])
                    if length is not None:
                        return d[0:length] + "-" + d[length:6] + "-" + d[6:]
        raise _invalid(s, ec.CANNOT_FORMAT_PHONE)

    @staticmethod
    def is_valid_phone(s):
        """電話番号として整形できれば True。"""
        try:
            PhoneNumbers.format_phone(s)
            return True
        except HikariKitNumberError:
            return False

    @staticmethod
    @look(ek.LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE)
    def format_postal_code(s):
        """郵便番号を 123-4567 の形にする。

        先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
        7 桁でなければ :class:`HikariKitNumberError`（実在するかは確かめない）。
        """
        if s is None:
            raise _invalid(None, ec.CANNOT_FORMAT_POSTAL)
        t = s
        a = 0
        b = len(t)
        while a < b and t[a] in (" ", "　"):
            a += 1
        while b > a and t[b - 1] in (" ", "　"):
            b -= 1
        t = t[a:b]
        if t.startswith("〒"):
            t = t[1:]
        t = CheckDigits.normalize(t)
        if len(t) != 7:
            raise _invalid(s, ec.CANNOT_FORMAT_POSTAL)
        for c in t:
            if c < "0" or c > "9":
                raise _invalid(s, ec.CANNOT_FORMAT_POSTAL)
        return t[:3] + "-" + t[3:]
