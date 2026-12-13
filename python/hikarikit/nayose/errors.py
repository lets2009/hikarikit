"""名寄せモジュールの例外。"""


class HikariKitNayoseError(ValueError):
    """flags が 0〜255 の外、corp_mode が 0〜2 の外のとき（Java 版の HikariKitNayoseException）。"""
