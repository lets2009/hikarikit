"""番号モジュールの例外。"""


class HikariKitNumberError(ValueError):
    """検査用数字を計算できない入力・整形できない番号（桁数違い・数字以外を含む など）。

    ``error_code`` がエラー番号（``HK-NUM-0001`` など。一覧は docs/error-codes.md）。文面の先頭にも付く。
    """

    def __init__(self, message, error_code=None):
        ValueError.__init__(self, "[%s] %s" % (error_code, message) if error_code else message)
        #: エラー番号（無ければ None）
        self.error_code = error_code
