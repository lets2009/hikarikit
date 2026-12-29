"""契約の期間・保証・更新・通知の期限（関数 id ``dates.terms.contract_end`` ほか）。"""

from ..bizcore import invalid, parse_error, range_error
from ..dates_calc._core import chk, dim, date_of, from_ord, ord_of, to_ord, ym_add
from ..dates_calc.calc import add_months_ord
from . import error_codes as ec
from ._util import RENEW_LIMIT, TERM_DAYS_MAX, TERM_MONTHS_MAX, adjust_day, digits_at, need_enum, parse_calendar, squash
from . import error_codes as ek
from ..com_error_detail import look

_KA = "かヶケカヵ箇"


def parse_period(text):
    """``90日``・``90d``・``3か月``・``3m``・``1年``・``1年6か月``・``2週間``・``1週間3日`` など → ('m' か 'd', 数)。
    月の仲間（年・月）と日の仲間（週・日）を混ぜると !PARSE。0 は !INVALID。"""
    s = squash(text)
    if s == "":
        raise parse_error(code=ec.UNREADABLE)
    i, months, days = 0, None, None
    last_rank = {"m": -1, "d": -1}
    while i < len(s):
        if not ("0" <= s[i] <= "9"):
            raise parse_error(code=ec.UNREADABLE)
        v, j = digits_at(s, i, 7)
        if j >= len(s):
            raise parse_error(code=ec.UNREADABLE)
        if s[j] == "年" or s[j] == "y":
            grp, rank, mult, j = "m", 0, 12, j + 1
        elif s[j] in _KA and s.startswith("月", j + 1):
            grp, rank, mult, j = "m", 1, 1, j + 2
        elif s[j] == "月" or s[j] == "m":
            grp, rank, mult, j = "m", 1, 1, j + 1
        elif s.startswith("週間", j):
            grp, rank, mult, j = "d", 0, 7, j + 2
        elif s[j] == "週" or s[j] == "w":
            grp, rank, mult, j = "d", 0, 7, j + 1
        elif s[j] == "日" or s[j] == "d":
            grp, rank, mult, j = "d", 1, 1, j + 1
        else:
            raise parse_error(code=ec.UNREADABLE)
        if rank <= last_rank[grp]:
            raise parse_error(code=ec.UNREADABLE)
        last_rank[grp] = rank
        if j < len(s) and s[j] == "間" and not (rank == 0 and grp == "d"):
            j += 1
        if grp == "m":
            months = (months or 0) + v * mult
        else:
            days = (days or 0) + v * mult
        i = j
    if months is not None and days is not None:
        raise parse_error(code=ec.UNREADABLE)
    if months is not None:
        if months == 0:
            raise invalid(message="期間が 0 です", code=ec.BAD_TERM_LENGTH)
        if months > TERM_MONTHS_MAX:
            raise range_error("期間が長すぎます", ec.TERM_TOO_LONG)
        return "m", months
    if days == 0:
        raise invalid(message="期間が 0 です", code=ec.BAD_TERM_LENGTH)
    if days > TERM_DAYS_MAX:
        raise range_error("期間が長すぎます", ec.TERM_TOO_LONG)
    return "d", days


def period_end(base, kind, n):
    """base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。
    民法 143 条: 月は応当日の前日、応当日がなければその月の末日。"""
    if kind == "d":
        return chk(base + n - 1)
    y, m, d = from_ord(base)
    y2, m2 = ym_add(y, m, n)
    if d <= dim(y2, m2):
        return to_ord(y2, m2, d) - 1
    return to_ord(y2, m2, dim(y2, m2))


def _need_first_day(first_day):
    need_enum(first_day, (0, 1))


def _first_base(start, first_day):
    """期間の起算日（初日を入れるなら開始日、入れないなら翌日）"""
    return start if first_day == 0 else chk(start + 1)


class Contract:
    """契約の期間・更新・通知（関数 id ``dates.terms.*`` のうち契約）。期間 term は ``1年``・``6か月``・``90日``・``2週間``・``1年6か月`` など。
    first_day（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。"""

    @staticmethod
    @look(ek.LOOK_TERMS_CONTRACT_END)
    def contract_end(start, term, first_day):
        """開始日 start から期間 term の契約が満了する日。"""
        _need_first_day(first_day)
        kind, n = parse_period(term)
        return date_of(period_end(_first_base(ord_of(start), first_day), kind, n))

    @staticmethod
    @look(ek.LOOK_TERMS_WARRANTY_END)
    def warranty_end(delivery, term):
        """引渡日 delivery の翌日から数えた保証期間の満了日。"""
        kind, n = parse_period(term)
        return date_of(period_end(chk(ord_of(delivery) + 1), kind, n))

    @staticmethod
    @look(ek.LOOK_TERMS_RENEWAL_END)
    def renewal_end(start, term, n, first_day):
        """更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）。"""
        _need_first_day(first_day)
        kind, k = parse_period(term)
        if n < 0:
            raise invalid(message="更新の回数が負です", code=ec.BAD_COUNT)
        if n > RENEW_LIMIT:
            raise range_error("更新の回数は 10000 までです", ec.TOO_MANY_RENEWALS)
        e = period_end(_first_base(ord_of(start), first_day), kind, k)
        for _ in range(n):
            e = period_end(chk(e + 1), kind, k)
        return date_of(e)

    @staticmethod
    @look(ek.LOOK_TERMS_CURRENT_TERM)
    def current_term(start, term, on, first_day):
        """日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら !INVALID。"""
        _need_first_day(first_day)
        kind, k = parse_period(term)
        s, o = ord_of(start), ord_of(on)
        base = _first_base(s, first_day)
        if o < s:
            raise invalid(message="調べる日が開始日より前です", code=ec.ON_BEFORE_START)
        frm, e = s, period_end(base, kind, k)
        cnt = 0
        while e < o:
            frm = chk(e + 1)
            e = period_end(frm, kind, k)
            cnt += 1
            if cnt > RENEW_LIMIT:
                raise range_error("更新の回数が 10000 を超えます", ec.TOO_MANY_RENEWALS)
        return [date_of(frm), date_of(e)]

    @staticmethod
    @look(ek.LOOK_TERMS_NOTICE_DEADLINE)
    def notice_deadline(base, notice, end_mode, calendar, adjust):
        """基準の日 base（満了日など）から notice（``60日``・``3か月``）さかのぼった通知の期限。
        end_mode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。"""
        need_enum(end_mode, (0, 1, 2))
        need_enum(adjust, (0, 1, 2, 3, 4))
        kind, n = parse_period(notice)
        cal = parse_calendar(calendar)
        b = ord_of(base)
        d = chk(b - n) if kind == "d" else add_months_ord(b, -n, end_mode)
        return date_of(adjust_day(cal, d, adjust))
