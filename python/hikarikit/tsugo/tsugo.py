"""突合の本体。仕様は 説明書_突合モジュール.md。標準ライブラリと名寄せだけを使い、浮動小数点は使わない。"""

import re

from ..nayose import Nayose
from . import error_codes as ec
from .errors import HikariKitTsugoError
from . import error_codes as ek
from ..com_error_detail import look

_KINDS = ("text", "amount", "date", "number")
_STATUSES = ("MATCH", "DIFF", "LEFT", "RIGHT", "BAD")
_AMOUNT_MAX = 10 ** 15

_COLS = re.compile(r"([1-9][0-9]{0,8}):([1-9][0-9]{0,8})\Z")
_TOL = re.compile(r"(0|[1-9][0-9]{0,17})\Z")
_NORM = re.compile(r"(0|[1-9][0-9]{0,2})\Z")
_INT = re.compile(r"-?[0-9]{1,18}\Z")
_DATE = re.compile(r"([0-9]{4})-([0-9]{2})-([0-9]{2})\Z")


def _bad(msg, code):
    return HikariKitTsugoError(msg, code)


class MatchRow:
    """突合の結果の 1 行。

    ``status``（MATCH・DIFF・LEFT・RIGHT・BAD）、``left``・``right``（件番号。1 始まり、無い側は 0）、
    ``columns``（違った比べる項目の番号を ``,`` でつないだもの。無ければ空）。
    """

    MATCH = "MATCH"
    DIFF = "DIFF"
    LEFT = "LEFT"
    RIGHT = "RIGHT"
    BAD = "BAD"

    __slots__ = ("status", "left", "right", "columns")

    def __init__(self, status, left, right, columns=""):
        self.status = status
        self.left = left
        self.right = right
        self.columns = columns

    def to_list(self):
        """結果の表の 1 行（状態・左の件番号・右の件番号・違った列）。"""
        return [self.status, str(self.left), str(self.right), self.columns]

    def __eq__(self, other):
        return isinstance(other, MatchRow) and self.to_list() == other.to_list()

    def __hash__(self):
        return hash(tuple(self.to_list()))

    def __repr__(self):
        return "MatchRow(%s, %d, %d, %r)" % (self.status, self.left, self.right, self.columns)


def _parse_spec(spec):
    seen = {}
    for part in spec.split(";"):
        i = part.find("=")
        if i < 0:
            raise _bad("spec は 名前=値 を ; でつなぐ", ec.SPEC_SYNTAX)
        name, value = part[:i], part[i + 1:]
        if name not in ("key", "cmp", "norm", "match") or name in seen:
            raise _bad("spec の名前が不正です: " + name, ec.BAD_SPEC_NAME)
        seen[name] = value
    if "key" not in seen:
        raise _bad("spec に key がありません", ec.MISSING_KEY)
    keys = []
    for x in seen["key"].split(","):
        m = _COLS.match(x)
        if not m:
            raise _bad("key の列の組が不正です", ec.BAD_KEY)
        keys.append((int(m.group(1)), int(m.group(2))))
    cmps = []
    if "cmp" in seen:
        for x in seen["cmp"].split(","):
            f = x.split(":")
            if len(f) != 4 or f[2] not in _KINDS or not _TOL.match(f[3]):
                raise _bad("cmp の項目が不正です", ec.BAD_CMP)
            m = _COLS.match(f[0] + ":" + f[1])
            if not m:
                raise _bad("cmp の列の組が不正です", ec.BAD_CMP)
            tol = int(f[3])
            if f[2] in ("text", "number") and tol != 0:
                raise _bad("text・number の許容は 0", ec.BAD_CMP)
            cmps.append((int(m.group(1)), int(m.group(2)), f[2], tol))
    norm = 0
    if "norm" in seen:
        if not _NORM.match(seen["norm"]) or int(seen["norm"]) > 255:
            raise _bad("norm は 0〜255", ec.BAD_NORM)
        norm = int(seen["norm"])
    match = seen.get("match", "order")
    if match not in ("order", "best"):
        raise _bad("match は order か best", ec.BAD_MATCH_MODE)
    return keys, cmps, norm, match


def _read_int(s):
    return int(s) if _INT.match(s) else None


def _days_from_civil(y, m, d):
    # 暦の日付 → 通し日数（整数だけ。グレゴリオ暦）
    if m <= 2:
        y -= 1
    era = y // 400
    yoe = y - era * 400
    doy = (153 * (m - 3 if m > 2 else m + 9) + 2) // 5 + d - 1
    doe = yoe * 365 + yoe // 4 - yoe // 100 + doy
    return era * 146097 + doe - 719468


