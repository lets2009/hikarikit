"""親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。"""

from hikarikit.bizcore import invalid

from . import error_codes as ec


class Loaded(object):
    """読み込んだ親子の表。ids は出てきた順の id（重複は最初の行だけ）、par は親（根なら None）、kids は子（表の順）。"""


def load(rows, tolerant=False):
    """親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）。
    重複した id は最初の行を採る。親が表に無い行（親なし扱い）は orphans に入れ、根として扱う。
    tolerant でなくて重複・循環があれば !INVALID。"""
    t = Loaded()
    t.ids = []
    t.row = {}
    t.dups = {}         # id -> 出てきた回数（2 以上）
    t.rawpar = {}
    for r in rows:
        if len(r) < 2 or r[0] == "":
            raise invalid(message="行の形が不正です（子|親|…）", code=ec.BAD_ROW)
    for r in rows:
        k = r[0]
        if k in t.row:
            t.dups[k] = t.dups.get(k, 1) + 1
            continue
        t.row[k] = r
        t.ids.append(k)
        t.rawpar[k] = r[1]
    t.par = {}
    t.orphans = []
    for k in t.ids:
        p = t.rawpar[k]
        if p == "":
            t.par[k] = None
        elif p in t.row:
            t.par[k] = p
        else:
            t.par[k] = None
            t.orphans.append(k)
    t.cyc = cycle_set(t.ids, t.par)
    if not tolerant and (t.dups or t.cyc):
        raise invalid(message="id の重複か循環があります", code=ec.DUP_OR_CYCLE)
    t.kids = {k: [] for k in t.ids}
    t.roots = []
    for k in t.ids:
        p = t.par[k]
        if p is None:
            t.roots.append(k)
        else:
            t.kids[p].append(k)
    return t


def cycle_set(ids, par):
    """親をたどる辺でできる循環に含まれる id の集合。"""
    state = {}
    cyc = set()
    for s in ids:
        if s in state:
            continue
        path = []
        u = s
        while u is not None and u not in state:
            state[u] = 1
            path.append(u)
            u = par[u]
        if u is not None and state.get(u) == 1:
            j = path.index(u)
            cyc.update(path[j:])
        for v in path:
            state[v] = 2
    return cyc


__all__ = ["load", "cycle_set"]
