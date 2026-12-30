"""同一判定モジュール：1 つの表の中の「同じ人・同じ会社」を、項目ごとの点数で見つけて束ねる。

エラーは :class:`HikariKitDoitsuError`。名寄せモジュール（``hikarikit.nayose``）に依存する。仕様は ``説明書_同一判定モジュール.md``。
"""

from .doitsu import Cluster, GroupRow, PairRow, PairScore, Score
from .errors import HikariKitDoitsuError

__all__ = ["Cluster", "GroupRow", "PairRow", "PairScore", "Score", "HikariKitDoitsuError"]
