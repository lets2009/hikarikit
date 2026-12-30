"""突合モジュール：2 つの表を突き合わせる（突合）、合算が合う組み合わせを探す。

エラーは :class:`HikariKitTsugoError`。名寄せモジュール（``hikarikit.nayose``）に依存する。仕様は ``説明書_突合モジュール.md``。
"""

from .errors import HikariKitTsugoError
from .tsugo import Combination, Match, MatchRow

__all__ = ["Combination", "Match", "MatchRow", "HikariKitTsugoError"]
