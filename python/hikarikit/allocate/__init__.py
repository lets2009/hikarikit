"""按分・単価・掛け率・加重平均の単価（allocate）。設計書 docs/allocate-design.md・説明書 docs/allocate.md。

  ・``Split``: 比率の按分・均等割り・値引きの配分（``discount_shares``）・消費税の明細への戻し
  ・``Price``: 単価×数量・掛け率・値引き・利益率⇔値入率・原価から売価
  ・``Average``: 加重平均の単価・移動平均法・総平均法

依存: bizcore（端数処理・小数・エラー）・money（消費税 ``Tax.tax_of_net``）。エラーは bizcore の HikariKitError。
"""

from .average import Average
from .price import Price
from .split import Split

__all__ = ["Average", "Price", "Split"]
