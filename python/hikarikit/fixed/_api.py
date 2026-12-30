"""固定長（説明書_固定長モジュール.md）。位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。

依存: ``hikarikit.encoding``（CP932 の表）。エラーは ``hikarikit.bizcore.HikariKitError``。
項目の定義（spec）は ``名前:位置:長さ:種類`` を ``,`` でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が ``_`` で始まる項目は読み飛ばす）。
"""

from .. import com_error_codes as com
from ..bizcore import HikariKitError, invalid, need_columns, parse_error, range_error
from ..encoding import Cp932
from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

MAX_WIDTH = 100000       # 幅・レコードの長さの上限（バイト）
MAX_FIELDS = 1000


def _w(c, other, pos):
    w = Cp932.char_width(c)
    if w is None:
        if other == 0:
            raise invalid(str(pos), code=ec.CHAR_NOT_IN_CP932)
        return other
    return w


def _other_ok(other):
    if other not in (0, 1, 2):
        raise invalid(message="CP932 に無い文字の扱いが不正です", code=com.BAD_ENUM)


def _width_arg(width):
    if width < 0:
        raise invalid(message="幅が負です", code=ec.BAD_WIDTH)
    if width > MAX_WIDTH:
        raise range_error("幅が大きすぎます", ec.WIDTH_TOO_LARGE)


def _byte_length(s, other):
    return sum(_w(c, other, i) for i, c in enumerate(s))


def _truncate(s, width, other):
    tot = 0
    for i, c in enumerate(s):
        w = _w(c, other, i)
        if tot + w > width:
            return s[:i]
        tot += w
    return s


class Width:
    """文字列の幅（CP932 のバイト数）。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える。"""

    @staticmethod
    @look(ek.LOOK_WIDTH_BYTE_LENGTH)
    def byte_length(s, other):
        """CP932 に直したときのバイト数。"""
        _other_ok(other)
        return _byte_length(s, other)

    @staticmethod
    @look(ek.LOOK_WIDTH_FITS)
    def fits(s, width, other):
        """width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE。"""
        _other_ok(other)
        _width_arg(width)
        return _byte_length(s, other) <= width

    @staticmethod
    @look(ek.LOOK_WIDTH_TRUNCATE)
    def truncate(s, width, other):
        """width バイトに収まる先頭の部分（全角を半分に切らない）。"""
        _other_ok(other)
        _width_arg(width)
        return _truncate(s, width, other)


def _fill_width(fill):
    if len(fill) != 1:
        raise invalid(message="埋め文字は 1 文字です", code=ec.BAD_FILL_LENGTH)
    w = Cp932.char_width(fill)
    if w is None:
        raise invalid(message="埋め文字が CP932 に無い文字です", code=ec.FILL_NOT_IN_CP932)
    return w


