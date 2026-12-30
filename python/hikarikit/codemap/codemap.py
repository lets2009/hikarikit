"""コード変換表（旧コード→新コード）: 適用（ゆれの吸収・見つからないとき・1 対多の扱い）、検査（空・重複・1 対多・循環・連鎖）、ひっくり返す・つなぐ（仕様は ``説明書_データ移行モジュール.md``）。"""

from .. import com_error_codes as com
from ..bizcore import invalid, range_error
from . import error_codes as ec
from ..migrate._core import (CATCH, MAX_LIST, at, cell, check_table, fold_key, need_col, opt_int, parse_opts, strip)
from . import error_codes as ek
from ..com_error_detail import look


# ================================================================ codemap（コード変換表）
MAP_OPTS = ("missing", "default", "dup", "fold", "header", "blank", "unmatched")
REASONS_MAP = {1: "旧コードが空です", 2: "新コードが空です", 3: "同じ行が重複しています",
               4: "同じ旧コードに別の新コードがあります（1対多）", 5: "旧コードと新コードが同じです",
               6: "循環しています", 7: "連鎖しています（新コードがさらに別のコードに変わります）"}


def _map_opts(options, allowed):
    o = parse_opts(options, allowed)
    r = {
        "missing": opt_int(o, "missing", 0, 3, 0), "dup": opt_int(o, "dup", 0, 2, 0),
        "fold": opt_int(o, "fold", 0, 7, 0), "header": opt_int(o, "header", 0, 1, 0),
        "blank": opt_int(o, "blank", 0, 1, 0), "unmatched": opt_int(o, "unmatched", 0, 2, 0),
        "default": o.get("default"),
    }
    if r["missing"] == 3 and r["default"] is None:
        raise invalid("default", code=ec.MISSING_DEFAULT)
    return r


def _load_map(table, header, label="map"):
    check_table(table)
    out = []
    for i, r in enumerate(table, 1):
        if header and i == 1:
            continue
        if len(r) < 2:
            raise invalid("%s:%d" % (label, i), code=ec.SHORT_MAP_ROW)
        out.append((i, r[0], r[1]))
    return out


def _index(entries, fold):
    idx = {}
    for i, old, new in entries:
        idx.setdefault(fold_key(old, fold), []).append(new)
    return idx


def _lookup(code, idx, o):
    if o["blank"] and strip(code) == "":
        return code
    key = fold_key(code, o["fold"])
    news = idx.get(key)
    if news is None:
        m = o["missing"]
        if m == 0:
            raise invalid(code=ec.CODE_NOT_FOUND)
        if m == 1:
            return code
        if m == 2:
            return ""
        return o["default"]
    if len(set(news)) > 1:
        if o["dup"] == 0:
            raise invalid(code=ec.CONFLICTING_MAPPING)
        return news[0] if o["dup"] == 1 else news[-1]
    return news[0]


def _graph(entries, fold):
    """辺 旧→新（空・自分自身は除く）。(行, 旧キー, 新キー) の並び。"""
    out = []
    for i, old, new in entries:
        a, b = fold_key(old, fold), fold_key(new, fold)
        if strip(old) != "" and strip(new) != "" and a != b:
            out.append((i, a, b))
    return out


def _scc(edges):
    """強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数。"""
    adj = {}
    for _, a, b in edges:
        adj.setdefault(a, []).append(b)
        adj.setdefault(b, [])
    index, low, onst, comp = {}, {}, set(), {}
    stack, counter, ncomp = [], [0], [0]
    sizes = {}
    for root in sorted(adj):
        if root in index:
            continue
        work = [(root, 0)]
        index[root] = low[root] = counter[0]
        counter[0] += 1
        stack.append(root)
        onst.add(root)
        while work:
            v, pi = work[-1]
            if pi < len(adj[v]):
                work[-1] = (v, pi + 1)
                w = adj[v][pi]
                if w not in index:
                    index[w] = low[w] = counter[0]
                    counter[0] += 1
                    stack.append(w)
                    onst.add(w)
                    work.append((w, 0))
                elif w in onst:
                    low[v] = min(low[v], index[w])
            else:
                work.pop()
                if work:
                    u = work[-1][0]
                    low[u] = min(low[u], low[v])
                if low[v] == index[v]:
                    n = 0
                    while True:
                        w = stack.pop()
                        onst.discard(w)
                        comp[w] = ncomp[0]
                        n += 1
                        if w == v:
                            break
                    sizes[ncomp[0]] = n
                    ncomp[0] += 1
    return comp, sizes


