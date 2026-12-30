"""文字コードの変換（説明書_文字コードモジュール.md）。UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。

位置: 文字列の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
エラーは ``hikarikit.bizcore.HikariKitError``（``kind`` と ``where``）。変換できない所の位置は ``where``（``!INVALID@位置``）。
"""

from .. import com_error_codes as com
from ..bizcore import invalid, range_error, HikariKitError
from . import error_codes as ec
from . import _cp932 as _cp
from ._codec import FFFD, ebcdic_codec, parse_custom
from . import error_codes as ek
from ..com_error_detail import look

MAX_MAP = 10000          # 置き換え表の項目数の上限
_HEX = "0123456789abcdefABCDEF"


# ================================================================ 外字の置き換え表（``U+XXXX=U+YYYY,U+ZZZZ;…``）
def _parse_u(tok):
    if not tok.startswith("U+"):
        return None
    h = tok[2:]
    if not (4 <= len(h) <= 6) or any(c not in _HEX for c in h):
        return None
    v = int(h, 16)
    if v > 0x10FFFF or 0xD800 <= v <= 0xDFFF:
        return None
    return v


def _parse_map(m):
    """置き換え表 → {元の 1 文字: 置き換えの文字列}。誤りは !INVALID@map:何番目（1 始まり）。"""
    out = {}
    if m == "":
        return out
    items = m.split(";")
    if len(items) > MAX_MAP:
        raise range_error("置き換え表の項目が多すぎます", ec.TABLE_TOO_LARGE)
    for n, item in enumerate(items, 1):
        where = "map:%d" % n
        if "=" not in item:
            raise invalid(where, code=ec.BAD_REPLACE_TABLE)
        left, right = item.split("=", 1)
        src = _parse_u(left)
        if src is None:
            raise invalid(where, code=ec.BAD_REPLACE_TABLE)
        dst = []
        if right != "":
            for tok in right.split(","):
                v = _parse_u(tok)
                if v is None:
                    raise invalid(where, code=ec.BAD_REPLACE_TABLE)
                dst.append(v)
        if len(dst) > 8 or chr(src) in out:
            raise invalid(where, code=ec.BAD_REPLACE_TABLE)
        out[chr(src)] = "".join(chr(v) for v in dst)
    return out


def _bytes(d):
    return d if isinstance(d, bytes) else bytes(d)


class Convert:
    """外字の置き換え表の適用。"""

    @staticmethod
    @look(ek.LOOK_CONVERT_APPLY_REPLACE_TABLE)
    def apply_replace_table(s, replace_map):
        """置き換え表（``U+301C=U+FF5E`` を ``;`` でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目。"""
        mp = _parse_map(replace_map)
        return "".join(mp.get(c, c) for c in s)


# ================================================================ UTF-8
def _utf8_decode(d):
    """厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。誤りは !INVALID@不正な並びの先頭のバイト位置。"""
    out = []
    i, n = 0, len(d)
    while i < n:
        b = d[i]
        if b < 0x80:
            out.append(chr(b))
            i += 1
            continue
        if 0xC2 <= b <= 0xDF:
            need, lo, hi = 1, 0x80, 0xBF
        elif b == 0xE0:
            need, lo, hi = 2, 0xA0, 0xBF
        elif 0xE1 <= b <= 0xEC or b in (0xEE, 0xEF):
            need, lo, hi = 2, 0x80, 0xBF
        elif b == 0xED:
            need, lo, hi = 2, 0x80, 0x9F
        elif b == 0xF0:
            need, lo, hi = 3, 0x90, 0xBF
        elif 0xF1 <= b <= 0xF3:
            need, lo, hi = 3, 0x80, 0xBF
        elif b == 0xF4:
            need, lo, hi = 3, 0x80, 0x8F
        else:
            raise invalid(str(i), code=ec.BAD_UTF8)
        if i + need >= n:
            raise invalid(str(i), code=ec.BAD_UTF8)
        if not (lo <= d[i + 1] <= hi):
            raise invalid(str(i), code=ec.BAD_UTF8)
        for k in range(2, need + 1):
            if not (0x80 <= d[i + k] <= 0xBF):
                raise invalid(str(i), code=ec.BAD_UTF8)
        if need == 1:
            o = (b & 0x1F) << 6 | (d[i + 1] & 0x3F)
        elif need == 2:
            o = (b & 0x0F) << 12 | (d[i + 1] & 0x3F) << 6 | (d[i + 2] & 0x3F)
        else:
            o = (b & 0x07) << 18 | (d[i + 1] & 0x3F) << 12 | (d[i + 2] & 0x3F) << 6 | (d[i + 3] & 0x3F)
        out.append(chr(o))
        i += need + 1
    return "".join(out)


