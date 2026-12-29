"""日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。

日付は ``datetime.date`` で受け渡す。範囲は 0001-01-01〜9999-12-31（外は RANGE）。
列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。仕様は ``docs/dates-ext.md``。
"""

from ._core import (
    ERAS, LIST_LIMIT, WAREKI_MAX_YEAR, WAREKI_MIN_YEAR, WD_EN, WD_EN3, WD_KANJI, date_of, dim, era_of_ord,
    era_parts, fmt_date, fmt_ym, from_ord, invalid, is_leap, isdig, iso_wd, need_month, need_year, ord_of, parse_error, parse_iso,
    parse_ym, range_error, to_ord, ym_add)
from .. import com_error_codes as com
from ..dates import error_codes as dec
from ..dates.errors import HikariKitDateError
from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

_STEMS = "甲乙丙丁戊己庚辛壬癸"
_BRANCHES = "子丑寅卯辰巳午未申酉戌亥"


def _tdiv(a, b):
    """0 の方へ切り捨てる整数の割り算"""
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b > 0) else -q


def add_months_ord(n, k, mode):
    if mode not in (0, 1, 2):
        raise invalid("月末の扱いは 0・1・2 です", com.BAD_ENUM)
    y, m, d = from_ord(n)
    y2, m2 = ym_add(y, m, k)
    dm = dim(y2, m2)
    if mode == 1 and d > dm:
        return to_ord(y2, m2, dm) + (d - dm)        # あふれた日数を翌月へ（9999-12 では起きない）
    if mode == 2 and d == dim(y, m):
        return to_ord(y2, m2, dm)
    return to_ord(y2, m2, min(d, dm))


def _diff_months(a, b):
    if b < a:
        return -_diff_months(b, a)
    fy, fm, _ = from_ord(a)
    ty, tm, _ = from_ord(b)
    m0 = (ty * 12 + tm) - (fy * 12 + fm)
    return m0 if add_months_ord(a, m0, 0) <= b else m0 - 1


def _week_offset(n, start):
    """週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）"""
    if start == 0:
        return iso_wd(n) - 1
    if start == 1:
        return iso_wd(n) % 7
    raise invalid("週の始まりは 0（月曜）か 1（日曜）です", com.BAD_ENUM)


def _need_start(sm):
    if sm < 1 or sm > 12:
        raise invalid("年度の始まりの月は 1〜12 です", ec.BAD_FISCAL_START_MONTH)


def _fiscal_k(n, sm):
    y, m, _ = from_ord(n)
    return y, m, (m - sm) % 12          # 年度の最初の月から何か月目か（0〜11）


def _era_by_name(tok):
    for e in ERAS:
        if tok == e[0] or tok == e[2] or (len(tok) == 1 and tok.isascii() and tok.upper() == e[1]
                                          and "A" <= tok.upper() <= "Z"):
            return e
    return None


# 元号の番号（1 明治〜5 令和）は ERAS の並び順 + 1。
def _split_code(text, width):
    """半角数字 width けたを確かめ、(元号の番号, 年) を返す。"""
    if not isinstance(text, str) or len(text) != width or not isdig(text):
        raise parse_error("半角数字 %d けたで書いてください" % width, ec.CODE_DIGITS)
    g, yy = int(text[0]), int(text[1:3])
    if g < 1 or g > 5 or yy < 1:
        raise invalid("元号の番号（1〜5）か年が不正です", ec.BAD_ERA_NUMBER_OR_YEAR)
    return g, yy


def _need_rule(rule):
    if not isinstance(rule, int) or isinstance(rule, bool) or rule not in (0, 1):
        raise invalid("rule は 0（法律どおり）か 1（年度で切り替え）です", com.BAD_ENUM)
    return rule


def _fiscal_first_year(start):
    """改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。"""
    y, m, d = from_ord(start)
    return y if (m, d) <= (4, 1) else y + 1


