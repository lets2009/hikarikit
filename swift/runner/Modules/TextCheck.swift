#if HAS_TEXTCHECK
import HikariKit

// TextCheck の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func textCheckFunctions() -> [String: Entry] {
    return [
        "text_check.kind.is_zenkaku_kana": entryX("string int", "bool") { a in .bool(try TextCheckKind.isZenkakuKana(a.s(0), a.i(1))) },
        "text_check.kind.is_hankaku_kana": entryX("string int", "bool") { a in .bool(try TextCheckKind.isHankakuKana(a.s(0), a.i(1))) },
        "text_check.kind.is_hiragana": entryX("string int", "bool") { a in .bool(try TextCheckKind.isHiragana(a.s(0), a.i(1))) },
        "text_check.kind.is_alnum": entryX("string enum", "bool") { a in .bool(try TextCheckKind.isAlnum(a.s(0), a.i(1))) },
        "text_check.kind.is_digits": entryX("string enum", "bool") { a in .bool(try TextCheckKind.isDigits(a.s(0), a.i(1))) },
        "text_check.kind.find_platform_dependent": entryX("string", "long") { a in .int(try TextCheckKind.findPlatformDependent(a.s(0))) },
        "text_check.kind.jis_level": entryX("string", "int") { a in .int(try TextCheckKind.jisLevel(a.s(0))) },
        "text_check.kind.is_jis_x0208": entryX("string int bool", "bool") { a in .bool(try TextCheckKind.isJisX0208(a.s(0), a.i(1), a.b(2))) },
        "text_check.kind.find_nonbmp": entryX("string", "long") { a in .int(try TextCheckKind.findNonbmp(a.s(0))) },
        "text_check.kind.count_nonbmp": entryX("string", "long") { a in .int(try TextCheckKind.countNonbmp(a.s(0))) },
        "text_check.kind.find_control": entryX("string int", "long") { a in .int(try TextCheckKind.findControl(a.s(0), a.i(1))) },
        "text_check.kind.is_postal_code": entryX("string enum", "bool") { a in .bool(try TextCheckKind.isPostalCode(a.s(0), a.i(1))) },
        "text_check.kind.format_postal_code": entryX("string bool", "string") { a in .string(try TextCheckKind.formatPostalCode(a.s(0), a.b(1))) },
        "text_check.kind.is_email": entryX("string bool", "bool") { a in .bool(try TextCheckKind.isEmail(a.s(0), a.b(1))) },
        "text_check.kind.is_kana_name": entryX("string enum enum", "bool") { a in .bool(try TextCheckKind.isKanaName(a.s(0), a.i(1), a.i(2))) },
        "text_check.clean.trim": entryX("string enum enum", "string") { a in .string(try TextCheckClean.trim(a.s(0), a.i(1), a.i(2))) },
        "text_check.clean.squeeze_spaces": entryX("string enum enum", "string") { a in .string(try TextCheckClean.squeezeSpaces(a.s(0), a.i(1), a.i(2))) },
        "text_check.clean.normalize_newline": entryX("string enum", "string") { a in .string(try TextCheckClean.normalizeNewline(a.s(0), a.i(1))) },
        "text_check.clean.has_bom": entryX("string", "bool") { a in .bool(try TextCheckClean.hasBom(a.s(0))) },
        "text_check.clean.strip_bom": entryX("string", "string") { a in .string(try TextCheckClean.stripBom(a.s(0))) },
        "text_check.clean.add_bom": entryX("string", "string") { a in .string(try TextCheckClean.addBom(a.s(0))) },
        "text_check.clean.remove_control": entryX("string int", "string") { a in .string(try TextCheckClean.removeControl(a.s(0), a.i(1))) },
    ]
}
#endif
