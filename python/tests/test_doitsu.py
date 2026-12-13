"""同一判定モジュールのテスト（全言語共通の正解表 doitsu_*.tsv で全件照合）。"""

import unittest

from hikarikit.doitsu import Cluster, GroupRow, PairRow, Score, HikariKitDoitsuError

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


def parse_list(s):
    if s == "":
        return []
    return [unesc(c) for c in split_esc(s, "|")]


def fmt(result):
    return ";".join("|".join(r.to_list()) for r in result)


def run(f):
    try:
        return f()
    except HikariKitDoitsuError:
        return "!INVALID"


class DoitsuVectorsTest(unittest.TestCase):
    def check(self, cases):
        ng = ["%s\n  期待=[%s]\n  結果=[%s]" % (label, exp, got) for label, exp, got in cases if exp != got]
        self.assertTrue(len(cases) > 0)
        self.assertEqual([], [x[:600] for x in ng[:10]], "%d 件の不一致" % len(ng))

    def test_2件の点数(self):
        self.check([("pair #%d spec=%s" % (n, r[2]), r[3],
                     run(lambda: str(Score.pair(parse_list(r[0]), parse_list(r[1]), r[2]))))
                    for n, r in enumerate(rows("doitsu_score_pair.tsv"))])

    def test_束ね(self):
        self.check([("group #%d spec=%s" % (n, r[1]), r[2],
                     run(lambda: fmt(Cluster.group(parse_table(r[0]), r[1]))))
                    for n, r in enumerate(rows("doitsu_cluster_group.tsv"))])

    def test_比べた組(self):
        self.check([("pairs #%d spec=%s" % (n, r[1]), r[2],
                     run(lambda: fmt(Cluster.pairs(parse_table(r[0]), r[1]))))
                    for n, r in enumerate(rows("doitsu_cluster_pairs.tsv"))])

    def test_結果の形(self):
        s = Score.pair(["サンプル商事", "03-0000-1234"], ["サンプル商事株式会社", ""], "fields=1:company:1,2:phone:1")
        self.assertEqual(100, s.score)
        self.assertEqual(((1, 100), (2, None)), s.fields)
        self.assertEqual("1:100,2:-", s.detail())
        g = Cluster.group([["a"], ["a"], ["b"]], "fields=1:exact:1")
        self.assertEqual([GroupRow(1, 1, 1, 100, 2, 100), GroupRow(2, 1, 1, 100, 1, 100), GroupRow(3, 3, 3, 100, 0, 0)], g)
        self.assertEqual([PairRow(1, 2, 100, "1:100")], Cluster.pairs([["a"], ["a"], ["b"]], "fields=1:exact:1"))
