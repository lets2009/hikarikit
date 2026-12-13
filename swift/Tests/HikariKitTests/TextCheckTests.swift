import XCTest
@testable import HikariKit

// 正解表（text_check_clean.tsv, text_check_kind.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/TextCheck.swift と同じ表（生成）。
final class TextCheckTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waTextCheckFunctions(), ["text_check_clean.tsv", "text_check_kind.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// TextCheck の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waTextCheckFunctions() -> [String: WAEntry] {
    return [
        "text_check.kind.is_zenkaku_kana": waEntryX("string int", "bool") { a in .bool(try TextCheckKind.isZenkakuKana(a.s(0), a.i(1))) },
        "text_check.kind.is_hankaku_kana": waEntryX("string int", "bool") { a in .bool(try TextCheckKind.isHankakuKana(a.s(0), a.i(1))) },
        "text_check.kind.is_hiragana": waEntryX("string int", "bool") { a in .bool(try TextCheckKind.isHiragana(a.s(0), a.i(1))) },
        "text_check.kind.is_alnum": waEntryX("string enum", "bool") { a in .bool(try TextCheckKind.isAlnum(a.s(0), a.i(1))) },
        "text_check.kind.is_digits": waEntryX("string enum", "bool") { a in .bool(try TextCheckKind.isDigits(a.s(0), a.i(1))) },
        "text_check.kind.find_platform_dependent": waEntryX("string", "long") { a in .int(try TextCheckKind.findPlatformDependent(a.s(0))) },
        "text_check.kind.jis_level": waEntryX("string", "int") { a in .int(try TextCheckKind.jisLevel(a.s(0))) },
        "text_check.kind.is_jis_x0208": waEntryX("string int bool", "bool") { a in .bool(try TextCheckKind.isJisX0208(a.s(0), a.i(1), a.b(2))) },
        "text_check.kind.find_nonbmp": waEntryX("string", "long") { a in .int(try TextCheckKind.findNonbmp(a.s(0))) },
        "text_check.kind.count_nonbmp": waEntryX("string", "long") { a in .int(try TextCheckKind.countNonbmp(a.s(0))) },
        "text_check.kind.find_control": waEntryX("string int", "long") { a in .int(try TextCheckKind.findControl(a.s(0), a.i(1))) },
        "text_check.kind.is_postal_code": waEntryX("string enum", "bool") { a in .bool(try TextCheckKind.isPostalCode(a.s(0), a.i(1))) },
        "text_check.kind.format_postal_code": waEntryX("string bool", "string") { a in .string(try TextCheckKind.formatPostalCode(a.s(0), a.b(1))) },
        "text_check.kind.is_email": waEntryX("string bool", "bool") { a in .bool(try TextCheckKind.isEmail(a.s(0), a.b(1))) },
        "text_check.kind.is_kana_name": waEntryX("string enum enum", "bool") { a in .bool(try TextCheckKind.isKanaName(a.s(0), a.i(1), a.i(2))) },
        "text_check.clean.trim": waEntryX("string enum enum", "string") { a in .string(try TextCheckClean.trim(a.s(0), a.i(1), a.i(2))) },
        "text_check.clean.squeeze_spaces": waEntryX("string enum enum", "string") { a in .string(try TextCheckClean.squeezeSpaces(a.s(0), a.i(1), a.i(2))) },
        "text_check.clean.normalize_newline": waEntryX("string enum", "string") { a in .string(try TextCheckClean.normalizeNewline(a.s(0), a.i(1))) },
        "text_check.clean.has_bom": waEntryX("string", "bool") { a in .bool(try TextCheckClean.hasBom(a.s(0))) },
        "text_check.clean.strip_bom": waEntryX("string", "string") { a in .string(try TextCheckClean.stripBom(a.s(0))) },
        "text_check.clean.add_bom": waEntryX("string", "string") { a in .string(try TextCheckClean.addBom(a.s(0))) },
        "text_check.clean.remove_control": waEntryX("string int", "string") { a in .string(try TextCheckClean.removeControl(a.s(0), a.i(1))) },
    ]
}
