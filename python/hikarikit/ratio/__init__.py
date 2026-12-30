"""比率・伸び率（割合・構成比・最大剰余法・伸び率・達成率・寄与度・前年比・移動平均・累計・指数）。

仕様は ``説明書_集計分析モジュール.md``。依存: ``hikarikit.stats``（小数の部品）。
"""

from .rate import Rate, Series

__all__ = ["Rate", "Series"]
