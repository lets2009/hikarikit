"""text の守り（略語表の表示）。mutation の対象（test_text_boundary*）に入るよう分けてある。"""

import unittest

from hikarikit.text.zengin import Abbreviation, ZenginCategory


class Guards(unittest.TestCase):
    def test_abbreviation_repr(self):
        a = Abbreviation(ZenginCategory.BUSINESS, "株式会社", "ｶ")
        self.assertEqual(repr(a), "Abbreviation(BUSINESS, '株式会社', 'ｶ')")


if __name__ == "__main__":
    unittest.main()
