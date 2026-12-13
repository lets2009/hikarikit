"""CP932（Windows の Shift_JIS）の表と 1 文字の変換。表は ``_cp932_data.py``（tools/embed_encoding.py の生成物）から読む。

2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→
IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う（Windows の変換と同じ）。
"""

from ._cp932_data import TEXT


def _load():
    dec = {}
    for line in TEXT.split("\n"):
        if line == "" or line.startswith("#"):
            continue
        a, b, n = line.split()
        code, uni, n = int(a, 16), int(b, 16), int(n)
        for k in range(n):
            dec[code + k] = uni + k
    return dec


def _rank(code):
    a = code >> 8
    if a == 0x87:
        return 1
    if 0xFA <= a <= 0xFC:
        return 2
    if a in (0xED, 0xEE):
        return 3
    return 0


#: 2 バイトのコード → Unicode の 1 文字（BMP）
DEC = _load()
#: Unicode → 2 バイトのコード（同じ字は上の順で最初のもの）
ENC = {}
# 順位の大きい・コードの大きいものから代入するので、最後に残るのは「順位が小さい・コードが小さい」もの
for _code in sorted(DEC, key=lambda c: (_rank(c), c), reverse=True):
    ENC[DEC[_code]] = _code
del _code


def encode_char(c):
    """1 文字 → bytes（表せなければ None）。"""
    o = ord(c)
    if o < 0x80:
        return bytes([o])
    if 0xFF61 <= o <= 0xFF9F:
        return bytes([o - 0xFF61 + 0xA1])
    code = ENC.get(o)
    if code is None:
        return None
    return bytes([code >> 8, code & 0xFF])


def width(c):
    """CP932 のバイト数（1 か 2）。表せない文字は None。"""
    o = ord(c)
    if o < 0x80 or 0xFF61 <= o <= 0xFF9F:
        return 1
    return 2 if o in ENC else None


def is_lead(b):
    return 0x81 <= b <= 0x9F or 0xE0 <= b <= 0xFC


def is_trail(b):
    return 0x40 <= b <= 0x7E or 0x80 <= b <= 0xFC


def decode_at(data, i):
    """data[i:] の先頭の 1 文字を読む。戻りは (文字 か None, 使うバイト数)。None は読めない（使うバイト数は読み飛ばす長さ）。"""
    b = data[i]
    if b < 0x80:
        return chr(b), 1
    if 0xA1 <= b <= 0xDF:
        return chr(b - 0xA1 + 0xFF61), 1
    if is_lead(b):
        if i + 1 >= len(data):
            return None, 1
        t = data[i + 1]
        if not is_trail(t):
            return None, 1
        u = DEC.get((b << 8) | t)
        if u is None:
            return None, 2
        return chr(u), 2
    return None, 1
