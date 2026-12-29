"""10 進数の形式（decimal_format）: パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）。設計書 docs/decimal_format-design.md・説明書 docs/decimal_format.md。

COBOL・汎用機のデータとの変換。値は 64 ビットの整数で、**小数点の位置（``V``）は持たない**。バイト列は ``bytes``。
符号の流儀（IBM・GnuCOBOL）の根拠は docs/research/moji-code-zaiko-tsuhan.md の 2。
依存: bizcore（エラー）だけ。エラーは bizcore の HikariKitError（!RANGE・!INVALID・!PARSE）。
"""

from hikarikit import com_error_codes as com
from hikarikit.bizcore import HikariKitError, check_long_arg, invalid, parse_error, range_error
from hikarikit.bizcore import error_codes as bec

from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

MAX_DIGITS = 18          # 桁数（PICTURE の 9 の数）の上限。値は 64 ビットの整数に入る
MAX_PACKED_BYTES = 16    # パック 10 進の読み取りで受けるバイト数（31 桁＋符号）
MAX_ZONED_BYTES = 31


def _check_digits(digits):
    if digits < 1 or digits > MAX_DIGITS:
        raise invalid(message="桁数が 1〜18 の外です", code=ec.BAD_DIGIT_COUNT)


def _check_enum(v, n):
    if isinstance(v, bool) or not isinstance(v, int) or v < 0 or v >= n:
        raise invalid(message="番号が不正です", code=com.BAD_ENUM)


def _store_magnitude(value, digits, signed, overflow):
    """書き込む値 → (絶対値, 負か)。overflow 0 は入らなければ !RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）。"""
    lim = 10 ** digits
    neg = value < 0
    a = abs(value)
    if overflow == 0:
        if a >= lim or (neg and not signed):
            raise range_error("桁があふれます", ec.DIGITS_OVERFLOW)
        return a, neg
    a %= lim
    if not signed:
        neg = False
    if a == 0:
        neg = False
    return a, neg


# ---------------------------------------------------------------- パック 10 進（COMP-3）
def _packed_sign(sign, style, signed):
    """符号の半バイト → 負なら True・正なら False。有効でなければ None。"""
    if style == 2:                                    # GnuCOBOL: D なら負、それ以外はすべて正
        return sign == 0xD
    if not signed:                                    # 符号なし: F だけ
        return False if sign == 0xF else None
    if style == 0:                                    # IBM NOPFD: C・D・F
        return {0xC: False, 0xD: True, 0xF: False}.get(sign)
    return {0xA: False, 0xB: True, 0xC: False, 0xD: True, 0xE: False, 0xF: False}.get(sign)   # IBM ALT: A〜F


def _packed_read(h, style, signed):
    """(絶対値の桁の文字列, 負か)。形が読めなければ !PARSE。"""
    if h == "":
        raise parse_error("空です", code=ec.EMPTY_DATA)
    nib = [int(c, 16) for c in h]
    if any(d > 9 for d in nib[:-1]):
        raise parse_error("桁に 0〜9 以外があります", code=ec.BAD_DIGIT_BYTE)
    neg = _packed_sign(nib[-1], style, signed)
    if neg is None:
        raise parse_error("符号の半バイトが不正です", code=ec.BAD_SIGN)
    return "".join(str(d) for d in nib[:-1]), neg


