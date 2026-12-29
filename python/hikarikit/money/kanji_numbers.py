"""数を漢数字・大字で書く。"""

from .errors import HikariKitMoneyError
from .. import com_error_codes as com
from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

_DIGITS = "〇一二三四五六七八九"
_GROUP_UNITS = ["", "万", "億", "兆"]
_MAX = 10_000_000_000_000_000


def _digit(d, daiji):
    if daiji:
        if d == 1:
            return "壱"
        if d == 2:
            return "弐"
        if d == 3:
            return "参"
    return _DIGITS[d]


def _build(n, daiji):
    if n < 0 or n >= _MAX:
        raise HikariKitMoneyError("範囲外です（0 以上 1 京未満）", ec.KANJI_OUT_OF_RANGE)
    if n == 0:
        return "零"
    out = []
    pows = [1, 10_000, 100_000_000, 1_000_000_000_000]
    vals = [1000, 100, 10, 1]
    units = ["千", "百", "十", ""]
    for gi in range(3, -1, -1):
        g = n // pows[gi] % 10000
        if g == 0:
            continue
        for k in range(4):
            d = g // vals[k] % 10
            if d == 0:
                continue
            if not (d == 1 and k < 3 and not daiji):
                out.append(_digit(d, daiji))
            out.append("拾" if daiji and k == 2 else units[k])
        out.append(_GROUP_UNITS[gi])
    return "".join(out)


class KanjiNumbers(object):
    """数を漢数字・大字で書く。0 以上 1 京（10^16）未満。

    - 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）
    - 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）
    """

    @staticmethod
    @look(ek.LOOK_KANJI_NUMBERS_TO_KANJI)
    def to_kanji(n):
        """漢数字。0 は「零」。"""
        return _build(n, False)

    @staticmethod
    @look(ek.LOOK_KANJI_NUMBERS_TO_DAIJI)
    def to_daiji(n):
        """大字（壱 弐 参 拾）。0 は「零」。"""
        return _build(n, True)

    @staticmethod
    @look(ek.LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT)
    def receipt_amount(n):
        """領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上）。"""
        if n <= 0 or n >= _MAX:
            raise HikariKitMoneyError("金額が範囲外です（1 以上 1 京未満）", ec.RECEIPT_AMOUNT_OUT_OF_RANGE)
        return "金" + _build(n, True) + "円也"

    @staticmethod
    @look(ek.LOOK_KANJI_NUMBERS_WITH_COMMAS)
    def with_commas(n):
        """3 桁区切り（-1234567 → -1,234,567）。−(2^63−1)〜2^63−1（−2^63 は範囲外）。"""
        if n < -((1 << 63) - 1):
            raise HikariKitMoneyError("範囲外です: %d" % n, com.INT64_MIN)
        return "{:,}".format(abs(n)) if n >= 0 else "-" + "{:,}".format(abs(n))
