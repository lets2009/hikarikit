"""名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。

表（幅・互換・旧字体・法人格・カナ）は ``_tables`` に埋め込んである（tools/embed_nayose_python.py が生成）。
標準の ``unicodedata`` は使わない。Python の ``str`` は Unicode の符号位置（コードポイント）で並ぶので、
𠮷 のような 4 バイトの文字も 1 文字として扱う。
"""

from .. import com_error_codes as com
from . import _tables
from . import error_codes as ec
from .errors import HikariKitNayoseError
from . import error_codes as ek
from ..com_error_detail import look


class CompanyParts:
    """:meth:`Nayose.company_parts` の結果：法人格の種類（番号）・位置・本体。"""

    #: 位置：法人格が無い
    POSITION_NONE = 0
    #: 位置：名前の前（株式会社サンプル）
    POSITION_FRONT = 1
    #: 位置：名前の後ろ（サンプル株式会社）
    POSITION_BACK = 2

    __slots__ = ("type", "position", "body")

    def __init__(self, type, position, body):
        #: 法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし
        self.type = type
        #: 0 なし、1 前、2 後
        self.position = position
        #: 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）
        self.body = body

    def __eq__(self, other):
        return (isinstance(other, CompanyParts) and self.type == other.type
                and self.position == other.position and self.body == other.body)

    def __hash__(self):
        return hash((self.type, self.position, self.body))

    def __iter__(self):
        return iter((self.type, self.position, self.body))

    def __repr__(self):
        return "CompanyParts(type=%r, position=%r, body=%r)" % (self.type, self.position, self.body)


def _hex_str(s):
    """空白区切りの 16 進の符号位置 → 文字列。"""
    return "".join(chr(int(x, 16)) for x in s.split(" ")) if s else ""


_COMPAT_MAP: dict = {}
_WIDE_MAP: dict = {}
_NARROW_MAP: dict = {}
_COMPOSE_MAP: dict = {}
_KANJI_MAP: dict = {}
_KANA_FIRST: dict = {}
_KANA_SMALL: dict = {}
_KANA_VOICE: dict = {}
_CORP_FORMAL: dict = {}
_CORP_VARIANTS: list = []  # (検出用の形, 種類の番号, 'A' 前後とも・'F' 前だけ・'B' 後ろだけ)

_SYMBOLS = frozenset("・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》")
_HYPHENS = frozenset("-‐‑‒–—―−－ーｰ─━﹘﹣")
_SPACES = frozenset(
    ["\t", "\n", "\u000b", "\u000c", "\r", " ", " ", " ", " ", " ", " ", " ", "　"]
    + [chr(c) for c in range(0x2000, 0x200B)])

_KNUM = "〇一二三四五六七八九十百千"


def _lines(table):
    for line in table.split("\n"):
        if line:
            yield line


def _load_tables():
    for line in _lines(_tables.COMPAT):
        cp, kind, to = line.split(";")
        c = chr(int(cp, 16))
        t = _hex_str(to)
        if kind == "wide":
            _WIDE_MAP[c] = t[0]
        elif kind == "narrow":
            _NARROW_MAP[c] = t[0]
        elif kind == "compose":
            _COMPOSE_MAP[t] = c  # 基本の字 + 濁点（3099）か半濁点（309A）
        else:
            _COMPAT_MAP[c] = t
    for line in _lines(_tables.KANJI):
        old, new = line.split(";")
        _KANJI_MAP[chr(int(old, 16))] = chr(int(new, 16))
    for line in _lines(_tables.KANA):
        step, src, dst = line.split(";")
        m = _KANA_FIRST if step == "first" else _KANA_SMALL if step == "small" else _KANA_VOICE
        m[chr(int(src, 16))] = chr(int(dst, 16))
    raw = []
    for line in _lines(_tables.CORP):
        f = line.split(";")
        cid = int(f[0])
        formal = _hex_str(f[1])
        _CORP_FORMAL[cid] = formal
        raw.append((formal, cid, "A"))
        if f[2]:
            for sh in f[2].split("|"):
                raw.append(("(" + _hex_str(sh) + ")", cid, "A"))
        if f[3]:
            z = _hex_str(f[3])
            raw.append((z + ")", cid, "F"))
            raw.append(("(" + z, cid, "B"))
    # 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）
    for text, cid, pos in raw:
        _CORP_VARIANTS.append((_normalize(text, 2 | 1 | 4), cid, pos))