class Packed(object):
    """パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す。"""

    @staticmethod
    @look(ek.LOOK_PACKED_ENCODE)
    def encode(value, digits, signed, positive_sign, overflow):
        """値をパック 10 進にする。positive_sign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。
        符号なしは符号の半バイトが F。"""
        _check_enum(positive_sign, 2)
        _check_enum(overflow, 2)
        check_long_arg(value)
        _check_digits(digits)
        a, neg = _store_magnitude(value, digits, signed, overflow)
        if not signed:
            sign = 0xF
        elif neg:
            sign = 0xD
        else:
            sign = 0xC if positive_sign == 0 else 0xF
        nibbles = str(a).rjust(digits, "0")
        if digits % 2 == 0:
            nibbles = "0" + nibbles
        return bytes.fromhex(nibbles + "0123456789abcdef"[sign])

    @staticmethod
    @look(ek.LOOK_PACKED_DECODE)
    def decode(data, style, signed):
        """パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
        読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE。"""
        _check_enum(style, 3)
        h = bytes(data).hex()
        digits, neg = _packed_read(h, style, signed)
        if len(h) // 2 > MAX_PACKED_BYTES:
            raise range_error("バイト数が多すぎます", ec.TOO_MANY_BYTES)
        v = int(digits) if digits else 0
        if v >= 10 ** 18:
            raise range_error("18 桁を超えます", ec.VALUE_TOO_MANY_DIGITS)
        return -v if neg else v

    @staticmethod
    @look(ek.LOOK_PACKED_IS_VALID)
    def is_valid(data, style, signed):
        """パック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID。"""
        _check_enum(style, 3)
        try:
            _packed_read(bytes(data).hex(), style, signed)
        except HikariKitError:      # 読めない形はすべて !PARSE
            return False
        return True


# ---------------------------------------------------------------- ゾーン 10 進
_POS_LETTERS = "{ABCDEFGHI"
_NEG_LETTERS = "}JKLMNOPQR"


def _zoned_read(h, style, signed):
    if h == "":
        raise parse_error("空です", code=ec.EMPTY_DATA)
    bs = [int(h[i:i + 2], 16) for i in range(0, len(h), 2)]
    digs = []
    neg = False
    for i, b in enumerate(bs):
        last = i == len(bs) - 1
        if style in (0, 1):
            z, d = b >> 4, b & 15
            if d > 9:
                raise parse_error("桁に 0〜9 以外があります", code=ec.BAD_DIGIT_BYTE)
            if not last or not signed:
                if z != 0xF:
                    raise parse_error("ゾーンが F ではありません", code=ec.BAD_DIGIT_BYTE)
            else:
                allowed = {0xC: False, 0xD: True, 0xF: False} if style == 0 else \
                    {0xA: False, 0xB: True, 0xC: False, 0xD: True, 0xE: False, 0xF: False}
                if z not in allowed:
                    raise parse_error("符号のゾーンが不正です", code=ec.BAD_SIGN)
                neg = allowed[z]
        elif style == 2:
            if 0x30 <= b <= 0x39:
                d = b - 0x30
            elif last and signed and 0x70 <= b <= 0x79:
                d, neg = b - 0x70, True
            else:
                raise parse_error("桁が不正です", code=ec.BAD_DIGIT_BYTE)
        else:
            if last and signed:
                ch = chr(b) if b < 128 else ""
                if ch and ch in _POS_LETTERS:
                    d = _POS_LETTERS.index(ch)
                elif ch and ch in _NEG_LETTERS:
                    d, neg = _NEG_LETTERS.index(ch), True
                else:
                    raise parse_error("符号の文字が不正です", code=ec.BAD_SIGN)
            elif 0x30 <= b <= 0x39:
                d = b - 0x30
            else:
                raise parse_error("桁が不正です", code=ec.BAD_DIGIT_BYTE)
        digs.append(d)
    return "".join(str(d) for d in digs), neg