def _read_date(s):
    m = _DATE.match(s)
    if not m:
        return None
    y, mo, d = int(m.group(1)), int(m.group(2)), int(m.group(3))
    if y < 1 or not 1 <= mo <= 12:
        return None
    leap = (y % 4 == 0 and y % 100 != 0) or y % 400 == 0
    dim = (31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[mo - 1]
    if not 1 <= d <= dim:
        return None
    return _days_from_civil(y, mo, d)


def _cell(row, c):
    return row[c - 1] if c <= len(row) else ""


class Match:
    """2 つの表の突合。"""

    @staticmethod
    @look(ek.LOOK_MATCH_RECONCILE)
    def reconcile(left, right, spec):
        """left・right（文字列の表）を spec に従って突き合わせ、:class:`MatchRow` の並びを返す。"""
        keys, cmps, norm, mode = _parse_spec(spec)
        for tbl, side in ((left, 0), (right, 1)):
            if tbl:
                width = max(len(r) for r in tbl)
                cols = [k[side] for k in keys] + [c[side] for c in cmps]
                if any(c > width for c in cols):
                    raise _bad("列の番号が表の幅を超えています", ec.COLUMN_BEYOND_WIDTH)

        def nz(s):
            return Nayose.normalize_text(s, norm) if norm else s

        def keyof(row, side):
            v = tuple(nz(_cell(row, k[side])) for k in keys)
            return None if any(x == "" for x in v) else v

        lkeys = [keyof(r, 0) for r in left]
        rkeys = [keyof(r, 1) for r in right]
        lby, rby = {}, {}
        for i, k in enumerate(lkeys, 1):
            if k is not None:
                lby.setdefault(k, []).append(i)
        for j, k in enumerate(rkeys, 1):
            if k is not None:
                rby.setdefault(k, []).append(j)

        def evaluate(lrow, rrow):
            bad, diff = [], []
            for n, (lc, rc, kind, tol) in enumerate(cmps, 1):
                a, b = _cell(lrow, lc), _cell(rrow, rc)
                if kind == "text":
                    if nz(a) != nz(b):
                        diff.append(n)
                    continue
                if kind == "date":
                    x, y = _read_date(a), _read_date(b)
                else:
                    x, y = _read_int(a), _read_int(b)
                if x is None or y is None:
                    bad.append(n)
                elif abs(x - y) > tol:
                    diff.append(n)
            if bad:
                return "BAD", bad, len(bad) + len(diff)
            if diff:
                return "DIFF", diff, len(diff)
            return "MATCH", [], 0

        pairs = {}
        used_right = set()
        for k, ls in lby.items():
            rs = rby.get(k)
            if not rs:
                continue
            if mode == "order":
                chosen = [(ls[t], rs[t]) for t in range(min(len(ls), len(rs)))]
                evs = {p: evaluate(left[p[0] - 1], right[p[1] - 1]) for p in chosen}
            else:
                evs = {(l, r): evaluate(left[l - 1], right[r - 1]) for l in ls for r in rs}
                chosen, ul, ur = [], set(), set()
                for l, r in sorted(evs, key=lambda p: (evs[p][2], p[0], p[1])):
                    if l not in ul and r not in ur:
                        ul.add(l)
                        ur.add(r)
                        chosen.append((l, r))
            for l, r in chosen:
                st, cols, _ = evs[(l, r)]
                pairs[l] = (r, st, ",".join(str(c) for c in cols))
                used_right.add(r)
        out = []
        for i in range(1, len(left) + 1):
            if lkeys[i - 1] is None:
                out.append(MatchRow("BAD", i, 0))
            elif i in pairs:
                r, st, cols = pairs[i]
                out.append(MatchRow(st, i, r, cols))
            else:
                out.append(MatchRow("LEFT", i, 0))
        for j in range(1, len(right) + 1):
            if rkeys[j - 1] is None:
                out.append(MatchRow("BAD", 0, j))
            elif j not in used_right:
                out.append(MatchRow("RIGHT", 0, j))
        return out

    @staticmethod
    @look(ek.LOOK_MATCH_SUMMARY)
    def summary(result):
        """結果（:class:`MatchRow` の並び）を数えて ``MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数`` にする。"""
        counts = dict.fromkeys(_STATUSES, 0)
        for r in result:
            if r.status not in counts:
                raise _bad("状態が不正です", ec.BAD_STATUS)
            counts[r.status] += 1
        return "|".join("%s %d" % (s, counts[s]) for s in _STATUSES)


class Combination:
    """合算が合う組み合わせ。"""

    @staticmethod
    @look(ek.LOOK_COMBINATION_FIND)
    def find(amounts, target, spec=""):
        """amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）の並びを返す。
        見つからなければ空の並び。"""
        mx, tol, limit = 5, 0, 1000000
        if spec != "":
            pats = {"max": r"[1-9][0-9]{0,2}\Z", "tol": r"(0|[1-9][0-9]{0,14})\Z", "limit": r"[1-9][0-9]{0,11}\Z"}
            seen = set()
            for part in spec.split(";"):
                i = part.find("=")
                if i < 0:
                    raise _bad("spec は 名前=値 を ; でつなぐ", ec.SPEC_SYNTAX)
                name, value = part[:i], part[i + 1:]
                if name not in pats or name in seen or not re.match(pats[name], value):
                    raise _bad("spec が不正です: " + part, ec.BAD_FIND_SPEC)
                seen.add(name)
                if name == "max":
                    mx = int(value)
                elif name == "tol":
                    tol = int(value)
                else:
                    limit = int(value)
            if mx > 100:
                raise _bad("max は 1〜100", ec.MAX_TOO_LARGE)
        if not 0 <= target <= _AMOUNT_MAX or any(not 0 <= a <= _AMOUNT_MAX for a in amounts):
            raise _bad("金額は 0〜10^15", ec.AMOUNT_OUT_OF_RANGE)
        n = len(amounts)
        examined = 0
        for k in range(1, min(mx, n) + 1):
            idx = list(range(k))
            while True:
                examined += 1
                total = 0
                for i in idx:
                    total += amounts[i]
                if abs(total - target) <= tol:
                    return [i + 1 for i in idx]
                if examined >= limit:
                    return []
                # 次の組み合わせ（辞書順）
                p = k - 1
                while p >= 0 and idx[p] == n - k + p:
                    p -= 1
                if p < 0:
                    break
                idx[p] += 1
                for q in range(p + 1, k):
                    idx[q] = idx[q - 1] + 1
        return []
