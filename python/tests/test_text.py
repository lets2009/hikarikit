"""文字モジュールのテスト（全言語共通の正解表 text_*.tsv で全件照合）。"""

import unittest

from hikarikit.text import Cp932, Kana, HikariKitTextError, Zengin

from .vectors import read_tsv


def run(f):
    """成功なら結果、HikariKitTextError なら "!INVALID@位置"。"""
    try:
        return f()
    except HikariKitTextError as e:
        return "!INVALID@%d" % e.index


def hex_of(b):
    return "".join("%02X" % x for x in b)


class TextVectorsTest(unittest.TestCase):
    def check(self, ng, expect, got, label):
        if expect != got:
            ng.append("%s\n  期待=[%s]\n  結果=[%s]" % (label, expect, got))

    def test_全角から半角(self):
        ng = []
        rows = read_tsv("text_hankaku.tsv")
        for r in rows:
            self.check(ng, r[2], Kana.to_hankaku(r[0], int(r[1])), "hankaku [%s] flags=%s" % (r[0], r[1]))
        self.assertGreater(len(rows), 10)
        self.assertEqual([], ng, "\n".join(ng))

    def test_半角から全角(self):
        ng = []
        rows = read_tsv("text_zenkaku.tsv")
        for r in rows:
            self.check(ng, r[2], Kana.to_zenkaku(r[0], int(r[1])), "zenkaku [%s] flags=%s" % (r[0], r[1]))
        self.assertGreater(len(rows), 10)
        self.assertEqual([], ng, "\n".join(ng))

    def test_ひらがなとカタカナ(self):
        ng = []
        for r in read_tsv("text_kana.tsv"):
            self.check(ng, r[1], Kana.hiragana_to_katakana(r[0]), "hira→kata [%s]" % r[0])
            self.check(ng, r[2], Kana.katakana_to_hiragana(r[0]), "kata→hira [%s]" % r[0])
        self.assertEqual([], ng, "\n".join(ng))

    def test_全銀カナ(self):
        ng = []
        rows = read_tsv("text_zengin.tsv")
        for r in rows:
            ext = r[1] == "1"
            self.check(ng, r[2], run(lambda: Zengin.to_zengin(r[0], ext)), "zengin [%s] ext=%s" % (r[0], r[1]))
            self.check(ng, r[3], run(lambda: hex_of(Zengin.to_zengin_bytes(r[0], ext))),
                       "zenginBytes [%s]" % r[0])
        self.assertGreater(len(rows), 20)
        self.assertEqual([], ng, "\n".join(ng))

    def test_口座名義の略語(self):
        ng = []
        rows = read_tsv("text_zengin_name.tsv")
        for r in rows:
            ext = r[1] == "1"
            self.check(ng, r[2], run(lambda: Zengin.account_name(r[0], ext)),
                       "accountName [%s] ext=%s" % (r[0], r[1]))
        self.assertGreater(len(rows), 20)
        self.assertEqual([], ng, "\n".join(ng))

    def test_CP932(self):
        ng = []
        rows = read_tsv("text_cp932.tsv")
        for r in rows:
            self.check(ng, r[1], str(Cp932.find_non_cp932(r[0])), "find [%s]" % r[0])
            self.check(ng, r[2], Cp932.to_cp932_safe(r[0]), "safe [%s]" % r[0])
            self.check(ng, r[3], str(Cp932.find_non_cp932(Cp932.to_cp932_safe(r[0]))), "safe→find [%s]" % r[0])
            self.check(ng, str(r[1] == "-1"), str(Cp932.is_cp932(r[0])), "is [%s]" % r[0])
        self.assertGreater(len(rows), 15)
        self.assertEqual([], ng, "\n".join(ng))

    def test_CP932の表はPythonのcp932と一致する(self):
        # Python の cp932 で「変換して読み戻して同じ」になる BMP の文字と、表が全部一致するか。
        # Python の cp932 だけ、Java の MS932 や Windows と違って次の 5 文字を 1 バイト（0x80・0xFD〜0xFF）に
        # 割り当てている。表は Java・Windows のとおり「表せない」とするので、この 5 文字だけは除く。
        python_only = {0x0080, 0xF8F0, 0xF8F1, 0xF8F2, 0xF8F3}
        ng = []
        for c in range(0x10000):
            if 0xD800 <= c <= 0xDFFF:
                self.assertFalse(Cp932.is_cp932_char(c))
                continue
            if c in python_only:
                self.assertFalse(Cp932.is_cp932_char(c))
                continue
            s = chr(c)
            try:
                round_trip = s.encode("cp932").decode("cp932") == s
            except (UnicodeEncodeError, UnicodeDecodeError):
                round_trip = False
            if round_trip != Cp932.is_cp932_char(c):
                ng.append("U+%04X 表=%s cp932=%s" % (c, Cp932.is_cp932_char(c), round_trip))
        self.assertEqual([], ng[:30], "%d 件\n%s" % (len(ng), "\n".join(ng[:30])))

    def test_その他(self):
        # タブは TSV に書けないのでここで
        with self.assertRaises(HikariKitTextError) as cm:
            Zengin.to_zengin("ﾔﾏﾀﾞ \tﾀﾛｳ", False)
        self.assertEqual(5, cm.exception.index)
        # サロゲートペア相当の文字（Python では 1 文字）を壊さない・位置はコードポイントで数える
        self.assertEqual("𠮷ABC", Kana.to_hankaku("𠮷ＡＢＣ", Kana.ALL))
        with self.assertRaises(HikariKitTextError) as cm:
            Zengin.to_zengin("ヤマ𠮷", False)
        self.assertEqual(2, cm.exception.index)
        self.assertEqual(2, Cp932.find_non_cp932("あい𠮷う"))
        # 略語表
        self.assertEqual("ｶ", Zengin.find_abbreviation("株式会社").kana)
        self.assertIs(Zengin.Category.BUSINESS, Zengin.find_abbreviation("生命保険").category)
        self.assertIsNone(Zengin.find_abbreviation("株式"))
        self.assertEqual(64, len(Zengin.abbreviations()))
        # 全銀の結果は必ず cp932 の 1 バイト文字
        b = Zengin.to_zengin_bytes("ヤマダ￥タロウ", True)
        self.assertEqual(b, b.decode("cp932").encode("cp932"))
        self.assertIsInstance(b, bytes)
        self.assertEqual("", Kana.to_zenkaku("", Kana.ALL))


if __name__ == "__main__":
    unittest.main()
