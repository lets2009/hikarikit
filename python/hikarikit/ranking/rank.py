"""ranking.rank・ranking.abc。"""

from hikarikit.bizcore import invalid, parse_spec, spec_int

from .. import com_error_codes as com
from . import error_codes as ec
from ..bizcore.scaled import (DIG_FRAC, N_MAX, fmt_dec, fmt_ans, p_digits, p_mode, parse_dec, parse_dlist,
                                    pow10, realign, rescale, s_dec, scaled_div, sqrt_ratio_round, need_rows)
from . import error_codes as ek
from ..com_error_detail import look


def _col_dec(rows, c):
    """表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID。"""
    ps = []
    for r in rows:
        if len(r) <= c:
            raise invalid(message="行の列が足りません", code=ec.ROW_TOO_SHORT)
        ps.append(parse_dec(r[c]))
    if not ps:
        return [], 0
    S = max(sc for _, sc in ps)
    return [rescale(m, sc, S) for m, sc in ps], S


def _need01(v):
    if v < 0 or v > 1:
        raise invalid(message="0 か 1 です", code=com.BAD_ENUM)
    return v


def _need_ties(v):
    if v < 0 or v > 3:
        raise invalid(message="同順位の付け方は 0〜3 です", code=com.BAD_ENUM)
    return v


def _order_idx(xs, order):
    """順位づけの並び（順位 1 が先頭）。同じ値は入力の順。"""
    if order == 0:
        return sorted(range(len(xs)), key=lambda i: (-xs[i], i))
    return sorted(range(len(xs)), key=lambda i: (xs[i], i))


