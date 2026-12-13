#if HAS_NAYOSE
import HikariKit

func nayoseErrorCode(_ e: Error) -> (String, String)? {
    if e is HikariKitNayoseError { return ("!INVALID", "\(e)") }
    return nil
}

func nayoseFunctions() -> [String: Entry] {
    [
        "nayose.nayose.normalize_text": entry("string int", "string") { a in .string(try Nayose.normalizeText(try a.string(0), flags: try a.int(1))) },
        "nayose.nayose.normalize_company": entry("string int enum", "string") { a in
            .string(try Nayose.normalizeCompany(try a.string(0), flags: try a.int(1), corpMode: try a.int(2)))
        },
        "nayose.nayose.company_parts": entry("string", "table") { a in
            let p = Nayose.companyParts(try a.string(0))
            return .table([["\(p.type)", "\(p.position)", p.body]])
        },
        "nayose.nayose.normalize_person": entry("string int", "string") { a in .string(try Nayose.normalizePerson(try a.string(0), flags: try a.int(1))) },
        "nayose.nayose.normalize_kana": entry("string int", "string") { a in .string(try Nayose.normalizeKana(try a.string(0), flags: try a.int(1))) },
        "nayose.nayose.normalize_address": entry("string int", "string") { a in .string(try Nayose.normalizeAddress(try a.string(0), flags: try a.int(1))) },
        "nayose.nayose.standard_kanji": entry("string", "string") { a in .string(Nayose.standardKanji(try a.string(0))) },
    ]
}
#endif