class CodeMap:
    """コード変換表（旧コード→新コード）の適用・検査・組み替え（関数 id ``codemap.map.*``）。表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行）。"""

    @staticmethod
    @look(ek.LOOK_MAP_NORMALIZE_KEY)
    def normalize_key(code, fold):
        """変換表のキーのゆれをそろえる"""
        if fold < 0 or fold > 7:
            raise invalid(code=com.BAD_ENUM)
        return fold_key(code, fold)

    @staticmethod
    @look(ek.LOOK_MAP_APPLY)
    def apply(code, mp, options):
        """旧コードを新コードに変える（見つからないときの扱いを選ぶ）"""
        o = _map_opts(options, ("missing", "default", "dup", "fold", "header", "blank"))
        return _lookup(code, _index(_load_map(mp, o["header"]), o["fold"]), o)

    @staticmethod
    @look(ek.LOOK_MAP_APPLY_ALL)
    def apply_all(codes, mp, options):
        """コードの一覧をまとめて変える"""
        o = _map_opts(options, ("missing", "default", "dup", "fold", "header", "blank"))
        if len(codes) > MAX_LIST:
            raise range_error(code=ec.LIST_TOO_LONG)
        idx = _index(_load_map(mp, o["header"]), o["fold"])
        out = []
        for i, c in enumerate(codes, 1):
            try:
                out.append(_lookup(c, idx, o))
            except CATCH as e:
                raise at(e, "%d" % i)
        return out

    @staticmethod
    @look(ek.LOOK_MAP_APPLY_COLUMN)
    def apply_column(table, col, mp, options):
        """表の 1 列のコードを変える"""
        o = _map_opts(options, ("missing", "default", "dup", "fold", "header", "blank"))
        need_col(col)
        # 変換表には header を付けない（header オプションはデータ表の見出し行）
        idx = _index(_load_map(mp, 0), o["fold"])
        check_table(table)
        out = []
        for ri, row in enumerate(table, 1):
            row = list(row)
            if not (o["header"] and ri == 1):
                try:
                    v = _lookup(cell(row, col), idx, o)
                except CATCH as e:
                    raise at(e, "%d:%d" % (ri, col))
                if col > len(row):
                    row += [""] * (col - len(row))
                row[col - 1] = v
            out.append(row)
        return out

    @staticmethod
    @look(ek.LOOK_MAP_CHECK)
    def check(mp, options):
        """変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）"""
        o = _map_opts(options, ("fold", "header"))
        ent = _load_map(mp, o["header"])
        fold = o["fold"]
        problems = []
        seen = {}
        news_of = {}
        for i, old, new in ent:
            k = fold_key(old, fold)
            news_of.setdefault(k, set()).add(fold_key(new, fold))
        edges = _graph(ent, fold)
        comp, sizes = _scc(edges)
        outgoing = {}
        for _, a, b in edges:
            outgoing[a] = True
        for i, old, new in ent:
            ko, kn = fold_key(old, fold), fold_key(new, fold)
            blank_o, blank_n = strip(old) == "", strip(new) == ""
            if blank_o:
                problems.append((i, 1, old, new))
            if blank_n:
                problems.append((i, 2, old, new))
            if not blank_o:
                if (ko, kn) in seen:
                    problems.append((i, 3, old, new))
                seen.setdefault((ko, kn), i)
                if len(news_of[ko]) > 1:
                    problems.append((i, 4, old, new))
            if not blank_o and not blank_n and ko == kn:
                problems.append((i, 5, old, new))
            if not blank_o and not blank_n and ko != kn:
                if sizes[comp[ko]] >= 2 and comp[ko] == comp[kn]:
                    problems.append((i, 6, old, new))
                elif outgoing.get(kn):
                    problems.append((i, 7, old, new))
        problems.sort(key=lambda p: (p[0], p[1]))
        return [[str(i), old, new, str(c), REASONS_MAP[c]] for i, c, old, new in problems]

    @staticmethod
    @look(ek.LOOK_MAP_FIND_CYCLES)
    def find_cycles(mp, options):
        """変換表の循環を見つける"""
        o = _map_opts(options, ("fold", "header"))
        edges = _graph(_load_map(mp, o["header"]), o["fold"])
        comp, sizes = _scc(edges)
        groups = {}
        for node, c in comp.items():
            if sizes[c] >= 2:
                groups.setdefault(c, []).append(node)
        ordered = sorted((sorted(v) for v in groups.values()), key=lambda m: m[0])
        return [[str(n), m] for n, mem in enumerate(ordered, 1) for m in mem]

    @staticmethod
    @look(ek.LOOK_MAP_MANY_TO_ONE)
    def many_to_one(mp, options):
        """多対 1（別の旧コードが同じ新コードになる）を見つける"""
        o = _map_opts(options, ("fold", "header"))
        by_new = {}
        for _, old, new in _load_map(mp, o["header"]):
            by_new.setdefault(new, set()).add(fold_key(old, o["fold"]))
        return [[n, old] for n in sorted(by_new) if len(by_new[n]) >= 2 for old in sorted(by_new[n])]

    @staticmethod
    @look(ek.LOOK_MAP_ONE_TO_MANY)
    def one_to_many(mp, options):
        """1 対多（同じ旧コードに別の新コードがある）を見つける"""
        o = _map_opts(options, ("fold", "header"))
        by_old = {}
        for _, old, new in _load_map(mp, o["header"]):
            by_old.setdefault(fold_key(old, o["fold"]), set()).add(new)
        return [[k, n] for k in sorted(by_old) if len(by_old[k]) >= 2 for n in sorted(by_old[k])]

    @staticmethod
    @look(ek.LOOK_MAP_INVERT)
    def invert(mp, options):
        """新から旧への表にひっくり返す"""
        o = _map_opts(options, ("dup", "header"))
        order, olds = [], {}
        for i, old, new in _load_map(mp, o["header"]):
            if strip(old) == "" or strip(new) == "":
                raise invalid("map:%d" % i, code=ec.BLANK_CODE_IN_MAP)
            if new not in olds:
                olds[new] = []
                order.append(new)
            if old not in olds[new]:
                olds[new].append(old)
                if len(olds[new]) > 1 and o["dup"] == 0:
                    raise invalid("map:%d" % i, code=ec.CONFLICTING_MAPPING)
        return [[n, olds[n][0] if o["dup"] != 2 else olds[n][-1]] for n in order]

    @staticmethod
    @look(ek.LOOK_MAP_UNMAPPED)
    def unmapped(codes, mp, options):
        """変換表に無いコード（抜け）を探す"""
        o = _map_opts(options, ("fold", "header"))
        if len(codes) > MAX_LIST:
            raise range_error(code=ec.LIST_TOO_LONG)
        keys = {fold_key(old, o["fold"]) for _, old, _ in _load_map(mp, o["header"])}
        out, seen = [], set()
        for c in codes:
            k = fold_key(c, o["fold"])
            if k not in keys and k not in seen:
                seen.add(k)
                out.append(k)
        return out

    @staticmethod
    @look(ek.LOOK_MAP_UNUSED)
    def unused(codes, mp, options):
        """使われていない旧コードを探す"""
        o = _map_opts(options, ("fold", "header"))
        if len(codes) > MAX_LIST:
            raise range_error(code=ec.LIST_TOO_LONG)
        used = {fold_key(c, o["fold"]) for c in codes}
        out, seen = [], set()
        for _, old, _ in _load_map(mp, o["header"]):
            k = fold_key(old, o["fold"])
            if k not in used and k not in seen:
                seen.add(k)
                out.append(k)
        return out

    @staticmethod
    @look(ek.LOOK_MAP_COMPOSE)
    def compose(a, b, options):
        """2 つの変換表をつなぐ（旧→中間→新）"""
        o = _map_opts(options, ("unmatched", "dup", "fold"))
        idx = _index(_load_map(b, 0, "b"), o["fold"])
        out = []
        for i, old, mid in _load_map(a, 0, "a"):
            news = idx.get(fold_key(mid, o["fold"]))
            if news is None:
                if o["unmatched"] == 0:
                    continue
                if o["unmatched"] == 1:
                    out.append([old, mid])
                    continue
                raise invalid("a:%d" % i, code=ec.UNMATCHED_MIDDLE)
            if len(set(news)) > 1:
                if o["dup"] == 0:
                    raise invalid("a:%d" % i, code=ec.CONFLICTING_MAPPING)
                out.append([old, news[0] if o["dup"] == 1 else news[-1]])
            else:
                out.append([old, news[0]])
        return out
