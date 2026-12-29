"""締めと支払いの書き方・締めの期間と月度・支払日・手形のサイト（関数 id ``dates.terms.parse`` ほか）。"""

from ..bizcore import invalid, parse_error, parse_spec, range_error, spec_int
from ..dates_calc._core import chk, date_of, fmt_ym, from_ord, ord_of, parse_ym, ym_add
from ..dates_calc.calc import add_months_ord
from ..dates import error_codes as dec
from . import error_codes as ec
from ._util import (MONTH_LIMIT, SITE_DAYS_MAX, SITE_MONTHS_MAX, adjust_day, close_of, closing_ord, digits_at, need_enum,
                    parse_calendar, squash)
from . import error_codes as ek
from ..com_error_detail import look


class _Terms(object):
    """close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。days: 締め日から何日後か（どちらか一方）"""

    def __init__(self, close, after=None, pay=None, days=None):
        self.close, self.after, self.pay, self.days = close, after, pay, days

    def spec(self):
        if self.days is not None:
            return "close=%d;days=%d" % (self.close, self.days)
        return "close=%d;after=%d;pay=%d" % (self.close, self.after, self.pay)

    def japanese(self):
        c = "月末" if self.close == 0 else "%d日" % self.close
        if self.days is not None:
            return "%s締め%d日後払い" % (c, self.days)
        p = "末" if self.pay == 0 else "%d日" % self.pay
        a = ("当月", "翌月", "翌々月")[self.after] if self.after <= 2 else "%dか月後の" % self.after
        return "%s締め%s%s払い" % (c, a, p)


def _day31(v):
    return 0 if v == 31 else v


def _spec_terms(text):
    spec = parse_spec(text, ("close", "after", "pay", "days"))
    close = spec_int(spec, "close", 0, 31)
    if "days" in spec:
        for k in ("after", "pay"):
            if k in spec:
                raise invalid(k, code=ec.SPEC_KEY_NOT_ALLOWED)
        return _Terms(_day31(close), days=spec_int(spec, "days", 1, SITE_DAYS_MAX))
    after = spec_int(spec, "after", 0, 120)
    pay = spec_int(spec, "pay", 0, 31)
    return _Terms(_day31(close), after, _day31(pay))


_KA = "かヶケカヵ箇"
_PAY_SUFFIX = ("お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込")


def _day_at(s, i):
    """``月末日`` ``月末`` ``末日`` ``末`` ``N日`` を読む → (日・0 は月末, 次の位置)。読めなければ None"""
    for w in ("月末日", "月末", "末日", "末"):
        if s.startswith(w, i):
            return 0, i + len(w)
    if i < len(s) and "0" <= s[i] <= "9":
        n, j = digits_at(s, i, 3)
        if j < len(s) and s[j] == "日":
            if n < 1 or n > 31:
                raise invalid(message="日は 1〜31 です", code=ec.BAD_CLOSING_DAY)
            return _day31(n), j + 1
    return None


def _phrase_pay(s, i, close, after):
    got = _day_at(s, i)
    if got is None:
        raise parse_error(code=ec.UNREADABLE)
    pay, j = got
    if s[j:] not in ("",) + _PAY_SUFFIX:
        raise parse_error(code=ec.UNREADABLE)
    return _Terms(close, after, pay)


def _phrase_terms(text):
    s = squash(text).replace("〆", "締め")
    if s.startswith("毎月"):
        s = s[2:]
    got = _day_at(s, 0)
    if got is None:
        raise parse_error(code=ec.UNREADABLE)
    close, i = got
    if s.startswith("締め", i):
        i += 2
    elif s.startswith("締", i):
        i += 1
    else:
        raise parse_error(code=ec.UNREADABLE)
    # N日後払い・N日サイト
    if i < len(s) and "0" <= s[i] <= "9":
        n, j = digits_at(s, i, 4)
        if j < len(s) and s[j] == "日" and (s.startswith("後", j + 1) or s.startswith("サイト", j + 1)):
            if n < 1 or n > SITE_DAYS_MAX:
                raise invalid(message="日数は 1〜3650 です", code=ec.BAD_TERM_LENGTH)
            j = j + 2 if s.startswith("後", j + 1) else j + 4
            if s[j:] not in ("",) + _PAY_SUFFIX:
                raise parse_error(code=ec.UNREADABLE)
            return _Terms(close, days=n)
        if j < len(s) and s[j] in _KA and s.startswith("月後", j + 1):
            if n < 1 or n > 120:
                raise invalid(message="月数は 1〜120 です", code=ec.BAD_TERM_LENGTH)
            after, i = n, j + 3
            if s.startswith("の", i):
                i += 1
            return _phrase_pay(s, i, close, after)
    for w, a in (("翌々月", 2), ("翌翌月", 2), ("翌月", 1), ("当月", 0)):
        if s.startswith(w, i):
            return _phrase_pay(s, i + len(w), close, a)
    raise parse_error(code=ec.UNREADABLE)


