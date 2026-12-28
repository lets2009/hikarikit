"""名寄せモジュールの例外。"""


class HikariKitNayoseError(ValueError):
    """flags が 0〜255 の外、corp_mode が 0〜2 の外のとき（Java 版の HikariKitNayoseException）。

    ``error_code`` がエラー番号（``HK-NAYOSE-0001`` など。一覧は docs/error-codes.md）。文面の先頭にも付く。
    """

    def __init__(self, message, error_code=None):
        ValueError.__init__(self, "[%s] %s" % (error_code, message) if error_code else message)
        #: エラー番号（無ければ None）
        self.error_code = error_code
