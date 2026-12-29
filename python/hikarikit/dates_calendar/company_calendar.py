"""会社のカレンダー：文字で書いた定義（``base=std;weekly=wed;dates=…``）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。

定義の書き方・誤りの場所つきの INVALID（``HikariKitCalendarError.where``）は ``docs/dates-ext.md``。
祝日を使う定義（``holiday=jp``・``base`` が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
"""

from ..dates_calc._core import (
    HOL_MAX, HOL_MIN, LIST_LIMIT, MAX_ORD, MIN_ORD, WD_KANJI, HikariKitDateError, chk, date_of, dim, fmt_date,
    from_ord, holiday_name, isdig, iso_wd, need_month, need_year, ord_of, parse_iso, range_error, to_ord)
from .. import com_error_codes as com
from ..dates import error_codes as dec
from ..dates_calc import error_codes as cec
from . import error_codes as ec
from .errors import invalid_at
from . import error_codes as ek
from ..com_error_detail import look

_WS = " \t\r\n　"

CAL_WD = ("mon", "tue", "wed", "thu", "fri", "sat", "sun")
CAL_NAMES = ("base", "weekly", "nth", "yearly", "holiday", "dates", "work")
CAL_BASES = ("none", "std", "bank", "gov")


class Cal(object):
    """読み込んだカレンダーの定義"""

    def __init__(self):
        self.base = "none"
        self.weekly = set()                # ISO の曜日
        self.nth = []                      # (n, 曜日)
        self.yearly = []                   # ((月, 日), (月, 日))
        self.holiday = "none"
        self.dates = []                    # (通日, 通日)
        self.work = []
        self.text = ""
        self.uses_holiday = False


def _items(value):
    return [x for x in value.split(",")] if value != "" else []


def _parse_md(t, name, idx):
    if len(t) != 5 or t[2] != "-" or not isdig(t[:2]) or not isdig(t[3:]):
        raise invalid_at("%s:%d" % (name, idx), code=ec.BAD_YEARLY_ITEM)
    m, d = int(t[:2]), int(t[3:])
    if m < 1 or m > 12 or d < 1 or d > dim(2000, m):      # 2/29 は書いてよい（うるう年だけ休み）
        raise invalid_at("%s:%d" % (name, idx), code=ec.BAD_YEARLY_ITEM)
    return (m, d)


def _parse_date_item(t, name, idx):
    parts = t.split("..")
    if len(parts) > 2:
        raise invalid_at("%s:%d" % (name, idx), code=ec.BAD_DATE_ITEM)
    try:
        a = parse_iso(parts[0])
        b = a if len(parts) == 1 else parse_iso(parts[1])
    except HikariKitDateError:
        raise invalid_at("%s:%d" % (name, idx), code=ec.BAD_DATE_ITEM)
    if a > b:
        raise invalid_at("%s:%d" % (name, idx), code=ec.BAD_DATE_ITEM)
    return (a, b)


