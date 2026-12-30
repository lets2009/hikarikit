"""前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出（仕様は ``説明書_データ移行モジュール.md``）。"""

from ..bizcore import invalid
from . import error_codes as ec
from ..migrate._core import (CATCH, MAX_COLS, cell, check_table, dec_cmp, opt_cols, opt_int, parse_cols, parse_opts,
    read_number, strip, width)
from . import error_codes as ek
from ..com_error_detail import look


# ================================================================ delta（差分の抽出）
def _delta_spec(spec):
    o = parse_opts(spec, ("key", "cols", "header", "dupkey", "trim", "num"), required=("key",))
    key = parse_cols(o["key"], "key", 20)
    cols = opt_cols(o, "cols", maxn=MAX_COLS)
    if cols is not None and set(cols) & set(key):
        raise invalid("cols", code=ec.COLS_OVERLAP_KEY)
    num = opt_cols(o, "num", maxn=MAX_COLS) or []
    return (key, cols, opt_int(o, "header", 0, 1, 0), opt_int(o, "dupkey", 0, 2, 0),
            opt_int(o, "trim", 0, 1, 0), num)


def _load_keyed(table, key, header, dupkey, trim, label):
    """キーの順に並べた [(キーの組, 行)]。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定。"""
    check_table(table)
    items = []
    for i, r in enumerate(table, 1):
        if header and i == 1:
            continue
        k = tuple(strip(cell(r, c)) if trim else cell(r, c) for c in key)
        items.append((k, i, r))
    items.sort(key=lambda x: x[0])      # 安定な並べ替え（同じキーは行の順）
    out, dups = [], []
    for k, i, r in items:
        if out and out[-1][0] == k:
            dups.append(i)
            if dupkey == 2:
                out[-1] = (k, r)
            continue
        out.append((k, r))
    if dups and dupkey == 0:
        raise invalid("%s:%d" % (label, min(dups)), code=ec.DUPLICATE_KEY)      # 2 回目以降の行のうち、いちばん若い行
    return out


def _cells_equal(a, b, trim, numeric):
    if trim:
        a, b = strip(a), strip(b)
    if numeric:
        if a == "" and b == "":
            return True
        try:
            x, y = read_number(a, 0), read_number(b, 0)
            return dec_cmp(x, y) == 0
        except CATCH:
            return a == b
    return a == b


def _delta(before, after, spec):
    key, cols, header, dupkey, trim, num = _delta_spec(spec)
    A = _load_keyed(before, key, header, dupkey, trim, "before")
    B = _load_keyed(after, key, header, dupkey, trim, "after")
    w = max(width(before), width(after))
    cmp_cols = cols if cols is not None else [c for c in range(1, w + 1) if c not in key]
    events = []      # (種別, キーの組, 前の行, 後の行, [変わった列])
    i = j = 0
    while i < len(A) or j < len(B):
        if j >= len(B) or (i < len(A) and A[i][0] < B[j][0]):
            events.append(("D", A[i][0], A[i][1], None, []))
            i += 1
        elif i >= len(A) or B[j][0] < A[i][0]:
            events.append(("A", B[j][0], None, B[j][1], []))
            j += 1
        else:
            ra, rb = A[i][1], B[j][1]
            ch = [c for c in cmp_cols if not _cells_equal(cell(ra, c), cell(rb, c), trim, c in num)]
            events.append(("C" if ch else "U", A[i][0], ra, rb, ch))
            i += 1
            j += 1
    return events, key


class Diff:
    """前後の表の差分（追加・変更・削除）の抽出（関数 id ``delta.diff.*``）。"""

    @staticmethod
    @look(ek.LOOK_DIFF_DIFF)
    def diff(before, after, spec):
        """前後の表の差分（追加・変更の列・削除）"""
        events, key = _delta(before, after, spec)
        out = []
        for kind, k, ra, rb, ch in events:
            keycells = [cell(rb if rb is not None else ra, c) for c in key]
            if kind in ("A", "D"):
                out.append([kind, "0", "", ""] + keycells)
            elif kind == "C":
                for c in ch:
                    out.append(["C", str(c), cell(ra, c), cell(rb, c)] + keycells)
        return out

    @staticmethod
    @look(ek.LOOK_DIFF_ADDED)
    def added(before, after, spec):
        """追加された行"""
        return [list(rb) for kind, k, ra, rb, ch in _delta(before, after, spec)[0] if kind == "A"]

    @staticmethod
    @look(ek.LOOK_DIFF_DELETED)
    def deleted(before, after, spec):
        """削除された行"""
        return [list(ra) for kind, k, ra, rb, ch in _delta(before, after, spec)[0] if kind == "D"]

    @staticmethod
    @look(ek.LOOK_DIFF_CHANGED_ROWS)
    def changed_rows(before, after, spec):
        """変更された行（後の姿）"""
        return [list(rb) for kind, k, ra, rb, ch in _delta(before, after, spec)[0] if kind == "C"]

    @staticmethod
    @look(ek.LOOK_DIFF_SUMMARY)
    def summary(before, after, spec):
        """追加・変更・削除・変更なしの件数"""
        n = {"A": 0, "C": 0, "D": 0, "U": 0}
        for e in _delta(before, after, spec)[0]:
            n[e[0]] += 1
        return [n["A"], n["C"], n["D"], n["U"]]

    @staticmethod
    @look(ek.LOOK_DIFF_CHANGED_COLUMNS)
    def changed_columns(before, after, spec):
        """列ごとの変更の件数"""
        cnt = {}
        for kind, k, ra, rb, ch in _delta(before, after, spec)[0]:
            for c in ch:
                cnt[c] = cnt.get(c, 0) + 1
        return [[str(c), str(cnt[c])] for c in sorted(cnt)]

    @staticmethod
    @look(ek.LOOK_DIFF_IS_SAME)
    def is_same(before, after, spec):
        """前後で差分が無いか"""
        return all(e[0] == "U" for e in _delta(before, after, spec)[0])
