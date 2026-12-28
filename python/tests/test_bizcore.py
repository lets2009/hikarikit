"""共通部品（bizcore）のテスト: 端数処理・muldiv・整数と小数の読み取り・spec・表の形。"""

import unittest

from hikarikit.bizcore import (ErrorKind, HikariKitError, format_decimal, fullwidth_ascii_to_half, muldiv,
                               need_columns, parse_ascii_int, parse_decimal, parse_spec, round_div, spec_int)


def code(f):
    try:
        f()
    except HikariKitError as e:
        return e.code
    return "OK"


class RoundTest(unittest.TestCase):
    def test_端数処理は0を中心に対称(self):
        # (n, d) → 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型・4 五捨六入
        cases = {(5, 2): (2, 3, 3, 2, 2), (7, 2): (3, 4, 4, 4, 3), (-5, 2): (-2, -3, -3, -2, -2),
                 (-7, 3): (-2, -2, -3, -2, -2), (6, 3): (2, 2, 2, 2, 2), (0, 7): (0, 0, 0, 0, 0)}
        for (n, d), want in cases.items():
            self.assertEqual(list(want), [round_div(n, d, m) for m in range(5)], (n, d))

    def test_番号の誤りと割る数(self):
        self.assertEqual("!INVALID", code(lambda: round_div(1, 2, 5)))
        self.assertEqual("!INVALID", code(lambda: round_div(1, 0, 0)))

    def test_関数の入力では起きない番号(self):
        for want, f in (("HK-BIZ-0002", lambda: round_div(1, 0, 0)), ("HK-BIZ-0003", lambda: muldiv(1 << 62, 4, 2, 0)),
                        ("HK-BIZ-0007", lambda: parse_ascii_int("11", 0, 10, range_is_error=True))):
            with self.assertRaises(HikariKitError) as r:
                f()
            self.assertEqual(want, r.exception.error_code)
            self.assertTrue(str(r.exception).startswith("[%s] " % want))

    def test_muldivは答えが入れば返す(self):
        big = 10 ** 18
        self.assertEqual(big, muldiv(big, big, big, 0))              # 途中は 10^36
        self.assertEqual(9223372036854775807, muldiv((1 << 63) - 1, 3, 3, 0))
        self.assertEqual("!RANGE", code(lambda: muldiv(1 << 62, 4, 2, 0)))
        self.assertEqual(-3, muldiv(-5, 3, 5, 1))
        self.assertEqual(334, muldiv(1000, 1, 3, 2))


class ParseTest(unittest.TestCase):
    def test_整数はASCIIだけ(self):
        self.assertEqual(-12, parse_ascii_int("-12"))
        for bad in ("+1", " 1", "１", "1_0", "", "-", "1" * 19):
            self.assertEqual("!INVALID@x", code(lambda: parse_ascii_int(bad, where="x")), bad)
        self.assertEqual("!RANGE", code(lambda: parse_ascii_int("11", hi=10, where="x", range_is_error=True)))

    def test_小数(self):
        self.assertEqual(1500, parse_decimal("1.5", 3))
        self.assertEqual(-50, parse_decimal("-0.05", 3, allow_neg=True))
        for bad in (".5", "5.", "1e3", "１.5", "-1"):
            self.assertEqual("!INVALID", code(lambda: parse_decimal(bad, 3)), bad)
        self.assertEqual("!INVALID", code(lambda: parse_decimal("1.2345", 3)))
        self.assertEqual("-1.50", format_decimal(-150, 2))
        self.assertEqual("1.5", format_decimal(150, 2, trim=True))
        self.assertEqual("2", format_decimal(200, 2, trim=True))
        self.assertEqual("0.00", format_decimal(0, 2))

    def test_spec(self):
        self.assertEqual({"a": "1", "b": ""}, parse_spec("a=1;;b=;", {"a", "b"}))
        self.assertEqual("!INVALID@spec", code(lambda: parse_spec("a", {"a"})))
        self.assertEqual("!INVALID@spec", code(lambda: parse_spec("=1", {"a"})))
        self.assertEqual("!INVALID@c", code(lambda: parse_spec("c=1", {"a"})))
        self.assertEqual("!INVALID@a", code(lambda: parse_spec("a=1;a=2", {"a"})))
        self.assertEqual("!INVALID@a", code(lambda: parse_spec("", {"a"}, required=("a",))))
        self.assertEqual("!INVALID@a", code(lambda: spec_int({"a": " 1"}, "a")))
        self.assertEqual(5, spec_int({}, "a", default=5))

    def test_表の形と全角(self):
        self.assertEqual([["1", "2"]], need_columns([["1", "2"]], 2))
        try:
            need_columns([["1"]], 2)
            self.fail()
        except HikariKitError as e:
            self.assertEqual(ErrorKind.PROTOCOL, e.kind)
        self.assertEqual("AB 12", fullwidth_ascii_to_half("ＡＢ　１２"))


if __name__ == "__main__":
    unittest.main()
