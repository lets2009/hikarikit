"""money の守り（端数処理の番号・不正な指定）。mutation の対象（test_money_boundary*）に入るよう分けてある。"""

import unittest

from hikarikit.money import HikariKitMoneyError, Rounding, Tax


class Guards(unittest.TestCase):
    def test_code(self):
        self.assertEqual(Rounding.DOWN.code, 0)
        self.assertEqual(Rounding.HALF_EVEN.code, 3)

    def test_round_mode(self):
        with self.assertRaises(HikariKitMoneyError):
            Tax.round(1, 3, "half-up")


if __name__ == "__main__":
    unittest.main()
