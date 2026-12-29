"""ratio.rate・ratio.series。"""

import re

from hikarikit.bizcore import invalid, range_error

from .. import com_error_codes as com
from . import error_codes as ec
from ..bizcore.scaled import (N_MAX, div_round, div_round_nock, fmt_ans, fmt_dec, need_rows, p_digits, p_mode,
                                    parse_dec, parse_dlist, pow10, realign, rescale)
from . import error_codes as ek
from ..com_error_detail import look

UNITS = (100, 1000, 1)
_DIGS = re.compile(r"[0-9]+\Z")


def dec_ratio(mn, sn, md, sd, factor, d, mode):
    """(mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
    途中（mn × factor × 10^(d+sd−sn)）は 64 ビットを超えてよい（最大で約 10^36）。"""
    num = mn * factor
    den = md
    if den < 0:
        num, den = -num, -den
    return div_round(num, den, d + sd - sn, mode)


def _col_dec(rows, c):
    ps = []
    for r in rows:
        ps.append(parse_dec(r[c]))
    if not ps:
        return [], 0
    S = max(sc for _, sc in ps)
    return [rescale(m, sc, S) for m, sc in ps], S


def _need_flag(v):
    if v < 0 or v > 1:
        raise invalid(message="0 か 1 です", code=com.BAD_ENUM)
    return v


def _series_key(s):
    if len(s) == 4 and _DIGS.match(s):
        y = int(s)
        if y < 1:
            raise range_error("0000 年は扱えません", ec.YEAR_ZERO)
        return 0, y
    if len(s) == 7 and s[4] == "-" and _DIGS.match(s[:4]) and _DIGS.match(s[5:]):
        y, mo = int(s[:4]), int(s[5:])
        if mo < 1 or mo > 12:
            raise invalid(message="月が不正です", code=ec.BAD_PERIOD_MONTH)
        if y < 1:
            raise range_error("0000 年は扱えません", ec.YEAR_ZERO)
        return 1, y * 12 + mo - 1
    raise invalid(message="期の書き方が不正です", code=ec.BAD_PERIOD_TEXT)


class Rate(object):
    """割合・伸び率（ratio.rate.*）。"""

    @staticmethod
    @look(ek.LOOK_RATE_PERCENT)
    def percent(numer, denom, unit, digits, mode):
        nm, ns = parse_dec(numer)
        dm, ds = parse_dec(denom)
        if unit < 0 or unit > 2:
            raise invalid(message="単位は 0〜2 です", code=com.BAD_ENUM)
        d, m = p_digits(digits), p_mode(mode)
        if dm == 0:
            return None
        return fmt_dec(dec_ratio(nm, ns, dm, ds, UNITS[unit], d, m), d)

    @staticmethod
    @look(ek.LOOK_RATE_SHARE)
    def share(values, digits, mode):
        xs, S = parse_dlist(values)
        d, m = p_digits(digits), p_mode(mode)
        if not xs:
            return []
        total = sum(xs)
        if total == 0:
            return None
        return [fmt_dec(dec_ratio(x, S, total, S, 100, d, m), d) for x in xs]

    @staticmethod
    @look(ek.LOOK_RATE_SHARE_FIT)
    def share_fit(values, digits):
        xs, S = parse_dlist(values)
        d = p_digits(digits)
        if any(x < 0 for x in xs):
            raise invalid(message="値が負です", code=ec.NEGATIVE_VALUE)
        if not xs:
            return []
        total = sum(xs)
        if total == 0:
            return None
        u = 100 * pow10(d)
        fl, rem = [], []
        for x in xs:
            q, r = divmod(x * u, total)
            fl.append(q)
            rem.append(r)
        left = u - sum(fl)
        order = sorted(range(len(xs)), key=lambda i: (-rem[i], i))
        for i in order[:left]:
            fl[i] += 1
        return [fmt_dec(v, d) for v in fl]

    @staticmethod
    @look(ek.LOOK_RATE_GROWTH)
    def growth(current, previous, digits, mode):
        cm, cs = parse_dec(current)
        pm, ps = parse_dec(previous)
        d, m = p_digits(digits), p_mode(mode)
        s = max(cs, ps)
        c, p = rescale(cm, cs, s), rescale(pm, ps, s)
        if p == 0:
            return None
        return fmt_dec(dec_ratio(c - p, s, abs(p), s, 100, d, m), d)

    @staticmethod
    @look(ek.LOOK_RATE_ACHIEVEMENT)
    def achievement(actual, target, cap, digits, mode):
        am, as_ = parse_dec(actual)
        tm, ts = parse_dec(target)
        d, m = p_digits(digits), p_mode(mode)
        capv = None
        if cap != "":
            cm, cs = parse_dec(cap)
            if cm < 0:
                raise invalid(message="上限が負です", code=ec.NEGATIVE_VALUE)
            capv = div_round_nock(cm, 1, d - cs, m)       # 上限は 64 ビットに入らなくてよい（比べるだけ）
        if am < 0 or tm < 0:
            raise invalid(message="実績・目標が負です", code=ec.NEGATIVE_VALUE)
        if tm == 0:
            return None
        v = dec_ratio(am, as_, tm, ts, 100, d, m)
        if capv is not None and v > capv:
            v = capv
        return fmt_ans(v, d)

    @staticmethod
    @look(ek.LOOK_RATE_CONTRIBUTION)
    def contribution(current, previous, kind, digits, mode):
        cs_, sc = parse_dlist(current)
        ps_, sp = parse_dlist(previous)
        k = _need_flag(kind)
        d, m = p_digits(digits), p_mode(mode)
        if len(cs_) != len(ps_):
            raise invalid(message="件数が違います", code=ec.COUNT_MISMATCH)
        if not cs_:
            return []
        s = max(sc, sp)
        cs2, ps2 = realign(cs_, sc, s), realign(ps_, sp, s)
        c_all = sum(cs2)
        p_all = sum(ps2)
        den = p_all if k == 0 else c_all - p_all
        if den == 0:
            return None
        return [fmt_dec(dec_ratio(c - p, s, den, s, 100, d, m), d) for c, p in zip(cs2, ps2)]

    @staticmethod
    @look(ek.LOOK_RATE_SERIES_CHANGE)
    def series_change(table, lag, digits, mode):
        rows = need_rows(table)
        if lag < 1 or lag > 1200:
            raise invalid(message="期数は 1〜1200 です", code=ec.BAD_LAG)
        d, m = p_digits(digits), p_mode(mode)
        for r in rows:
            if len(r) < 2:
                raise invalid(message="行の列が足りません", code=ec.ROW_TOO_SHORT)
        keys = [_series_key(r[0]) for r in rows]
        xs, S = _col_dec(rows, 1)
        if not rows:
            return []
        if len(set(k[0] for k in keys)) > 1:
            raise invalid(message="期の書き方がそろっていません", code=ec.PERIOD_STYLE_MIXED)
        pos = {}
        for (kind, idx), x in zip(keys, xs):
            if idx in pos:
                raise invalid(message="同じ期が 2 回あります", code=ec.DUPLICATE_PERIOD)
            pos[idx] = x
        out = []
        for r, (kind, idx), x in zip(rows, keys, xs):
            base = pos.get(idx - lag)
            if base is None:
                out.append([r[0], fmt_dec(x, S), "", "", ""])
            elif base == 0:
                out.append([r[0], fmt_dec(x, S), fmt_dec(base, S), "", ""])
            else:
                ratio = dec_ratio(x, S, base, S, 100, d, m)
                growth = dec_ratio(x - base, S, abs(base), S, 100, d, m)
                out.append([r[0], fmt_dec(x, S), fmt_dec(base, S), fmt_dec(ratio, d), fmt_dec(growth, d)])
        return out