def _check_flags(flags):
    if flags < 0 or flags > 255:
        raise HikariKitNayoseError("flags は 0〜255", ec.BAD_FLAGS)


def _is_kana(c):
    o = ord(c)
    return (0x3041 <= o <= 0x3096) or (0x309D <= o <= 0x309F) or (0x30A1 <= o <= 0x30FA) \
        or (0x30FC <= o <= 0x30FF) or (0x31F0 <= o <= 0x31FF) or (0xFF66 <= o <= 0xFF9F)


def _is_kanji(c):
    o = ord(c)
    return (0x3400 <= o <= 0x4DBF) or (0x4E00 <= o <= 0x9FFF) or (0xF900 <= o <= 0xFAFF) \
        or (0x20000 <= o <= 0x2FA1F) or o == 0x3005


def _is_digit(c):
    return "0" <= c <= "9"


# ------------------------------------------------------------ normalize_text

def _compat(s):
    return "".join([_COMPAT_MAP.get(c, c) for c in s])


def _width(s):
    out = []
    for c in s:
        w = _WIDE_MAP.get(c)
        if w is not None:
            out.append(w)
            continue
        m = _NARROW_MAP.get(c)
        if m is None:
            out.append(c)
            continue
        if c == "ﾞ" or c == "ﾟ":
            mark = "゙" if c == "ﾞ" else "゚"
            if out:
                comp = _COMPOSE_MAP.get(out[-1] + mark)
                if comp is not None:
                    out[-1] = comp
                    continue
        out.append(m)
    return "".join(out)


def _kanji(s):
    return "".join([_KANJI_MAP.get(c, c) for c in s])


def _hyphen(s):
    out = []
    for c in s:
        if c in _HYPHENS:
            out.append("ー" if out and _is_kana(out[-1]) else "-")
        else:
            out.append(c)
    return "".join(out)


def _loose_one(c):
    o = ord(c)
    hira = (0x3041 <= o <= 0x3096) or o == 0x309D or o == 0x309E
    if hira:
        c = chr(o + 0x60)
    for m in (_KANA_FIRST, _KANA_SMALL, _KANA_VOICE):
        v = m.get(c)
        if v is not None:
            c = v
    if hira:
        c = chr(ord(c) - 0x60)
    return c


def _loose(s):
    out = []
    for c in s:
        if c == "ー" or "゙" <= c <= "゜":
            continue
        out.append(_loose_one(c))
    return "".join(out)


def _upper(s):
    out = []
    for c in s:
        if "a" <= c <= "z" or "ａ" <= c <= "ｚ":
            c = chr(ord(c) - 0x20)
        out.append(c)
    return "".join(out)


def _remove(s, chars):
    return "".join([c for c in s if c not in chars])


def _normalize(s, flags):
    if flags & 2:
        s = _compat(s)
    if flags & 1:
        s = _width(s)
    if flags & 4:
        s = _kanji(s)
    if flags & 32:
        s = _hyphen(s)
    if flags & 128:
        s = _loose(s)
    if flags & 64:
        s = _remove(s, _SYMBOLS)
    if flags & 8:
        s = _remove(s, _SPACES)
    if flags & 16:
        s = _upper(s)
    return s


def _trim(s):
    a, b = 0, len(s)
    while a < b and s[a] in _SPACES:
        a += 1
    while b > a and s[b - 1] in _SPACES:
        b -= 1
    return s[a:b]


# ------------------------------------------------------------ 住所

def _kdigit(c):
    return "〇一二三四五六七八九".find(c)


def _kunit(c):
    return 10 if c == "十" else 100 if c == "百" else 1000 if c == "千" else 0


