"""表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品。"""

from .errors import shape_error

_FW_START, _FW_END = 0xFF01, 0xFF5E


def need_columns(rows, ncols):
    """表の各行の列の数が ncols（整数か、受ける数の集まり）でなければ、表の形の誤り（実行役では !PROTOCOL。§2.1）。
    行を上から順に確かめる。rows を返す。"""
    ok = (ncols,) if isinstance(ncols, int) else tuple(ncols)
    for r in rows:
        if len(r) not in ok:
            raise shape_error("表の列の数が %s ではありません" % "・".join(str(n) for n in ok))
    return rows



def fullwidth_ascii_to_half(s):
    """全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（Unicode の正規化 NFKC は使わない）。"""
    out = []
    for c in s:
        o = ord(c)
        if _FW_START <= o <= _FW_END:
            out.append(chr(o - 0xFEE0))
        elif o == 0x3000:
            out.append(" ")
        else:
            out.append(c)
    return "".join(out)