class Series(object):
    """時系列（ratio.series.*）。"""

    @staticmethod
    @look(ek.LOOK_SERIES_MOVING_AVERAGE)
    def moving_average(values, window, partial, digits, mode):
        xs, S = parse_dlist(values)
        if window < 1 or window > N_MAX:
            raise invalid(message="窓は 1〜100000 です", code=ec.BAD_WINDOW)
        pt = _need_flag(partial)
        d, m = p_digits(digits), p_mode(mode)
        pre = [0]
        for x in xs:
            pre.append(pre[-1] + x)
        out = []
        for i in range(len(xs)):
            lo = max(0, i - window + 1)
            cnt = i - lo + 1
            if cnt < window and pt == 0:
                out.append("")
            else:
                out.append(fmt_dec(div_round(pre[i + 1] - pre[lo], cnt, d - S, m), d))
        return out

    @staticmethod
    @look(ek.LOOK_SERIES_CUMULATIVE)
    def cumulative(values):
        xs, S = parse_dlist(values)
        out, t = [], 0
        for x in xs:
            t += x
            out.append(fmt_ans(t, S))
        return out

    @staticmethod
    @look(ek.LOOK_SERIES_CUMULATIVE_SHARE)
    def cumulative_share(values, digits, mode):
        xs, S = parse_dlist(values)
        d, m = p_digits(digits), p_mode(mode)
        if not xs:
            return []
        total = sum(xs)
        if total == 0:
            return None
        out, t = [], 0
        for x in xs:
            t += x
            out.append(fmt_dec(dec_ratio(t, S, total, S, 100, d, m), d))
        return out

    @staticmethod
    @look(ek.LOOK_SERIES_INDEX)
    def index(values, base_pos, digits, mode):
        xs, S = parse_dlist(values)
        if base_pos < 1:
            raise invalid(message="基準の位置は 1 以上です", code=ec.BAD_BASE_POSITION)
        d, m = p_digits(digits), p_mode(mode)
        if base_pos > len(xs):
            raise invalid(message="基準の位置が件数を超えています", code=ec.BAD_BASE_POSITION)
        base = xs[base_pos - 1]
        if base == 0:
            return None
        return [fmt_dec(dec_ratio(x, S, base, S, 100, d, m), d) for x in xs]
