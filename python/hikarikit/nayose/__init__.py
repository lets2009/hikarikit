"""名寄せモジュール：ゆれをそろえる正規化（汎用・会社名・氏名・読みのカナ・住所・旧字体）。

エラーは :class:`HikariKitNayoseError`。標準の ``unicodedata`` は使わず、埋め込みの表で処理する
（全言語で同じ結果にするため）。仕様は ``説明書_名寄せモジュール.md``。
"""

from .errors import HikariKitNayoseError
from .nayose import CompanyParts, Nayose

__all__ = ["CompanyParts", "Nayose", "HikariKitNayoseError"]
