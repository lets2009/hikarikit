import unittest

from hikarikit.text_check import Clean, Kind

from .vectors import check_wire

TABLES = ["text_check_kind.tsv", "text_check_clean.tsv"]

#: python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
FNS = {
        "text_check.kind.is_zenkaku_kana": ("string int", "bool", lambda a, b: Kind.is_zenkaku_kana(a, b)),
        "text_check.kind.is_hankaku_kana": ("string int", "bool", lambda a, b: Kind.is_hankaku_kana(a, b)),
        "text_check.kind.is_hiragana": ("string int", "bool", lambda a, b: Kind.is_hiragana(a, b)),
        "text_check.kind.is_alnum": ("string enum", "bool", lambda a, b: Kind.is_alnum(a, b)),
        "text_check.kind.is_digits": ("string enum", "bool", lambda a, b: Kind.is_digits(a, b)),
        "text_check.kind.find_platform_dependent": ("string", "long", lambda a: Kind.find_platform_dependent(a)),
        "text_check.kind.jis_level": ("string", "int", lambda a: Kind.jis_level(a)),
        "text_check.kind.is_jis_x0208": ("string int bool", "bool", lambda a, b, c: Kind.is_jis_x0208(a, b, c)),
        "text_check.kind.find_nonbmp": ("string", "long", lambda a: Kind.find_nonbmp(a)),
        "text_check.kind.count_nonbmp": ("string", "long", lambda a: Kind.count_nonbmp(a)),
        "text_check.kind.find_control": ("string int", "long", lambda a, b: Kind.find_control(a, b)),
        "text_check.kind.is_postal_code": ("string enum", "bool", lambda a, b: Kind.is_postal_code(a, b)),
        "text_check.kind.format_postal_code": ("string bool", "string", lambda a, b: Kind.format_postal_code(a, b)),
        "text_check.kind.is_email": ("string bool", "bool", lambda a, b: Kind.is_email(a, b)),
        "text_check.kind.is_kana_name": ("string enum enum", "bool", lambda a, b, c: Kind.is_kana_name(a, b, c)),
        "text_check.clean.trim": ("string enum enum", "string", lambda a, b, c: Clean.trim(a, b, c)),
        "text_check.clean.squeeze_spaces": ("string enum enum", "string", lambda a, b, c: Clean.squeeze_spaces(a, b, c)),
        "text_check.clean.normalize_newline": ("string enum", "string", lambda a, b: Clean.normalize_newline(a, b)),
        "text_check.clean.has_bom": ("string", "bool", lambda a: Clean.has_bom(a)),
        "text_check.clean.strip_bom": ("string", "string", lambda a: Clean.strip_bom(a)),
        "text_check.clean.add_bom": ("string", "string", lambda a: Clean.add_bom(a)),
        "text_check.clean.remove_control": ("string int", "string", lambda a, b: Clean.remove_control(a, b)),
}


class TextCheckVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(22, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 500)

    def test_API_の例(self):
        self.assertTrue(Kind.is_zenkaku_kana("カタカナー", 0))
        self.assertEqual(3, Kind.find_platform_dependent("abc㈱"))
        self.assertEqual(2, Kind.jis_level("亜"))
        self.assertEqual("123-4567", Kind.format_postal_code("1234567", True))
        self.assertEqual("a b", Clean.trim("　a b ", 0, 0))
