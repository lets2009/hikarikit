"""全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。

使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
``ext`` を True にすると EDI 情報などで使える \\（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。

- 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
- 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
- 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
- それ以外の文字（漢字・、 。 , & など）は :class:`HikariKitTextError`。位置は ``index`` で分かる。
"""

from enum import Enum

from . import error_codes as ec
from .errors import HikariKitTextError
from .kana import _half_kana, _hira_to_kata
from . import error_codes as ek
from ..com_error_detail import look

_SMALL_FULL = "ァィゥェォッャュョヮヵヶヰヱ"
_LARGE_FULL = "アイウエオツヤユヨワカケイエ"
_SMALL_HALF = "ｧｨｩｪｫｯｬｭｮ"
_LARGE_HALF = "ｱｲｳｴｵﾂﾔﾕﾖ"
_DASHES = "ーｰ-‐‑–—―−"


def _invalid(index, c):
    return HikariKitTextError(
        index, "全銀フォーマットで使えない文字です: 位置 %d 「%s」" % (index, chr(c)), ec.CHAR_NOT_ZENGIN)


def _allowed(x, ext):
    if ("0" <= x <= "9") or ("A" <= x <= "Z"):
        return True
    if x in (" ", "(", ")", "-", "."):
        return True
    if "\uff66" <= x <= "\uff9f" and x != "\uff70":
        return True  # ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
    return ext and x in ("\\", "/", "\uff62", "\uff63")


def _convert(s, ext, offset):
    out = []
    for idx, ch in enumerate(s):
        c = ord(ch)
        if 0xFF01 <= c <= 0xFF5E:
            c -= 0xFEE0
        elif c == 0x3000:
            c = 0x20
        if 0x61 <= c <= 0x7A:
            c -= 0x20
        c = _hira_to_kata(c)
        if chr(c) in _DASHES:
            out.append("-")
            continue
        if c == 0x30FB or c == 0xFF65:
            out.append(".")
            continue
        if c == 0x5C or c == 0xA5 or c == 0xFFE5:
            if not ext:
                raise _invalid(offset + idx, c)
            out.append("\\")
            continue
        if c == 0x300C:
            c = 0xFF62
        elif c == 0x300D:
            c = 0xFF63
        # 全角カナ: 大きい字にしてから半角へ
        if c == 0x30F8:
            seq = "ｲﾞ"  # ヸ
        elif c == 0x30F9:
            seq = "ｴﾞ"  # ヹ
        else:
            k = _SMALL_FULL.find(chr(c))
            if k >= 0:
                c = ord(_LARGE_FULL[k])
            h = _half_kana(c)
            seq = h if h is not None else chr(c)
        for x in seq:
            k = _SMALL_HALF.find(x)
            if k >= 0:
                x = _LARGE_HALF[k]
            if not _allowed(x, ext):
                raise _invalid(offset + idx, c)
            out.append(x)
    return "".join(out)


class ZenginCategory(Enum):
    """略語の種類。"""

    #: 法人略語（株式会社 → ｶ など）。かっこを付ける
    CORP = "CORP"
    #: 営業所略語（営業所 → ｴｲ など）。かっこを付ける
    OFFICE = "OFFICE"
    #: 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない
    BUSINESS = "BUSINESS"


class Abbreviation:
    """略語表の 1 行。"""

    __slots__ = ("category", "name", "kana")

    def __init__(self, category, name, kana):
        #: 種類（:class:`ZenginCategory`）
        self.category = category
        #: 正式名称（漢字）
        self.name = name
        #: 略語（半角カナ）
        self.kana = kana

    def __repr__(self):
        return "Abbreviation(%s, %r, %r)" % (self.category.name, self.name, self.kana)


_TABLE = [
    ("C", "株式会社", "カ"), ("C", "有限会社", "ユ"), ("C", "合名会社", "メ"), ("C", "合資会社", "シ"),
    ("C", "合同会社", "ド"), ("C", "医療法人", "イ"), ("C", "医療法人社団", "イ"), ("C", "医療法人財団", "イ"),
    ("C", "社会医療法人", "イ"), ("C", "財団法人", "ザイ"), ("C", "一般財団法人", "ザイ"),
    ("C", "公益財団法人", "ザイ"), ("C", "社団法人", "シヤ"), ("C", "一般社団法人", "シヤ"),
    ("C", "公益社団法人", "シヤ"), ("C", "宗教法人", "シユウ"), ("C", "学校法人", "ガク"),
    ("C", "社会福祉法人", "フク"), ("C", "更生保護法人", "ホゴ"), ("C", "相互会社", "ソ"),
    ("C", "特定非営利活動法人", "トクヒ"), ("C", "独立行政法人", "ドク"), ("C", "地方独立行政法人", "チドク"),
    ("C", "中期目標管理法人", "モク"), ("C", "国立研究開発法人", "ケン"), ("C", "行政執行法人", "シツ"),
    ("C", "弁護士法人", "ベン"), ("C", "有限責任中間法人", "チユウ"), ("C", "無限責任中間法人", "チユウ"),
    ("C", "行政書士法人", "ギヨ"), ("C", "司法書士法人", "シホウ"), ("C", "税理士法人", "ゼイ"),
    ("C", "国立大学法人", "ダイ"), ("C", "公立大学法人", "ダイ"), ("C", "農事組合法人", "ノウ"),
    ("C", "管理組合法人", "カンリ"), ("C", "社会保険労務士法人", "ロウム"),
    ("O", "営業所", "エイ"), ("O", "出張所", "シユツ"),
    ("B", "連合会", "レン"), ("B", "共済組合", "キヨウサイ"), ("B", "協同組合", "キヨウクミ"),
    ("B", "生命保険", "セイメイ"), ("B", "海上火災保険", "カイジヨウ"), ("B", "火災海上保険", "カサイ"),
    ("B", "健康保険組合", "ケンポ"), ("B", "国民健康保険組合", "コクホ"),
    ("B", "国民健康保険団体連合会", "コクホレン"), ("B", "社会保険診療報酬支払基金", "シヤホ"),
    ("B", "厚生年金基金", "コウネン"), ("B", "従業員組合", "ジユウクミ"), ("B", "労働組合", "ロウクミ"),
    ("B", "生活協同組合", "セイキヨウ"), ("B", "食糧販売協同組合", "シヨクハンキヨウ"),
    ("B", "国家公務員共済組合連合会", "コクキヨウレン"), ("B", "農業協同組合連合会", "ノウキヨウレン"),
    ("B", "経済農業協同組合連合会", "ケイザイレン"), ("B", "共済農業協同組合連合会", "キヨウサイレン"),
    ("B", "漁業協同組合", "ギヨキヨウ"), ("B", "漁業協同組合連合会", "ギヨレン"),
    ("B", "公共職業安定所", "シヨクアン"), ("B", "社会福祉協議会", "シヤキヨウ"),
    ("B", "特別養護老人ホーム", "トクヨウ"), ("B", "有限責任事業組合", "ユウクミ"),
]