class Utf8:
    """UTF-8。"""

    @staticmethod
    def encode(s):
        """文字列 → UTF-8 のバイト列（BOM は付けない）。"""
        out = bytearray()
        for c in s:
            o = ord(c)
            if o < 0x80:
                out.append(o)
            elif o < 0x800:
                out += bytes([0xC0 | o >> 6, 0x80 | o & 0x3F])
            elif o < 0x10000:
                out += bytes([0xE0 | o >> 12, 0x80 | (o >> 6) & 0x3F, 0x80 | o & 0x3F])
            else:
                out += bytes([0xF0 | o >> 18, 0x80 | (o >> 12) & 0x3F, 0x80 | (o >> 6) & 0x3F, 0x80 | o & 0x3F])
        return bytes(out)

    @staticmethod
    @look(ek.LOOK_UTF8_DECODE)
    def decode(data):
        """UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す。"""
        return _utf8_decode(_bytes(data))

    @staticmethod
    def is_valid(data):
        """UTF-8 として正しいか。"""
        try:
            _utf8_decode(_bytes(data))
            return True
        except HikariKitError:
            return False


# ================================================================ UTF-16
class Utf16:
    """UTF-16。endian 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定）。"""

    @staticmethod
    @look(ek.LOOK_UTF16_ENCODE)
    def encode(s, endian, bom):
        """文字列 → UTF-16 のバイト列。bom が true なら先頭に BOM（U+FEFF）を付ける。"""
        if endian not in (0, 1):
            raise invalid(message="バイト順が不正です", code=com.BAD_ENUM)
        units = [0xFEFF] if bom else []
        for c in s:
            o = ord(c)
            if o >= 0x10000:
                o -= 0x10000
                units += [0xD800 | o >> 10, 0xDC00 | o & 0x3FF]
            else:
                units.append(o)
        out = bytearray()
        for u in units:
            out += bytes([u >> 8, u & 0xFF]) if endian == 0 else bytes([u & 0xFF, u >> 8])
        return bytes(out)

    @staticmethod
    @look(ek.LOOK_UTF16_DECODE)
    def decode(data, endian):
        """UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）。"""
        if endian not in (0, 1, 2):
            raise invalid(message="バイト順が不正です", code=com.BAD_ENUM)
        d = _bytes(data)
        start = 0
        if endian == 2:
            if d[:2] == b"\xfe\xff":
                endian = 0
            elif d[:2] == b"\xff\xfe":
                endian = 1
            else:
                raise invalid("0", code=ec.NO_BOM)
            start = 2
        out = []
        i, n = start, len(d)
        while i < n:
            if i + 1 >= n:
                raise invalid(str(i), code=ec.BAD_UTF16)
            u = (d[i] << 8 | d[i + 1]) if endian == 0 else (d[i + 1] << 8 | d[i])
            if 0xD800 <= u <= 0xDBFF:
                if i + 3 >= n:
                    raise invalid(str(i), code=ec.BAD_UTF16)
                v = (d[i + 2] << 8 | d[i + 3]) if endian == 0 else (d[i + 3] << 8 | d[i + 2])
                if not (0xDC00 <= v <= 0xDFFF):
                    raise invalid(str(i), code=ec.BAD_UTF16)
                out.append(chr(0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00)))
                i += 4
            elif 0xDC00 <= u <= 0xDFFF:
                raise invalid(str(i), code=ec.BAD_UTF16)
            else:
                out.append(chr(u))
                i += 2
        return "".join(out)


# ================================================================ BOM
def _bom_kind(d):
    if d[:3] == b"\xef\xbb\xbf":
        return "utf8", 3
    if d[:4] == b"\xff\xfe\x00\x00":
        return "utf32le", 4
    if d[:4] == b"\x00\x00\xfe\xff":
        return "utf32be", 4
    if d[:2] == b"\xff\xfe":
        return "utf16le", 2
    if d[:2] == b"\xfe\xff":
        return "utf16be", 2
    return "none", 0


class Bom:
    """バイト列の先頭の BOM。"""

    @staticmethod
    def detect(data):
        """BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none。"""
        return _bom_kind(_bytes(data))[0]

    @staticmethod
    def strip(data):
        """先頭の BOM を取り除く（無ければそのまま）。"""
        d = _bytes(data)
        return d[_bom_kind(d)[1]:]


# ================================================================ CP932
def _cp932_pieces(s, mp):
    """(元の位置, 置き換えたあとの文字) の並び。"""
    for i, c in enumerate(s):
        r = mp.get(c)
        if r is None:
            yield i, c
        else:
            for rc in r:
                yield i, rc


