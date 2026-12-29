"""繰り返しの予定（関数 id ``dates.terms.recur_next``）。"""

from ..bizcore import invalid, parse_spec, range_error, spec_int
from ..dates_calc._core import DateErrorKind, HikariKitDateError, MAX_ORD, date_of, dim, from_ord, iso_wd, ord_of, to_ord
from ..dates_calc._core import LIST_LIMIT as _STEP_LIMIT, MIN_ORD
from ..dates_calendar.company_calendar import _is_bd, _month_days
from ..bizcore import error_codes as bec
from ..dates import error_codes as dec
from ..dates_calendar import error_codes as calc
from . import error_codes as ec
from ._util import LIST_LIMIT, parse_calendar
from . import error_codes as ek
from ..com_error_detail import look

_REC_COMMON = ("type", "include", "adjust")
_REC_KEYS = {
    "daily": ("interval",),
    "weekly": ("interval", "weekday"),
    "monthly_day": ("interval", "day", "short"),
    "monthly_end": ("interval",),
    "monthly_nth": ("interval", "nth", "weekday"),
    "monthly_bd": ("interval", "nth"),
    "yearly": ("interval", "month", "day", "short"),
}
_REC_INTERVAL_MAX = {"daily": 3700, "weekly": 520, "monthly_day": 120, "monthly_end": 120,
                     "monthly_nth": 120, "monthly_bd": 120, "yearly": 100}
_WD = ("mon", "tue", "wed", "thu", "fri", "sat", "sun")
_REC_SCAN_LIMIT = 200000
_REC_BACK = 62          # 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか


def _parse_rule(rule):
    allowed = set(_REC_COMMON)
    for ks in _REC_KEYS.values():
        allowed.update(ks)
    spec = parse_spec(rule, tuple(sorted(allowed)))
    typ = spec.get("type")
    if typ not in _REC_KEYS:
        raise invalid("type", code=ec.BAD_RULE)
    for k in spec:
        if k not in _REC_COMMON and k not in _REC_KEYS[typ]:
            raise invalid(k, code=ec.SPEC_KEY_NOT_ALLOWED)
    r = {"type": typ}
    r["interval"] = spec_int(spec, "interval", 1, _REC_INTERVAL_MAX[typ], default=1)
    r["include"] = spec_int(spec, "include", 0, 1, default=0)
    r["adjust"] = spec_int(spec, "adjust", 0, 4, default=0)
    if "short" in _REC_KEYS[typ]:
        sh = spec.get("short", "clip")
        if sh not in ("clip", "skip"):
            raise invalid("short", code=ec.BAD_RULE)
        r["short"] = sh
    if typ == "weekly":
        if "weekday" not in spec:
            raise invalid("weekday", code=ec.BAD_RULE)
        items = spec["weekday"].split(",")
        if any(t not in _WD for t in items):
            raise invalid("weekday", code=ec.BAD_RULE)
        r["weekday"] = sorted(set(_WD.index(t) + 1 for t in items))
    if typ == "monthly_day":
        r["day"] = spec_int(spec, "day", 1, 31)
    if typ == "monthly_nth":
        nth = spec_int(spec, "nth", -5, 5)
        if nth == 0:
            raise invalid("nth", code=ec.BAD_RULE)
        r["nth"] = nth
        wd = spec.get("weekday")
        if wd not in _WD:
            raise invalid("weekday", code=ec.BAD_RULE)
        r["weekday"] = _WD.index(wd) + 1
    if typ == "monthly_bd":
        nth = spec_int(spec, "nth", -23, 23)
        if nth == 0:
            raise invalid("nth", code=ec.BAD_RULE)
        r["nth"] = nth
    if typ == "yearly":
        r["month"] = spec_int(spec, "month", 1, 12)
        r["day"] = spec_int(spec, "day", 1, 31)
        if r["day"] > dim(2000, r["month"]):
            raise invalid("day", code=ec.BAD_RULE)
    return r


