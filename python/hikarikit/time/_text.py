"""読み取りの関数が使う小さな部品（内部用）。"""

from ..bizcore import fullwidth_ascii_to_half, is_ascii_digits

_WS = " \t\r\n"


def read_text(text):
    """人が書いた文字を読む前の整形：全角英数を半角にして、前後の空白を取る（NFKC は使わない）。"""
    s = fullwidth_ascii_to_half(text)
    a, b = 0, len(s)
    while a < b and s[a] in _WS:
        a += 1
    while b > a and s[b - 1] in _WS:
        b -= 1
    return s[a:b]


def digits(s):
    """ASCII の 0〜9 だけか（空は偽）"""
    return is_ascii_digits(s)
