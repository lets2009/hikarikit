"""番号モジュールのテスト（全言語共通の正解表 number_*.tsv・code_*.tsv で全件照合）。"""

import unittest

from hikarikit.number import CheckDigits, PhoneNumbers, PublicCodes, HikariKitNumberError

from .vectors import read_tsv


def run(f):
    """成功なら結果の文字列、HikariKitNumberError なら "!INVALID"。"""
    try:
        return str(f())
    except HikariKitNumberError:
        return "!INVALID"


def b(v):
    return "1" if v else "0"


def valid(kind, s):
    return {
        "mynumber": CheckDigits.is_valid_my_number,
        "corporate": CheckDigits.is_valid_corporate_number,
        "invoice": CheckDigits.is_valid_invoice_number,
        "gtin": CheckDigits.is_valid_gtin,
        "luhn": CheckDigits.is_valid_luhn,
    }[kind](s)


def check(kind, body):
    f = {
        "mynumber": CheckDigits.my_number_check_digit,
        "corporate": CheckDigits.corporate_number_check_digit,
        "gtin": CheckDigits.gtin_check_digit,
        "luhn": CheckDigits.luhn_check_digit,
    }[kind]
    return run(lambda: f(body))


class NumberVectorsTest(unittest.TestCase):
    def test_番号の検査(self):
        ng = []
        rows = read_tsv("number_valid.tsv")
        for r in rows:
            got = b(valid(r[0], r[1]))
            if got != r[2]:
                ng.append("%s [%s] 期待=%s 結果=%s" % (r[0], r[1], r[2], got))
        self.assertGreater(len(rows), 50)
        self.assertEqual([], ng, "\n".join(ng))

    def test_検査用数字の計算(self):
        ng = []
        rows = read_tsv("number_check.tsv")
        for r in rows:
            got = check(r[0], r[1])
            if got != r[2]:
                ng.append("%s [%s] 期待=%s 結果=%s" % (r[0], r[1], r[2], got))
        self.assertGreater(len(rows), 15)
        self.assertEqual([], ng, "\n".join(ng))

    def test_正規化(self):
        ng = []
        for r in read_tsv("number_normalize.tsv"):
            got = CheckDigits.normalize(r[0])
            if got != r[1]:
                ng.append("[%s] 期待=%s 結果=%s" % (r[0], r[1], got))
        self.assertEqual([], ng, "\n".join(ng))

    def test_電話番号(self):
        ng = []
        n = 0
        for r in read_tsv("number_phone.tsv"):
            got = run(lambda: PhoneNumbers.format_phone(r[0]))
            if got != r[1]:
                ng.append("[%s] 期待=%s 結果=%s" % (r[0], r[1], got))
            if PhoneNumbers.is_valid_phone(r[0]) == r[1].startswith("!"):
                ng.append("is_valid_phone [%s]" % r[0])
            n += 1
        self.assertGreater(n, 400)
        self.assertEqual([], ng, "\n".join(ng))

    def test_郵便番号(self):
        ng = []
        for r in read_tsv("number_postal.tsv"):
            got = run(lambda: PhoneNumbers.format_postal_code(r[0]))
            if got != r[1]:
                ng.append("[%s] 期待=%s 結果=%s" % (r[0], r[1], got))
        self.assertEqual([], ng, "\n".join(ng))

    def test_Noneは偽(self):
        self.assertFalse(CheckDigits.is_valid_my_number(None))
        self.assertFalse(CheckDigits.is_valid_corporate_number(None))
        self.assertFalse(CheckDigits.is_valid_invoice_number(None))
        self.assertFalse(CheckDigits.is_valid_gtin(None))
        self.assertFalse(CheckDigits.is_valid_luhn(None))
        self.assertIsNone(CheckDigits.normalize(None))
        self.assertFalse(PhoneNumbers.is_valid_phone(None))
        self.assertTrue(CheckDigits.is_valid_invoice_number(CheckDigits.normalize("Ｔ７０００－０１２０－５０００２")))


class PublicCodesTest(unittest.TestCase):
    def check(self, ng, expect, got, label):
        if expect != got:
            ng.append("%s 期待=%s 結果=%s" % (label, expect, got))

    def test_地方公共団体コード(self):
        ng = []
        rows = read_tsv("code_lg.tsv")
        for r in rows:
            self.check(ng, r[1], b(PublicCodes.is_valid_local_government_code(r[0])), "lg [%s]" % r[0])
        for r in read_tsv("code_lg_check.tsv"):
            self.check(ng, r[1], run(lambda: PublicCodes.local_government_code_check_digit(r[0])),
                       "lg cd [%s]" % r[0])
        self.assertGreater(len(rows), 1900)
        self.assertEqual([], ng, "\n".join(ng))

    def test_学校コード(self):
        ng = []
        for r in read_tsv("code_school.tsv"):
            self.check(ng, r[1], b(PublicCodes.is_valid_school_code(r[0])), "school strict [%s]" % r[0])
            self.check(ng, r[2], b(PublicCodes.is_valid_school_code(r[0], True)), "school lenient [%s]" % r[0])
        for r in read_tsv("code_school_check.tsv"):
            self.check(ng, r[1], run(lambda: PublicCodes.school_code_check_digit(r[0])), "school cd [%s]" % r[0])
        self.assertEqual([], ng, "\n".join(ng))

    def test_保険者番号と都道府県(self):
        ng = []
        for r in read_tsv("code_insurer.tsv"):
            self.check(ng, r[1], b(PublicCodes.is_valid_insurer_number(r[0])), "insurer [%s]" % r[0])
        for r in read_tsv("code_prefecture.tsv"):
            got = PublicCodes.prefecture_name(r[0])
            self.check(ng, r[1], "!INVALID" if got is None else got, "pref [%s]" % r[0])
        self.check(ng, "!INVALID", run(lambda: PublicCodes.insurer_number_check_digit("011300")), "insurer cd 6")
        self.check(ng, "2", run(lambda: PublicCodes.insurer_number_check_digit("0113001")), "insurer cd")
        self.assertEqual([], ng, "\n".join(ng))


if __name__ == "__main__":
    unittest.main()
