"""日付モジュールのテスト（全言語共通の正解表で全件照合）。"""

import datetime
import unittest

from hikarikit.dates import (Adjust, Ages, BusinessCalendar, Era, Holidays, HikariKitDateError, Wareki)
from hikarikit.dates.errors import DateErrorKind

from .vectors import parse_date, read_csv

D = datetime.date


def extra_days(s):
    return [parse_date(t) for t in s.split(";")] if s else []


def calendar(flags, extra):
    return BusinessCalendar.of(int(flags)).with_closed_days(extra_days(extra))


class WarekiTest(unittest.TestCase):
    def test_書式(self):
        ng = []
        for r in read_csv("wareki.csv"):
            d = parse_date(r[0])
            for st in [Wareki.Style(v) for v in range(4)]:     # 別名があっても 4 通りとも照合する
                expect = r[1 + st.value]
                try:
                    got = Wareki.format(d, st)
                except HikariKitDateError as e:
                    got = e.kind.value
                if expect != got:
                    ng.append("%s %s 期待=%s 結果=%s" % (r[0], st.name, expect, got))
        self.assertEqual([], ng, "\n".join(ng))

    def test_読み取り(self):
        ng = []
        n = 0
        for r in read_csv("wareki_parse.csv"):
            try:
                got = Wareki.parse(r[0]).isoformat()
            except HikariKitDateError as e:
                got = e.kind.value
            if r[1] != got:
                ng.append("[%s] 期待=%s 結果=%s" % (r[0], r[1], got))
            n += 1
        self.assertGreater(n, 30)
        self.assertEqual([], ng, "\n".join(ng))

    def test_元号と年(self):
        self.assertIs(Era.REIWA, Wareki.era_of(D(2019, 5, 1)))
        self.assertEqual(1, Wareki.era_year(D(2019, 5, 1)))
        self.assertEqual(D(1989, 1, 7), Wareki.to_date(Era.SHOWA, 64, 1, 7))
        with self.assertRaises(HikariKitDateError) as cm:
            Wareki.to_date(Era.SHOWA, 64, 1, 8)
        self.assertIs(DateErrorKind.INVALID, cm.exception.kind)
        with self.assertRaises(HikariKitDateError) as cm:
            Wareki.parse(None)
        self.assertIs(DateErrorKind.PARSE, cm.exception.kind)
        self.assertEqual("令和8年12月8日", Wareki.format(D(2026, 12, 8)))
        self.assertEqual(5, Era.REIWA.code)

    def test_日時を渡しても日付だけで計算する(self):
        dt = datetime.datetime(2019, 5, 1, 23, 59, 59)
        self.assertEqual("令和元年5月1日", Wareki.format(dt))


class HolidaysTest(unittest.TestCase):
    def test_内閣府の表と全日一致する(self):
        expect = {}
        max_year = 0
        for r in read_csv("holidays.csv"):
            d = parse_date(r[0])
            expect[d] = r[1]
            max_year = max(max_year, d.year)
        ng = []
        days = 0
        d = D(Holidays.MIN_YEAR, 1, 1)
        one = datetime.timedelta(days=1)
        while d.year <= max_year:
            e = expect.get(d)
            g = Holidays.name_of(d)
            if e != g:
                ng.append("%s 期待=%s 結果=%s" % (d, e, g))
            if Holidays.is_holiday(d) != (e is not None):
                ng.append("%s is_holiday" % d)
            days += 1
            d += one
        self.assertEqual([], ng[:20], "\n".join(ng[:20]))
        self.assertGreater(days, 26000)

    def test_最後の年まで引ける(self):
        self.assertEqual(2099, Holidays.MAX_YEAR)
        self.assertEqual("元日", Holidays.name_of(D(2099, 1, 1)))
        self.assertIsNone(Holidays.name_of(D(2099, 12, 31)))
        self.assertEqual(4, len({s.value for s in Wareki.Style}))

    def test_範囲外はRANGE(self):
        with self.assertRaises(HikariKitDateError) as cm:
            Holidays.name_of(D(1954, 12, 31))
        self.assertIs(DateErrorKind.RANGE, cm.exception.kind)
        with self.assertRaises(HikariKitDateError):
            Holidays.is_holiday(D(2100, 1, 1))

    def test_公表前の年は予測として妥当な数(self):
        one = datetime.timedelta(days=1)
        for y in range(2028, Holidays.MAX_YEAR + 1):
            cnt = 0
            d = D(y, 1, 1)
            while d.year == y:
                if Holidays.is_holiday(d):
                    cnt += 1
                d += one
            self.assertTrue(16 <= cnt <= 22, "%d 年 %d" % (y, cnt))
        self.assertEqual("成人の日", Holidays.name_of(D(2028, 1, 10)))
        self.assertEqual("休日", Holidays.name_of(D(2032, 9, 21)))


def ev(f):
    """答え。日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある）。"""
    try:
        return f()
    except HikariKitDateError as e:
        return e.kind.value


