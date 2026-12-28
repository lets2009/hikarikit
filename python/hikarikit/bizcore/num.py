"""整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。

端数処理の番号（どのモジュールも同じ）:
    0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
    **負の数は 0 を中心に対称**（絶対値で処理して符号を戻す。``money.tax.round`` と同じ）。4 は社会保険料など、使う関数だけが受ける。

``muldiv(a, b, c, mode)`` は a×b÷c を端数処理した整数。途中の積（最大で約 10^36）は 64 ビットを超えてよく、
**答えが 64 ビット（とその関数の範囲）に入るなら答えを返す**。入らなければ !RANGE。Python は整数に上限が無いのでそのまま計算する
（他の言語は 128 ビット相当の自前の部品で同じ答えにする。docs/porting-guide-4.md）。
"""

import re

from .. import com_error_codes as com
from . import error_codes as ec
from .errors import invalid, range_error

INT64_MAX = (1 << 63) - 1
INT64_MIN = -(1 << 63)
INT32_MAX = (1 << 31) - 1
INT32_MIN = -(1 << 31)

ROUND_DOWN = 0
HALF_UP = 1
ROUND_UP = 2
HALF_EVEN = 3
HALF_DOWN = 4

_INT = re.compile(r"-?[0-9]+\Z")


def is_ascii_digits(s):
    """空でなく、ASCII の 0〜9 だけか（全角数字・ほかの文字の数字は数字としない）。"""
    return len(s) > 0 and all("0" <= c <= "9" for c in s)


def check_i64(x, error=None):
    """|x| が 2^63−1 を超えたら !RANGE（64 ビットの最小値 −2^63 も使わない）。x を返す。"""
    if x > INT64_MAX or x < -INT64_MAX:
        raise error if error is not None else range_error("64 ビットの整数に入りません", ec.INT64_OVERFLOW)
    return x


def check_long_arg(x):
    """long の引数の −2^63 はどの関数でも受けない（!INVALID。docs/boundary-rules.md §3.1）。"""
    if x == INT64_MIN:
        raise invalid(message="64 ビットの最小値は受けません", code=com.INT64_MIN)
    return x


def check_round_mode(mode, allow_half_down=False):
    """端数処理の番号が 0〜3（allow_half_down なら 0〜4）でなければ !INVALID。"""
    if not isinstance(mode, int) or isinstance(mode, bool) or not (0 <= mode <= (4 if allow_half_down else 3)):
        raise invalid(message="端数処理の番号が不正です", code=com.BAD_ENUM)
    return mode


def round_div(n, d, mode):
    """n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。"""
    if d <= 0:
        raise invalid(message="割る数が 0 以下です", code=ec.BAD_DIVISOR)
    a = -n if n < 0 else n
    q, r = divmod(a, d)
    if r == 0 or mode == ROUND_DOWN:
        up = False
    elif mode == ROUND_UP:
        up = True
    else:
        twice = 2 * r
        if twice != d:
            up = twice > d
        elif mode == HALF_UP:
            up = True
        elif mode == HALF_EVEN:
            up = q % 2 == 1
        elif mode == HALF_DOWN:
            up = False
        else:
            raise invalid(message="端数処理の番号が不正です", code=com.BAD_ENUM)
    if mode not in (ROUND_DOWN, HALF_UP, ROUND_UP, HALF_EVEN, HALF_DOWN):
        raise invalid(message="端数処理の番号が不正です", code=com.BAD_ENUM)
    v = q + 1 if up else q
    return -v if n < 0 else v


def muldiv(a, b, c, mode, limit=INT64_MAX):
    """a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が limit（既定 2^63−1）を超えたら !RANGE。"""
    v = round_div(a * b, c, mode)
    if v > limit or v < -limit:
        raise range_error("答えが範囲に入りません", ec.ANSWER_OUT_OF_RANGE)
    return v


def isqrt(n):
    """n（0 以上）の平方根の整数部（ニュートン法。浮動小数点を使わない）。"""
    if n < 0:
        raise invalid(message="負の数の平方根です", code=ec.NEGATIVE_SQRT)
    if n == 0:
        return 0
    x = 1 << ((n.bit_length() + 1) // 2)
    while True:
        y = (x + n // x) // 2
        if y >= x:
            return x
        x = y


def parse_ascii_int(s, lo=None, hi=None, where=None, range_is_error=False):
    """文字列の中の整数（spec・表の欄など）。形は ``-?[0-9]+``（ASCII だけ。``+``・空白・全角は不可）で 18 桁まで。
    形の誤り・18 桁を超える・lo 未満は !INVALID@where。hi を超えると !INVALID@where（range_is_error なら !RANGE）。"""
    if not isinstance(s, str) or not _INT.match(s) or len(s.lstrip("-")) > 18:
        raise invalid(where, "整数ではありません", ec.NOT_INTEGER)
    v = int(s)
    if lo is not None and v < lo:
        raise invalid(where, "範囲の外です", ec.INTEGER_NOT_ALLOWED)
    if hi is not None and v > hi:
        if range_is_error:
            raise range_error("範囲の外です", ec.INTEGER_TOO_LARGE)
        raise invalid(where, "範囲の外です", ec.INTEGER_NOT_ALLOWED)
    return v
