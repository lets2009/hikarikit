"""同一判定モジュールの例外。"""


class HikariKitDoitsuError(ValueError):
    """spec の書き方が不正、列が表の幅を超える、比べる組の数が max_pairs を超える（Java 版の HikariKitDoitsuException）。"""
