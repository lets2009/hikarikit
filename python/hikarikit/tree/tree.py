"""tree.tree: 親子の表。表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。"""

from hikarikit.bizcore import invalid, range_error
from ..bizcore.scaled import ck, fmt_dec, need_rows, parse_dec, rescale

from .. import com_error_codes as com
from . import error_codes as ec
from ._load import load
from . import error_codes as ek
from ..com_error_detail import look

OUTLINE_CHARS = 10000000       # dfs_order の番号の長さの合計の上限（深い木で番号が 2 乗に増えるのを防ぐ）


def _sorted_kids(t, sort):
    if sort == 0:
        return t.roots, t.kids
    return sorted(t.roots), {k: sorted(v) for k, v in t.kids.items()}


def _preorder(t, sort=0, nums=False):
    """[(id, 深さ（根が 1）, 番号 '1.2.3' か None)] を深さ優先（先に親）で返す。nums=False なら番号は作らない。"""
    roots, kids = _sorted_kids(t, sort)
    out = []
    stack = []
    used = 0
    for i in range(len(roots) - 1, -1, -1):
        stack.append((roots[i], 1, str(i + 1) if nums else None))
    while stack:
        k, dep, num = stack.pop()
        out.append((k, dep, num))
        ch = kids[k]
        for i in range(len(ch) - 1, -1, -1):
            nn = None
            if nums:
                nn = num + "." + str(i + 1)
                used += len(nn)
                if used > OUTLINE_CHARS:
                    raise range_error("番号が長すぎます", ec.OUTLINE_TOO_LONG)
            stack.append((ch[i], dep + 1, nn))
    return out


def _need(t, k):
    if k not in t.row:
        raise invalid(message="表に無い id です", code=ec.UNKNOWN_ID)


def _tree(table):
    return load(need_rows(table))


def _descend(t, k):
    """k の子孫（k を含まない）を深さ優先で。"""
    out = []
    stack = [x for x in reversed(t.kids[k])]
    while stack:
        u = stack.pop()
        out.append(u)
        stack.extend(reversed(t.kids[u]))
    return out


def _up(t, k):
    out = []
    p = t.par[k]
    while p is not None:
        out.append(p)
        p = t.par[p]
    return out


def _need01(v):
    if v < 0 or v > 1:
        raise invalid(message="0 か 1 です", code=com.BAD_ENUM)
    return v


