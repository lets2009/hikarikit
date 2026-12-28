"""金額モジュールの例外。"""


class HikariKitMoneyError(ValueError):
    """範囲外の金額・不正な税率や端数処理の指定（Java 版の HikariKitMoneyException）。

    ``error_code`` がエラー番号（``HK-MONEY-0001`` など。一覧は docs/error-codes.md）。文面の先頭にも付く。
    """

    def __init__(self, message, error_code=None):
        ValueError.__init__(self, "[%s] %s" % (error_code, message) if error_code else message)
        #: エラー番号（無ければ None）
        self.error_code = error_code