def _parse_calendar_uncached(text):
    """カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは !INVALID@名前。
    値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は !INVALID@名前。"""
    cal = Cal()
    s = "".join(c for c in text if c not in _WS)
    seen = set()
    for seg in s.split(";"):
        if seg == "":
            continue
        name, eq, value = seg.partition("=")
        if name not in CAL_NAMES:
            raise invalid_at(name, code=ec.UNKNOWN_OR_DUPLICATE_NAME)
        if name in seen:
            raise invalid_at(name, code=ec.UNKNOWN_OR_DUPLICATE_NAME)
        seen.add(name)
        if not eq:
            raise invalid_at(name, code=ec.MISSING_EQUALS)
        if name == "base":
            if value not in CAL_BASES:
                raise invalid_at(name, code=ec.BAD_BASE_OR_HOLIDAY)
            cal.base = value
        elif name == "holiday":
            if value not in ("jp", "none"):
                raise invalid_at(name, code=ec.BAD_BASE_OR_HOLIDAY)
            cal.holiday = value
        elif name == "weekly":
            for i, t in enumerate(_items(value), 1):
                if t not in CAL_WD:
                    raise invalid_at("weekly:%d" % i, code=ec.BAD_WEEKLY_OR_NTH)
                cal.weekly.add(CAL_WD.index(t) + 1)
        elif name == "nth":
            got = set()
            for i, t in enumerate(_items(value), 1):
                w = t[-3:]
                head = t[:-3]
                if w not in CAL_WD or head not in ("1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5"):
                    raise invalid_at("nth:%d" % i, code=ec.BAD_WEEKLY_OR_NTH)
                got.add((int(head), CAL_WD.index(w) + 1))
            cal.nth = sorted(got, key=lambda x: (x[1], x[0]))
        elif name == "yearly":
            got = set()
            for i, t in enumerate(_items(value), 1):
                parts = t.split("..")
                if len(parts) > 2:
                    raise invalid_at("yearly:%d" % i, code=ec.BAD_YEARLY_ITEM)
                a = _parse_md(parts[0], "yearly", i)
                b = a if len(parts) == 1 else _parse_md(parts[1], "yearly", i)
                got.add((a, b))
            cal.yearly = sorted(got)
        else:                                  # dates / work
            got = set()
            for i, t in enumerate(_items(value), 1):
                got.add(_parse_date_item(t, name, i))
            setattr(cal, name, sorted(got))
    cal.uses_holiday = cal.base != "none" or cal.holiday == "jp"
    # 決まった形
    parts = []
    if "base" in seen:
        parts.append("base=" + cal.base)
    if cal.weekly:
        parts.append("weekly=" + ",".join(CAL_WD[w - 1] for w in sorted(cal.weekly)))
    if cal.nth:
        parts.append("nth=" + ",".join("%d%s" % (n, CAL_WD[w - 1]) for n, w in cal.nth))
    if cal.yearly:
        parts.append("yearly=" + ",".join(_fmt_md(a) if a == b else _fmt_md(a) + ".." + _fmt_md(b)
                                          for a, b in cal.yearly))
    if "holiday" in seen:
        parts.append("holiday=" + cal.holiday)
    for nm in ("dates", "work"):
        v = getattr(cal, nm)
        if v:
            parts.append(nm + "=" + ",".join(fmt_date(a) if a == b else fmt_date(a) + ".." + fmt_date(b)
                                             for a, b in v))
    cal.text = ";".join(parts)
    return cal


_cal_cache: dict = {}


def parse_calendar(text):
    """定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。"""
    cal = _cal_cache.get(text)
    if cal is None:
        cal = _parse_calendar_uncached(text)
        if len(_cal_cache) >= 256:
            _cal_cache.clear()
        _cal_cache[text] = cal
    return cal


def _fmt_md(t):
    return "%02d-%02d" % t


def _cal_normalize(text):
    return parse_calendar(text).text



def _in_ranges(n, rs):
    for a, b in rs:
        if a <= n <= b:
            return True
    return False


def _closed_reason(cal, n):
    if _in_ranges(n, cal.work):
        return None                        # 決め: work に当たれば祝日の範囲も見ずに営業日
    y, m, d = from_ord(n)
    if cal.uses_holiday and (y < HOL_MIN or y > HOL_MAX):
        raise range_error("祝日は 1955〜2099 年だけです", dec.HOLIDAY_YEAR_OUT_OF_RANGE)
    w = iso_wd(n)
    if cal.base != "none":
        if w == 6:
            return "土曜"
        if w == 7:
            return "日曜"
    if cal.uses_holiday:
        h = holiday_name(n)
        if h is not None:
            return h
    if cal.base == "bank" and ((m == 12 and d == 31) or (m == 1 and d <= 3)):
        return "年末年始"
    if cal.base == "gov" and ((m == 12 and d >= 29) or (m == 1 and d <= 3)):
        return "年末年始"
    if w in cal.weekly:
        return "毎週"
    if cal.nth:
        k = (d - 1) // 7 + 1
        back = (dim(y, m) - d) // 7 + 1
        for nn, ww in cal.nth:
            if ww == w and (k == nn or back == -nn):
                if nn > 0:
                    return "第%d%s曜" % (nn, WD_KANJI[w - 1])
                if nn == -1:
                    return "最終%s曜" % WD_KANJI[w - 1]
                return "後ろから第%d%s曜" % (-nn, WD_KANJI[w - 1])
    md = (m, d)
    for a, b in cal.yearly:
        if (a <= md <= b) if a <= b else (md >= a or md <= b):
            return "毎年"
    if _in_ranges(n, cal.dates):
        return "指定日"
    return None


def _is_bd(cal, n):
    return _closed_reason(cal, n) is None


def _cal_is_business_day(n, text):
    return _is_bd(parse_calendar(text), n)


def _cal_closed_reason(n, text):
    return _closed_reason(parse_calendar(text), n)


def _step(cal, n, direction):
    """n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ !RANGE"""
    c = n
    for _ in range(LIST_LIMIT):
        c += direction
        if c < MIN_ORD or c > MAX_ORD:
            raise range_error("日付が範囲外です", dec.DATE_OUT_OF_RANGE)
        if _is_bd(cal, c):
            return c
    raise range_error("3,700 日探しても営業日がありません", ec.NO_BUSINESS_DAY_IN_LIMIT)