def _kanji_number(t, a, b):
    """漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ None。"""
    if not any(_kunit(t[i]) for i in range(a, b)):
        return "".join(str(_kdigit(t[i])) for i in range(a, b))
    total = 0
    cur = -1
    last = 10000
    for i in range(a, b):
        c = t[i]
        u = _kunit(c)
        if u == 0:
            if cur != -1:
                return None
            cur = _kdigit(c)
        else:
            if u >= last:
                return None
            total += (1 if cur == -1 else cur) * u
            cur = -1
            last = u
    if cur != -1:
        total += cur
    return str(total)


def _after_hyphen(out):
    k = len(out)
    while k > 0 and _is_digit(out[k - 1]):
        k -= 1
    return k > 0 and out[k - 1] == "-"


def _is_no(c):
    return c == "の" or c == "ノ" or c == "之"


def _address_rules(t):
    n = len(t)
    # 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
    out = []
    i = 0
    while i < n:
        if t[i] in _KNUM:
            j = i
            while j < n and t[j] in _KNUM:
                j += 1
            conv = None
            m = len(out)
            after_no = m >= 2 and _is_no(out[m - 1]) and (
                out[m - 2] == "番"
                or (m >= 3 and out[m - 3] == "丁" and out[m - 2] == "目")
                or (m >= 3 and out[m - 3] == "番" and out[m - 2] == "地"))
            if after_no:
                conv = _kanji_number(t, i, j)
            elif t.startswith("丁目", j) or t.startswith("番地", j) or t.startswith("号", j) or t.startswith("階", j):
                conv = _kanji_number(t, i, j)
            elif t.startswith("番", j) and not (j - i == 1 and t[i] == "十"):
                if j + 1 < n and (_is_digit(t[j + 1]) or t[j + 1] in _KNUM):
                    conv = _kanji_number(t, i, j)
            if conv is not None:
                out.extend(conv)
            else:
                out.extend(t[i:j])
            i = j
        else:
            out.append(t[i])
            i += 1
    t = out
    n = len(t)
    t_str = "".join(t)
    # 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
    out = []
    i = 0
    while i < n:
        c = t[i]
        if i > 0 and _is_digit(t[i - 1]):
            unit = None
            if t_str.startswith("丁目", i):
                unit = "丁目"
            elif t_str.startswith("番地", i):
                unit = "番地"
            elif t_str.startswith("番", i):
                unit = "番"
            if unit is not None:
                k = i + len(unit)
                if k < n and _is_digit(t[k]):
                    out.append("-")
                    i = k
                    continue
                if k + 1 < n and _is_no(t[k]) and _is_digit(t[k + 1]):
                    out.append("-")
                    i = k + 1
                    continue
            if _is_no(c) and i + 1 < n and _is_digit(t[i + 1]):
                out.append("-")
                i += 1
                continue
            if c == "号" and (i + 1 == n or (t[i + 1] != "室" and _after_hyphen(out))):
                i += 1
                continue
        out.append(c)
        i += 1
    t = out
    n = len(t)
    # 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
    out = []
    for i in range(n):
        c = t[i]
        prev_k = i > 0 and _is_kanji(t[i - 1])
        next_k = i + 1 < n and _is_kanji(t[i + 1])
        if c == "ヶ" or c == "ゖ":
            out.append("ケ")
        elif c == "が" and prev_k and next_k:
            out.append("ケ")
        elif _is_no(c) and prev_k and next_k:
            out.append("ノ")
        else:
            out.append(c)
    return "".join(out)


