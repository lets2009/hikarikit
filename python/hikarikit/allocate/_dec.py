"""allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ（docs/allocate-design.md の 0）。"""

from hikarikit.bizcore import check_long_arg, format_decimal, invalid, parse_decimal_parts, range_error
from hikarikit.bizcore import error_codes as bec

from .. import com_error_codes as com
from . import error_codes as ec

AMOUNT_LIMIT = 10 ** 15      # 金額（円）の絶対値はこの値未満（既存の money と同じ）
FIXED_LIMIT = 10 ** 18       # 小数点以下の桁を持つ整数（固定小数）の絶対値はこの値未満
LIST_MAX = 1000              # 一覧・表の行数の上限


def check_enum(v, n):
    """列挙の番号（0〜n−1）。外は !INVALID。"""
    if isinstance(v, bool) or not isinstance(v, int) or v < 0 or v >= n:
        raise invalid(message="番号が不正です", code=com.BAD_ENUM)
    return v


def check_longs(xs):
    """long の一覧の要素の −2^63 は !INVALID（実行役が一覧の要素まで見ない言語のための念押し）。"""
    for x in xs:
        check_long_arg(x)
    return xs


def need_items(xs):
    """一覧・表の件数の上限（1000）。超えたら !RANGE。"""
    if len(xs) > LIST_MAX:
        raise range_error("件数が多すぎます（%d 件まで）" % LIST_MAX, bec.TOO_MANY_ITEMS)
    return xs


def parse_dec(s, max_digits=18, max_frac=9):
    """小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE。"""
    v, frac = parse_decimal_parts(s)
    digits = len(s) - (1 if s.startswith("-") else 0) - (1 if "." in s else 0)
    if frac > max_frac or digits > max_digits:
        raise range_error("桁数が多すぎます", bec.DECIMAL_TOO_LONG)
    return v, frac


def parse_dec_list(items, max_digits=18, max_frac=9):
    need_items(items)
    return [parse_dec(x, max_digits, max_frac) for x in items]


def amount_ok(a):
    """金額（円）の絶対値が 10^15 未満か。外は !RANGE。"""
    if abs(a) >= AMOUNT_LIMIT:
        raise range_error("金額が範囲の外です", ec.AMOUNT_OUT_OF_RANGE)
    return a


def fmt_dec_checked(u, scale):
    """整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は !RANGE）。"""
    if abs(u) >= FIXED_LIMIT:
        raise range_error("結果が範囲の外です", ec.RESULT_OUT_OF_RANGE)
    return format_decimal(u, scale)
