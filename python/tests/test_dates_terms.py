"""締め・支払い・契約モジュールのテスト（全言語共通の正解表 dates_terms_*.tsv を、全関数・全件で照合）。"""

import datetime
import unittest

from hikarikit.bizcore import ErrorKind, HikariKitError
from hikarikit.dates_terms import Contract, Prorate, Recur, Terms

from .vectors import check_wire

TABLES = ["dates_terms_%s.tsv" % n for n in ("terms", "closing", "payment", "contract", "prorate", "recur")]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "dates.terms.parse": ("string", "string", lambda t: Terms.parse(t)),
    "dates.terms.format": ("string", "string", lambda t: Terms.format(t)),
    "dates.terms.closing_date": ("date long", "date", lambda d, c: Terms.closing_date(d, c)),
    "dates.terms.closing_period": ("date long", "list:date", lambda d, c: Terms.closing_period(d, c)),
    "dates.terms.closing_dates": ("string string int", "list:date", lambda a, b, c: Terms.closing_dates(a, b, c)),
    "dates.terms.fiscal_month": ("date int enum", "string", lambda d, c, n: Terms.fiscal_month(d, c, n)),
    "dates.terms.fiscal_month_range": ("string int enum", "list:date", lambda ym, c, n: Terms.fiscal_month_range(ym, c, n)),
    "dates.terms.payment_date": ("date string string enum", "date", lambda d, t, c, a: Terms.payment_date(d, t, c, a)),
    "dates.terms.payment_dates": ("string string string string enum", "list:date",
                                  lambda a, b, t, c, j: Terms.payment_dates(a, b, t, c, j)),
    "dates.terms.bill_due_date": ("date string string enum", "date", lambda d, s, c, a: Terms.bill_due_date(d, s, c, a)),
    "dates.terms.contract_end": ("date string enum", "date", lambda d, t, f: Contract.contract_end(d, t, f)),
    "dates.terms.warranty_end": ("date string", "date", lambda d, t: Contract.warranty_end(d, t)),
    "dates.terms.renewal_end": ("date string int enum", "date", lambda d, t, n, f: Contract.renewal_end(d, t, n, f)),
    "dates.terms.current_term": ("date string date enum", "list:date", lambda d, t, o, f: Contract.current_term(d, t, o, f)),
    "dates.terms.notice_deadline": ("date string enum string enum", "date",
                                    lambda d, n, e, c, a: Contract.notice_deadline(d, n, e, c, a)),
    "dates.terms.prorate": ("long date date enum enum", "long", lambda m, a, b, bs, r: Prorate.prorate(m, a, b, bs, r)),
    "dates.terms.prorate_business": ("long date date string enum", "long",
                                     lambda m, a, b, c, r: Prorate.prorate_business(m, a, b, c, r)),
    "dates.terms.recur_next": ("string date date int string", "list:date", lambda r, a, f, n, c: Recur.recur_next(r, a, f, n, c)),
}


class DatesTermsVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(18, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 3000)


class DatesTermsApiTest(unittest.TestCase):
    D = datetime.date

    def test_書き方と支払日(self):
        self.assertEqual("close=20;after=1;pay=10", Terms.parse("20日締め翌月10日払い"))
        self.assertEqual("月末締め翌月末払い", Terms.format("close=0;after=1;pay=0"))
        self.assertEqual(self.D(2027, 1, 31), Terms.payment_date(self.D(2026, 12, 10), "月末締め翌月末払い", "base=none", 0))

    def test_月度(self):
        # 20 日締めで 2026-12-25 は、期間の終わりの月で 2027-01 度、始まりの月で 2026-12 度
        self.assertEqual("2027-01", Terms.fiscal_month(self.D(2026, 12, 25), 20, 0))
        self.assertEqual("2026-12", Terms.fiscal_month(self.D(2026, 12, 25), 20, 1))
        self.assertEqual([self.D(2026, 12, 21), self.D(2027, 1, 20)], Terms.fiscal_month_range("2027-01", 20, 0))

    def test_契約と日割り(self):
        self.assertEqual(self.D(2027, 3, 31), Contract.contract_end(self.D(2026, 4, 1), "1年", 0))
        self.assertEqual(300000, Prorate.prorate(300000, self.D(2026, 12, 1), self.D(2026, 12, 31), 0, 0))
        self.assertEqual(145161, Prorate.prorate(300000, self.D(2026, 12, 1), self.D(2026, 12, 15), 0, 0))

    def test_エラーの種類(self):
        with self.assertRaises(HikariKitError) as cm:
            Terms.fiscal_month(self.D(2026, 12, 25), 20, 9)
        self.assertEqual(ErrorKind.INVALID, cm.exception.kind)


if __name__ == "__main__":
    unittest.main()