class Nayose:
    """名寄せの正規化。すべて静的メソッド。"""

    #: 英数字・記号は半角、カナは全角にそろえる
    WIDTH = 1
    #: 囲み文字・単位記号・互換漢字などを分解する
    COMPAT = 2
    #: 旧字体・異体字を標準の字にする
    KANJI = 4
    #: 空白を取り除く
    SPACE = 8
    #: 英字を大文字にそろえる
    CASE = 16
    #: ハイフン・長音・ダッシュの類を 1 種類にそろえる
    HYPHEN = 32
    #: 中黒・読点・括弧などの区切り記号を取り除く
    SYMBOL = 64
    #: カナのゆれを吸収する
    KANA_LOOSE = 128
    #: WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN
    STANDARD = 63
    #: 全部
    LOOSE = 255

    #: corp_mode：法人格はそのまま
    CORP_KEEP = 0
    #: corp_mode：法人格を取り除く
    CORP_REMOVE = 1
    #: corp_mode：法人格を正式名に統一する
    CORP_UNIFY = 2

    @staticmethod
    @look(ek.LOOK_NAYOSE_NORMALIZE_TEXT)
    def normalize_text(s, flags):
        """汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。

        flags が 0〜255 でないとき :class:`HikariKitNayoseError`。
        """
        _check_flags(flags)
        return _normalize(s, flags)

    @staticmethod
    def standard_kanji(s):
        """旧字体・異体字を標準の字に置き換えるだけ。"""
        return _kanji(s)

    @staticmethod
    def company_parts(s):
        """法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。"""
        d = _trim(_normalize(s, 2 | 1 | 4))
        best_len = -1
        best_id = 0
        for text, cid, pos in _CORP_VARIANTS:
            if (pos == "A" or pos == "F") and d.startswith(text):
                if len(text) > best_len or (len(text) == best_len and cid < best_id):
                    best_len = len(text)
                    best_id = cid
        if best_len >= 0:
            return CompanyParts(best_id, CompanyParts.POSITION_FRONT, _trim(d[best_len:]))
        for text, cid, pos in _CORP_VARIANTS:
            if (pos == "A" or pos == "B") and d.endswith(text):
                if len(text) > best_len or (len(text) == best_len and cid < best_id):
                    best_len = len(text)
                    best_id = cid
        if best_len >= 0:
            return CompanyParts(best_id, CompanyParts.POSITION_BACK, _trim(d[:len(d) - best_len]))
        return CompanyParts(0, CompanyParts.POSITION_NONE, d)

    @staticmethod
    @look(ek.LOOK_NAYOSE_NORMALIZE_COMPANY)
    def normalize_company(s, flags, corp_mode):
        """会社・法人名のそろえ。corp_mode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI を
        かける（flags に含まれていなくても本体に反映される）。

        corp_mode は 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）。
        flags・corp_mode が範囲外のとき :class:`HikariKitNayoseError`。
        """
        _check_flags(flags)
        if corp_mode < 0 or corp_mode > 2:
            raise HikariKitNayoseError("corp_mode は 0〜2", com.BAD_ENUM)
        if corp_mode == Nayose.CORP_KEEP:
            return _normalize(s, flags)
        p = Nayose.company_parts(s)
        body = p.body
        if corp_mode == Nayose.CORP_UNIFY and p.type != 0:
            formal = _CORP_FORMAL[p.type]
            body = formal + body if p.position == CompanyParts.POSITION_FRONT else body + formal
        return _normalize(body, flags)

    @staticmethod
    @look(ek.LOOK_NAYOSE_NORMALIZE_PERSON)
    def normalize_person(s, flags):
        """個人の氏名のそろえ。前後の空白を取り除いてから :meth:`normalize_text`。"""
        _check_flags(flags)
        return _normalize(_trim(s), flags)

    @staticmethod
    @look(ek.LOOK_NAYOSE_NORMALIZE_KANA)
    def normalize_kana(s, flags):
        """読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて :meth:`normalize_text`。"""
        _check_flags(flags)
        out = []
        for c in s:
            o = ord(c)
            if (0x3041 <= o <= 0x3096) or o == 0x309D or o == 0x309E:
                c = chr(o + 0x60)
            out.append(c)
        return _normalize("".join(out), flags | 1)

    @staticmethod
    @look(ek.LOOK_NAYOSE_NORMALIZE_ADDRESS)
    def normalize_address(s, flags):
        """住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalize_text し、
        漢数字・丁目番地号・ヶ・ノ をそろえる。"""
        _check_flags(flags)
        return _address_rules(_normalize(s, flags | 1 | 2 | 32))


_load_tables()