def _cal_next_business_day(n, text):
    return _step(parse_calendar(text), n, 1)


def _cal_prev_business_day(n, text):
    return _step(parse_calendar(text), n, -1)


def _cal_add_business_days(n, k, text):
    cal = parse_calendar(text)
    s = 1 if k >= 0 else -1
    for _ in range(abs(k)):
        n = _step(cal, n, s)
    return n


def _cal_adjust(n, mode, text):
    if mode not in (0, 1, 2, 3, 4):
        raise invalid_at(message="寄せ方の番号が不正です", code=com.BAD_ENUM)                    # 列挙の番号の誤りは、定義の誤りより先
    cal = parse_calendar(text)
    if mode == 0 or _is_bd(cal, n):
        return n
    if mode == 1:
        return _step(cal, n, 1)
    if mode == 2:
        return _step(cal, n, -1)
    ym = from_ord(n)[:2]
    if mode == 3:
        f = _step(cal, n, 1)
        return f if from_ord(f)[:2] == ym else _step(cal, n, -1)
    p = _step(cal, n, -1)
    return p if from_ord(p)[:2] == ym else _step(cal, n, 1)


def _cal_count_business_days(a, b, text):
    cal = parse_calendar(text)
    sign = 1
    if a > b:
        a, b, sign = b, a, -1
    c = 0
    for n in range(a, b + 1):
        if _is_bd(cal, n):
            c += 1
    return c * sign


def _cal_list_business_days(a, b, text):
    cal = parse_calendar(text)
    out = []
    for n in range(a, b + 1):
        if _is_bd(cal, n):
            out.append(n)
            if len(out) > LIST_LIMIT:
                raise range_error("一覧が 3,700 個を超えます", cec.LIST_TOO_LONG)
    return out


def _cal_list_closed_days(a, b, text):
    cal = parse_calendar(text)
    out = []
    for n in range(a, b + 1):
        r = _closed_reason(cal, n)
        if r is not None:
            out.append([fmt_date(n), r])
            if len(out) > LIST_LIMIT:
                raise range_error("一覧が 3,700 個を超えます", cec.LIST_TOO_LONG)
    return out


def _month_days(y, m):
    need_month(m)
    need_year(y)
    first = to_ord(y, m, 1)
    return range(first, first + dim(y, m))


def _cal_business_days_in_month(y, m, text):
    cal = parse_calendar(text)
    return sum(1 for n in _month_days(y, m) if _is_bd(cal, n))


def _nth_bd(cal, y, m, k):
    if k == 0:
        raise invalid_at(message="何番目かに 0 は渡せません", code=dec.BAD_NTH_OR_MONTH)
    days = _month_days(y, m)
    if k < 0:
        days = reversed(days)
    c = 0
    for n in days:
        if _is_bd(cal, n):
            c += 1
            if c == abs(k):
                return n
    raise invalid_at(message="その月に指定した番目の営業日がありません", code=dec.NOT_ENOUGH_BUSINESS_DAYS)


def _cal_nth_business_day(y, m, k, text):
    return _nth_bd(parse_calendar(text), y, m, k)


def _cal_last_business_day(y, m, text):
    return _nth_bd(parse_calendar(text), y, m, -1)


# ---- 祝日の一覧
def _hol_rows(a, b):
    rows = []
    for n in range(a, b + 1):
        h = holiday_name(n)
        if h is not None:
            rows.append([fmt_date(n), h])
            if len(rows) > LIST_LIMIT:
                raise range_error("一覧が 3,700 個を超えます", cec.LIST_TOO_LONG)
    return rows


def _hol_list_year(y):
    if y < HOL_MIN or y > HOL_MAX:
        raise range_error("祝日は 1955〜2099 年だけです", dec.HOLIDAY_YEAR_OUT_OF_RANGE)
    return _hol_rows(to_ord(y, 1, 1), to_ord(y, 12, 31))


def _hol_list_range(a, b):
    for n in (a, b):
        y = from_ord(n)[0]
        if y < HOL_MIN or y > HOL_MAX:
            raise range_error("祝日は 1955〜2099 年だけです", dec.HOLIDAY_YEAR_OUT_OF_RANGE)
    return _hol_rows(a, b)