def read_terms(text):
    """締めと支払いの書き方（日本語か ``close=…;after=…;pay=…`` の spec）を読む。"""
    return _spec_terms(text) if "=" in text else _phrase_terms(text)


def _need_close(c):
    if c < 0 or c > 31:
        raise invalid(message="締め日は 0〜31 です（0 と 31 は月末）", code=ec.BAD_CLOSING_DAY)


def _prev_close_next_day(y, m, c):
    """y 年 m 月の締めの期間の初日（前の月の締め日の翌日）"""
    if y == 1 and m == 1:
        if c == 0 or c >= 31:
            return 1
        raise range_error("0001-01 より前の締め日は扱えません", dec.DATE_OUT_OF_RANGE)
    py, pm = ym_add(y, m, -1)
    return close_of(py, pm, c) + 1


def _pay_ord(n, t):
    e = closing_ord(n, t.close)
    if t.days is not None:
        return chk(e + t.days)
    y, m, _ = from_ord(e)
    y2, m2 = ym_add(y, m, t.after)
    return close_of(y2, m2, t.pay)


def _need_naming_enum(naming):
    need_enum(naming, (0, 1))


def _need_naming(c, naming):
    """期間の始まりの月で名づけるのは締め日 0〜28 だけ"""
    if naming == 1 and c > 28:
        raise invalid(message="期間の始まりの月で名づけるのは締め日 0〜28 だけです", code=ec.NAMING_CLOSING_DAY)