_CATEGORY_OF = {"C": ZenginCategory.CORP, "O": ZenginCategory.OFFICE, "B": ZenginCategory.BUSINESS}

_ABBREVIATIONS = [Abbreviation(_CATEGORY_OF[r[0]], r[1], _convert(r[2], False, 0)) for r in _TABLE]
#: 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）
_BY_LENGTH = sorted(_ABBREVIATIONS, key=lambda a: -len(a.name))


def _is_space(c):
    return c == " " or c == "\u3000"


def _matches(cps, at, end, word):
    if at + len(word) > end:
        return False
    return cps[at:at + len(word)] == word


def _append_text(out, cps, start, end, after_abbrev, before_abbrev, ext):
    """cps[start:end] を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす。"""
    if after_abbrev:
        while start < end and _is_space(cps[start]):
            start += 1
    if before_abbrev:
        while end > start and _is_space(cps[end - 1]):
            end -= 1
    out.append(_convert("".join(cps[start:end]), ext, start))


class Zengin:
    """全銀フォーマット用の半角カナへの変換。"""

    #: 略語の種類（Java の ``Zengin.Category``）
    Category = ZenginCategory

    @staticmethod
    @look(ek.LOOK_ZENGIN_TO_ZENGIN)
    def to_zengin(s, ext=False):
        """全銀フォーマット用の半角カナにする。使えない文字は :class:`HikariKitTextError`。"""
        return _convert(s, ext, 0)

    @staticmethod
    @look(ek.LOOK_ZENGIN_TO_ZENGIN_BYTES)
    def to_zengin_bytes(s, ext=False):
        """全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列（bytes）で返す。"""
        z = _convert(s, ext, 0)
        return bytes(ord(c) if ord(c) < 0x80 else ord(c) - 0xFF61 + 0xA1 for c in z)

    @staticmethod
    def abbreviations():
        """略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）。"""
        return list(_ABBREVIATIONS)

    @staticmethod
    def find_abbreviation(name):
        """正式名称（漢字）から略語を探す。無ければ None。"""
        for a in _ABBREVIATIONS:
            if a.name == name:
                return a
        return None

    @staticmethod
    @look(ek.LOOK_ZENGIN_ACCOUNT_NAME)
    def account_name(s, ext=False):
        """口座名義を作る。

        名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。

            株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
            ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ

        法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
        略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら :class:`HikariKitTextError`。
        漢字の名称（商事 など）が残っていても :class:`HikariKitTextError`（名称部分はカナで渡す）。
        """
        cps = list(s)
        start = 0
        end = len(cps)
        while start < end and _is_space(cps[start]):
            start += 1
        while end > start and _is_space(cps[end - 1]):
            end -= 1
        out = []
        used = set()
        buf_start = start
        after_abbrev = False
        i = start
        while i < end:
            hit = None
            for a in _BY_LENGTH:
                if _matches(cps, i, end, list(a.name)):
                    hit = a
                    break
            if hit is None:
                i += 1
                continue
            if hit.category in used:
                raise HikariKitTextError(i, "同じ種類の略語が 2 回あります: 位置 %d 「%s」" % (i, hit.name), ec.DUPLICATE_ABBREVIATION)
            used.add(hit.category)
            _append_text(out, cps, buf_start, i, after_abbrev, True, ext)
            length = len(hit.name)
            head = i == start
            tail = i + length == end
            if hit.category is ZenginCategory.BUSINESS:
                out.append(hit.kana)
            elif head:
                out.append(hit.kana + ")")
            elif tail:
                out.append("(" + hit.kana)
            else:
                out.append("(" + hit.kana + ")")
            i += length
            buf_start = i
            after_abbrev = True
        _append_text(out, cps, buf_start, end, after_abbrev, False, ext)
        return "".join(out)
