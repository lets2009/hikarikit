"""会社のカレンダーの例外。"""

from ..dates_calc._core import DateErrorKind, HikariKitDateError


class HikariKitCalendarError(HikariKitDateError):
    """カレンダーの定義の誤り。``where`` に場所（``yearly:2`` や ``weekly`` など）が入る（無ければ None）。

    実行役の取り決めでは ``!INVALID@yearly:2`` と書く。
    """

    def __init__(self, kind, message, where=None, error_code=None):
        super().__init__(kind, message, error_code)
        #: 誤りの場所（名前か 名前:何番目）。無ければ None
        self.where = where


def invalid_at(where=None, message="カレンダーの定義が不正です", code=None):
    return HikariKitCalendarError(DateErrorKind.INVALID, message + ("（%s）" % where if where else ""), where, code)
