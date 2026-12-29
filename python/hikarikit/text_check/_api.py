"""文字の検査（``Kind``）と文字の整え（``Clean``）（docs/text-check.md）。

文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。言語の文字クラス・地域設定・浮動小数点は使わない。
依存: ``hikarikit.encoding``（CP932 の表。検査の 3 関数だけ）。エラーは ``hikarikit.bizcore.HikariKitError``。
"""

from .. import com_error_codes as com
from ..bizcore import invalid
from ..encoding import Cp932
from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

SPACE_FULL = 0x3000
SPACE_HALF = 0x20
BOM_CHAR = "﻿"
WS_SPACES = frozenset([0x20, 0x3000, 0xA0, 0x09])
WS_ALL = frozenset([0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000]
                   + list(range(0x2000, 0x200B)))
INVISIBLE = frozenset([0xAD, 0x061C, 0x180E, 0xFEFF] + list(range(0x200B, 0x2010)) + list(range(0x202A, 0x202F))
                       + list(range(0x2060, 0x2065)) + list(range(0x2066, 0x2070)))


# ---------------------------------------------------------------- 文字の集まり
def _zkana(o):
    return 0x30A1 <= o <= 0x30FA or 0x30FC <= o <= 0x30FE        # ァ〜ヺ・ー・ヽ・ヾ（中黒 U+30FB は含めない）


def _hkana(o):
    return 0xFF66 <= o <= 0xFF9F                                  # ｦ〜ﾟ（ｰ ﾞ ﾟ を含む）


def _hira(o):
    return 0x3041 <= o <= 0x3096 or o in (0x309D, 0x309E, 0x30FC)  # ぁ〜ゖ・ゝ・ゞ・ー


def _flags_ok(flags, mx):
    if flags < 0 or flags > mx:
        raise invalid(message="flags が不正です", code=ec.BAD_FLAGS)


def _alnum_ch(o, width, letters):
    half = 0x30 <= o <= 0x39 or (letters and (0x41 <= o <= 0x5A or 0x61 <= o <= 0x7A))
    full = 0xFF10 <= o <= 0xFF19 or (letters and (0xFF21 <= o <= 0xFF3A or 0xFF41 <= o <= 0xFF5A))
    if width == 0:
        return half
    if width == 1:
        return full
    return half or full


def _code(c):
    """CP932 の 2 バイトのコード（無い・1 バイト文字は None）。"""
    b = Cp932.encode_char(c)
    if b is None or len(b) != 2:
        return None
    return (b[0] << 8) | b[1]


def _level(c):
    o = ord(c)
    if o < 0x80 or 0xFF61 <= o <= 0xFF9F:
        return 0
    code = _code(c)
    if code is None:
        return -1
    lead, trail = code >> 8, code & 0xFF
    row = (lead - (0x81 if lead <= 0x9F else 0xC1)) * 2 + 1 + (1 if trail >= 0x9F else 0)
    if 1 <= row <= 8:
        return 1
    if 16 <= row <= 47:
        return 2
    if 48 <= row <= 84:
        return 3
    return 4


def _is_ctl(o, flags):
    if flags & 1 and (0 <= o <= 0x1F and o not in (9, 10, 13) or o == 0x7F or 0x80 <= o <= 0x9F):
        return True
    if flags & 2 and o in (9, 10, 13):
        return True
    if flags & 4 and o in INVISIBLE:
        return True
    if flags & 8 and (0xE000 <= o <= 0xF8FF or 0xF0000 <= o <= 0xFFFFD or 0x100000 <= o <= 0x10FFFD):
        return True
    return False


def _postal_digits(s, style):
    if style not in (0, 1, 2):
        raise invalid(message="形の番号が不正です", code=com.BAD_ENUM)
    if len(s) == 8 and s[3] == "-" and style in (0, 2):
        d = s[:3] + s[4:]
    elif len(s) == 7 and style in (1, 2):
        d = s
    else:
        return None
    return d if all("0" <= c <= "9" for c in d) else None


_ATEXT = frozenset("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~")
_LABEL = frozenset("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-")


