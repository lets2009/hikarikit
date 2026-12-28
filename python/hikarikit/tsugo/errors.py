"""突合モジュールの例外。"""


class HikariKitTsugoError(ValueError):
    """spec の書き方が不正、列が範囲外、金額が範囲外（Java 版の HikariKitTsugoException）。

    ``error_code`` がエラー番号（``HK-TSUGO-0001`` など。一覧は docs/error-codes.md）。文面の先頭にも付く。
    """

    def __init__(self, message, error_code=None):
        ValueError.__init__(self, "[%s] %s" % (error_code, message) if error_code else message)
        #: エラー番号（無ければ None）
        self.error_code = error_code
