"""金額モジュールのテスト（全言語共通の正解表 money_*.tsv で全件照合）。"""

import unittest

from hikarikit.money import KanjiNumbers, Line, Rounding, Tax, HikariKitMoneyError

from .vectors import read_tsv


def run(f):
    """成功なら結果の文字列、HikariKitMoneyError なら "!INVALID"。"""
    try:
        return str(f())
    except HikariKitMoneyError:
        return "!INVALID"


class MoneyVectorsTest(unittest.TestCase):
    def _check(self, ng, expect, got, label):
        if expect != got:
            ng.append("%s 期待=%s 結果=%s" % (label, expect, got))

    def test_端数処理(self):
        ng = []
        rows = read_tsv("money_round.tsv")
        for r in rows:
            for m in range(4):
                mode = Rounding.of_code(m)
                self._check(ng, r[2 + m], run(lambda: Tax.round(int(r[0]), int(r[1]), mode)),
                            "round %s/%s %s" % (r[0], r[1], mode))
        self.assertGreater(len(rows), 20)
        self.assertEqual([], ng, "\n".join(ng))

    def test_外税(self):
        ng = []
        rows = read_tsv("money_tax.tsv")
        for r in rows:
            for m in range(4):
                mode = Rounding.of_code(m)
                net, rate = int(r[0]), int(r[1])
                self._check(ng, r[2 + m], run(lambda: Tax.tax_of_net(net, rate, mode)),
                            "tax %d %d%% %s" % (net, rate, mode))
                if not r[2 + m].startswith("!"):
                    self._check(ng, str(net + int(r[2 + m])), run(lambda: Tax.gross_of_net(net, rate, mode)),
                                "gross %d" % net)
        self.assertGreater(len(rows), 40)
        self.assertEqual([], ng, "\n".join(ng))

    def test_内税(self):
        ng = []
        rows = read_tsv("money_tax_included.tsv")
        for r in rows:
            for m in range(4):
                mode = Rounding.of_code(m)
                gross, rate = int(r[0]), int(r[1])
                self._check(ng, r[2 + m], run(lambda: Tax.tax_in_gross(gross, rate, mode)),
                            "taxIn %d %d%% %s" % (gross, rate, mode))
                if not r[2 + m].startswith("!"):
                    self._check(ng, str(gross - int(r[2 + m])), run(lambda: Tax.net_of_gross(gross, rate, mode)),
                                "net %d" % gross)
        self.assertGreater(len(rows), 40)
        self.assertEqual([], ng, "\n".join(ng))

    def test_インボイス(self):
        ng = []
        rows = read_tsv("money_invoice.tsv")
        for r in rows:
            lines = []
            for p in r[0].split(";"):
                if p:
                    x = p.split(":")
                    lines.append(Line(int(x[0]), int(x[1])))
            inclusive = r[1] == "1"
            mode = Rounding.of_code(int(r[2]))

            def f():
                return ";".join("%d:%d:%d:%d" % (t.rate, t.net, t.tax, t.gross)
                                for t in Tax.invoice(lines, inclusive, mode))

            self._check(ng, r[3], run(f), "invoice [%s] inclusive=%s mode=%s" % (r[0], r[1], r[2]))
        self.assertGreater(len(rows), 20)
        self.assertEqual([], ng, "\n".join(ng))

    def test_漢数字と大字(self):
        ng = []
        rows = read_tsv("money_kanji.tsv")
        for r in rows:
            n = int(r[0])
            self._check(ng, r[1], run(lambda: KanjiNumbers.to_kanji(n)), "kanji %d" % n)
            self._check(ng, r[2], run(lambda: KanjiNumbers.to_daiji(n)), "daiji %d" % n)
            self._check(ng, r[3], run(lambda: KanjiNumbers.receipt_amount(n)), "receipt %d" % n)
        commas = read_tsv("money_commas.tsv")
        for r in commas:
            self._check(ng, r[1], run(lambda: KanjiNumbers.with_commas(int(r[0]))), "commas %s" % r[0])
        self.assertGreater(len(rows), 30)
        self.assertGreater(len(commas), 10)
        self.assertEqual([], ng, "\n".join(ng))

    def test_その他(self):
        with self.assertRaises(HikariKitMoneyError):
            Rounding.of_code(4)
        with self.assertRaises(HikariKitMoneyError):
            Tax.round(1, 0, Rounding.DOWN)
        self.assertEqual(-2, Tax.round(-3, 2, Rounding.HALF_UP))
        # Python の int は多倍長なので、Java 版で桁あふれを避けている大きな数もそのまま計算できる
        self.assertEqual((2 ** 63 - 1) // 2 + 1, Tax.round(2 ** 63 - 1, 2, Rounding.HALF_UP))


if __name__ == "__main__":
    unittest.main()
