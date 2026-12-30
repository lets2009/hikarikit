"""同一判定。仕様は 説明書_同一判定モジュール.md。標準ライブラリと名寄せだけを使い、浮動小数点は使わない。"""

import re

from ..nayose import Nayose
from . import error_codes as ec
from .errors import HikariKitDoitsuError
from . import error_codes as ek
from ..com_error_detail import look

KINDS = ("exact", "company", "person", "kana", "address", "phone", "postal", "similar")
_COL = r"[1-9][0-9]{0,8}"
_FIELD = re.compile("(" + _COL + r"):([a-z]+):([1-9][0-9]{0,3})\Z")
_BLOCK = re.compile("(" + _COL + r"):([a-z]+):([1-9][0-9]?)\Z")
_THRESHOLD = re.compile(r"[1-9][0-9]{0,2}\Z")
_MAX_PAIRS = re.compile(r"[1-9][0-9]{0,7}\Z")

_MAX_FIELDS = 100
_MAX_BLOCKS = 10
_MAX_WEIGHT = 1000
_MAX_BLOCK_LEN = 20
_MAX_PAIRS_LIMIT = 10000000
_DEFAULT_THRESHOLD = 80
_DEFAULT_MAX_PAIRS = 1000000

_STANDARD = Nayose.STANDARD
_LOOSE = Nayose.LOOSE


def _bad(msg, code):
    return HikariKitDoitsuError(msg, code)


def _parse_spec(spec, allowed):
    seen = {}
    for part in spec.split(";"):
        i = part.find("=")
        if i < 0:
            raise _bad("spec は 名前=値 を ; でつなぐ", ec.SPEC_SYNTAX)
        name, value = part[:i], part[i + 1:]
        if name not in allowed or name in seen:
            raise _bad("spec の名前が不正です: " + name, ec.BAD_SPEC_NAME)
        seen[name] = value
    if "fields" not in seen:
        raise _bad("spec に fields がありません", ec.MISSING_FIELDS)
    fields = []
    for x in seen["fields"].split(","):
        m = _FIELD.match(x)
        if not m or m.group(2) not in KINDS or int(m.group(3)) > _MAX_WEIGHT:
            raise _bad("fields は 列:種類:重み を , でつなぐ", ec.BAD_FIELDS)
        fields.append((int(m.group(1)), m.group(2), int(m.group(3))))
    if len(fields) > _MAX_FIELDS:
        raise _bad("fields が多すぎます", ec.TOO_MANY_FIELDS)
    sp = {"fields": fields, "threshold": _DEFAULT_THRESHOLD, "block": [], "max_pairs": _DEFAULT_MAX_PAIRS}
    if "threshold" in seen:
        v = seen["threshold"]
        if not _THRESHOLD.match(v) or int(v) > 100:
            raise _bad("threshold は 1〜100", ec.BAD_THRESHOLD)
        sp["threshold"] = int(v)
    if "block" in seen:
        for x in seen["block"].split(","):
            m = _BLOCK.match(x)
            if not m or m.group(2) not in KINDS or int(m.group(3)) > _MAX_BLOCK_LEN:
                raise _bad("block は 列:種類:長さ を , でつなぐ", ec.BAD_BLOCK)
            sp["block"].append((int(m.group(1)), m.group(2), int(m.group(3))))
        if len(sp["block"]) > _MAX_BLOCKS:
            raise _bad("block が多すぎます", ec.TOO_MANY_BLOCKS)
    if "max_pairs" in seen:
        v = seen["max_pairs"]
        if not _MAX_PAIRS.match(v) or int(v) > _MAX_PAIRS_LIMIT:
            raise _bad("max_pairs は 1〜10000000", ec.BAD_MAX_PAIRS)
        sp["max_pairs"] = int(v)
    return sp


def _digits(s):
    out = []
    for c in s:
        if "０" <= c <= "９":
            c = chr(ord(c) - 0xFEE0)
        if "0" <= c <= "9":
            out.append(c)
    return "".join(out)


def _normalize(kind, v):
    if kind == "exact":
        return v
    if kind == "company":
        return Nayose.normalize_company(v, _STANDARD, Nayose.CORP_REMOVE)
    if kind == "person":
        return Nayose.normalize_person(v, _STANDARD)
    if kind == "kana":
        return Nayose.normalize_kana(v, _LOOSE)
    if kind == "address":
        return Nayose.normalize_address(v, _STANDARD)
    if kind == "similar":
        return Nayose.normalize_text(v, _STANDARD)
    if kind == "phone":
        d = _digits(v)
        t = v.lstrip(" 　")
        if t[:1] in ("+", "＋") and d.startswith("81"):
            d = "0" + d[2:]
        return d
    d = _digits(v)  # postal
    return d if len(d) == 7 else ""


