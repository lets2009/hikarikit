package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.textcheck.Clean;
import com.mileagetechno.hikarikit.textcheck.Kind;

/** text_check モジュール（hikarikit.textcheck）の関数。 */
public final class TextCheckFns {
    private TextCheckFns() {
    }

    public static void register(Reg r) {
        r.add("text_check.kind.is_zenkaku_kana", "string int", "bool", a -> Kind.isZenkakuKana(s(a, 0), i(a, 1)));
        r.add("text_check.kind.is_hankaku_kana", "string int", "bool", a -> Kind.isHankakuKana(s(a, 0), i(a, 1)));
        r.add("text_check.kind.is_hiragana", "string int", "bool", a -> Kind.isHiragana(s(a, 0), i(a, 1)));
        r.add("text_check.kind.is_alnum", "string enum", "bool", a -> Kind.isAlnum(s(a, 0), i(a, 1)));
        r.add("text_check.kind.is_digits", "string enum", "bool", a -> Kind.isDigits(s(a, 0), i(a, 1)));
        r.add("text_check.kind.find_platform_dependent", "string", "long", a -> Kind.findPlatformDependent(s(a, 0)));
        r.add("text_check.kind.jis_level", "string", "int", a -> Kind.jisLevel(s(a, 0)));
        r.add("text_check.kind.is_jis_x0208", "string int bool", "bool", a -> Kind.isJisX0208(s(a, 0), i(a, 1), b(a, 2)));
        r.add("text_check.kind.find_nonbmp", "string", "long", a -> Kind.findNonbmp(s(a, 0)));
        r.add("text_check.kind.count_nonbmp", "string", "long", a -> Kind.countNonbmp(s(a, 0)));
        r.add("text_check.kind.find_control", "string int", "long", a -> Kind.findControl(s(a, 0), i(a, 1)));
        r.add("text_check.kind.is_postal_code", "string enum", "bool", a -> Kind.isPostalCode(s(a, 0), i(a, 1)));
        r.add("text_check.kind.format_postal_code", "string bool", "string", a -> Kind.formatPostalCode(s(a, 0), b(a, 1)));
        r.add("text_check.kind.is_email", "string bool", "bool", a -> Kind.isEmail(s(a, 0), b(a, 1)));
        r.add("text_check.kind.is_kana_name", "string enum enum", "bool", a -> Kind.isKanaName(s(a, 0), i(a, 1), i(a, 2)));
        r.add("text_check.clean.trim", "string enum enum", "string", a -> Clean.trim(s(a, 0), i(a, 1), i(a, 2)));
        r.add("text_check.clean.squeeze_spaces", "string enum enum", "string",
                a -> Clean.squeezeSpaces(s(a, 0), i(a, 1), i(a, 2)));
        r.add("text_check.clean.normalize_newline", "string enum", "string", a -> Clean.normalizeNewline(s(a, 0), i(a, 1)));
        r.add("text_check.clean.has_bom", "string", "bool", a -> Clean.hasBom(s(a, 0)));
        r.add("text_check.clean.strip_bom", "string", "string", a -> Clean.stripBom(s(a, 0)));
        r.add("text_check.clean.add_bom", "string", "string", a -> Clean.addBom(s(a, 0)));
        r.add("text_check.clean.remove_control", "string int", "string", a -> Clean.removeControl(s(a, 0), i(a, 1)));
    }
}
