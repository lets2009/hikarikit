"""同一判定モジュールの例外。"""


class HikariKitDoitsuError(ValueError):
    """spec の書き方が不正、列が表の幅を超える、比べる組の数が max_pairs を超える（Java 版の HikariKitDoitsuException）。

    ``error_code`` がエラー番号（``HK-DOITSU-0001`` など。一覧は docs/error-codes.md）。文面の先頭にも付く。
    """

    def __init__(self, message, error_code=None):
        ValueError.__init__(self, "[%s] %s" % (error_code, message) if error_code else message)
        #: エラー番号（無ければ None）
        self.error_code = error_code