def _lev(a, b):
    """レーベンシュタイン距離（コードポイント単位・O(n·m) の時間・O(min(n, m)) の領域）。"""
    if len(a) < len(b):
        a, b = b, a
    prev = list(range(len(b) + 1))
    for i in range(1, len(a) + 1):
        cur = [i] + [0] * len(b)
        ca = a[i - 1]
        for j in range(1, len(b) + 1):
            cost = 0 if ca == b[j - 1] else 1
            cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
        prev = cur
    return prev[len(b)]


def _similar(a, b):
    n = max(len(a), len(b))
    return 100 * (n - _lev(a, b)) // n


def _split_digit(s):
    for i, c in enumerate(s):
        if "0" <= c <= "9":
            return s[:i], s[i:]
    return s, ""


def _points(kind, a, b):
    if kind == "exact":
        return 100 if a == b else 0
    if kind == "phone":
        if a == b:
            return 100
        return 30 if len(a) >= 4 and len(b) >= 4 and a[-4:] == b[-4:] else 0
    if kind == "postal":
        if a == b:
            return 100
        return 30 if a[:3] == b[:3] else 0
    if kind == "address":
        if a == b:
            return 100
        pa, ta = _split_digit(a)
        pb, tb = _split_digit(b)
        if (ta == "" and tb == "") or ta == tb:
            return _similar(a, b)
        return 50 if pa == pb else 0
    return _similar(a, b)


def _cell(row, col):
    return row[col - 1] if col <= len(row) else ""


def _norm_row(row, fields):
    return [_normalize(kind, _cell(row, col)) for col, kind, _ in fields]