class Kind:
    """文字の検査。``is_*`` は空の文字列なら False。位置を返す関数は、無ければ -1。flags は足し合わせる整数（決めたビット以外は !INVALID）。"""

    @staticmethod
    @look(ek.LOOK_KIND_IS_ZENKAKU_KANA)
    def is_zenkaku_kana(s, flags):
        """全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す。"""
        _flags_ok(flags, 3)
        if s == "":
            return False
        for c in s:
            o = ord(c)
            if _zkana(o):
                continue
            if flags & 1 and o in (SPACE_FULL, SPACE_HALF):
                continue
            if flags & 2 and o == 0x30FB:
                continue
            return False
        return True

    @staticmethod
    @look(ek.LOOK_KIND_IS_HANKAKU_KANA)
    def is_hankaku_kana(s, flags):
        """全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）。"""
        _flags_ok(flags, 7)
        if s == "":
            return False
        for c in s:
            o = ord(c)
            if _hkana(o):
                continue
            if flags & 1 and o == SPACE_HALF:
                continue
            if flags & 2 and o == 0xFF65:
                continue
            if flags & 4 and 0xFF61 <= o <= 0xFF64:
                continue
            return False
        return True

    @staticmethod
    @look(ek.LOOK_KIND_IS_HIRAGANA)
    def is_hiragana(s, flags):
        """全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）。"""
        _flags_ok(flags, 3)
        if s == "":
            return False
        for c in s:
            o = ord(c)
            if _hira(o):
                continue
            if flags & 1 and o in (SPACE_FULL, SPACE_HALF):
                continue
            if flags & 2 and o == 0x30FB:
                continue
            return False
        return True

    @staticmethod
    @look(ek.LOOK_KIND_IS_ALNUM)
    def is_alnum(s, width):
        """英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも。"""
        if width not in (0, 1, 2):
            raise invalid(message="幅の番号が不正です", code=com.BAD_ENUM)
        return s != "" and all(_alnum_ch(ord(c), width, True) for c in s)

    @staticmethod
    @look(ek.LOOK_KIND_IS_DIGITS)
    def is_digits(s, width):
        """数字だけ。width は is_alnum と同じ。"""
        if width not in (0, 1, 2):
            raise invalid(message="幅の番号が不正です", code=com.BAD_ENUM)
        return s != "" and all(_alnum_ch(ord(c), width, False) for c in s)

    @staticmethod
    def find_platform_dependent(s):
        """機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1。"""
        for i, c in enumerate(s):
            code = _code(c)
            if code is not None and (code >> 8) in (0x87, 0xFA, 0xFB, 0xFC):
                return i
        return -1

    @staticmethod
    @look(ek.LOOK_KIND_JIS_LEVEL)
    def jis_level(ch):
        """1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い。1 文字でなければ !INVALID。"""
        if len(ch) != 1:
            raise invalid(message="1 文字ではありません", code=ec.NOT_ONE_CHAR)
        return _level(ch)

    @staticmethod
    @look(ek.LOOK_KIND_IS_JIS_X0208)
    def is_jis_x0208(s, max_level, single_byte):
        """全部が JIS X 0208 の字。max_level 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。single_byte が true なら半角（ASCII・半角カナ）も許す。"""
        if max_level not in (1, 2):
            raise invalid(message="水準が不正です", code=ec.BAD_LEVEL)
        if s == "":
            return False
        for c in s:
            lv = _level(c)
            if lv == 0:
                if not single_byte:
                    return False
            elif lv in (1, 2):
                pass
            elif lv == 3:
                if max_level < 2:
                    return False
            else:
                return False
        return True

    @staticmethod
    def find_nonbmp(s):
        """U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1。"""
        for i, c in enumerate(s):
            if ord(c) >= 0x10000:
                return i
        return -1

    @staticmethod
    def count_nonbmp(s):
        """U+10000 以上の字の数。"""
        return sum(1 for c in s if ord(c) >= 0x10000)

    @staticmethod
    @look(ek.LOOK_KIND_FIND_CONTROL)
    def find_control(s, flags):
        """flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1。"""
        _flags_ok(flags, 15)
        for i, c in enumerate(s):
            if _is_ctl(ord(c), flags):
                return i
        return -1

    @staticmethod
    @look(ek.LOOK_KIND_IS_POSTAL_CODE)
    def is_postal_code(s, style):
        """半角数字 3 桁＋4 桁。style 0 ``123-4567``・1 ``1234567``・2 どちらでも。実在は調べない。"""
        return _postal_digits(s, style) is not None

    @staticmethod
    @look(ek.LOOK_KIND_FORMAT_POSTAL_CODE)
    def format_postal_code(s, hyphen):
        """どちらの形も受けて、hyphen が true なら ``123-4567``、false なら ``1234567``。形が違えば !INVALID。"""
        d = _postal_digits(s, 2)
        if d is None:
            raise invalid(message="郵便番号の形ではありません", code=ec.BAD_POSTAL_FORMAT)
        return d[:3] + "-" + d[3:] if hyphen else d

    @staticmethod
    def is_email(s, legacy):
        """実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す。"""
        if s.count("@") != 1 or len(s) > 254:
            return False
        local, domain = s.split("@")
        if not (1 <= len(local) <= 64) or not (1 <= len(domain) <= 253):
            return False
        for c in local:
            if c != "." and c not in _ATEXT:
                return False
        if not legacy and (local[0] == "." or local[-1] == "." or ".." in local):
            return False
        labels = domain.split(".")
        if len(labels) < 2:
            return False
        for lb in labels:
            if not (1 <= len(lb) <= 63) or lb[0] == "-" or lb[-1] == "-":
                return False
            for c in lb:
                if c not in _LABEL:
                    return False
        return not all("0" <= c <= "9" for c in labels[-1])

    @staticmethod
    @look(ek.LOOK_KIND_IS_KANA_NAME)
    def is_kana_name(s, kind, sep):
        """カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも。"""
        if kind not in (0, 1, 2) or sep not in (0, 1, 2):
            raise invalid(message="種類・区切りの番号が不正です", code=com.BAD_ENUM)
        ok = (_zkana, _hkana, _hira)[kind]
        seps = (SPACE_HALF, SPACE_FULL)

        def part(p):
            return p != "" and all(ok(ord(c)) for c in p)

        spaces = [i for i, c in enumerate(s) if ord(c) in seps]
        if not spaces:
            return sep in (1, 2) and part(s)
        if len(spaces) != 1 or sep == 1:
            return False
        i = spaces[0]
        return part(s[:i]) and part(s[i + 1:])


