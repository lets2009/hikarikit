"""日付モジュール：和暦・祝日・営業日・締め日／支払日・年齢。

日付は標準の ``datetime.date`` で受け渡す（年月日だけで計算し、時刻・タイムゾーンには左右されない）。
エラーは :class:`HikariKitDateError`（``kind`` が RANGE / INVALID / PARSE）。
"""

from .adjust import Adjust
from .ages import Ages
from .business_calendar import BusinessCalendar
from .era import Era
from .errors import DateErrorKind, HikariKitDateError
from .holidays import Holidays
from .wareki import Wareki, WarekiStyle

__all__ = [
    "Adjust", "Ages", "BusinessCalendar", "DateErrorKind", "Era", "Holidays",
    "HikariKitDateError", "Wareki", "WarekiStyle",
]
