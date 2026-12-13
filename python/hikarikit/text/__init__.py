"""文字モジュール：全角⇔半角・ひらがな⇔カタカナ・全銀カナ・CP932 の判定。

エラーは :class:`HikariKitTextError`（``index`` に変換できなかった文字の位置）。
"""

from .cp932 import Cp932
from .errors import HikariKitTextError
from .kana import Kana
from .zengin import Abbreviation, Zengin, ZenginCategory

__all__ = ["Abbreviation", "Cp932", "Kana", "HikariKitTextError", "Zengin", "ZenginCategory"]