def _ws(scope):
    if scope == 0:
        return WS_SPACES
    if scope == 1:
        return WS_ALL
    raise invalid(message="空白の範囲の番号が不正です", code=com.BAD_ENUM)


class Clean:
    """文字の整え。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部。"""

    @staticmethod
    @look(ek.LOOK_CLEAN_TRIM)
    def trim(s, scope, mode):
        """前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ。"""
        ws = _ws(scope)
        if mode not in (0, 1, 2):
            raise invalid(message="取り除く側の番号が不正です", code=com.BAD_ENUM)
        a, b = 0, len(s)
        if mode in (0, 1):
            while a < b and ord(s[a]) in ws:
                a += 1
        if mode in (0, 2):
            while b > a and ord(s[b - 1]) in ws:
                b -= 1
        return s[a:b]

    @staticmethod
    @look(ek.LOOK_CLEAN_SQUEEZE_SPACES)
    def squeeze_spaces(s, scope, keep):
        """空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す。"""
        ws = _ws(scope)
        if keep not in (0, 1):
            raise invalid(message="残し方の番号が不正です", code=com.BAD_ENUM)
        out = []
        i = 0
        while i < len(s):
            if ord(s[i]) in ws:
                j = i
                while j < len(s) and ord(s[j]) in ws:
                    j += 1
                out.append(" " if keep == 0 else s[i])
                i = j
            else:
                out.append(s[i])
                i += 1
        return "".join(out)

    @staticmethod
    @look(ek.LOOK_CLEAN_NORMALIZE_NEWLINE)
    def normalize_newline(s, style):
        """CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない。"""
        if style not in (0, 1, 2):
            raise invalid(message="改行の番号が不正です", code=com.BAD_ENUM)
        nl = ("\r\n", "\n", "\r")[style]
        out = []
        i = 0
        while i < len(s):
            c = s[i]
            if c == "\r":
                out.append(nl)
                i += 2 if s[i + 1:i + 2] == "\n" else 1
            elif c == "\n":
                out.append(nl)
                i += 1
            else:
                out.append(c)
                i += 1
        return "".join(out)

    @staticmethod
    def has_bom(s):
        """先頭が U+FEFF か。"""
        return s[:1] == BOM_CHAR

    @staticmethod
    def strip_bom(s):
        """先頭の U+FEFF を 1 つだけ取り除く。"""
        return s[1:] if s[:1] == BOM_CHAR else s

    @staticmethod
    def add_bom(s):
        """先頭が U+FEFF でなければ付ける。"""
        return s if s[:1] == BOM_CHAR else BOM_CHAR + s

    @staticmethod
    @look(ek.LOOK_CLEAN_REMOVE_CONTROL)
    def remove_control(s, flags):
        """find_control と同じ種類の文字を取り除く。"""
        _flags_ok(flags, 15)
        return "".join(c for c in s if not _is_ctl(ord(c), flags))
