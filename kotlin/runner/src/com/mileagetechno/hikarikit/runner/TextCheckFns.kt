package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.textcheck.Clean
import com.mileagetechno.hikarikit.textcheck.Kind

/** text_check モジュール（hikarikit.textcheck）の関数。エラーの表記は bizcore（BizcoreFns）が受け持つ。 */
object TextCheckFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("text_check.kind.is_zenkaku_kana", "string int", "bool") { a -> Kind.isZenkakuKana(argS(a, 0), argI(a, 1)) }
        r.add("text_check.kind.is_hankaku_kana", "string int", "bool") { a -> Kind.isHankakuKana(argS(a, 0), argI(a, 1)) }
        r.add("text_check.kind.is_hiragana", "string int", "bool") { a -> Kind.isHiragana(argS(a, 0), argI(a, 1)) }
        r.add("text_check.kind.is_alnum", "string enum", "bool") { a -> Kind.isAlnum(argS(a, 0), argI(a, 1)) }
        r.add("text_check.kind.is_digits", "string enum", "bool") { a -> Kind.isDigits(argS(a, 0), argI(a, 1)) }
        r.add("text_check.kind.find_platform_dependent", "string", "long") { a -> Kind.findPlatformDependent(argS(a, 0)) }
        r.add("text_check.kind.jis_level", "string", "int") { a -> Kind.jisLevel(argS(a, 0)) }
        r.add("text_check.kind.is_jis_x0208", "string int bool", "bool") { a -> Kind.isJisX0208(argS(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("text_check.kind.find_nonbmp", "string", "long") { a -> Kind.findNonbmp(argS(a, 0)) }
        r.add("text_check.kind.count_nonbmp", "string", "long") { a -> Kind.countNonbmp(argS(a, 0)) }
        r.add("text_check.kind.find_control", "string int", "long") { a -> Kind.findControl(argS(a, 0), argI(a, 1)) }
        r.add("text_check.kind.is_postal_code", "string enum", "bool") { a -> Kind.isPostalCode(argS(a, 0), argI(a, 1)) }
        r.add("text_check.kind.format_postal_code", "string bool", "string") { a -> Kind.formatPostalCode(argS(a, 0), argB(a, 1)) }
        r.add("text_check.kind.is_email", "string bool", "bool") { a -> Kind.isEmail(argS(a, 0), argB(a, 1)) }
        r.add("text_check.kind.is_kana_name", "string enum enum", "bool") { a -> Kind.isKanaName(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("text_check.clean.trim", "string enum enum", "string") { a -> Clean.trim(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("text_check.clean.squeeze_spaces", "string enum enum", "string") { a -> Clean.squeezeSpaces(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("text_check.clean.normalize_newline", "string enum", "string") { a -> Clean.normalizeNewline(argS(a, 0), argI(a, 1)) }
        r.add("text_check.clean.has_bom", "string", "bool") { a -> Clean.hasBom(argS(a, 0)) }
        r.add("text_check.clean.strip_bom", "string", "string") { a -> Clean.stripBom(argS(a, 0)) }
        r.add("text_check.clean.add_bom", "string", "string") { a -> Clean.addBom(argS(a, 0)) }
        r.add("text_check.clean.remove_control", "string int", "string") { a -> Clean.removeControl(argS(a, 0), argI(a, 1)) }
    }
}
