"""小数の文字列（``12.345``・``-0.5``）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）。

書き方は ``-?[0-9]+(\\.[0-9]+)?``（ASCII の数字だけ。``+``・``.5``・``5.``・指数・全角・桁区切りは不可）。
"""

import re

from . import error_codes as ec
from .errors import invalid

_DEC = re.compile(r"(-?)([0-9]+)(?:\.([0-9]+))?\Z")


def parse_decimal_parts(s, where=None):
    """小数の文字列 → (符号つきの整数, 小数点以下の桁数)。``-1.50`` → (-150, 2)。形の誤りは !INVALID@where。"""
    m = _DEC.match(s) if isinstance(s, str) else None
    if not m:
        raise invalid(where, "小数ではありません", ec.NOT_DECIMAL)
    frac = m.group(3) or ""
    v = int(m.group(2) + frac)
    return (-v if m.group(1) else v), len(frac)


def parse_decimal(s, scale, allow_neg=False, where=None, max_int_digits=None):
    """小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allow_neg でないとき）・小数点以下が scale 桁を超える・
    整数部（先頭の 0 を除く）が max_int_digits 桁を超えるときは !INVALID@where。"""
    m = _DEC.match(s) if isinstance(s, str) else None
    if not m or (m.group(1) and not allow_neg):
        raise invalid(where, "小数ではありません", ec.NOT_DECIMAL)
    ip, fp = m.group(2), m.group(3) or ""
    if len(fp) > scale:
        raise invalid(where, "小数点以下の桁が多すぎます", ec.TOO_MANY_DECIMALS)
    if max_int_digits is not None and len(ip.lstrip("0")) > max_int_digits:
        raise invalid(where, "桁が多すぎます", ec.TOO_MANY_INT_DIGITS)
    v = int(ip) * 10 ** scale + (int(fp.ljust(scale, "0")) if fp else 0)
    return -v if m.group(1) else v


def format_decimal(v, scale, trim=False):
    """10^scale 倍の整数 v を小数の文字列にする（``format_decimal(-150, 2)`` → ``-1.50``）。
    trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない。"""
    neg = v < 0
    a = -v if neg else v
    if scale <= 0:
        s = str(a)
    else:
        ip, fp = divmod(a, 10 ** scale)
        f = str(fp).rjust(scale, "0")
        if trim:
            f = f.rstrip("0")
        s = str(ip) + ("." + f if f else "")
    return "-" + s if neg and a != 0 else s
