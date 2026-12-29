"""年齢・学年。"""

from ._util import to_date
from . import error_codes as ec
from .errors import DateErrorKind, HikariKitDateError
from . import error_codes as ek
from ..com_error_detail import look


class Ages:
    """年齢・学年。"""

    @staticmethod
    @look(ek.LOOK_AGES_AGE)
    def age(birth, on):
        """基準日 ``on`` 時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。

        基準日が生年月日より前なら INVALID。
        """
        birth = to_date(birth, "birth")
        on = to_date(on, "on")
        if on < birth:
            raise HikariKitDateError(DateErrorKind.INVALID, "基準日が生年月日より前です", ec.BASE_BEFORE_BIRTH)
        age = on.year - birth.year
        if on.month * 100 + on.day < birth.month * 100 + birth.day:
            age -= 1
        return age

    @staticmethod
    @look(ek.LOOK_AGES_SCHOOL_ENTRY_YEAR)
    def school_entry_year(birth):
        """小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる。"""
        birth = to_date(birth, "birth")
        md = birth.month * 100 + birth.day
        return birth.year + 6 if md <= 401 else birth.year + 7
