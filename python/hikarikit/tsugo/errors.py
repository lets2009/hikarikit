"""突合モジュールの例外。"""


class HikariKitTsugoError(ValueError):
    """spec の書き方が不正、列が範囲外、金額が範囲外（Java 版の HikariKitTsugoException）。"""
