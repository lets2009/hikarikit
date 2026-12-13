"""日付の計算モジュール：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。

日付モジュール（``hikarikit.dates``）に依存する（エラーの型・祝日）。仕様は ``docs/dates-ext.md``。
"""

from .calc import DateCalc

__all__ = ["DateCalc"]
