"""aggregate.period・age・histogram・cross・group。"""

import datetime
import re

from hikarikit.bizcore import invalid, parse_spec, range_error, spec_int
from hikarikit.dates_calc import DateCalc
from hikarikit.dates_terms import Terms
from hikarikit.bizcore import error_codes as bec
from hikarikit.dates_calc import error_codes as cec

from .. import com_error_codes as com
from . import error_codes as ec
from ..bizcore.scaled import (DIG_FRAC, ck, fmt_ans, fmt_dec, need_list, need_rows, parse_dec, parse_dlist, realign,
                                    rescale, s_dec, scaled_div)
from . import error_codes as ek
from ..com_error_detail import look

SPAN_MAX = 36600        # 期間の一覧・欠けた期間の補いで数える日数の上限
AGE_MAX = 200
HIST_MAX = 10000

_ISO = re.compile(r"([0-9]{4})-([0-9]{2})-([0-9]{2})\Z")


def _pdate(s):
    """YYYY-MM-DD（ゼロ埋め・半角）→ date。形の誤り・存在しない日・0000 年は !INVALID。"""
    m = _ISO.match(s) if isinstance(s, str) else None
    if not m:
        raise invalid(message="日付の形が不正です", code=cec.DATE_FORMAT)
    try:
        return datetime.date(int(m.group(1)), int(m.group(2)), int(m.group(3)))
    except ValueError:
        raise invalid(message="存在しない日付です", code=com.NO_SUCH_DATE)


def _col_dec(rows, c):
    ps = []
    for r in rows:
        if len(r) <= c:
            raise invalid(message="行の列が足りません", code=ec.ROW_TOO_SHORT)
        ps.append(parse_dec(r[c]))
    if not ps:
        return [], 0
    S = max(sc for _, sc in ps)
    return [rescale(m, sc, S) for m, sc in ps], S


def _fiscal_month(d, closing, naming):
    """月度は dates_terms と同じ答え（締め日 0〜31・0 と 31 は月末・naming 0 か 1）。"""
    return Terms.fiscal_month(d, closing, naming)


PERIOD_KNOWN = ("start", "closing", "naming", "fill")


def _period_args(spec, unit):
    """指定を読む。年度の始まりの月 start は単位 3〜5、締め日 closing は単位 7 で必須（会社ごとに違うので既定値を持たない）。
    closing は 0〜31（0 と 31 は月末。dates_terms と同じ）、naming は 0（期間の終わりの月）か 1（期間の始まりの月。締め日 0〜28 だけ）。"""
    sp = parse_spec(spec, PERIOD_KNOWN)
    if unit in (3, 4, 5) and "start" not in sp:
        raise invalid("start", "start が必要です", code=bec.SPEC_MISSING_NAME)
    if unit == 7 and "closing" not in sp:
        raise invalid("closing", "closing が必要です", code=bec.SPEC_MISSING_NAME)
    start = spec_int(sp, "start", 1, 12, default=4)
    closing = spec_int(sp, "closing", 0, 31, default=31)
    naming = spec_int(sp, "naming", 0, 1, default=0)
    if unit == 7 and naming == 1 and closing > 28:
        raise invalid("naming", "naming=1 の締め日は 0〜28 です", code=ec.BAD_NAMING_CLOSING)
    fill = spec_int(sp, "fill", 0, 1, default=0)
    return start, closing, naming, fill


def _need_unit(unit):
    if unit < 0 or unit > 7:
        raise invalid(message="単位は 0〜7 です", code=com.BAD_ENUM)
    return unit


def period_label(d, unit, start, closing, naming):
    if unit == 0:
        return d.isoformat()
    if unit == 1:
        return "%04d-W%02d" % (DateCalc.iso_week_year(d), DateCalc.iso_week(d))
    if unit == 2:
        return "%04d-%02d" % (d.year, d.month)
    if unit == 3:
        return "%04d-Q%d" % (DateCalc.fiscal_year(d, start), DateCalc.fiscal_quarter(d, start))
    if unit == 4:
        return "%04d-H%d" % (DateCalc.fiscal_year(d, start), DateCalc.fiscal_half(d, start))
    if unit == 5:
        return "%04d" % DateCalc.fiscal_year(d, start)
    if unit == 6:
        return "%04d" % d.year
    return _fiscal_month(d, closing, naming)


def _all_labels(d1, d2, unit, start, closing, naming):
    n1, n2 = d1.toordinal(), d2.toordinal()
    if n2 - n1 > SPAN_MAX:
        raise range_error("期間が長すぎます", ec.PERIOD_TOO_LONG)
    seen = set()
    for n in range(n1, n2 + 1):
        seen.add(period_label(datetime.date.fromordinal(n), unit, start, closing, naming))
    return sorted(seen)


