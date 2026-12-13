"""締め・支払い・契約モジュール：締め日と月度・支払日・手形のサイト・契約の満了日と更新・通知の期限・日割り・繰り返しの予定。

共通部品（``hikarikit.bizcore``）・日付の計算（``hikarikit.dates_calc``）・会社のカレンダー（``hikarikit.dates_calendar``）に依存する。
仕様は ``docs/dates-terms.md``・``docs/dates-terms-design.md``。
"""

from .contract import Contract
from .prorate import Prorate
from .recur import Recur
from .terms import Terms

__all__ = ["Contract", "Prorate", "Recur", "Terms"]