def _ranks(xs, order, ties):
    """各要素の順位（文字列）を入力の順に返す。"""
    idx = _order_idx(xs, order)
    out = [None] * len(xs)
    pos = 0
    dense = 0
    while pos < len(idx):
        q = pos
        while q < len(idx) and xs[idx[q]] == xs[idx[pos]]:
            q += 1
        dense += 1
        k = q - pos
        for t in range(pos, q):
            if ties == 0:
                r = str(pos + 1)
            elif ties == 1:
                r = str(dense)
            elif ties == 2:
                v2 = 2 * (pos + 1) + k - 1
                r = "%d.%d" % (v2 // 2, 5 if v2 % 2 else 0)
            else:
                r = str(t + 1)
            out[idx[t]] = r
        pos = q
    return out, idx


def _ss(xs):
    """n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）と Σ(x−x0)。"""
    n = len(xs)
    t = q = 0
    for x in xs:
        r = x - xs[0]
        t += r
        q += r * r
    return n * q - t * t, t


class Rank(object):
    """順位づけ（ranking.rank.*）。"""

    @staticmethod
    @look(ek.LOOK_RANK_RANK)
    def rank(values, order, ties):
        xs, _ = parse_dlist(values)
        o, t = _need01(order), _need_ties(ties)
        return _ranks(xs, o, t)[0]

    @staticmethod
    @look(ek.LOOK_RANK_RANK_TABLE)
    def rank_table(table, order, ties):
        rows = need_rows(table)
        o, t = _need01(order), _need_ties(ties)
        xs, _ = _col_dec(rows, 1)
        rk, idx = _ranks(xs, o, t)
        return [[rows[i][0], rows[i][1], rk[i]] for i in idx]

    @staticmethod
    @look(ek.LOOK_RANK_TOP_N)
    def top_n(table, n, order, with_ties):
        rows = need_rows(table)
        if n < 0:
            raise invalid(message="件数が負です", code=ec.TOP_N_NEGATIVE)
        if n > N_MAX:
            from hikarikit.bizcore import range_error
            raise range_error("件数が多すぎます", ec.TOP_N_TOO_LARGE)
        o = _need01(order)
        xs, _ = _col_dec(rows, 1)
        rk, idx = _ranks(xs, o, 0)
        if n == 0 or not rows:
            return []
        cut = min(n, len(idx))
        if with_ties:
            while cut < len(idx) and xs[idx[cut]] == xs[idx[cut - 1]]:
                cut += 1
        return [[rk[i], rows[i][0], rows[i][1]] for i in idx[:cut]]

    @staticmethod
    @look(ek.LOOK_RANK_PERCENT_RANK)
    def percent_rank(values, value, digits, mode):
        xs, S = parse_dlist(values)
        vm, vs = parse_dec(value)
        d, m = p_digits(digits), p_mode(mode)
        S2 = max(S, vs)
        xs2 = realign(xs, S, S2)
        v2 = rescale(vm, vs, S2)
        n = len(xs2)
        if n < 2 or v2 not in xs2:
            return None
        less = sum(1 for x in xs2 if x < v2)
        return fmt_dec(scaled_div(less * 100, n - 1, 0, d, m), d)

    @staticmethod
    @look(ek.LOOK_RANK_DEVIATION_SCORE)
    def deviation_score(values, digits, mode):
        xs, _ = parse_dlist(values)
        d, m = p_digits(digits), p_mode(mode)
        n = len(xs)
        if n == 0:
            return []
        w, tt = _ss(xs)
        out = []
        base = 50 * pow10(d)
        for x in xs:
            if w == 0:
                out.append(fmt_dec(base, d))
                continue
            dev = n * (x - xs[0]) - tt              # n·x − Σx（桁数 S のまま）。dev² は最大約 10^41（137 ビット）
            v = sqrt_ratio_round(dev * dev, w, d + 1, m)
            out.append(fmt_ans(base + (-v if dev < 0 else v), d))
        return out


def _pct2(sp, name):
    """spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前。"""
    mm, sc = s_dec(sp, name)
    if sc > 2:
        raise invalid(name, "小数点以下は 2 桁までです", code=ec.PERCENT_TOO_MANY_DECIMALS)
    return mm * 10 ** (2 - sc)


def _pct2_arg(s):
    mm, sc = parse_dec(s)
    if sc > 2:
        raise invalid(message="小数点以下は 2 桁までです", code=ec.PERCENT_TOO_MANY_DECIMALS)
    return mm * 10 ** (2 - sc)


ABC_KNOWN = ("a", "b", "edge", "digits", "mode")


class Abc(object):
    """ABC 分析（ranking.abc.*）。"""

    @staticmethod
    @look(ek.LOOK_ABC_CLASSIFY)
    def classify(table, spec):
        rows = need_rows(table)
        sp = parse_spec(spec, ABC_KNOWN, required=("a", "b"))
        a100 = _pct2(sp, "a")         # 境目は会社・業界ごとに違うので既定値を持たない
        b100 = _pct2(sp, "b")
        if not (0 < a100 < b100 <= 10000):
            raise invalid("b", "境目は 0 < a < b <= 100 です", code=ec.BAD_ABC_BOUNDARY)
        edge = spec_int(sp, "edge", 0, 1, default=0)
        d = spec_int(sp, "digits", 0, DIG_FRAC, default=2)
        m = spec_int(sp, "mode", 0, 3, default=1)
        xs, S = _col_dec(rows, 1)
        if any(x < 0 for x in xs):
            raise invalid(message="金額が負です", code=ec.NEGATIVE_AMOUNT)
        if not rows:
            return []
        total = sum(xs)
        if total == 0:
            raise invalid(message="合計が 0 です", code=ec.TOTAL_ZERO)
        idx = sorted(range(len(xs)), key=lambda i: (-xs[i], i))
        out = []
        cum = 0
        for rk, i in enumerate(idx, 1):
            before = cum
            cum += xs[i]
            ref = cum if edge == 0 else before
            lhs = ref * 10000
            if edge == 0:
                cls = "A" if lhs <= a100 * total else ("B" if lhs <= b100 * total else "C")
            else:
                cls = "A" if lhs < a100 * total else ("B" if lhs < b100 * total else "C")
            share = scaled_div(xs[i] * 100, total, 0, d, m)
            cs = scaled_div(cum * 100, total, 0, d, m)
            out.append([str(rk), rows[i][0], fmt_dec(xs[i], S), fmt_dec(share, d), fmt_dec(cs, d), cls])
        return out

    @staticmethod
    @look(ek.LOOK_ABC_SUMMARY)
    def summary(result, digits, mode):
        rows = need_rows(result)
        d, m = p_digits(digits), p_mode(mode)
        xs, S = _col_dec(rows, 2)
        for r in rows:
            if len(r) < 6 or r[5] not in ("A", "B", "C"):
                raise invalid(message="classify の結果の形ではありません", code=ec.BAD_CLASSIFY_RESULT)
        cnt = {"A": 0, "B": 0, "C": 0}
        amt = {"A": 0, "B": 0, "C": 0}
        total = 0
        for r, x in zip(rows, xs):
            cnt[r[5]] += 1
            amt[r[5]] += x
            total += x
        if total == 0:
            return None
        return [[c, str(cnt[c]), fmt_ans(amt[c], S), fmt_dec(scaled_div(amt[c] * 100, total, 0, d, m), d)] for c in "ABC"]

    @staticmethod
    @look(ek.LOOK_ABC_PARETO_COUNT)
    def pareto_count(values, pct):
        xs, _ = parse_dlist(values)
        p = _pct2_arg(pct)
        if not (0 < p <= 10000):
            raise invalid(message="累積構成比は 0 より大きく 100 以下です", code=ec.BAD_PARETO_PERCENT)
        if any(x < 0 for x in xs):
            raise invalid(message="金額が負です", code=ec.NEGATIVE_AMOUNT)
        total = sum(xs)
        if total == 0:
            return None
        cum = 0
        ys = sorted(xs, reverse=True)
        for k, x in enumerate(ys[:-1], 1):      # 最後の 1 件まで足せば合計になるので、そこは確かめずに件数を返す
            cum += x
            if cum * 10000 >= p * total:
                return k
        return len(ys)