class Period(object):
    """期間の名前（aggregate.period.*）。"""

    @staticmethod
    @look(ek.LOOK_PERIOD_PERIOD_OF)
    def period_of(date, unit, spec):
        d = _pdate(date)
        u = _need_unit(unit)
        start, closing, naming, _ = _period_args(spec, u)
        return period_label(d, u, start, closing, naming)

    @staticmethod
    @look(ek.LOOK_PERIOD_LIST_PERIODS)
    def list_periods(from_date, to_date, unit, spec):
        a, b = _pdate(from_date), _pdate(to_date)
        u = _need_unit(unit)
        start, closing, naming, _ = _period_args(spec, u)
        if a > b:
            raise invalid(message="開始が終了より後です", code=cec.PERIOD_REVERSED)
        return _all_labels(a, b, u, start, closing, naming)

    @staticmethod
    @look(ek.LOOK_PERIOD_BY_PERIOD)
    def by_period(table, unit, spec):
        rows = need_rows(table)
        u = _need_unit(unit)
        start, closing, naming, fill = _period_args(spec, u)
        dates = []
        for r in rows:
            if len(r) < 2:
                raise invalid(message="行の列が足りません", code=ec.ROW_TOO_SHORT)
            dates.append(_pdate(r[0]))
        xs, S = _col_dec(rows, 1)
        if not rows:
            return []
        agg = {}
        for d, x in zip(dates, xs):
            lab = period_label(d, u, start, closing, naming)
            c, t = agg.get(lab, (0, 0))
            agg[lab] = (c + 1, t + x)
        if fill:
            labs = _all_labels(min(dates), max(dates), u, start, closing, naming)
        else:
            labs = sorted(agg)
        return [[lab, str(agg.get(lab, (0, 0))[0]), fmt_ans(agg.get(lab, (0, 0))[1], S)] for lab in labs]


def _age(birth, on):
    a = on.year - birth.year
    if on.month * 100 + on.day < birth.month * 100 + birth.day:
        a -= 1
    return a


def _need_band(width, open_from):
    if width < 1 or width > 100:
        raise invalid(message="幅は 1〜100 です", code=ec.BAD_BAND_WIDTH)
    if open_from < 0 or open_from > AGE_MAX:
        raise invalid(message="まとめる年齢は 0〜200 です", code=ec.BAD_OPEN_FROM)
    if open_from > 0 and open_from % width != 0:
        raise invalid(message="まとめる年齢は幅の倍数です", code=ec.BAD_OPEN_FROM)


