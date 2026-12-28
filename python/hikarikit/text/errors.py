"""文字モジュールの例外。"""


class HikariKitTextError(ValueError):
    """JP Hikari Kit 文字モジュールの例外。

    ``index`` で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
    ``error_code`` がエラー番号（``HK-TEXT-0001`` など。一覧は docs/error-codes.md）。文面の先頭にも付く。
    """

    def __init__(self, index, message, error_code=None):
        super().__init__("[%s] %s" % (error_code, message) if error_code else message)
        #: エラー番号（無ければ None）
        self.error_code = error_code
        #: 変換できなかった文字の位置（コードポイント単位・0 始まり）
        self.index = index
