"""日付の読み書きモジュール：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間を文字にする。

日付の計算モジュール（``hikarikit.dates_calc``）に依存する。仕様は ``docs/dates-ext.md``。
"""

from .text import DateText

__all__ = ["DateText"]
