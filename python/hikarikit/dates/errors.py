"""日付モジュールの例外。"""

from enum import Enum


class DateErrorKind(Enum):
    """原因の種類（C 版のエラー番号と対応）。"""

    #: 対応範囲の外（C 版 UF_ERR_RANGE）
    RANGE = "RANGE"
    #: 存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID）
    INVALID = "INVALID"
    #: 文字列を読み取れない（C 版 UF_ERR_PARSE）
    PARSE = "PARSE"


class HikariKitDateError(ValueError):
    """JP Hikari Kit 日付モジュールの例外。``kind`` で原因の種類（RANGE / INVALID / PARSE）が分かる。"""

    def __init__(self, kind, message, error_code=None):
        super().__init__("[%s] %s" % (error_code, message) if error_code else message)
        #: 原因の種類（:class:`DateErrorKind`）
        self.kind = kind
        #: エラー番号（``HK-DATE-0001`` など。まだ番号の無いエラーは None。一覧は docs/error-codes.md）
        self.error_code = error_code
