"""コード変換表モジュール（旧コード→新コードの変換と変換表の検査）。移行・変換モジュール（``hikarikit.migrate``）の部品を使う。"""

from .codemap import CodeMap

__all__ = ["CodeMap"]
