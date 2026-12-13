"""時刻モジュール：時刻（HH:MM。00:00〜47:59）の読み書き・時間（分）の換算・日時の足し引き。

共通部品（``hikarikit.bizcore``）と日付の計算（``hikarikit.dates_calc``）に依存する。仕様は ``docs/time.md``・``docs/time-design.md``。
"""

from .clock import Clock
from .datetime_ import DateTime
from .duration import Duration

__all__ = ["Clock", "DateTime", "Duration"]
