"""休みの日を営業日に寄せる方法。"""

from enum import Enum

from .. import com_error_codes as com
from .errors import DateErrorKind, HikariKitDateError


class Adjust(Enum):
    """休みの日を営業日に寄せる方法。値は C 版などの番号（0〜4）。"""

    #: 寄せない
    NONE = 0
    #: 翌営業日
    FOLLOWING = 1
    #: 前営業日
    PRECEDING = 2
    #: 翌営業日。ただし月をまたぐなら前営業日
    MODIFIED_FOLLOWING = 3
    #: 前営業日。ただし月をまたぐなら翌営業日
    MODIFIED_PRECEDING = 4

    @staticmethod
    def of_code(code):
        """C 版などの番号（0〜4）から。範囲外は INVALID。"""
        for a in Adjust:
            if a.value == code:
                return a
        raise HikariKitDateError(DateErrorKind.INVALID, "寄せ方の番号が不正です: %s" % (code,), com.BAD_ENUM)