def _hol_next_holiday(n):
    y = from_ord(n)[0]
    if y < HOL_MIN or y > HOL_MAX:
        raise range_error("祝日は 1955〜2099 年だけです", dec.HOLIDAY_YEAR_OUT_OF_RANGE)
    last = to_ord(HOL_MAX, 12, 31)
    for c in range(n + 1, last + 1):
        h = holiday_name(c)
        if h is not None:
            return [[fmt_date(c), h]]
    raise range_error("祝日は 1955〜2099 年だけです", dec.HOLIDAY_YEAR_OUT_OF_RANGE)


# ---- 営業時間
def parse_hours(text):
    """営業時間の定義 `09:00-12:00,13:00-18:00` → [(開始の分, 終了の分)]。誤りは !INVALID。
    決め: 空白は許さない（空白があれば !INVALID）。時間帯が接している（12:00-12:00 でなく 09:00-12:00,12:00-13:00）のは可。"""
    if text == "":
        raise invalid_at(message="営業時間が空です", code=ec.BAD_HOURS)
    out = []
    for part in text.split(","):
        if len(part) != 11 or part[5] != "-":
            raise invalid_at(message="営業時間の形が不正です", code=ec.BAD_HOURS)
        a, b = _hm(part[:5], False, ec.BAD_HOURS), _hm(part[6:], True, ec.BAD_HOURS)
        if a >= b or (out and a < out[-1][1]):
            raise invalid_at(message="営業時間の順序か重なりが不正です", code=ec.BAD_HOURS)
        out.append((a, b))
    return out


def _hm(t, allow24, code):
    if len(t) != 5 or t[2] != ":" or not isdig(t[:2]) or not isdig(t[3:]):
        raise invalid_at(message="HH:MM の形ではありません", code=code)
    h, mi = int(t[:2]), int(t[3:])
    if mi > 59 or h > 24 or (h == 24 and (mi != 0 or not allow24)):
        raise invalid_at(message="時刻が不正です", code=code)
    return h * 60 + mi


def _parse_dt(s):
    """`YYYY-MM-DD HH:MM` → (通日, 0 時からの分)。形の誤りは !INVALID"""
    if len(s) != 16 or s[10] != " ":
        raise invalid_at(message="YYYY-MM-DD HH:MM の形ではありません", code=ec.BAD_DATETIME)
    n = parse_iso(s[:10])
    hm = _hm(s[11:], False, ec.BAD_DATETIME)
    return n, hm


