"""会社のカレンダーモジュール：文字で書いた定義から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。

日付の計算モジュール（``hikarikit.dates_calc``）に依存する。仕様は ``docs/dates-ext.md``。
"""

from .company_calendar import Calendar, HolidayList
from .errors import HikariKitCalendarError

__all__ = ["Calendar", "HikariKitCalendarError", "HolidayList"]