class Cp932:
    """CP932（Windows の Shift_JIS）。同じ字が複数のコードに当たるときは Windows と同じ（髙=FBFC・①=8740）。"""

    @staticmethod
    @look(ek.LOOK_CP932_ENCODE)
    def encode(s, on_error, replace_map=""):
        """文字列 → CP932 のバイト列。置き換え表を先に適用する。on_error（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす。"""
        if on_error not in (0, 1, 2, 3):
            raise invalid(message="変換できない文字の扱いが不正です", code=com.BAD_ENUM)
        mp = _parse_map(replace_map)
        out = bytearray()
        for i, c in _cp932_pieces(s, mp):
            b = _cp.encode_char(c)
            if b is None:
                if on_error == 0:
                    raise invalid(str(i), code=ec.CHAR_NOT_CONVERTIBLE)
                if on_error == 1:
                    b = b"?"
                elif on_error == 2:
                    b = _cp.encode_char("〓")      # 〓
                else:
                    continue
            out += b
        return bytes(out)

    @staticmethod
    @look(ek.LOOK_CP932_FIND_UNCONVERTIBLE)
    def find_unconvertible(s, replace_map=""):
        """CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ -1。"""
        mp = _parse_map(replace_map)
        for i, c in _cp932_pieces(s, mp):
            if _cp.encode_char(c) is None:
                return i
        return -1

    @staticmethod
    @look(ek.LOOK_CP932_DECODE)
    def decode(data, on_error):
        """CP932 のバイト列 → 文字列。on_error（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。"""
        if on_error not in (0, 1, 2):
            raise invalid(message="読めないバイトの扱いが不正です", code=com.BAD_ENUM)
        d = _bytes(data)
        out = []
        i = 0
        while i < len(d):
            c, n = _cp.decode_at(d, i)
            if c is None:
                if on_error == 0:
                    raise invalid(str(i), code=ec.BAD_BYTES)
                if on_error == 1:
                    out.append(FFFD)
            else:
                out.append(c)
            i += n
        return "".join(out)

    # ---- 固定長・文字の検査が使う 1 文字の部品
    @staticmethod
    def encode_char(ch):
        """1 文字 → CP932 のバイト列（bytes。表せなければ None）。"""
        return _cp.encode_char(ch)

    @staticmethod
    def char_width(ch):
        """1 文字の CP932 のバイト数（1 か 2）。表せない文字は None。"""
        return _cp.width(ch)

    @staticmethod
    def decode_at(data, index):
        """data[index:] の先頭の 1 文字。戻りは (文字 か None, 使うバイト数)。"""
        return _cp.decode_at(_bytes(data), index)


# ================================================================ EBCDIC（日本語）
class Ebcdic:
    """IBM の EBCDIC。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。漢字混在の表はシフトコード（0E で入り 0F で戻る）。"""

    @staticmethod
    @look(ek.LOOK_EBCDIC_ENCODE)
    def encode(s, ccsid, on_error):
        """文字列 → EBCDIC のバイト列。on_error 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす。"""
        c = ebcdic_codec(ccsid)
        if on_error not in (0, 1, 2):
            raise invalid(message="変換できない文字の扱いが不正です", code=com.BAD_ENUM)
        return c.encode(s, on_error)

    @staticmethod
    @look(ek.LOOK_EBCDIC_DECODE)
    def decode(data, ccsid, on_error):
        """EBCDIC のバイト列 → 文字列。on_error 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。"""
        c = ebcdic_codec(ccsid)
        if on_error not in (0, 1, 2):
            raise invalid(message="読めないバイトの扱いが不正です", code=com.BAD_ENUM)
        return c.decode(_bytes(data), on_error)

    @staticmethod
    @look(ek.LOOK_EBCDIC_FIND_UNCONVERTIBLE)
    def find_unconvertible(s, ccsid):
        """変換できない最初の文字の位置。無ければ -1。"""
        c = ebcdic_codec(ccsid)
        i = 0
        while i < len(s):
            r = c.find(s, i)
            if r is None:
                return i
            i += r[0]
        return -1

    @staticmethod
    @look(ek.LOOK_EBCDIC_IS_VALID)
    def is_valid(data, ccsid):
        """EBCDIC として読めるか（シフトの閉じ忘れも誤り）。"""
        c = ebcdic_codec(ccsid)
        try:
            c.decode(_bytes(data), 0)
            return True
        except HikariKitError:
            return False


# ================================================================ 利用者の表（JEF・KEIS・JIPS などを利用者が渡す）
class Custom:
    """利用者の変換表。書き方: ``so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1``（s: は 1 バイト・d: は 2 バイト。
    ``|1`` は Unicode→バイトだけ・``|3`` はバイト→Unicode だけ。省略は往復）。誤りは !INVALID@table:何番目。"""

    @staticmethod
    @look(ek.LOOK_CUSTOM_CHECK_TABLE)
    def check_table(table):
        """表を読んで検査し、変換の項目数（so・si を除く）を返す。"""
        parse_custom(table)
        return sum(1 for it in (table.split(";") if table else []) if not it.startswith(("so=", "si=")))

    @staticmethod
    @look(ek.LOOK_CUSTOM_ENCODE)
    def encode(s, table, on_error):
        """文字列 → バイト列。on_error 0 エラー・1 代わりの文字（3F）・2 読み飛ばす。"""
        c = parse_custom(table)
        if on_error not in (0, 1, 2):
            raise invalid(message="変換できない文字の扱いが不正です", code=com.BAD_ENUM)
        return c.encode(s, on_error)

    @staticmethod
    @look(ek.LOOK_CUSTOM_DECODE)
    def decode(data, table, on_error):
        """バイト列 → 文字列。on_error 0 エラー・1 U+FFFD・2 読み飛ばす。"""
        c = parse_custom(table)
        if on_error not in (0, 1, 2):
            raise invalid(message="読めないバイトの扱いが不正です", code=com.BAD_ENUM)
        return c.decode(_bytes(data), on_error)
