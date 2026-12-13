"""突合モジュールのテスト（全言語共通の正解表 tsugo_*.tsv で全件照合）。"""

import unittest

from hikarikit.tsugo import Combination, Match, MatchRow, HikariKitTsugoError

from .vectors import read


def rows(name):
    return read(name, "\t", skip_empty=True)


def split_esc(s, sep):
    parts, cur, i = [], [], 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            cur.append(s[i:i + 2])
            i += 2
        elif c == sep:
            parts.append("".join(cur))
            cur = []
            i += 1
        else:
            cur.append(c)
            i += 1
    parts.append("".join(cur))
    return parts


def unesc(s):
    out, i = [], 0
    while i < len(s):
        if s[i] == "\\" and i + 1 < len(s):
            out.append(s[i + 1])
            i += 2
        else:
            out.append(s[i])
            i += 1
    return "".join(out)


def parse_table(s):
    if s == "":
        return []
    return [[unesc(c) for c in split_esc(r, "|")] for r in split_esc(s, ";")]


def fmt(result):
    return ";".join("|".join(r.to_list()) for r in result)


def run(f):
    try:
        return f()
    except HikariKitTsugoError:
        return "!INVALID"


class TsugoVectorsTest(unittest.TestCase):
    def check(self, cases):
        ng = ["%s\n  期待=[%s]\n  結果=[%s]" % (label, exp, got) for label, exp, got in cases if exp != got]
        self.assertTrue(len(cases) > 0)
        self.assertEqual([], [x[:600] for x in ng[:10]], "%d 件の不一致" % len(ng))

    def test_突合(self):
        self.check([("reconcile #%d spec=%s" % (n, r[2]), r[3],
                     run(lambda: fmt(Match.reconcile(parse_table(r[0]), parse_table(r[1]), r[2]))))
                    for n, r in enumerate(rows("tsugo_reconcile.tsv"))])

    def test_件数(self):
        def f(r):
            return Match.summary([MatchRow(x[0], 0, 0) for x in parse_table(r[0])])
        self.check([("summary [%s]" % r[0][:80], r[1], run(lambda: f(r))) for r in rows("tsugo_summary.tsv")])

    def test_合算(self):
        def f(r):
            amounts = [int(x) for x in r[0].split("|")] if r[0] else []
            return "|".join(str(i) for i in Combination.find(amounts, int(r[1]), r[2]))
        self.check([("find %s -> %s spec=%s" % (r[0][:60], r[1], r[2]), r[3], run(lambda: f(r)))
                    for r in rows("tsugo_find.tsv")])

    def test_結果の行(self):
        res = Match.reconcile([["A", "1"]], [["A", "2"], ["B", "1"]], "key=1:1;cmp=2:2:amount:0")
        self.assertEqual([MatchRow("DIFF", 1, 1, "1"), MatchRow("RIGHT", 0, 2)], res)
        self.assertEqual("DIFF", res[0].status)
        self.assertEqual(["DIFF", "1", "1", "1"], res[0].to_list())