def _era_years(g, rule):
    """元号 g の、ルールでの (最初の年, 最後の年 or None)。"""
    e = ERAS[g - 1]
    if rule == 0:
        return from_ord(e[3])[0], (None if e[4] is None else from_ord(e[4])[0])
    first = _fiscal_first_year(e[3])
    last = None if g == len(ERAS) else _fiscal_first_year(ERAS[g][3])
    return first, last


def _code_year(g, yy, rule):
    first, last = _era_years(g, rule)
    gy = from_ord(ERAS[g - 1][3])[0] + yy - 1
    if gy < first or (last is not None and gy > last):
        raise invalid("その元号にない年です", ec.NO_SUCH_ERA_YEAR)
    if gy < WAREKI_MIN_YEAR or gy > WAREKI_MAX_YEAR:
        raise range_error("和暦は 1873〜2099 年だけです", dec.WAREKI_OUT_OF_RANGE)
    return gy


def _era_index(n, rule):
    """通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。"""
    era_of_ord(n)                                    # 範囲の確かめ
    if rule == 1:
        y, m, _ = from_ord(n)
        n = to_ord(y if m >= 4 else y - 1, 4, 1)     # 年度の初日
    g = 1
    for k, e in enumerate(ERAS):
        if n >= e[3]:
            g = k + 1
    return g


def _era_index_year(n, rule):
    g = _era_index(n, rule)
    return g, from_ord(n)[0] - from_ord(ERAS[g - 1][3])[0] + 1


