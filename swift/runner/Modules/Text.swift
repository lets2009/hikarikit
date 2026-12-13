#if HAS_TEXT
import HikariKit

func textErrorCode(_ e: Error) -> (String, String)? {
    if let x = e as? HikariKitTextError { return ("!INVALID@\(x.index)", "\(x)") }
    return nil
}

func textFunctions() -> [String: Entry] {
    [
        "text.kana.to_hankaku": entry("string int", "string") { a in .string(Kana.toHankaku(try a.string(0), flags: try a.int(1))) },
        "text.kana.to_zenkaku": entry("string int", "string") { a in .string(Kana.toZenkaku(try a.string(0), flags: try a.int(1))) },
        "text.kana.hiragana_to_katakana": entry("string", "string") { a in .string(Kana.hiraganaToKatakana(try a.string(0))) },
        "text.kana.katakana_to_hiragana": entry("string", "string") { a in .string(Kana.katakanaToHiragana(try a.string(0))) },
        "text.zengin.to_zengin": entry("string bool", "string") { a in .string(try Zengin.toZengin(try a.string(0), ext: try a.bool(1))) },
        "text.zengin.to_zengin_bytes": entry("string bool", "bytes") { a in .bytes(try Zengin.toZenginBytes(try a.string(0), ext: try a.bool(1))) },
        "text.zengin.account_name": entry("string bool", "string") { a in .string(try Zengin.accountName(try a.string(0), ext: try a.bool(1))) },
        "text.cp932.find_non_cp932": entry("string", "int") { a in .int(Cp932.findNonCp932(try a.string(0))) },
        "text.cp932.is_cp932": entry("string", "bool") { a in .bool(Cp932.isCp932(try a.string(0))) },
        "text.cp932.to_cp932_safe": entry("string", "string") { a in .string(Cp932.toCp932Safe(try a.string(0))) },
    ]
}
#endif