def _candidates(r, anchor, lo, cal):
    """anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す。9999-12-31 を超えたら終わり"""
    typ, itv = r["type"], r["interval"]
    scans = 0
    if typ == "daily":
        k = max(0, -((anchor - lo) // itv))
        while True:
            c = anchor + k * itv
            if c > MAX_ORD:
                return
            yield c
            k += 1
    if typ == "weekly":
        w0 = anchor - (iso_wd(anchor) - 1)
        step = 7 * itv
        k = max(0, (lo - w0) // step)
        while True:
            base = w0 + k * step
            if base > MAX_ORD:
                return
            for wd in r["weekday"]:
                c = base + wd - 1
                if c >= anchor and c >= lo:
                    if c > MAX_ORD:
                        return
                    yield c
            k += 1
    ay, am, _ = from_ord(anchor)
    if typ == "yearly":
        k = max(0, (from_ord(lo)[0] - ay) // itv)
        while True:
            y = ay + k * itv
            if y > 9999:
                return
            scans += 1
            if scans > _REC_SCAN_LIMIT:
                raise range_error("探す範囲が広すぎます", ec.SEARCH_TOO_WIDE)
            mo, d = r["month"], r["day"]
            if d <= dim(y, mo):
                c = to_ord(y, mo, d)
            elif r["short"] == "clip":
                c = to_ord(y, mo, dim(y, mo))
            else:
                c = None
            if c is not None and c >= anchor and c >= lo:
                yield c
            k += 1
    idx0 = ay * 12 + am - 1
    ly, lm, _ = from_ord(lo)
    k = max(0, (ly * 12 + lm - 1 - idx0) // itv)
    while True:
        y, m = divmod(idx0 + k * itv, 12)
        m += 1
        if y > 9999:
            return
        scans += 1
        if scans > _REC_SCAN_LIMIT:
            raise range_error("探す範囲が広すぎます", ec.SEARCH_TOO_WIDE)
        dm = dim(y, m)
        c = None
        if typ == "monthly_day":
            if r["day"] <= dm:
                c = to_ord(y, m, r["day"])
            elif r["short"] == "clip":
                c = to_ord(y, m, dm)
        elif typ == "monthly_end":
            c = to_ord(y, m, dm)
        elif typ == "monthly_nth":
            nth, wd = r["nth"], r["weekday"]
            if nth > 0:
                first = to_ord(y, m, 1)
                day = 1 + (wd - iso_wd(first)) % 7 + (nth - 1) * 7
            else:
                last = to_ord(y, m, dm)
                day = dm - (iso_wd(last) - wd) % 7 - (-nth - 1) * 7
            if 1 <= day <= dm:
                c = to_ord(y, m, day)
        else:                                   # monthly_bd
            try:
                c = cal.nth_bd(y, m, r["nth"])
            except HikariKitDateError as e:
                if e.kind != DateErrorKind.INVALID:
                    raise
        if c is not None and c >= anchor and c >= lo:
            yield c
        k += 1


#: カレンダーを引く回数の上限（1 回の呼び出しで。休みが多い定義でも計算の時間を抑える。超えたら !RANGE）。
#: 数えるのは「その日が営業日か」を調べた回数: 寄せる（その日 1 回＋次・前へ 1 日ずつ）と、第 n 営業日（月の頭か末から 1 日ずつ）。
REC_BD_BUDGET = 300000


class _Budget:
    """カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本 tools/dates_terms_ref.py の _Budget と同じ順で数える）。"""

    def __init__(self, cal):
        self.cal, self.n = cal, 0

    def bd(self, d):
        self.n += 1
        if self.n > REC_BD_BUDGET:
            raise range_error("カレンダーを調べる回数が多すぎます", ec.SEARCH_TOO_WIDE)
        return _is_bd(self.cal, d)

    def step(self, d, direction):
        c = d
        for _ in range(_STEP_LIMIT):
            c += direction
            if c < MIN_ORD or c > MAX_ORD:
                raise range_error("日付が範囲外です", dec.DATE_OUT_OF_RANGE)
            if self.bd(c):
                return c
        raise range_error("3,700 日探しても営業日がありません", calc.NO_BUSINESS_DAY_IN_LIMIT)

    def adjust(self, d, mode):
        if mode == 0 or self.bd(d):
            return d
        if mode == 1:
            return self.step(d, 1)
        if mode == 2:
            return self.step(d, -1)
        ym = from_ord(d)[:2]
        if mode == 3:
            f = self.step(d, 1)
            return f if from_ord(f)[:2] == ym else self.step(d, -1)
        p = self.step(d, -1)
        return p if from_ord(p)[:2] == ym else self.step(d, 1)

    def nth_bd(self, y, m, k):
        days = _month_days(y, m)
        if k < 0:
            days = reversed(days)
        c = 0
        for d in days:
            if self.bd(d):
                c += 1
                if c == abs(k):
                    return d
        raise HikariKitDateError(DateErrorKind.INVALID, "その月に無い営業日です", dec.NOT_ENOUGH_BUSINESS_DAYS)


class Recur:
    """繰り返しの予定（関数 id ``dates.terms.recur_next``）。"""

    @staticmethod
    @look(ek.LOOK_TERMS_RECUR_NEXT)
    def recur_next(rule, anchor, from_date, n, calendar):
        """規則 rule（``type=monthly_nth;nth=2;weekday=tue`` など）の予定を、起点 anchor から数えて from_date より後（``include=1`` ならその日も）の
        n 件（1〜3700）返す。休みの日の寄せ方は規則の ``adjust``。9999-12-31 までに n 件なければ !RANGE。"""
        r = _parse_rule(rule)
        if n < 1:
            raise invalid(message="個数は 1 以上です", code=ec.BAD_COUNT)
        if n > LIST_LIMIT:
            raise range_error("個数は 3700 までです", bec.TOO_MANY_ITEMS)
        cal = _Budget(parse_calendar(calendar))
        a, f = ord_of(anchor), ord_of(from_date)
        lo = max(a, f + (0 if r["include"] else 1))
        raw_lo = max(a, lo - _REC_BACK)
        out, last = [], 0
        for c in _candidates(r, a, raw_lo, cal):
            adj = cal.adjust(c, r["adjust"])
            if adj <= last:
                continue
            last = adj
            if adj >= lo:
                out.append(date_of(adj))
                if len(out) == n:
                    return out
        raise range_error("予定が 9999-12-31 までに足りません", dec.DATE_OUT_OF_RANGE)