class BusinessCalendarTest(unittest.TestCase):
    def check(self, ng, expect, got, label):
        if str(expect) != str(got):
            ng.append("%s 期待=%s 結果=%s" % (label, expect, got))

    def test_営業日の判定(self):
        ng = []
        rows = read_csv("bd_is.csv")
        for r in rows:
            got = ev(lambda: calendar(r[1], r[2]).is_business_day(parse_date(r[0])))
            self.check(ng, r[3], (1 if got else 0) if isinstance(got, bool) else got, "is %s flags=%s" % (r[0], r[1]))
        self.assertGreater(len(rows), 10)
        self.assertEqual([], ng, "\n".join(ng))

    def test_n営業日後(self):
        ng = []
        for r in read_csv("bd_add.csv"):
            got = ev(lambda: calendar(r[2], r[3]).add_business_days(parse_date(r[0]), int(r[1])))
            self.check(ng, r[4], got, "add %s n=%s flags=%s" % (r[0], r[1], r[2]))
        self.assertEqual([], ng, "\n".join(ng))

    def test_寄せ(self):
        ng = []
        for r in read_csv("bd_adjust.csv"):
            got = ev(lambda: calendar(r[2], r[3]).adjust(parse_date(r[0]), Adjust.of_code(int(r[1]))))
            self.check(ng, r[4], got, "adjust %s mode=%s" % (r[0], r[1]))
        self.assertEqual([], ng, "\n".join(ng))

    def test_営業日数(self):
        ng = []
        for r in read_csv("bd_count.csv"):
            got = ev(lambda: calendar(r[2], r[3]).count_business_days(parse_date(r[0]), parse_date(r[1])))
            self.check(ng, r[4], got, "count %s〜%s" % (r[0], r[1]))
        self.assertEqual([], ng, "\n".join(ng))

    def test_締め日と支払日(self):
        ng = []
        for r in read_csv("payment.csv"):
            got = ev(lambda: calendar(r[5], r[6]).payment_date(
                parse_date(r[0]), int(r[1]), int(r[2]), int(r[3]), Adjust.of_code(int(r[4]))))
            self.check(ng, r[7], got, "payment %s" % ",".join(r))
        self.assertEqual([], ng, "\n".join(ng))

    def test_月のn番目の営業日(self):
        ng = []
        for r in read_csv("bd_nth.csv"):
            try:
                got = calendar(r[3], r[4]).nth_business_day_of_month(int(r[0]), int(r[1]), int(r[2])).isoformat()
            except HikariKitDateError as e:
                got = e.kind.value
            self.check(ng, r[5], got, "nth %s-%s n=%s flags=%s" % (r[0], r[1], r[2], r[3]))
        self.assertEqual([], ng, "\n".join(ng))
        self.assertEqual(D(2026, 12, 28), BusinessCalendar.GOVERNMENT.last_business_day_of_month(2026, 12))
        self.assertEqual(D(2027, 1, 4), BusinessCalendar.GOVERNMENT.first_business_day_of_month(2027, 1))

    def test_エラー(self):
        with self.assertRaises(HikariKitDateError) as cm:
            BusinessCalendar.STANDARD.is_business_day(D(2100, 1, 4))
        self.assertIs(DateErrorKind.RANGE, cm.exception.kind)
        self.assertTrue(BusinessCalendar.of(0).is_business_day(D(2100, 1, 4)))
        with self.assertRaises(HikariKitDateError):
            BusinessCalendar.STANDARD.add_business_days(D(2099, 12, 30), 5)
        with self.assertRaises(HikariKitDateError):
            Adjust.of_code(9)
        with self.assertRaises(HikariKitDateError):
            BusinessCalendar.STANDARD.payment_date(D(2026, 1, 1), -1, 1, 0, Adjust.NONE)
        # 毎日休み → 無限ループせず INVALID
        all_days = []
        d = D(2026, 1, 1)
        while d.year == 2026:
            all_days.append(d)
            d += datetime.timedelta(days=1)
        all_days.append(D(2027, 1, 1))
        with self.assertRaises(HikariKitDateError) as cm:
            BusinessCalendar.of(0).with_closed_days(all_days).add_business_days(D(2025, 12, 31), 1)
        self.assertIs(DateErrorKind.INVALID, cm.exception.kind)
        # 日付型の端でも落ちずに RANGE
        with self.assertRaises(HikariKitDateError) as cm:
            BusinessCalendar.of(0).add_business_days(datetime.date.max, 1)
        self.assertIs(DateErrorKind.RANGE, cm.exception.kind)


class AgesTest(unittest.TestCase):
    def test_満年齢(self):
        for r in read_csv("age.csv"):
            self.assertEqual(int(r[2]), Ages.age(parse_date(r[0]), parse_date(r[1])), "%s %s" % (r[0], r[1]))
        with self.assertRaises(HikariKitDateError):
            Ages.age(D(2026, 12, 9), D(2026, 12, 8))

    def test_入学年(self):
        for r in read_csv("school_entry.csv"):
            self.assertEqual(int(r[1]), Ages.school_entry_year(parse_date(r[0])), r[0])


if __name__ == "__main__":
    unittest.main()
