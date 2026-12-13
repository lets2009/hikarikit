"""元号。"""

import datetime
from enum import Enum


class Era(Enum):
    """元号。本ライブラリは 1873-01-01（明治 6 年 1 月 1 日）から扱う。"""

    MEIJI = ("明治", "M", datetime.date(1868, 1, 25), 1)
    TAISHO = ("大正", "T", datetime.date(1912, 7, 30), 2)
    SHOWA = ("昭和", "S", datetime.date(1926, 12, 25), 3)
    HEISEI = ("平成", "H", datetime.date(1989, 1, 8), 4)
    REIWA = ("令和", "R", datetime.date(2019, 5, 1), 5)

    def __init__(self, kanji, letter, start, code):
        self._kanji = kanji
        self._letter = letter
        self._start = start
        self._code = code

    @property
    def kanji(self):
        """"令和" のような漢字の名前。"""
        return self._kanji

    @property
    def letter(self):
        """"R" のような英字 1 文字。"""
        return self._letter

    @property
    def start(self):
        """元号の始まりの日（datetime.date）。"""
        return self._start

    @property
    def code(self):
        """C 版の元号番号（明治=1 … 令和=5）。"""
        return self._code
