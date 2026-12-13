"""時刻モジュールのテスト（全言語共通の正解表 time_*.tsv を、全関数・全件で照合）。"""

import unittest

from hikarikit.bizcore import ErrorKind, HikariKitError
from hikarikit.time import Clock, DateTime, Duration

from .vectors import check_wire

TABLES = ["time_clock.tsv", "time_duration.tsv", "time_datetime.tsv"]

FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "time.clock.parse": ("string", "string", lambda t: Clock.parse(t)),
    "time.clock.format": ("string enum", "string", lambda t, s: Clock.format(t, s)),
    "time.clock.to_minutes": ("string", "int", lambda t: Clock.to_minutes(t)),
    "time.clock.from_minutes": ("long", "string", lambda m: Clock.from_minutes(m)),
    "time.clock.diff_minutes": ("string string bool", "int", lambda a, b, o: Clock.diff_minutes(a, b, o)),
    "time.clock.add_minutes": ("string long", "string", lambda t, m: Clock.add_minutes(t, m)),
    "time.clock.overlap_minutes": ("string string string string", "int", lambda a, b, c, d: Clock.overlap_minutes(a, b, c, d)),
    "time.duration.parse": ("string", "int", lambda t: Duration.parse(t)),
    "time.duration.format": ("long enum", "string", lambda m, s: Duration.format(m, s)),
    "time.duration.to_decimal": ("long int enum", "string", lambda m, d, r: Duration.to_decimal(m, d, r)),
    "time.duration.from_decimal": ("string enum", "int", lambda t, r: Duration.from_decimal(t, r)),
    "time.duration.hms_to_seconds": ("string", "int", lambda t: Duration.hms_to_seconds(t)),
    "time.duration.seconds_to_hms": ("long", "string", lambda s: Duration.seconds_to_hms(s)),
    "time.duration.round_minutes": ("long int enum", "long", lambda m, u, r: Duration.round_minutes(m, u, r)),
    "time.datetime.add_minutes": ("string long", "string", lambda t, m: DateTime.add_minutes(t, m)),
    "time.datetime.diff_minutes": ("string string", "long", lambda a, b: DateTime.diff_minutes(a, b)),
}


class TimeVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(16, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 500)


class TimeApiTest(unittest.TestCase):
    def test_時刻の読み書き(self):
        self.assertEqual("15:30", Clock.parse("午後3時30分"))
        self.assertEqual("25:30", Clock.parse("２５：３０"))
        self.assertEqual("13時半", Clock.format("13:30", 3))
        self.assertEqual(480, Clock.diff_minutes("22:00", "06:00", True))

    def test_時間と日時(self):
        self.assertEqual(465, Duration.parse("7.75時間"))
        self.assertEqual("7.75", Duration.to_decimal(465, 2, 0))
        self.assertEqual("2027-01-01 00:15", DateTime.add_minutes("2026-12-31 23:30", 45))
        self.assertEqual(480, DateTime.diff_minutes("2026-12-10 22:00", "2026-12-11 06:00"))

    def test_エラーの種類(self):
        for f, kind in [(lambda: Clock.parse("abc"), ErrorKind.PARSE), (lambda: Clock.parse("09:60"), ErrorKind.INVALID),
                        (lambda: Clock.parse("48:00"), ErrorKind.RANGE), (lambda: Clock.format("09:05", 9), ErrorKind.INVALID)]:
            with self.assertRaises(HikariKitError) as cm:
                f()
            self.assertEqual(kind, cm.exception.kind)


if __name__ == "__main__":
    unittest.main()