class DateCalc:
    """日付の計算（関数 id ``dates.calc.*``・``dates.wareki.era_*``・``dates.ages.school_grade``）。"""

    #: 曜日の番号の付け方
    WEEKDAY_ISO = 0       # 1=月 … 7=日
    WEEKDAY_SUN0 = 1      # 0=日 … 6=土
    #: 曜日の名前の書式
    NAME_SHORT = 0        # 月
    NAME_LONG = 1         # 月曜日
    NAME_EN3 = 2          # Mon
    NAME_EN = 3           # Monday
    #: 月末の扱い
    END_CLAMP = 0         # 丸める（1/31+1か月→2/28）
    END_OVERFLOW = 1      # あふれる（1/31+1か月→3/3）
    END_KEEP = 2          # 月末を保つ（2/28+1か月→3/31）
    #: 2/29 の扱い
    LEAP_FEB28 = 0
    LEAP_MAR1 = 1
    #: 週の始まり
    WEEK_MON = 0
    WEEK_SUN = 1

    # ---------------------------------------------------------------- 曜日
    @staticmethod
    @look(ek.LOOK_CALC_WEEKDAY)
    def weekday(date, style=0):
        """曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。"""
        w = iso_wd(ord_of(date))
        if style == 0:
            return w
        if style == 1:
            return w % 7
        raise invalid("style は 0 か 1 です", com.BAD_ENUM)

    @staticmethod
    @look(ek.LOOK_CALC_WEEKDAY_NAME)
    def weekday_name(date, style=0):
        """曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。"""
        w = iso_wd(ord_of(date)) - 1
        if style == 0:
            return WD_KANJI[w]
        if style == 1:
            return WD_KANJI[w] + "曜日"
        if style == 2:
            return WD_EN3[w]
        if style == 3:
            return WD_EN[w]
        raise invalid("style は 0〜3 です", com.BAD_ENUM)

    @staticmethod
    @look(ek.LOOK_CALC_IS_WEEKEND)
    def is_weekend(date):
        return iso_wd(ord_of(date)) >= 6

    @staticmethod
    @look(ek.LOOK_CALC_NEXT_WEEKDAY)
    def next_weekday(date, weekday, include=False):
        """その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。"""
        n = ord_of(date)
        if weekday < 1 or weekday > 7:
            raise invalid("曜日は 1〜7 です", com.BAD_ENUM)
        delta = (weekday - iso_wd(n)) % 7
        if delta == 0 and not include:
            delta = 7
        return date_of(n + delta)

    @staticmethod
    @look(ek.LOOK_CALC_PREV_WEEKDAY)
    def prev_weekday(date, weekday, include=False):
        n = ord_of(date)
        if weekday < 1 or weekday > 7:
            raise invalid("曜日は 1〜7 です", com.BAD_ENUM)
        delta = (iso_wd(n) - weekday) % 7
        if delta == 0 and not include:
            delta = 7
        return date_of(n - delta)

    @staticmethod
    @look(ek.LOOK_CALC_NTH_WEEKDAY)
    def nth_weekday(year, month, n, weekday):
        """第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。"""
        need_month(month)
        if weekday < 1 or weekday > 7 or n == 0 or n > 5 or n < -5:
            raise invalid("n か曜日が範囲外です", ec.BAD_NTH_OR_WEEKDAY)
        need_year(year)
        first = to_ord(year, month, 1)
        dm = dim(year, month)
        if n > 0:
            day = 1 + (weekday - iso_wd(first)) % 7 + 7 * (n - 1)
        else:
            day = dm - (iso_wd(first + dm - 1) - weekday) % 7 - 7 * (-n - 1)
        if day < 1 or day > dm:
            raise invalid("その月に該当の日がありません", ec.NO_SUCH_WEEKDAY_IN_MONTH)
        return date_of(first + day - 1)

    # ---------------------------------------------------------------- 足し引き
    @staticmethod
    @look(ek.LOOK_CALC_ADD_DAYS)
    def add_days(date, n):
        return date_of(ord_of(date) + n)

    @staticmethod
    @look(ek.LOOK_CALC_ADD_WEEKS)
    def add_weeks(date, n):
        return date_of(ord_of(date) + 7 * n)

    @staticmethod
    @look(ek.LOOK_CALC_ADD_MONTHS)
    def add_months(date, n, end_mode=0):
        return date_of(add_months_ord(ord_of(date), n, end_mode))

    @staticmethod
    @look(ek.LOOK_CALC_ADD_YEARS)
    def add_years(date, n, leap_mode=0):
        """年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う。"""
        if leap_mode not in (0, 1):
            raise invalid("leap_mode は 0 か 1 です", com.BAD_ENUM)
        y, m, d = from_ord(ord_of(date))
        y2 = y + n
        need_year(y2)
        if m == 2 and d == 29 and not is_leap(y2):
            return date_of(to_ord(y2, 2, 28) if leap_mode == 0 else to_ord(y2, 3, 1))
        return date_of(to_ord(y2, m, d))

    @staticmethod
    @look(ek.LOOK_CALC_ADD_YMD)
    def add_ymd(date, years, months, days, end_mode=0):
        r = add_months_ord(ord_of(date), years * 12 + months, end_mode)
        return date_of(r + days)

    # ---------------------------------------------------------------- 差
    @staticmethod
    @look(ek.LOOK_CALC_DIFF_DAYS)
    def diff_days(from_date, to_date):
        return ord_of(to_date, "to") - ord_of(from_date, "from")

    @staticmethod
    @look(ek.LOOK_CALC_DIFF_WEEKS)
    def diff_weeks(from_date, to_date):
        return _tdiv(ord_of(to_date, "to") - ord_of(from_date, "from"), 7)

    @staticmethod
    @look(ek.LOOK_CALC_DIFF_MONTHS)
    def diff_months(from_date, to_date):
        """満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。"""
        return _diff_months(ord_of(from_date, "from"), ord_of(to_date, "to"))

    @staticmethod
    @look(ek.LOOK_CALC_DIFF_YEARS)
    def diff_years(from_date, to_date):
        return _tdiv(_diff_months(ord_of(from_date, "from"), ord_of(to_date, "to")), 12)

    @staticmethod
    @look(ek.LOOK_CALC_DIFF_YMD)
    def diff_ymd(from_date, to_date):
        """``[年, 月, 日]``。to が from より前なら INVALID。"""
        a, b = ord_of(from_date, "from"), ord_of(to_date, "to")
        if b < a:
            raise invalid("終了日が開始日より前です", ec.END_BEFORE_START)
        m = _diff_months(a, b)
        base = add_months_ord(a, m, 0)
        return [m // 12, m % 12, b - base]

    # ---------------------------------------------------------------- 月・年
    @staticmethod
    @look(ek.LOOK_CALC_FIRST_OF_MONTH)
    def first_of_month(date):
        y, m, _ = from_ord(ord_of(date))
        return date_of(to_ord(y, m, 1))

    @staticmethod
    @look(ek.LOOK_CALC_END_OF_MONTH)
    def end_of_month(date):
        y, m, _ = from_ord(ord_of(date))
        return date_of(to_ord(y, m, dim(y, m)))

    @staticmethod
    @look(ek.LOOK_CALC_DAYS_IN_MONTH)
    def days_in_month(year, month):
        need_month(month)
        need_year(year)
        return dim(year, month)

    @staticmethod
    @look(ek.LOOK_CALC_IS_LEAP_YEAR)
    def is_leap_year(year):
        need_year(year)
        return is_leap(year)

    @staticmethod
    @look(ek.LOOK_CALC_DAY_OF_YEAR)
    def day_of_year(date):
        n = ord_of(date)
        y, _, _ = from_ord(n)
        return n - to_ord(y, 1, 1) + 1

    @staticmethod
    @look(ek.LOOK_CALC_ADD_YEAR_MONTH)
    def add_year_month(ym, n):
        y, m = parse_ym(ym)
        y2, m2 = ym_add(y, m, n)
        return fmt_ym(y2, m2)

    @staticmethod
    @look(ek.LOOK_CALC_DIFF_YEAR_MONTH)
    def diff_year_month(from_ym, to_ym):
        fy, fm = parse_ym(from_ym)
        ty, tm = parse_ym(to_ym)
        return (ty * 12 + tm) - (fy * 12 + fm)

    @staticmethod
    @look(ek.LOOK_CALC_LIST_YEAR_MONTHS)
    def list_year_months(from_ym, to_ym):
        """両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。"""
        fy, fm = parse_ym(from_ym)
        ty, tm = parse_ym(to_ym)
        cnt = (ty * 12 + tm) - (fy * 12 + fm) + 1
        if cnt <= 0:
            return []
        if cnt > LIST_LIMIT:
            raise range_error("一覧が 3,700 個を超えます", ec.LIST_TOO_LONG)
        return [fmt_ym(*ym_add(fy, fm, i)) for i in range(cnt)]

    # ---------------------------------------------------------------- 週
    @staticmethod
    @look(ek.LOOK_CALC_WEEK_START)
    def week_start(date, start=0):
        n = ord_of(date)
        return date_of(n - _week_offset(n, start))

    @staticmethod
    @look(ek.LOOK_CALC_WEEK_END)
    def week_end(date, start=0):
        n = ord_of(date)
        return date_of(n - _week_offset(n, start) + 6)

    @staticmethod
    @look(ek.LOOK_CALC_ISO_WEEK)
    def iso_week(date):
        n = ord_of(date)
        th = n - iso_wd(n) + 4          # その週の木曜日
        y, _, _ = from_ord(th)
        return (th - to_ord(y, 1, 1)) // 7 + 1

    @staticmethod
    @look(ek.LOOK_CALC_ISO_WEEK_YEAR)
    def iso_week_year(date):
        n = ord_of(date)
        th = n - iso_wd(n) + 4
        return from_ord(th)[0]

    @staticmethod
    @look(ek.LOOK_CALC_WEEK_OF_MONTH)
    def week_of_month(date, start=0):
        """1 日を含む週を第 1 週として、何週目か。"""
        y, m, d = from_ord(ord_of(date))
        off = _week_offset(to_ord(y, m, 1), start)
        return (off + d - 1) // 7 + 1

    # ---------------------------------------------------------------- 年度・期
    @staticmethod
    @look(ek.LOOK_CALC_FISCAL_YEAR)
    def fiscal_year(date, start_month=4):
        """年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。"""
        _need_start(start_month)
        y, m, _ = from_ord(ord_of(date))
        return y if m >= start_month else y - 1

    @staticmethod
    @look(ek.LOOK_CALC_FISCAL_YEAR_START)
    def fiscal_year_start(fiscal_year, start_month=4):
        _need_start(start_month)
        need_year(fiscal_year)
        return date_of(to_ord(fiscal_year, start_month, 1))

    @staticmethod
    @look(ek.LOOK_CALC_FISCAL_YEAR_END)
    def fiscal_year_end(fiscal_year, start_month=4):
        _need_start(start_month)
        need_year(fiscal_year)
        if start_month == 1:
            return date_of(to_ord(fiscal_year, 12, 31))
        need_year(fiscal_year + 1)
        return date_of(to_ord(fiscal_year + 1, start_month, 1) - 1)

    @staticmethod
    @look(ek.LOOK_CALC_FISCAL_QUARTER)
    def fiscal_quarter(date, start_month=4):
        _need_start(start_month)
        return _fiscal_k(ord_of(date), start_month)[2] // 3 + 1

    @staticmethod
    @look(ek.LOOK_CALC_QUARTER_START)
    def quarter_start(date, start_month=4):
        _need_start(start_month)
        y, m, k = _fiscal_k(ord_of(date), start_month)
        y2, m2 = ym_add(y, m, -(k % 3))
        return date_of(to_ord(y2, m2, 1))

    @staticmethod
    @look(ek.LOOK_CALC_QUARTER_END)
    def quarter_end(date, start_month=4):
        _need_start(start_month)
        y, m, k = _fiscal_k(ord_of(date), start_month)
        y2, m2 = ym_add(y, m, 3 - (k % 3))          # 次の四半期の最初の月
        return date_of(to_ord(y2, m2, 1) - 1)

    @staticmethod
    @look(ek.LOOK_CALC_FISCAL_HALF)
    def fiscal_half(date, start_month=4):
        """1 上期・2 下期。"""
        _need_start(start_month)
        return 1 if _fiscal_k(ord_of(date), start_month)[2] < 6 else 2

    # ---------------------------------------------------------------- 期間
    @staticmethod
    @look(ek.LOOK_CALC_OVERLAPS)
    def overlaps(a_from, a_to, b_from, b_to):
        af, at, bf, bt = (ord_of(x) for x in (a_from, a_to, b_from, b_to))
        if af > at or bf > bt:
            raise invalid("期間の始めが終わりより後です", ec.PERIOD_REVERSED)
        return max(af, bf) <= min(at, bt)

    @staticmethod
    @look(ek.LOOK_CALC_OVERLAP_DAYS)
    def overlap_days(a_from, a_to, b_from, b_to):
        af, at, bf, bt = (ord_of(x) for x in (a_from, a_to, b_from, b_to))
        if af > at or bf > bt:
            raise invalid("期間の始めが終わりより後です", ec.PERIOD_REVERSED)
        return max(0, min(at, bt) - max(af, bf) + 1)

    @staticmethod
    @look(ek.LOOK_CALC_LIST_DAYS)
    def list_days(from_date, to_date, weekdays=127):
        """期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。"""
        f, t = ord_of(from_date, "from"), ord_of(to_date, "to")
        if weekdays < 1 or weekdays > 127:
            raise invalid("weekdays は 1〜127 です", ec.BAD_WEEKDAY_MASK)
        out = []
        for n in range(f, t + 1):
            if weekdays & (1 << (iso_wd(n) - 1)):
                out.append(date_of(n))
                if len(out) > LIST_LIMIT:
                    raise range_error("一覧が 3,700 個を超えます", ec.LIST_TOO_LONG)
        return out

    @staticmethod
    def is_valid_date(text):
        """``YYYY-MM-DD``（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら True。"""
        try:
            parse_iso(text)
            return True
        except HikariKitDateError:
            return False

    # ---------------------------------------------------------------- 暦の周辺
    @staticmethod
    @look(ek.LOOK_WAREKI_ERA_OF)
    def era_of(date):
        """元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。"""
        return era_of_ord(ord_of(date))[0]

    @staticmethod
    @look(ek.LOOK_WAREKI_ERA_YEAR)
    def era_year(date):
        """元号の年（元年は 1）。"""
        return era_parts(ord_of(date))[1]

    @staticmethod
    def eras():
        """元号の表 ``[[元号, 略記, 初日, 末日], ...]``（末日の無い令和は空文字）。"""
        return [[e[0], e[1], fmt_date(e[3]), "" if e[4] is None else fmt_date(e[4])] for e in ERAS]

    @staticmethod
    @look(ek.LOOK_WAREKI_TO_SEIREKI)
    def to_seireki(era, year):
        """元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。"""
        e = _era_by_name(era)
        if e is None or year < 1:
            raise invalid("元号か年が不正です", ec.BAD_ERA_NAME_OR_YEAR)
        gy = from_ord(e[3])[0] + year - 1
        if e[4] is not None and gy > from_ord(e[4])[0]:
            raise invalid("その元号にない年です", ec.NO_SUCH_ERA_YEAR)
        if gy < WAREKI_MIN_YEAR or gy > WAREKI_MAX_YEAR:
            raise range_error("和暦は 1873〜2099 年だけです", dec.WAREKI_OUT_OF_RANGE)
        return gy

    #: 元号の切り替わりのルール
    ERA_RULE_LAW = 0      # 法律どおり、改元の日に切り替える
    ERA_RULE_FISCAL = 1   # 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま

    @staticmethod
    @look(ek.LOOK_WAREKI_YEAR_FROM_CODE)
    def year_from_code(text, rule=0):
        """元号の番号つきの年 ``GYY``（例 ``"504"`` = 令和 4 年）から西暦の年。

        元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え
        （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
        年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
        """
        g, yy = _split_code(text, 3)
        return _code_year(g, yy, _need_rule(rule))

    @staticmethod
    @look(ek.LOOK_WAREKI_FROM_CODE)
    def from_code(text, rule=0):
        """元号の番号つきの日付 ``GYYMMDD``（例 ``"5040401"`` = 令和 4 年 4 月 1 日）を日付にする。

        年までは year_from_code と同じ決まり。存在しない日や、そのルールでその元号にならない日
        （rule 0 の ``"4310501"`` = 平成 31 年 5 月 1 日 など）は INVALID。
        """
        g, yy = _split_code(text, 7)
        r = _need_rule(rule)
        gy = _code_year(g, yy, r)
        m, d = int(text[3:5]), int(text[5:7])
        if m < 1 or m > 12 or d < 1 or d > dim(gy, m):
            raise invalid("存在しない日です", com.NO_SUCH_DATE)
        n = to_ord(gy, m, d)
        if _era_index(n, r) != g:
            raise invalid("その元号の期間にない日です", dec.OUTSIDE_ERA)
        return date_of(n)

    @staticmethod
    @look(ek.LOOK_WAREKI_TO_CODE)
    def to_code(date, rule=0):
        """日付を元号の番号つきの 7 けた ``GYYMMDD`` にする（例 2022-04-01 → ``"5040401"``）。1873-01-01〜2099-12-31 の外は RANGE。"""
        n = ord_of(date)
        era_of_ord(n)                                    # 1873〜2099 年の外は RANGE（rule より先）
        r = _need_rule(rule)
        g, yy = _era_index_year(n, r)
        _, m, d = from_ord(n)
        return "%d%02d%02d%02d" % (g, yy, m, d)

    @staticmethod
    @look(ek.LOOK_WAREKI_CODE_TO_YMD)
    def code_to_ymd(text, rule=0):
        """元号の番号つきの 7 けた GYYMMDD（例 ``5080401`` = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（``20260401``）にする。決まりは from_code と同じ。"""
        y, m, d = from_ord(ord_of(DateCalc.from_code(text, rule)))
        return "%04d%02d%02d" % (y, m, d)

    @staticmethod
    @look(ek.LOOK_WAREKI_YMD_TO_CODE)
    def ymd_to_code(text, rule=0):
        """西暦の 8 けた YYYYMMDD（例 ``20260401``）を元号の番号つきの 7 けた GYYMMDD（``5080401``）にする。

        半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
        """
        if not isinstance(text, str) or len(text) != 8 or not isdig(text):
            raise parse_error("半角数字 8 けたで書いてください", ec.CODE_DIGITS)
        y, m, d = int(text[:4]), int(text[4:6]), int(text[6:])
        if y < 1 or m < 1 or m > 12 or d < 1 or d > dim(y, m):
            raise invalid("存在しない日です", com.NO_SUCH_DATE)
        return DateCalc.to_code(date_of(to_ord(y, m, d)), rule)

    @staticmethod
    @look(ek.LOOK_WAREKI_FORMAT_WITH_RULE)
    def format_with_rule(date, style, rule):
        """元号の切り替わりのルールを選んで和暦の文字列にする。style は dates.wareki.format と同じ
        （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は dates.wareki.format と同じ答え。
        1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。style・rule の範囲外は INVALID。"""
        n = ord_of(date)
        era_of_ord(n)                                    # 1873〜2099 年の外は RANGE（style・rule より先）
        if not isinstance(style, int) or isinstance(style, bool) or style < 0 or style > 3:
            raise invalid("style は 0〜3 です", com.BAD_ENUM)
        r = _need_rule(rule)
        g, ey = _era_index_year(n, r)
        _, m, d = from_ord(n)
        kanji, letter = ERAS[g - 1][0], ERAS[g - 1][1]
        if style == 0:
            return "%s%s年%d月%d日" % (kanji, "元" if ey == 1 else str(ey), m, d)
        if style == 1:
            return "%s%d年%d月%d日" % (kanji, ey, m, d)
        if style == 2:
            return "%s%d.%d.%d" % (letter, ey, m, d)
        return "%s%02d.%02d.%02d" % (letter, ey, m, d)

    @staticmethod
    @look(ek.LOOK_CALC_ETO_OF_YEAR)
    def eto_of_year(year):
        """年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。"""
        need_year(year)
        i = (year - 4) % 60                      # 4 年が甲子
        return _STEMS[i % 10] + _BRANCHES[i % 12]

    @staticmethod
    @look(ek.LOOK_CALC_ETO_OF_DAY)
    def eto_of_day(date):
        """日の干支（60 日の周期。2000-01-01 は戊午）。"""
        n = ord_of(date)
        i = (n + 1721425 + 49) % 60           # 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
        return _STEMS[i % 10] + _BRANCHES[i % 12]

    @staticmethod
    @look(ek.LOOK_AGES_SCHOOL_GRADE)
    def school_grade(birth, on):
        """基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。"""
        b, o = ord_of(birth, "birth"), ord_of(on, "on")
        if o < b:
            raise invalid("基準日が生年月日より前です", dec.BASE_BEFORE_BIRTH)
        by, bm, bd = from_ord(b)
        oy, om, _ = from_ord(o)
        school_year = oy if om >= 4 else oy - 1
        entry = by + 6 if (bm, bd) <= (4, 1) else by + 7
        g = school_year - entry + 1
        if g < 1:
            return 0
        return 13 if g > 12 else g
