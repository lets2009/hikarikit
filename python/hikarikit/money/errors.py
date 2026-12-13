"""金額モジュールの例外。"""


class HikariKitMoneyError(ValueError):
    """範囲外の金額・不正な税率や端数処理の指定（Java 版の HikariKitMoneyException）。"""
