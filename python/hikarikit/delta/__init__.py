"""差分抽出モジュール（キーで突き合わせた前後の表の差分）。移行・変換モジュール（``hikarikit.migrate``）の部品を使う。"""

from .diff import Diff

__all__ = ["Diff"]
