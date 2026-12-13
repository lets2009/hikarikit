"""番号モジュールの例外。"""


class HikariKitNumberError(ValueError):
    """検査用数字を計算できない入力・整形できない番号（桁数違い・数字以外を含む など）。"""