class Zoned(object):
    """ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）。"""

    @staticmethod
    @look(ek.LOOK_ZONED_ENCODE)
    def encode(value, digits, signed, style, positive_sign, overflow):
        """値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
        3 ASCII の文字の符号（正 ``{`` A〜I・負 ``}`` J〜R）。positive_sign は EBCDIC だけ（0 C・1 F）。"""
        _check_enum(style, 4)
        _check_enum(positive_sign, 2)
        _check_enum(overflow, 2)
        check_long_arg(value)
        _check_digits(digits)
        a, neg = _store_magnitude(value, digits, signed, overflow)
        ds = [int(c) for c in str(a).rjust(digits, "0")]
        out = []
        ebcdic = style in (0, 1)
        for i, d in enumerate(ds):
            last = i == digits - 1
            if ebcdic:
                zone = 0xF
                if last and signed:
                    zone = 0xD if neg else (0xC if positive_sign == 0 else 0xF)
                out.append(zone * 16 + d)
            elif style == 2:
                out.append((0x70 if (last and signed and neg) else 0x30) + d)
            else:
                if last and signed:
                    out.append(ord((_NEG_LETTERS if neg else _POS_LETTERS)[d]))
                else:
                    out.append(0x30 + d)
        return bytes(out)

    @staticmethod
    @look(ek.LOOK_ZONED_DECODE)
    def decode(data, style, signed):
        """ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE。"""
        _check_enum(style, 4)
        h = bytes(data).hex()
        digits, neg = _zoned_read(h, style, signed)
        if len(h) // 2 > MAX_ZONED_BYTES:
            raise range_error("バイト数が多すぎます", ec.TOO_MANY_BYTES)
        v = int(digits)
        if v >= 10 ** 18:
            raise range_error("18 桁を超えます", ec.VALUE_TOO_MANY_DIGITS)
        return -v if neg else v

    @staticmethod
    @look(ek.LOOK_ZONED_IS_VALID)
    def is_valid(data, style, signed):
        """ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID。"""
        _check_enum(style, 4)
        try:
            _zoned_read(bytes(data).hex(), style, signed)
        except HikariKitError:      # 読めない形はすべて !PARSE
            return False
        return True


# ---------------------------------------------------------------- バイナリ（COMP）
def _bin_size(digits, table):
    if table == 0:                       # 2-4-8（GnuCOBOL の ibm-strict と同じ）
        return 2 if digits <= 4 else 4 if digits <= 9 else 8
    return 1 if digits <= 2 else 2 if digits <= 4 else 4 if digits <= 9 else 8     # 1-2-4-8（GnuCOBOL の既定）


class Binary(object):
    """バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）。"""

    @staticmethod
    @look(ek.LOOK_BINARY_SIZE)
    def size(digits, table):
        """桁数 → バイト数。"""
        _check_enum(table, 2)
        _check_digits(digits)
        return _bin_size(digits, table)

    @staticmethod
    @look(ek.LOOK_BINARY_ENCODE)
    def encode(value, digits, signed, endian, table, overflow):
        """値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）。"""
        _check_enum(endian, 2)
        _check_enum(table, 2)
        _check_enum(overflow, 3)
        check_long_arg(value)
        _check_digits(digits)
        size = _bin_size(digits, table)
        bits = size * 8
        if overflow == 2:
            v = value % (1 << bits)
        else:
            a, neg = _store_magnitude(value, digits, signed, overflow)
            v = (-a if neg else a) % (1 << bits)
        return v.to_bytes(size, "big" if endian == 0 else "little")

    @staticmethod
    @look(ek.LOOK_BINARY_DECODE)
    def decode(data, digits, signed, endian, table, check):
        """バイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE。"""
        _check_enum(endian, 2)
        _check_enum(table, 2)
        _check_digits(digits)
        size = _bin_size(digits, table)
        raw = bytes(data)
        if len(raw) != size:
            raise parse_error("バイト数が合いません", code=ec.BYTE_LENGTH_MISMATCH)
        v = int.from_bytes(raw, "big" if endian == 0 else "little")
        if signed and v >= 1 << (size * 8 - 1):
            v -= 1 << (size * 8)
        if abs(v) > (1 << 63) - 1:
            raise range_error("64 ビットに入りません", bec.INT64_OVERFLOW)
        if check and abs(v) >= 10 ** digits:
            raise range_error("PICTURE の桁数に収まりません", ec.PICTURE_OVERFLOW)
        return v


__all__ = ["Binary", "Packed", "Zoned"]
