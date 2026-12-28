"""端数処理の方法。"""

from enum import Enum

from .errors import HikariKitMoneyError
from .. import com_error_codes as com


class Rounding(Enum):
    """端数処理の方法。値（``code``）は C 版・COBOL 版などと同じ。"""

    #: 切り捨て（0 に近いほうへ。-1.5 → -1）
    DOWN = 0
    #: 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
    HALF_UP = 1
    #: 切り上げ（0 から遠いほうへ。-1.2 → -2）
    UP = 2
    #: 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
    HALF_EVEN = 3

    @property
    def code(self):
        """番号（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型）。"""
        return self.value

    @staticmethod
    def of_code(code):
        """番号から端数処理を得る。範囲外は :class:`HikariKitMoneyError`。"""
        for m in Rounding:
            if m.value == code and not isinstance(code, bool):
                return m
        raise HikariKitMoneyError("端数処理の番号が不正です: %s" % (code,), com.BAD_ENUM)
