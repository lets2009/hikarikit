"""1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通）。浮動小数点・Python の codecs は使わない。"""

from .. import com_error_codes as com
from ..bizcore import invalid, range_error
from . import error_codes as ec

SUBCHAR = 0x3F          # 「代わりの文字」（?）
FFFD = "�"
MAX_TABLE = 100000      # 利用者の変換表の項目数の上限


class Codec:
    """表で変換する。

    ``sentries`` は ``[(バイト, 文字の並び(コードポイントの tuple), 印)]``、``dentries`` は ``[(2 バイトのコード, 文字の並び, 印)]``。
    印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。``so``・``si`` は None（シフトなし）か 1 バイト。
    """

    def __init__(self, sentries, dentries, so, si):
        self.so, self.si = so, si
        self.stateful = so is not None
        self.sdec, self.senc, self.ddec, self.denc = {}, {}, {}, {}
        for b, cps, flag in sentries:
            if flag in (0, 3):
                self.sdec.setdefault(b, cps)
            if flag in (0, 1):
                self._put(self.senc, cps, b, flag)
        for code, cps, flag in dentries:
            if flag in (0, 3):
                self.ddec.setdefault(code, cps)
            if flag in (0, 1):
                self._put(self.denc, cps, code, flag)
        self.maxseq = max([len(k) for k in list(self.senc) + list(self.denc)] + [1])
        self.leads = {c >> 8 for c in self.ddec}

    @staticmethod
    def _put(enc, cps, code, flag):
        old = enc.get(cps)
        if old is None or (flag == 0 and old[1] != 0) or (flag == old[1] and code < old[0]):
            enc[cps] = (code, flag)

    def _encode_one(self, key):
        v = self.senc.get(key)
        if v is not None:
            return "S", v[0]
        v = self.denc.get(key)
        if v is not None:
            return "D", v[0]
        return None

    def find(self, s, i):
        """s[i:] の先頭から変換できる最長の並び → (長さ, 種類, コード)。無ければ None。"""
        for length in ((2, 1) if self.maxseq >= 2 else (1,)):
            if i + length <= len(s):
                r = self._encode_one(tuple(ord(c) for c in s[i:i + length]))
                if r is not None:
                    return length, r[0], r[1]
        return None

    def encode(self, s, on_error):
        """on_error 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす。"""
        out = bytearray()
        shifted = False
        i = 0
        while i < len(s):
            r = self.find(s, i)
            if r is None:
                if on_error == 0:
                    raise invalid(str(i), code=ec.CHAR_NOT_CONVERTIBLE)
                if on_error == 1:
                    if shifted:
                        out.append(self.si)
                        shifted = False
                    out.append(SUBCHAR)
                i += 1
                continue
            length, kind, code = r
            if kind == "S":
                if shifted:
                    out.append(self.si)
                    shifted = False
                out.append(code)
            else:
                if self.stateful and not shifted:
                    out.append(self.so)
                    shifted = True
                out += bytes([code >> 8, code & 0xFF])
            i += length
        if shifted:
            out.append(self.si)
        return bytes(out)

    def decode(self, d, on_error):
        """on_error 0 エラー・1 U+FFFD・2 読み飛ばす。"""
        out = []
        shifted = False
        i, n = 0, len(d)

        def bad(pos, length):
            if on_error == 0:
                raise invalid(str(pos), code=ec.BAD_BYTES)
            if on_error == 1:
                out.append(FFFD)
            return length

        while i < n:
            b = d[i]
            if self.stateful:
                if not shifted and b == self.so:
                    shifted = True
                    i += 1
                    continue
                if b == self.si:
                    shifted = False
                    i += 1
                    continue
            if shifted or (not self.stateful and b in self.leads and b not in self.sdec):
                if i + 1 >= n:
                    i += bad(i, 1)
                    continue
                cps = self.ddec.get(b << 8 | d[i + 1])
                if cps is None:
                    i += bad(i, 2)
                else:
                    out.append("".join(chr(c) for c in cps))
                    i += 2
                continue
            cps = self.sdec.get(b)
            if cps is None:
                i += bad(i, 1)
            else:
                out.append("".join(chr(c) for c in cps))
                i += 1
        if shifted and on_error == 0:
            raise invalid(str(n), code=ec.BAD_BYTES)
        return "".join(out)


# ---------------------------------------------------------------- EBCDIC の表（_ebcdic_data.py）
def _parse_cps(tok):
    return tuple(int(x, 16) for x in tok.split("+"))