class Terms:
    """締めと支払い（関数 id ``dates.terms.*`` のうち締め・支払日・サイト）。
    締め日 closing_day は 0〜31（0 と 31 は月末）。カレンダー calendar は ``dates_calendar`` の定義の文字列。"""

    #: 休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）
    #: 月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）

    @staticmethod
    @look(ek.LOOK_TERMS_PARSE)
    def parse(text):
        """締めと支払いの書き方を spec（``close=20;after=1;pay=10``）にする。"""
        return read_terms(text).spec()

    @staticmethod
    @look(ek.LOOK_TERMS_FORMAT)
    def format(text):
        """書き方か spec を日本語の書き方（``20日締め翌月10日払い``）にする。"""
        return read_terms(text).japanese()

    @staticmethod
    @look(ek.LOOK_TERMS_CLOSING_DATE)
    def closing_date(date, closing_day):
        """date を含む締めの期間の締め日。"""
        _need_close(closing_day)
        return date_of(closing_ord(ord_of(date), closing_day))

    @staticmethod
    @look(ek.LOOK_TERMS_CLOSING_PERIOD)
    def closing_period(date, closing_day):
        """date を含む締めの期間 [初日, 締め日]。"""
        _need_close(closing_day)
        e = closing_ord(ord_of(date), closing_day)
        y, m, _ = from_ord(e)
        return [date_of(_prev_close_next_day(y, m, closing_day)), date_of(e)]

    @staticmethod
    @look(ek.LOOK_TERMS_CLOSING_DATES)
    def closing_dates(from_ym, to_ym, closing_day):
        """年月 from_ym〜to_ym（``YYYY-MM``）の月ごとの締め日の一覧。1,200 か月まで。"""
        ya, ma = parse_ym(from_ym)
        yb, mb = parse_ym(to_ym)
        _need_close(closing_day)
        cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1
        if cnt > MONTH_LIMIT:
            raise range_error("月の一覧は 1200 か月までです", ec.TOO_MANY_MONTHS)
        out = []
        for k in range(max(cnt, 0)):
            y, m = ym_add(ya, ma, k)
            out.append(date_of(close_of(y, m, closing_day)))
        return out

    @staticmethod
    @look(ek.LOOK_TERMS_FISCAL_MONTH)
    def fiscal_month(date, closing_day, naming):
        """date の月度（``YYYY-MM``）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）。"""
        _need_naming_enum(naming)
        _need_close(closing_day)
        _need_naming(closing_day, naming)
        y, m, _ = from_ord(closing_ord(ord_of(date), closing_day))
        if naming == 1 and closing_day != 0:
            y, m = ym_add(y, m, -1)
        return fmt_ym(y, m)

    @staticmethod
    @look(ek.LOOK_TERMS_FISCAL_MONTH_RANGE)
    def fiscal_month_range(ym, closing_day, naming):
        """月度 ym（``YYYY-MM``）の期間 [初日, 末日]。"""
        _need_naming_enum(naming)
        y, m = parse_ym(ym)
        _need_close(closing_day)
        _need_naming(closing_day, naming)
        if naming == 1 and closing_day != 0:
            y2, m2 = ym_add(y, m, 1)
            return [date_of(close_of(y, m, closing_day) + 1), date_of(close_of(y2, m2, closing_day))]
        return [date_of(_prev_close_next_day(y, m, closing_day)), date_of(close_of(y, m, closing_day))]

    @staticmethod
    @look(ek.LOOK_TERMS_PAYMENT_DATE)
    def payment_date(date, terms, calendar, adjust):
        """取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）。"""
        need_enum(adjust, (0, 1, 2, 3, 4))
        t = read_terms(terms)
        cal = parse_calendar(calendar)
        return date_of(adjust_day(cal, _pay_ord(ord_of(date), t), adjust))

    @staticmethod
    @look(ek.LOOK_TERMS_PAYMENT_DATES)
    def payment_dates(from_ym, to_ym, terms, calendar, adjust):
        """年月 from_ym〜to_ym の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで。"""
        need_enum(adjust, (0, 1, 2, 3, 4))
        ya, ma = parse_ym(from_ym)
        yb, mb = parse_ym(to_ym)
        t = read_terms(terms)
        cal = parse_calendar(calendar)
        cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1
        if cnt > MONTH_LIMIT:
            raise range_error("月の一覧は 1200 か月までです", ec.TOO_MANY_MONTHS)
        out = []
        for k in range(max(cnt, 0)):
            y, m = ym_add(ya, ma, k)
            out.append(date_of(adjust_day(cal, _pay_ord(close_of(y, m, t.close), t), adjust)))
        return out

    @staticmethod
    @look(ek.LOOK_TERMS_BILL_DUE_DATE)
    def bill_due_date(date, site, calendar, adjust):
        """手形のサイト（``90日``・``3か月``・``90d``・``3m``）の満期日。休みの日は adjust で寄せる。"""
        need_enum(adjust, (0, 1, 2, 3, 4))
        s = squash(site)
        if s == "":
            raise parse_error(code=ec.UNREADABLE)
        v, j = digits_at(s, 0, 6)
        rest = s[j:]
        if rest in ("日", "d", "日間"):
            kind = "d"
        elif rest in ("m", "か月", "ヶ月", "ケ月", "カ月", "ヵ月", "箇月", "月"):
            kind = "m"
        else:
            raise parse_error(code=ec.UNREADABLE)
        if v < 1:
            raise invalid(message="サイトは 1 以上です", code=ec.BAD_TERM_LENGTH)
        cal = parse_calendar(calendar)
        base = ord_of(date)
        if kind == "d":
            if v > SITE_DAYS_MAX:
                raise range_error("日数は 3650 までです", ec.TERM_TOO_LONG)
            d = chk(base + v)
        else:
            if v > SITE_MONTHS_MAX:
                raise range_error("月数は 120 までです", ec.TERM_TOO_LONG)
            d = add_months_ord(base, v, 0)
        return date_of(adjust_day(cal, d, adjust))