class Tree(object):
    """親子の表（tree.tree.*）。"""

    @staticmethod
    @look(ek.LOOK_TREE_CHECK)
    def check(table):
        t = load(need_rows(table), tolerant=True)
        out = []
        for k in t.ids:
            if k in t.dups:
                out.append(["DUPLICATE", k, str(t.dups[k])])
        for k in t.orphans:
            out.append(["ORPHAN", k, t.rawpar[k]])
        for k in t.ids:
            if k in t.cyc:
                out.append(["CYCLE", k, ""])
        return out

    @staticmethod
    @look(ek.LOOK_TREE_HAS_CYCLE)
    def has_cycle(table):
        return bool(load(need_rows(table), tolerant=True).cyc)

    @staticmethod
    @look(ek.LOOK_TREE_CYCLE_MEMBERS)
    def cycle_members(table):
        t = load(need_rows(table), tolerant=True)
        return [k for k in t.ids if k in t.cyc]

    @staticmethod
    @look(ek.LOOK_TREE_ROOTS)
    def roots(table):
        return list(_tree(table).roots)

    @staticmethod
    @look(ek.LOOK_TREE_ORPHANS)
    def orphans(table):
        return list(_tree(table).orphans)

    @staticmethod
    @look(ek.LOOK_TREE_CHILDREN)
    def children(table, id_):
        t = _tree(table)
        _need(t, id_)
        return list(t.kids[id_])

    @staticmethod
    @look(ek.LOOK_TREE_DESCENDANTS)
    def descendants(table, id_, include_self):
        t = _tree(table)
        _need(t, id_)
        return ([id_] if include_self else []) + _descend(t, id_)

    @staticmethod
    @look(ek.LOOK_TREE_ANCESTORS)
    def ancestors(table, id_):
        t = _tree(table)
        _need(t, id_)
        return _up(t, id_)

    @staticmethod
    @look(ek.LOOK_TREE_PATH)
    def path(table, id_, sep):
        t = _tree(table)
        _need(t, id_)

        def label(k):
            r = t.row[k]
            return r[2] if len(r) >= 3 and r[2] != "" else k
        chain = [id_] + _up(t, id_)
        chain.reverse()
        return sep.join(label(k) for k in chain)

    @staticmethod
    @look(ek.LOOK_TREE_DEPTH)
    def depth(table, id_, base):
        t = _tree(table)
        b = _need01(base)
        _need(t, id_)
        return len(_up(t, id_)) + b

    @staticmethod
    @look(ek.LOOK_TREE_IS_LEAF)
    def is_leaf(table, id_):
        t = _tree(table)
        _need(t, id_)
        return not t.kids[id_]

    @staticmethod
    @look(ek.LOOK_TREE_LEAVES)
    def leaves(table):
        t = _tree(table)
        return [k for k, _, _ in _preorder(t) if not t.kids[k]]

    @staticmethod
    @look(ek.LOOK_TREE_SUBTREE_SIZE)
    def subtree_size(table, id_):
        t = _tree(table)
        _need(t, id_)
        return 1 + len(_descend(t, id_))

    @staticmethod
    @look(ek.LOOK_TREE_IS_DESCENDANT)
    def is_descendant(table, id_, ancestor):
        t = _tree(table)
        _need(t, id_)
        _need(t, ancestor)
        return ancestor in _up(t, id_)

    @staticmethod
    @look(ek.LOOK_TREE_LOWEST_COMMON_ANCESTOR)
    def lowest_common_ancestor(table, a, b):
        t = _tree(table)
        _need(t, a)
        _need(t, b)
        sa = set([a] + _up(t, a))
        for k in [b] + _up(t, b):
            if k in sa:
                return k
        return None

    @staticmethod
    @look(ek.LOOK_TREE_WOULD_CYCLE)
    def would_cycle(table, id_, new_parent):
        t = _tree(table)
        _need(t, id_)
        if new_parent == "":
            return False
        _need(t, new_parent)
        return new_parent == id_ or id_ in _up(t, new_parent)

    @staticmethod
    @look(ek.LOOK_TREE_DFS_ORDER)
    def dfs_order(table, sort):
        t = _tree(table)
        s = _need01(sort)
        return [[num, k, str(dep)] for k, dep, num in _preorder(t, s, True)]

    @staticmethod
    @look(ek.LOOK_TREE_ROLLUP)
    def rollup(table, agg):
        rows = need_rows(table)
        if agg < 0 or agg > 3:
            raise invalid(message="集計は 0〜3 です", code=com.BAD_ENUM)
        t = load(rows)
        vals = {}
        ps = []
        for k in t.ids:
            r = t.row[k]
            if len(r) >= 3 and r[2] != "":
                ps.append((k,) + parse_dec(r[2]))
        s = max([sc for _, _, sc in ps], default=0)
        for k, m, sc in ps:
            vals[k] = rescale(m, sc, s)
        order = _preorder(t)
        # 子の合計を親へ（先祖が先に出る順の逆）
        cnt = {k: (1 if k in vals else 0) for k in t.ids}
        tot = {k: vals.get(k, 0) for k in t.ids}
        mx = {k: vals.get(k) for k in t.ids}
        mn = {k: vals.get(k) for k in t.ids}
        for k, _, _ in reversed(order):
            p = t.par[k]
            if p is None:
                continue
            cnt[p] += cnt[k]
            tot[p] += tot[k]
            if mx[k] is not None and (mx[p] is None or mx[k] > mx[p]):
                mx[p] = mx[k]
            if mn[k] is not None and (mn[p] is None or mn[k] < mn[p]):
                mn[p] = mn[k]
        out = []
        for k, _, _ in order:
            own = fmt_dec(vals[k], s) if k in vals else ""
            if agg == 0:
                tv = fmt_dec(ck(tot[k]), s)
            elif agg == 1:
                tv = str(cnt[k])
            elif agg == 2:
                tv = fmt_dec(mx[k], s) if mx[k] is not None else ""
            else:
                tv = fmt_dec(mn[k], s) if mn[k] is not None else ""
            out.append([k, own, tv])
        return out
