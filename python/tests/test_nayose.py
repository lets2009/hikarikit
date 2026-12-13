"""名寄せモジュールのテスト（全言語共通の正解表 nayose_*.tsv で全件照合）。"""

import unittest

from hikarikit.nayose import CompanyParts, Nayose, HikariKitNayoseError

from .vectors import read


def rows(name):
    return read(name, "\t", skip_empty=True)


def run(f):
    """成功なら結果の文字列、HikariKitNayoseError なら "!INVALID"。"""
    try:
        return f()
    except HikariKitNayoseError:
        return "!INVALID"


class NayoseVectorsTest(unittest.TestCase):
    def check(self, cases):
        """cases: (ラベル, 期待, 結果) の列。不一致を全部集めて報告する。"""
        ng = ["%s\n  期待=[%s]\n  結果=[%s]" % (label, exp, got) for label, exp, got in cases if exp != got]
        self.assertTrue(len(cases) > 0)
        self.assertEqual([], ng[:20], "%d 件の不一致" % len(ng))

    def test_定数(self):
        self.assertEqual(63, Nayose.STANDARD)
        self.assertEqual(255, Nayose.LOOSE)
        self.assertEqual(Nayose.WIDTH | Nayose.COMPAT | Nayose.KANJI | Nayose.SPACE | Nayose.CASE | Nayose.HYPHEN,
                         Nayose.STANDARD)
        self.assertEqual(Nayose.STANDARD | Nayose.SYMBOL | Nayose.KANA_LOOSE, Nayose.LOOSE)

    def test_テキストのそろえ(self):
        cases = []
        for f in ("nayose_text.tsv", "nayose_text_table.tsv"):
            for r in rows(f):
                cases.append(("%s [%s] flags=%s" % (f, r[0], r[1]), r[2],
                              run(lambda: Nayose.normalize_text(r[0], int(r[1])))))
        self.check(cases)

    def test_標準の漢字(self):
        self.check([("kanji [%s]" % r[0], r[1], Nayose.standard_kanji(r[0])) for r in rows("nayose_kanji.tsv")])

    def test_会社名(self):
        self.check([("company [%s] flags=%s mode=%s" % (r[0], r[1], r[2]), r[3],
                     run(lambda: Nayose.normalize_company(r[0], int(r[1]), int(r[2]))))
                    for r in rows("nayose_company.tsv")])

    def test_法人格の分解(self):
        cases = []
        for r in rows("nayose_company_parts.tsv"):
            p = Nayose.company_parts(r[0])
            cases.append(("parts [%s]" % r[0], "\t".join(r[1:4]), "%d\t%d\t%s" % (p.type, p.position, p.body)))
        self.check(cases)

    def test_氏名(self):
        self.check([("person [%s] flags=%s" % (r[0], r[1]), r[2], run(lambda: Nayose.normalize_person(r[0], int(r[1]))))
                    for r in rows("nayose_person.tsv")])

    def test_読みのカナ(self):
        self.check([("kana [%s] flags=%s" % (r[0], r[1]), r[2], run(lambda: Nayose.normalize_kana(r[0], int(r[1]))))
                    for r in rows("nayose_kana.tsv")])

    def test_住所(self):
        self.check([("address [%s] flags=%s" % (r[0], r[1]), r[2], run(lambda: Nayose.normalize_address(r[0], int(r[1]))))
                    for r in rows("nayose_address.tsv")])

    def test_範囲外はエラー(self):
        for f in (lambda: Nayose.normalize_text("a", -1), lambda: Nayose.normalize_text("a", 256),
                  lambda: Nayose.normalize_company("a", 0, 3), lambda: Nayose.normalize_company("a", 0, -1),
                  lambda: Nayose.normalize_person("a", 256), lambda: Nayose.normalize_kana("a", -1),
                  lambda: Nayose.normalize_address("a", 256)):
            with self.assertRaises(HikariKitNayoseError):
                f()
        self.assertTrue(issubclass(HikariKitNayoseError, ValueError))
        self.assertEqual("", Nayose.normalize_text("", 255))

    def test_タブと改行も空白として取り除く(self):
        self.assertEqual("山田太郎花子", Nayose.normalize_text("山田\t太郎\n花子", Nayose.SPACE))
        self.assertEqual("山田 太郎", Nayose.normalize_person("\t山田 太郎\r\n", 0))

    def test_法人格の結果(self):
        p = Nayose.company_parts("株式会社サンプル")
        self.assertEqual((1, CompanyParts.POSITION_FRONT, "サンプル"), tuple(p))
        self.assertEqual(p, Nayose.company_parts("（株）サンプル"))

    def test_4バイト文字は1文字(self):
        self.assertEqual("吉田", Nayose.standard_kanji("𠮷田"))
        self.assertEqual("ABC", Nayose.normalize_text("ａｂｃ", Nayose.WIDTH | Nayose.CASE))