def _pad(s, width, fill, overflow, other, left):
    _other_ok(other)
    _width_arg(width)
    if overflow not in (0, 1):
        raise invalid(message="あふれたときの扱いが不正です", code=com.BAD_ENUM)
    fw = _fill_width(fill)
    n = _byte_length(s, other)
    if n > width:
        if overflow == 0:
            raise range_error("幅を超えています", ec.VALUE_TOO_LONG)
        s = _truncate(s, width, other)
        n = _byte_length(s, other)
    rem = width - n
    pad = fill * (rem // fw)
    if rem % fw:
        pad += " "          # 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
    return pad + s if left else s + pad


class Pad:
    """埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める。"""

    @staticmethod
    @look(ek.LOOK_PAD_LJUST)
    def ljust(s, width, fill, overflow, other):
        """左に寄せて右を fill で埋める（幅は CP932 のバイト）。"""
        return _pad(s, width, fill, overflow, other, False)

    @staticmethod
    @look(ek.LOOK_PAD_RJUST)
    def rjust(s, width, fill, overflow, other):
        """右に寄せて左を fill で埋める。"""
        return _pad(s, width, fill, overflow, other, True)

    @staticmethod
    @look(ek.LOOK_PAD_ZERO_PAD)
    def zero_pad(n, width, sign):
        """数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID。"""
        _width_arg(width)
        if sign not in (0, 1):
            raise invalid(message="符号の扱いが不正です", code=com.BAD_ENUM)
        if width < 1:
            raise invalid(message="幅は 1 以上です", code=ec.BAD_WIDTH)
        if n < 0:
            if sign == 0:
                raise invalid(message="負の数です", code=ec.NEGATIVE_NOT_ALLOWED)
            d = str(-n)
            if len(d) + 1 > width:
                raise range_error("桁があふれます", ec.DIGITS_OVERFLOW)
            return "-" + "0" * (width - 1 - len(d)) + d
        d = str(n)
        if len(d) > width:
            raise range_error("桁があふれます", ec.DIGITS_OVERFLOW)
        return "0" * (width - len(d)) + d


# ---------------------------------------------------------------- 項目の定義
KINDS = ("X", "M", "C", "9", "S")


def _al(c):
    return "A" <= c <= "Z" or "a" <= c <= "z"


def _isname(n):
    return n != "" and (_al(n[0]) or n[0] == "_") and all(_al(c) or "0" <= c <= "9" or c == "_" for c in n)


def _parse_spec(spec):
    """→ [(名前, 位置(1 始まり), 長さ, 種類)]。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE。"""
    if spec == "":
        raise invalid("1", code=ec.SPEC_EMPTY)
    items = spec.split(",")
    if len(items) > MAX_FIELDS:
        raise range_error("項目が多すぎます", ec.TOO_MANY_FIELDS)
    out = []
    names = set()
    for n, it in enumerate(items, 1):
        p = it.split(":")
        if len(p) != 4 or not _isname(p[0]) or p[3] not in KINDS:
            raise invalid(str(n), code=ec.BAD_FIELD_DEFINITION)
        for x in (p[1], p[2]):
            if not (x != "" and all("0" <= c <= "9" for c in x)) or len(x) > 9:
                raise invalid(str(n), code=ec.BAD_FIELD_DEFINITION)
        pos, ln = int(p[1]), int(p[2])
        if pos < 1 or ln < 1:
            raise invalid(str(n), code=ec.BAD_FIELD_DEFINITION)
        if pos + ln - 1 > MAX_WIDTH:
            raise range_error("レコードが長すぎます", ec.RECORD_TOO_LONG)
        if p[3] == "M" and ln % 2:
            raise invalid(str(n), code=ec.BAD_FIELD_DEFINITION)
        if p[0][0] != "_":
            if p[0] in names:
                raise invalid(str(n), code=ec.BAD_FIELD_DEFINITION)
            names.add(p[0])
        out.append((p[0], pos, ln, p[3]))
    spans = sorted((pos, pos + ln - 1, i) for i, (_, pos, ln, _) in enumerate(out, 1))
    for a, b in zip(spans, spans[1:]):
        if b[0] <= a[1]:
            raise invalid(str(max(a[2], b[2])), code=ec.BAD_FIELD_DEFINITION)
    return out


def _reclen(fields):
    return max(pos + ln - 1 for _, pos, ln, _ in fields)


def _decode_field(raw, kind):
    """バイト列 → 値。形が合わなければ !PARSE。"""
    chars = []
    i = 0
    while i < len(raw):
        c, n = Cp932.decode_at(raw, i)
        if c is None:
            raise parse_error("CP932 として読めません", code=ec.BAD_CP932_BYTES)
        chars.append((c, n))
        i += n
    if kind == "X":
        if any(n != 1 for _, n in chars):
            raise parse_error("半角の項目に全角があります", code=ec.FIELD_KIND_MISMATCH)
        return "".join(c for c, _ in chars).rstrip(" ")
    if kind == "M":
        if any(n != 2 for _, n in chars):
            raise parse_error("全角の項目に半角があります", code=ec.FIELD_KIND_MISMATCH)
        return "".join(c for c, _ in chars).rstrip("　")
    if kind == "C":
        return "".join(c for c, _ in chars).rstrip(" ")
    if not all(b < 0x80 for b in raw):
        raise parse_error("数字の項目に半角英数以外があります", code=ec.NOT_A_NUMBER)
    t = "".join(chr(b) for b in raw)
    if t.strip(" ") == "":
        return ""
    # 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
    neg = False
    if kind == "S" and (t[0] == "-" or t[0] == "+"):
        neg = t[0] == "-"
        t = t[1:]
    if t == "" or not all("0" <= c <= "9" for c in t):
        raise parse_error("数字の項目が数字ではありません", code=ec.NOT_A_NUMBER)
    t = t.lstrip("0") or "0"
    return "-" + t if neg and t != "0" else t


def _split_bytes(data, spec):
    fields = _parse_spec(spec)
    if len(data) != _reclen(fields):
        raise parse_error("レコードの長さが定義と違います", code=ec.RECORD_LENGTH_MISMATCH)
    out = []
    for name, pos, ln, kind in fields:
        if name[0] == "_":
            continue
        out.append([name, _decode_field(data[pos - 1:pos - 1 + ln], kind)])
    return out


def _line_bytes(line):
    out = bytearray()
    for i, c in enumerate(line):
        b = Cp932.encode_char(c)
        if b is None:
            raise invalid(str(i), code=ec.CHAR_NOT_IN_CP932)
        out += b
    return bytes(out)


def _encode_field(name, value, ln, kind):
    """値 → ちょうど ln バイト。"""
    try:
        b = _line_bytes(value)
    except HikariKitError as e:
        raise invalid(name, code=e.error_code)
    if kind == "X":
        if any(x >= 0x80 and not (0xA1 <= x <= 0xDF) for x in b) or len(b) != len(value):
            raise invalid(name, code=ec.VALUE_KIND_MISMATCH)
        pad = b" "
    elif kind == "M":
        if len(b) != 2 * len(value):
            raise invalid(name, code=ec.VALUE_KIND_MISMATCH)
        pad = Cp932.encode_char("　")
    elif kind == "C":
        pad = b" "
    else:
        if value == "":
            b = b" " * ln
        else:
            t = value
            neg = False
            if kind == "S" and t[0] == "-":
                neg, t = True, t[1:]
            if t == "" or not all("0" <= c <= "9" for c in t):
                raise invalid(name, code=ec.VALUE_NOT_A_NUMBER)
            t = t.lstrip("0") or "0"
            if t == "0":
                neg = False
            digits = ("-" if neg else "") + t
            if len(digits) > ln:
                raise range_error("桁があふれます", ec.DIGITS_OVERFLOW)
            if neg:
                b = ("-" + "0" * (ln - len(digits)) + t).encode("ascii")
            else:
                b = ("0" * (ln - len(digits)) + t).encode("ascii")
        return b
    if len(b) > ln:
        raise range_error("項目の長さを超えています", ec.VALUE_TOO_LONG)
    return b + pad * ((ln - len(b)) // len(pad))


def _join_bytes(spec, table):
    need_columns(table, 2)       # 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
    fields = _parse_spec(spec)
    vals = {}
    for row in table:
        if row[0] in vals:
            raise invalid(row[0], code=ec.FIELD_NAME_MISMATCH)
        vals[row[0]] = row[1]
    names = {f[0] for f in fields if f[0][0] != "_"}
    for k in vals:
        if k not in names:
            raise invalid(k, code=ec.FIELD_NAME_MISMATCH)
    buf = bytearray(b" " * _reclen(fields))
    for name, pos, ln, kind in fields:
        if name[0] == "_":
            continue
        if name not in vals:
            raise invalid(name, code=ec.FIELD_NAME_MISMATCH)
        buf[pos - 1:pos - 1 + ln] = _encode_field(name, vals[name], ln, kind)
    return bytes(buf)


class Record:
    """固定長のレコード。spec は ``名前:位置:長さ:種類`` を ``,`` でつなぐ。"""

    @staticmethod
    @look(ek.LOOK_RECORD_RECORD_LENGTH)
    def record_length(spec):
        """レコードの長さ（バイト）。"""
        return _reclen(_parse_spec(spec))

    @staticmethod
    @look(ek.LOOK_RECORD_SPLIT)
    def split(line, spec):
        """1 行（文字列）を項目に切る → [[名前, 値], …]（名前が ``_`` で始まる項目は含めない）。CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE。"""
        _parse_spec(spec)
        return _split_bytes(_line_bytes(line), spec)

    @staticmethod
    @look(ek.LOOK_RECORD_SPLIT_HEX)
    def split_hex(data, spec):
        """1 レコード（CP932 のバイト列）を項目に切る。"""
        return _split_bytes(bytes(data), spec)

    @staticmethod
    @look(ek.LOOK_RECORD_JOIN_HEX)
    def join_hex(spec, table):
        """項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前。"""
        return _join_bytes(spec, table)

    @staticmethod
    @look(ek.LOOK_RECORD_JOIN)
    def join(spec, table):
        """項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）。"""
        b = _join_bytes(spec, table)
        out = []
        i = 0
        while i < len(b):
            c, n = Cp932.decode_at(b, i)
            out.append(c)
            i += n
        return "".join(out)
