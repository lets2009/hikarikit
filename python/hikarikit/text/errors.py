"""文字モジュールの例外。"""


class HikariKitTextError(ValueError):
    """JP Hikari Kit 文字モジュールの例外。

    ``index`` で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
    """

    def __init__(self, index, message):
        super().__init__(message)
        #: 変換できなかった文字の位置（コードポイント単位・0 始まり）
        self.index = index