class Age(object):
    """年齢階級（aggregate.age.*）。"""

    @staticmethod
    @look(ek.LOOK_AGE_AGE_BAND)
    def age_band(age, width, open_from):
        if age < 0:
            raise invalid(message="年齢が負です", code=ec.AGE_NEGATIVE)
        if age > AGE_MAX:
            raise range_error("年齢は 200 までです", ec.AGE_TOO_LARGE)
        _need_band(width, open_from)
        if open_from > 0 and age >= open_from:
            return "%d+" % open_from
        lo = age // width * width
        return "%d-%d" % (lo, lo + width - 1)

    @staticmethod
    @look(ek.LOOK_AGE_BY_AGE_BAND)
    def by_age_band(births, asof, width, open_from):
        bs = need_list(births)
        on = _pdate(asof)
        _need_band(width, open_from)
        ds = [_pdate(b) for b in bs]
        if any(d > on for d in ds):
            raise invalid(message="基準日より後の生年月日があります", code=ec.BIRTH_AFTER_BASE_DATE)
        if not ds:
            return []
        ages = [_age(d, on) for d in ds]
        if max(ages) > AGE_MAX:
            raise range_error("年齢は 200 までです", ec.AGE_TOO_LARGE)
        key = [(open_from if (open_from > 0 and a >= open_from) else a // width * width) for a in ages]
        lo, hi = min(key), max(key)
        cnt = {}
        for k in key:
            cnt[k] = cnt.get(k, 0) + 1
        out = []
        k = lo
        while k <= hi:
            lab = ("%d+" % open_from) if (open_from > 0 and k >= open_from) else "%d-%d" % (k, k + width - 1)
            out.append([lab, str(cnt.get(k, 0))])
            k += width
        return out


HIST_KNOWN = ("width", "start", "right")


def _class_index(x, w, st, right):
    q = x - st
    if right == 0:
        return q // w
    return -((-q) // w) - 1


class Histogram(object):
    """度数分布（aggregate.histogram.*）。"""

    @staticmethod
    @look(ek.LOOK_HISTOGRAM_BINS)
    def bins(values, spec):
        xs, S = parse_dlist(values)
        sp = parse_spec(spec, HIST_KNOWN, required=("width",))
        wm, ws = s_dec(sp, "width")
        sm, ss = s_dec(sp, "start") if "start" in sp else (0, 0)
        right = spec_int(sp, "right", 0, 1, default=0)
        if wm <= 0:
            raise invalid("width", "階級の幅は正です", code=ec.BAD_CLASS_WIDTH)
        if not xs:
            return []
        sh = max(S, ws, ss)
        xs2 = realign(xs, S, sh)
        w = rescale(wm, ws, sh)
        st = rescale(sm, ss, sh)
        ks = [_class_index(x, w, st, right) for x in xs2]
        k0, k1 = min(ks), max(ks)
        if k1 - k0 + 1 > HIST_MAX:
            raise range_error("階級が多すぎます", ec.TOO_MANY_CLASSES)
        cnt = {}
        for k in ks:
            cnt[k] = cnt.get(k, 0) + 1
        out = []
        for k in range(k0, k1 + 1):
            lo = st + k * w
            out.append([fmt_ans(lo, sh), fmt_ans(lo + w, sh), str(cnt.get(k, 0))])
        return out

    @staticmethod
    @look(ek.LOOK_HISTOGRAM_CLASS_OF)
    def class_of(value, width, start, right):
        vm, vs = parse_dec(value)
        wm, ws = parse_dec(width)
        sm, ss = parse_dec(start)
        if right < 0 or right > 1:
            raise invalid(message="right は 0 か 1 です", code=com.BAD_ENUM)
        if wm <= 0:
            raise invalid(message="階級の幅は正です", code=ec.BAD_CLASS_WIDTH)
        sh = max(vs, ws, ss)
        x = rescale(vm, vs, sh)
        w = rescale(wm, ws, sh)
        st = rescale(sm, ss, sh)
        k = _class_index(x, w, st, right)
        lo = st + k * w
        return [fmt_ans(lo, sh), fmt_ans(lo + w, sh)]


CROSS_KNOWN = ("agg", "order", "total", "label")
GROUP_KNOWN = ("order", "digits", "mode")


def _order_keys(keys_in_order, order):
    return list(keys_in_order) if order == "first" else sorted(keys_in_order)


class Cross(object):
    """クロス集計（aggregate.cross.*）。"""

    @staticmethod
    @look(ek.LOOK_CROSS_CROSSTAB)
    def crosstab(table, spec):
        rows = need_rows(table)
        sp = parse_spec(spec, CROSS_KNOWN)
        agg = sp.get("agg", "sum")
        order = sp.get("order", "first")
        total = spec_int(sp, "total", 0, 1, default=0)
        label = sp.get("label", "合計")
        if agg not in ("sum", "count"):
            raise invalid("agg", "agg は sum か count です", code=ec.BAD_AGG)
        if order not in ("first", "asc"):
            raise invalid("order", "order は first か asc です", code=ec.BAD_ORDER)
        for r in rows:
            if len(r) < (3 if agg == "sum" else 2):
                raise invalid(message="行の列が足りません", code=ec.ROW_TOO_SHORT)
        if agg == "sum":
            xs, S = _col_dec(rows, 2)
        else:
            xs, S = [0] * len(rows), 0
        if not rows:
            return []
        rk, ck_ = {}, {}
        for r in rows:
            rk.setdefault(r[0], True)
            ck_.setdefault(r[1], True)
        rkeys = _order_keys(rk, order)
        ckeys = _order_keys(ck_, order)
        cell = {}
        for r, x in zip(rows, xs):
            key = (r[0], r[1])
            cell[key] = cell.get(key, 0) + (x if agg == "sum" else 1)

        def f(v):
            return fmt_ans(v, S) if agg == "sum" else str(ck(v))

        out = [[""] + ckeys + ([label] if total else [])]
        coltot = [0] * len(ckeys)
        grand = 0
        for rkey in rkeys:
            line = [rkey]
            rt = 0
            for j, ckey in enumerate(ckeys):
                v = cell.get((rkey, ckey), 0)
                line.append(f(v))
                rt += v
                coltot[j] += v
            grand += rt
            if total:
                line.append(f(rt))
            out.append(line)
        if total:
            out.append([label] + [f(v) for v in coltot] + [f(grand)])
        return out


class Group(object):
    """キーごとの集計（aggregate.group.*）。"""

    @staticmethod
    @look(ek.LOOK_GROUP_GROUP_BY)
    def group_by(table, spec):
        rows = need_rows(table)
        sp = parse_spec(spec, GROUP_KNOWN)
        order = sp.get("order", "first")
        d = spec_int(sp, "digits", 0, DIG_FRAC, default=2)
        m = spec_int(sp, "mode", 0, 3, default=1)
        if order not in ("first", "asc"):
            raise invalid("order", "order は first か asc です", code=ec.BAD_ORDER)
        xs, S = _col_dec(rows, 1)
        if not rows:
            return []
        g = {}
        for r, x in zip(rows, xs):
            g.setdefault(r[0], []).append(x)
        out = []
        for key in _order_keys(g, order):
            v = g[key]
            t = sum(v)
            out.append([key, str(len(v)), fmt_ans(t, S), fmt_dec(min(v), S), fmt_dec(max(v), S),
                        fmt_dec(scaled_div(t, len(v), S, d, m), d)])
        return out
