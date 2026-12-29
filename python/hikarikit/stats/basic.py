"""stats.basic: 基本の統計。値の一覧は小数の文字列のリスト（空のリストは 0 件）。"""

from hikarikit.bizcore import invalid, round_div
from hikarikit.bizcore import error_codes as bec

from .. import com_error_codes as com
from . import error_codes as ec

from ..bizcore.scaled import (ck, fmt_ans, fmt_dec, p_digits, p_mode, parse_dec, parse_dlist, pow10, scaled_div,
                     sqrt_ratio_round)
from . import error_codes as ek
from ..com_error_detail import look


def _mode_counts(xs):
    cnt = {}
    for x in xs:
        cnt[x] = cnt.get(x, 0) + 1
    return cnt


def _quantile_rat(ys, a, b, method):
    """昇順の ys（整数）の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996)。
    途中の積（値 × 分母）は 64 ビットを超えてよい。"""
    n = len(ys)

    def X(k):
        if k < 1:
            return ys[0]
        if k > n:
            return ys[n - 1]
        return ys[k - 1]

    if method == 1:
        j = (n * a + b - 1) // b
        return X(j), 1
    if method == 2:
        na = n * a
        if na % b == 0:
            j = na // b
            return X(j) + X(j + 1), 2
        return X((na + b - 1) // b), 1
    if method == 3:
        H = 2 * n * a - b
        D2 = 2 * b
        j, r = H // D2, H % D2
        gamma0 = (r == 0 and j % 2 == 0)
        return (X(j) if gamma0 else X(j + 1)), 1
    na = n * a
    if method == 4:
        H, Dn = na, b
    elif method == 5:
        H, Dn = 2 * na + b, 2 * b
    elif method == 6:
        H, Dn = (n + 1) * a, b
    elif method == 7:
        H, Dn = (n - 1) * a + b, b
    elif method == 8:
        H, Dn = (3 * n + 1) * a + b, 3 * b
    else:
        H, Dn = (8 * n + 2) * a + 3 * b, 8 * b
    j, r = H // Dn, H % Dn
    return X(j) * (Dn - r) + X(j + 1) * r, Dn


def _parse_p(p):
    """分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)。"""
    m, s = parse_dec(p)
    if s > 4 or m < 0 or m > 10 ** s:
        raise invalid(message="位置は 0〜1（小数点以下 4 桁まで）です", code=ec.BAD_QUANTILE_POSITION)
    return m, 10 ** s


def _need_method(method):
    if method < 1 or method > 9:
        raise invalid(message="方法は 1〜9 です", code=com.BAD_ENUM)
    return method


def _need_flag(v):
    if v < 0 or v > 1:
        raise invalid(message="0 か 1 です", code=com.BAD_ENUM)
    return v


def _ss(xs):
    """n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい。
    最大で n=10^5・|x−x0|<2×10^15 のとき約 4×10^40（136 ビット）。"""
    n = len(xs)
    t = 0
    q = 0
    for x in xs:
        r = x - xs[0]
        t += r
        q += r * r
    return n * q - t * t, t


def _var_den(n, kind):
    return n * n if kind == 0 else n * (n - 1)


class Stats(object):
    """基本の統計（stats.basic.*）。"""

    @staticmethod
    @look(ek.LOOK_BASIC_COUNT)
    def count(values):
        xs, _ = parse_dlist(values)
        return len(xs)

    @staticmethod
    @look(ek.LOOK_BASIC_SUM)
    def sum(values):
        xs, S = parse_dlist(values)
        return fmt_ans(sum(xs), S)

    @staticmethod
    @look(ek.LOOK_BASIC_MIN)
    def min(values):
        xs, S = parse_dlist(values)
        return fmt_dec(min(xs), S) if xs else None

    @staticmethod
    @look(ek.LOOK_BASIC_MAX)
    def max(values):
        xs, S = parse_dlist(values)
        return fmt_dec(max(xs), S) if xs else None

    @staticmethod
    @look(ek.LOOK_BASIC_RANGE)
    def range(values):
        xs, S = parse_dlist(values)
        return fmt_dec(max(xs) - min(xs), S) if xs else None

    @staticmethod
    @look(ek.LOOK_BASIC_MEAN)
    def mean(values, digits, mode):
        xs, S = parse_dlist(values)
        d, m = p_digits(digits), p_mode(mode)
        if not xs:
            return None
        return fmt_dec(scaled_div(sum(xs), len(xs), S, d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_MEDIAN)
    def median(values, digits, mode):
        xs, S = parse_dlist(values)
        d, m = p_digits(digits), p_mode(mode)
        if not xs:
            return None
        ys = sorted(xs)
        n = len(ys)
        if n % 2 == 1:
            return fmt_dec(scaled_div(ys[n // 2], 1, S, d, m), d)
        return fmt_dec(scaled_div(ys[n // 2 - 1] + ys[n // 2], 2, S, d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_MODE)
    def mode(values, tie):
        xs, S = parse_dlist(values)
        t = _need_flag(tie)
        if not xs:
            return None
        cnt = _mode_counts(xs)
        mx = max(cnt.values())
        if mx == 1:
            return None
        cands = sorted(k for k, c in cnt.items() if c == mx)
        return fmt_dec(cands[0] if t == 0 else cands[-1], S)

    @staticmethod
    @look(ek.LOOK_BASIC_MODES)
    def modes(values):
        xs, S = parse_dlist(values)
        if not xs:
            return None
        cnt = _mode_counts(xs)
        mx = max(cnt.values())
        if mx == 1:
            return None
        return [fmt_dec(k, S) for k in sorted(k for k, c in cnt.items() if c == mx)]

    @staticmethod
    @look(ek.LOOK_BASIC_QUANTILE)
    def quantile(values, p, method, digits, mode):
        xs, S = parse_dlist(values)
        num, den = _parse_p(p)
        meth = _need_method(method)
        d, m = p_digits(digits), p_mode(mode)
        if not xs:
            return None
        n_, dn = _quantile_rat(sorted(xs), num, den, meth)
        return fmt_dec(scaled_div(n_, dn, S, d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_IQR)
    def iqr(values, method, digits, mode):
        xs, S = parse_dlist(values)
        meth = _need_method(method)
        d, m = p_digits(digits), p_mode(mode)
        if not xs:
            return None
        ys = sorted(xs)
        n1, d1 = _quantile_rat(ys, 1, 4, meth)
        n3, d3 = _quantile_rat(ys, 3, 4, meth)
        return fmt_dec(scaled_div(n3 * d1 - n1 * d3, d1 * d3, S, d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_VARIANCE)
    def variance(values, kind, digits, mode):
        xs, S = parse_dlist(values)
        k = _need_flag(kind)
        d, m = p_digits(digits), p_mode(mode)
        n = len(xs)
        if n == 0 or (k == 1 and n < 2):
            return None
        w, _ = _ss(xs)
        return fmt_dec(scaled_div(w, _var_den(n, k), 2 * S, d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_STDDEV)
    def stddev(values, kind, digits, mode):
        xs, S = parse_dlist(values)
        k = _need_flag(kind)
        d, m = p_digits(digits), p_mode(mode)
        n = len(xs)
        if n == 0 or (k == 1 and n < 2):
            return None
        w, _ = _ss(xs)
        return fmt_dec(sqrt_ratio_round(w, _var_den(n, k) * pow10(2 * S), d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_COVARIANCE)
    def covariance(xs_, ys_, kind, digits, mode):
        xs, sx = parse_dlist(xs_)
        ys, sy = parse_dlist(ys_)
        k = _need_flag(kind)
        d, m = p_digits(digits), p_mode(mode)
        if len(xs) != len(ys):
            raise invalid(message="件数が違います", code=ec.COUNT_MISMATCH)
        n = len(xs)
        if n == 0 or (k == 1 and n < 2):
            return None
        tx = ty = q = 0
        for x, y in zip(xs, ys):
            rx, ry = x - xs[0], y - ys[0]
            tx += rx
            ty += ry
            q += rx * ry
        return fmt_dec(scaled_div(n * q - tx * ty, _var_den(n, k), sx + sy, d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_WEIGHTED_MEAN)
    def weighted_mean(values, weights, digits, mode):
        xs, sx = parse_dlist(values)
        ws, _ = parse_dlist(weights)
        d, m = p_digits(digits), p_mode(mode)
        if len(xs) != len(ws):
            raise invalid(message="件数が違います", code=ec.COUNT_MISMATCH)
        if any(w < 0 for w in ws):
            raise invalid(message="重みが負です", code=ec.NEGATIVE_WEIGHT)
        if not xs:
            return None
        num = sum(x * w for x, w in zip(xs, ws))
        tw = sum(ws)
        if tw == 0:
            return None
        return fmt_dec(scaled_div(num, tw, sx, d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_SQRT)
    def sqrt(value, digits, mode):
        mm, s = parse_dec(value)
        d, m = p_digits(digits), p_mode(mode)
        if mm < 0:
            raise invalid(message="負の値の平方根です", code=bec.NEGATIVE_SQRT)
        return fmt_dec(sqrt_ratio_round(mm, pow10(s), d, m), d)

    @staticmethod
    @look(ek.LOOK_BASIC_ROUND)
    def round(value, digits, mode):
        mm, s = parse_dec(value)
        d, m = p_digits(digits), p_mode(mode)
        if d >= s:
            return fmt_dec(ck(mm * pow10(d - s)), d)
        return fmt_dec(round_div(mm, pow10(s - d), m), d)