def _score(na, nb, fields):
    total = 0
    wsum = 0
    per = []
    for (_, kind, w), x, y in zip(fields, na, nb):
        if x == "" or y == "":
            per.append(None)
            continue
        p = _points(kind, x, y)
        per.append(p)
        total += p * w
        wsum += w
    return (total // wsum if wsum else 0), per


def _fmt_per(fields, per):
    return ",".join("%d:%s" % (f[0], "-" if p is None else p) for f, p in zip(fields, per))


class PairScore:
    """2 件の点数。``score`` は 0〜100、``fields`` は項目ごとの ``(列, 点または None)``（None は比べなかった項目）。"""

    __slots__ = ("score", "fields")

    def __init__(self, score, fields):
        self.score = score
        self.fields = tuple(fields)

    def detail(self):
        """項目ごとの点を ``列:点`` を ``,`` でつないだ文字列にする（比べなかった項目は ``列:-``）。"""
        return ",".join("%d:%s" % (c, "-" if p is None else p) for c, p in self.fields)

    def __str__(self):
        return "%d|%s" % (self.score, self.detail())

    def __eq__(self, other):
        return isinstance(other, PairScore) and (self.score, self.fields) == (other.score, other.fields)

    def __hash__(self):
        return hash((self.score, self.fields))

    def __repr__(self):
        return "PairScore(%d, %r)" % (self.score, self.fields)


class GroupRow:
    """束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。"""

    __slots__ = ("index", "cluster", "representative", "representative_score", "partner", "partner_score")

    def __init__(self, index, cluster, representative, representative_score, partner, partner_score):
        self.index = index
        self.cluster = cluster
        self.representative = representative
        self.representative_score = representative_score
        self.partner = partner
        self.partner_score = partner_score

    def to_list(self):
        return [str(self.index), str(self.cluster), str(self.representative), str(self.representative_score),
                str(self.partner), str(self.partner_score)]

    def __eq__(self, other):
        return isinstance(other, GroupRow) and self.to_list() == other.to_list()

    def __hash__(self):
        return hash(tuple(self.to_list()))

    def __repr__(self):
        return "GroupRow(%s)" % ", ".join(self.to_list())


class PairRow:
    """しきい値以上だった組。``a`` < ``b``（件番号。1 始まり）。"""

    __slots__ = ("a", "b", "score", "detail")

    def __init__(self, a, b, score, detail):
        self.a = a
        self.b = b
        self.score = score
        self.detail = detail

    def to_list(self):
        return [str(self.a), str(self.b), str(self.score), self.detail]

    def __eq__(self, other):
        return isinstance(other, PairRow) and self.to_list() == other.to_list()

    def __hash__(self):
        return hash(tuple(self.to_list()))

    def __repr__(self):
        return "PairRow(%d, %d, %d, %s)" % (self.a, self.b, self.score, self.detail)


class Score:
    """2 件の似ている度合いの点数。"""

    @staticmethod
    @look(ek.LOOK_SCORE_PAIR)
    def pair(a, b, spec):
        """1 件 ``a``・``b``（文字列の並び）を ``spec``（``fields=列:種類:重み,…``）で比べる。spec が不正なら :class:`HikariKitDoitsuError`。"""
        sp = _parse_spec(spec, ("fields",))
        fields = sp["fields"]
        s, per = _score(_norm_row(a, fields), _norm_row(b, fields), fields)
        return PairScore(s, [(f[0], p) for f, p in zip(fields, per)])


def _block_key(kind, v, n):
    nv = _normalize(kind, v)
    if nv == "":
        return None
    return nv[-n:] if kind == "phone" else nv[:n]


def _candidates(rows, sp):
    n = len(rows)
    if not sp["block"]:
        if n * (n - 1) // 2 > sp["max_pairs"]:
            raise _bad("比べる組の数が max_pairs を超えています", ec.TOO_MANY_PAIRS)
        return [(i, j) for i in range(n) for j in range(i + 1, n)]
    pairs = set()
    limit = sp["max_pairs"]
    for col, kind, ln in sp["block"]:
        buckets = {}
        for i, r in enumerate(rows):
            k = _block_key(kind, _cell(r, col), ln)
            if k is not None:
                buckets.setdefault(k, []).append(i)
        for idx in buckets.values():
            for x in range(len(idx)):
                for y in range(x + 1, len(idx)):
                    pairs.add((idx[x], idx[y]))
                    if len(pairs) > limit:
                        raise _bad("比べる組の数が max_pairs を超えています", ec.TOO_MANY_PAIRS)
    return sorted(pairs)


def _prepare(rows, spec):
    sp = _parse_spec(spec, ("fields", "threshold", "block", "max_pairs"))
    if rows:
        w = max(len(r) for r in rows)
        if any(c > w for c in [f[0] for f in sp["fields"]] + [b[0] for b in sp["block"]]):
            raise _bad("列の番号が表の幅を超えています", ec.COLUMN_BEYOND_WIDTH)
    fields = sp["fields"]
    norms = [_norm_row(r, fields) for r in rows]
    edges = []
    for i, j in _candidates(rows, sp):
        s, per = _score(norms[i], norms[j], fields)
        if s >= sp["threshold"]:
            edges.append((i, j, s, per))
    return sp, norms, edges


class Cluster:
    """1 つの表の中の「同じ」を束ねる。"""

    @staticmethod
    @look(ek.LOOK_CLUSTER_GROUP)
    def group(rows, spec):
        """表 ``rows`` の各件をまとまりに束ね、件番号の順に :class:`GroupRow` を返す。"""
        sp, norms, edges = _prepare(rows, spec)
        n = len(rows)
        parent = list(range(n))

        def find(x):
            while parent[x] != x:
                parent[x] = parent[parent[x]]
                x = parent[x]
            return x

        best = [None] * n
        for i, j, s, _ in edges:
            ri, rj = find(i), find(j)
            if ri != rj:
                if ri < rj:
                    parent[rj] = ri
                else:
                    parent[ri] = rj
            for a, b in ((i, j), (j, i)):
                if best[a] is None or s > best[a][0] or (s == best[a][0] and b < best[a][1]):
                    best[a] = (s, b)
        out = []
        for i in range(n):
            rep = find(i)
            rs = 100 if rep == i else _score(norms[i], norms[rep], sp["fields"])[0]
            if best[i] is None:
                out.append(GroupRow(i + 1, rep + 1, rep + 1, rs, 0, 0))
            else:
                out.append(GroupRow(i + 1, rep + 1, rep + 1, rs, best[i][1] + 1, best[i][0]))
        return out

    @staticmethod
    @look(ek.LOOK_CLUSTER_PAIRS)
    def pairs(rows, spec):
        """比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に :class:`PairRow` で返す。"""
        sp, _, edges = _prepare(rows, spec)
        return [PairRow(i + 1, j + 1, s, _fmt_per(sp["fields"], per)) for i, j, s, per in edges]