def _fmt_dt(n, hm):
    if hm >= 1440:
        n, hm = n + 1, hm - 1440
        chk(n)
    return "%s %02d:%02d" % (fmt_date(n), hm // 60, hm % 60)


def _cal_add_business_minutes(dt, minutes, hours, text):
    n, t = _parse_dt(dt)
    if minutes < 0:
        raise invalid_at(message="分は 0 以上です", code=ec.NEGATIVE_MINUTES)
    periods = parse_hours(hours)
    cal = parse_calendar(text)
    day = n
    if not _is_bd(cal, day):
        day = _step(cal, day, 1)
        t = 0
    remaining = minutes
    while True:
        for s, e in periods:
            if e <= t:
                continue                   # もう終わった時間帯
            start = max(s, t)
            if remaining <= e - start:
                return _fmt_dt(day, start + remaining)
            remaining -= e - start
        day = _step(cal, day, 1)
        t = 0


def _cal_business_minutes_between(fdt, tdt, hours, text):
    a = _parse_dt(fdt)
    b = _parse_dt(tdt)
    periods = parse_hours(hours)
    cal = parse_calendar(text)
    sign = 1
    if a > b:
        a, b, sign = b, a, -1
    total = 0
    for n in range(a[0], b[0] + 1):
        if not _is_bd(cal, n):
            continue
        lo = a[1] if n == a[0] else 0
        hi = b[1] if n == b[0] else 1440
        for s, e in periods:
            total += max(0, min(e, hi) - max(s, lo))
    return total * sign




class Calendar:
    """会社のカレンダー（関数 id ``dates.calendar.*``）。最後の引数 ``calendar`` が定義の文字列。"""

    #: adjust の寄せ方（既存の ``Adjust`` と同じ番号）
    ADJUST_NONE = 0
    ADJUST_NEXT = 1
    ADJUST_PREV = 2
    ADJUST_NEXT_OR_PREV = 3     # 翌営業日（月をまたぐなら前営業日）
    ADJUST_PREV_OR_NEXT = 4     # 前営業日（月をまたぐなら翌営業日）

    @staticmethod
    @look(ek.LOOK_CALENDAR_NORMALIZE)
    def normalize(calendar):
        """定義を検査して決まった形に並べ直す。誤りは ``HikariKitCalendarError``（where に場所）。"""
        return _cal_normalize(calendar)

    @staticmethod
    @look(ek.LOOK_CALENDAR_IS_BUSINESS_DAY)
    def is_business_day(date, calendar):
        return _cal_is_business_day(ord_of(date), calendar)

    @staticmethod
    @look(ek.LOOK_CALENDAR_CLOSED_REASON)
    def closed_reason(date, calendar):
        """休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら None。"""
        return _cal_closed_reason(ord_of(date), calendar)

    @staticmethod
    @look(ek.LOOK_CALENDAR_NEXT_BUSINESS_DAY)
    def next_business_day(date, calendar):
        return date_of(_cal_next_business_day(ord_of(date), calendar))

    @staticmethod
    @look(ek.LOOK_CALENDAR_PREV_BUSINESS_DAY)
    def prev_business_day(date, calendar):
        return date_of(_cal_prev_business_day(ord_of(date), calendar))

    @staticmethod
    @look(ek.LOOK_CALENDAR_ADD_BUSINESS_DAYS)
    def add_business_days(date, n, calendar):
        """n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。"""
        return date_of(_cal_add_business_days(ord_of(date), n, calendar))

    @staticmethod
    @look(ek.LOOK_CALENDAR_ADJUST)
    def adjust(date, mode, calendar):
        return date_of(_cal_adjust(ord_of(date), mode, calendar))

    @staticmethod
    @look(ek.LOOK_CALENDAR_COUNT_BUSINESS_DAYS)
    def count_business_days(from_date, to_date, calendar):
        """両端を含む営業日数。from が後なら負。"""
        return _cal_count_business_days(ord_of(from_date, "from"), ord_of(to_date, "to"), calendar)

    @staticmethod
    @look(ek.LOOK_CALENDAR_LIST_BUSINESS_DAYS)
    def list_business_days(from_date, to_date, calendar):
        return [date_of(n) for n in _cal_list_business_days(ord_of(from_date, "from"), ord_of(to_date, "to"), calendar)]

    @staticmethod
    @look(ek.LOOK_CALENDAR_LIST_CLOSED_DAYS)
    def list_closed_days(from_date, to_date, calendar):
        """休みの日と理由の表 ``[[YYYY-MM-DD, 理由], ...]``。"""
        return _cal_list_closed_days(ord_of(from_date, "from"), ord_of(to_date, "to"), calendar)

    @staticmethod
    @look(ek.LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH)
    def business_days_in_month(year, month, calendar):
        return _cal_business_days_in_month(year, month, calendar)

    @staticmethod
    @look(ek.LOOK_CALENDAR_NTH_BUSINESS_DAY)
    def nth_business_day(year, month, n, calendar):
        """月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。"""
        return date_of(_cal_nth_business_day(year, month, n, calendar))

    @staticmethod
    @look(ek.LOOK_CALENDAR_LAST_BUSINESS_DAY)
    def last_business_day(year, month, calendar):
        return date_of(_cal_last_business_day(year, month, calendar))

    @staticmethod
    @look(ek.LOOK_CALENDAR_ADD_BUSINESS_MINUTES)
    def add_business_minutes(datetime_text, minutes, hours, calendar):
        """営業時間だけを数えて minutes 分後の日時（``YYYY-MM-DD HH:MM``）。hours は ``09:00-12:00,13:00-18:00`` の形。"""
        return _cal_add_business_minutes(datetime_text, minutes, hours, calendar)

    @staticmethod
    @look(ek.LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN)
    def business_minutes_between(from_datetime, to_datetime, hours, calendar):
        """2 つの日時の間の営業時間（分）。from が後なら負。"""
        return _cal_business_minutes_between(from_datetime, to_datetime, hours, calendar)


class HolidayList:
    """祝日の一覧（関数 id ``dates.holidays.list_year`` ほか）。1955〜2099 年だけ（外は RANGE）。"""

    @staticmethod
    @look(ek.LOOK_HOLIDAYS_LIST_YEAR)
    def list_year(year):
        """その年の祝日の表 ``[[YYYY-MM-DD, 名前], ...]``（振替休日・国民の休日を含む）。"""
        return _hol_list_year(year)

    @staticmethod
    @look(ek.LOOK_HOLIDAYS_LIST_RANGE)
    def list_range(from_date, to_date):
        return _hol_list_range(ord_of(from_date, "from"), ord_of(to_date, "to"))

    @staticmethod
    @look(ek.LOOK_HOLIDAYS_NEXT_HOLIDAY)
    def next_holiday(date):
        """その日より後の最初の祝日（``[YYYY-MM-DD, 名前]``）。2099 年を超えるなら RANGE。"""
        return _hol_next_holiday(ord_of(date))[0]
