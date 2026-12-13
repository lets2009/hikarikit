"""値の検査（クレンジング）モジュール: 値の形・検査の定義による表の検査・重複・参照・列の間・合計の照合。

依存: ``hikarikit.migrate``（数のゆれの読み取りなどの部品）・``hikarikit.dates_text``・``hikarikit.dates_calc``・既存の ``number``・``text``。
"""

from .rules import RuleCheck
from .table import TableCheck
from .value import ValueCheck

__all__ = ["RuleCheck", "TableCheck", "ValueCheck"]