def _build_ebcdic():
    from ._ebcdic_data import TEXT
    # 1390 の行は 930 との差。同じコードの行は 930 の行を置き換える
    sb, db, cc = {}, {}, {}
    cur = None
    delta_seen = set()
    for line in TEXT.split("\n"):
        if not line or line.startswith("#"):
            continue
        if line.startswith("["):
            kind, num = line[1:line.index("]")].split()[:2]
            rest = line[line.index("]") + 1:].split()
            cur = (kind, int(num))
            if kind == "sbcs":
                sb[cur[1]] = []
            elif kind == "dbcs":
                if cur[1] == 930:
                    db[930] = {}
                else:
                    db[1390] = {k: list(v) for k, v in db[930].items()}
                    delta_seen = set()
            else:
                cc[int(num)] = dict(x.split("=") for x in rest)
            continue
        if cur[0] == "sbcs":
            a, b, f = line.split()
            sb[cur[1]].append((int(a, 16), _parse_cps(b), int(f)))
            continue
        m = db[cur[1]]
        if line.startswith("-"):
            m.pop(int(line[1:], 16), None)
            continue
        a, b, n, f = line.split()
        code, cps, n, f = int(a, 16), _parse_cps(b), int(n), int(f)
        for k in range(n):
            c = code + k
            if cur[1] == 1390 and c not in delta_seen:
                delta_seen.add(c)
                m[c] = []
            m.setdefault(c, []).append((tuple(x + k for x in cps), f))
    return sb, db, cc


CCSIDS = (37, 290, 930, 939, 1390, 1399)
_EB: list = []
_CODECS: dict = {}


def ebcdic_codec(ccsid):
    """CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）。最初に使うときに表を読む。"""
    if ccsid not in CCSIDS:
        raise invalid(message="CCSID が不正です", code=com.BAD_ENUM)
    c = _CODECS.get(ccsid)
    if c is None:
        if not _EB:
            _EB.append(_build_ebcdic())
        sb, db, cc = _EB[0]
        spec = cc[ccsid]
        dn = spec["dbcs"]
        dent = []
        if dn != "-":
            for code, lst in db[int(dn)].items():
                for cps, f in lst:
                    dent.append((code, cps, f))
        c = Codec(sb[int(spec["sbcs"])], dent, 0x0E if dn != "-" else None, 0x0F if dn != "-" else None)
        _CODECS[ccsid] = c
    return c


# ---------------------------------------------------------------- 利用者の表
_HEXDIGITS = "0123456789abcdefABCDEF"


def _hex(tok, n):
    if len(tok) != n or any(c not in _HEXDIGITS for c in tok):
        return None
    return int(tok, 16)


_CUSTOM_CACHE: dict = {}


def parse_custom(table):
    """利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき）。"""
    c = _CUSTOM_CACHE.get(table)
    if c is None:
        c = _parse_custom(table)
        if len(_CUSTOM_CACHE) > 16:
            _CUSTOM_CACHE.clear()
        _CUSTOM_CACHE[table] = c
    return c


def _parse_custom(table):
    """書き方: ``so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1``。
    s: は 1 バイト・d: は 2 バイト。``|1`` は Unicode→バイトだけ、``|3`` はバイト→Unicode だけ（省略は往復）。
    誤りは !INVALID@table:何番目（1 始まり）。"""
    items = table.split(";") if table != "" else []
    if len(items) > MAX_TABLE:
        raise range_error("変換表の項目が多すぎます", ec.TABLE_TOO_LARGE)
    so = si = None
    sent, dent = [], []
    seen_s, seen_d = set(), set()
    for n, item in enumerate(items, 1):
        where = "table:%d" % n
        if item.startswith("so=") or item.startswith("si="):
            v = _hex(item[3:], 2)
            if v is None:
                raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
            if item[:2] == "so":
                if so is not None:
                    raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
                so = v
            else:
                if si is not None:
                    raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
                si = v
            continue
        if len(item) < 3 or item[1] != ":" or item[0] not in "sd" or "=" not in item:
            raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
        kind = item[0]
        left, right = item[2:].split("=", 1)
        flag = 0
        if "|" in right:
            right, fl = right.split("|", 1)
            if fl not in ("0", "1", "3"):
                raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
            flag = int(fl)
        code = _hex(left, 2 if kind == "s" else 4)
        if code is None or not right.startswith("U+"):
            raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
        cps = []
        for h in right[2:].split("+"):
            v = _hex(h, len(h)) if 4 <= len(h) <= 6 else None
            if v is None or v > 0x10FFFF or 0xD800 <= v <= 0xDFFF:
                raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
            cps.append(v)
        if len(cps) > 2:
            raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
        seen = seen_s if kind == "s" else seen_d
        if flag in (0, 3):
            if code in seen:
                raise invalid(where, code=ec.BAD_CONVERSION_TABLE)
            seen.add(code)
        (sent if kind == "s" else dent).append((code, tuple(cps), flag))
    if (so is None) != (si is None) or (so is not None and so == si):
        raise invalid("table:so", code=ec.BAD_CONVERSION_TABLE)
    sbytes = {b for b, _, _ in sent}
    if so is not None and (so in sbytes or si in sbytes):
        raise invalid("table:so", code=ec.BAD_CONVERSION_TABLE)
    if so is None:
        leads = {c >> 8 for c, _, _ in dent}
        if leads & sbytes:
            raise invalid("table:lead", code=ec.BAD_CONVERSION_TABLE)
    return Codec(sent, dent, so, si)
