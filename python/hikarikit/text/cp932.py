"""CP932（Windows の Shift_JIS）で表せない文字の検出。

「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
:meth:`Cp932.to_cp932_safe` で化けない字に置き換えられる。
"""

import base64

from ._cp932_table import BITS_BASE64

_BITS = base64.b64decode(BITS_BASE64)

#: 化けやすい 7 文字と、その置き換え先
_UNSAFE = "〜−‖¢£¬—"
_SAFE = "～－∥￠￡￢―"
_SAFE_MAP = {ord(u): s for u, s in zip(_UNSAFE, _SAFE)}


class Cp932:
    """CP932 で表せる文字の判定。"""

    @staticmethod
    def is_cp932_char(code_point):
        """そのコードポイント（整数）を CP932 で表せるか。"""
        if code_point < 0 or code_point > 0xFFFF:
            return False
        return (_BITS[code_point >> 3] & (1 << (code_point & 7))) != 0

    @staticmethod
    def is_cp932(s):
        """全部 CP932 で表せるなら True。"""
        return Cp932.find_non_cp932(s) < 0

    @staticmethod
    def find_non_cp932(s):
        """CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。"""
        for idx, ch in enumerate(s):
            if not Cp932.is_cp932_char(ord(ch)):
                return idx
        return -1

    @staticmethod
    def to_cp932_safe(s):
        """化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える。"""
        return s.translate(_SAFE_MAP)
