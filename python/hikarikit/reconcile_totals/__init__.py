"""移行の照合モジュール（ハッシュ・合計・コントロールトータルの前後の突き合わせ）。移行・変換モジュール（``hikarikit.migrate``）の部品を使う。"""

from .totals import Totals

__all__ = ["Totals"]
