"""番号モジュール：検査用数字・電話番号・郵便番号・公的コード（地方公共団体・学校・保険者・都道府県）。

エラーは :class:`HikariKitNumberError`。
"""

from .check_digits import CheckDigits
from .errors import HikariKitNumberError
from .phone_numbers import PhoneNumbers
from .public_codes import PublicCodes

__all__ = ["CheckDigits", "PhoneNumbers", "PublicCodes", "HikariKitNumberError"]
