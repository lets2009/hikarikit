#if HAS_BIZCORE
import HikariKit

// 拡充の新しいモジュール（docs/porting-guide-4.md）の実行役の共通部分: エラーの表記・引数の取り出し・関数の表の書き方。

/// 拡充の新しいモジュールのエラー（BizError）と、日付の部品（dates_calc）のエラーを `!種類@場所` にする
func bizErrorCode(_ e: Error) -> (String, String)? {
    if let x = e as? BizError { return (x.code, x.message) }
#if HAS_DATES
    if let x = e as? HikariKitDateError { return ("!" + x.kind.rawValue, x.message) }
#endif
#if HAS_DATESCALENDAR
    if let x = e as? HikariKitCalendarError { return ("!" + x.kind.rawValue + (x.location.map { "@" + $0 } ?? ""), x.message) }
#endif
    return nil
}

/// 拡充の新しいモジュールの関数の表の 1 行: long の引数の −2^63 は !INVALID（docs/boundary-rules.md §3.1）
func entryX(_ types: String, _ ret: String, _ fn: @escaping (Args) throws -> RValue) -> Entry {
    var e = entry(types, ret, fn)
    e.longMinInvalid = true
    return e
}

#if HAS_DATES
/// 日付（JP Hikari Kit の日付 → 実行役の日付）
func bzDate(_ d: CalendarDate) -> RValue { .date(RDate(year: d.year, month: d.month, day: d.day)) }
#endif

extension Args {
    /// string
    func s(_ n: Int) throws -> String { try string(n) }
    /// int・long・enum
    func i(_ n: Int) throws -> Int { try int(n) }
    /// bool
    func b(_ n: Int) throws -> Bool { try bool(n) }
#if HAS_DATES
    /// date（実行役が存在を確かめた日付）
    func d(_ n: Int) throws -> CalendarDate {
        let x = try date(n)
        return try CalendarDate(year: x.year, month: x.month, day: x.day)
    }
#endif
    /// table
    func t(_ n: Int) throws -> [[String]] { try table(n) }
    /// bytes
    func by(_ n: Int) throws -> [UInt8] { try bytes(n) }

    private func items(_ n: Int) throws -> [RValue] {
        guard n < values.count, let x = values[n], case .list(let xs) = x else {
            throw ProtocolError("\(n + 1) 番目の引数はリストではありません")
        }
        return xs
    }

    /// list:string
    func ls(_ n: Int) throws -> [String] {
        try items(n).map {
            if case .string(let s) = $0 { return s }
            throw ProtocolError("リストの要素が文字列ではありません")
        }
    }

    /// list:int・list:long
    func li(_ n: Int) throws -> [Int] {
        try items(n).map {
            if case .int(let v) = $0 { return v }
            throw ProtocolError("リストの要素が整数ではありません")
        }
    }

#if HAS_DATES
    /// list:date
    func ld(_ n: Int) throws -> [CalendarDate] {
        try items(n).map {
            if case .date(let x) = $0 { return try CalendarDate(year: x.year, month: x.month, day: x.day) }
            throw ProtocolError("リストの要素が日付ではありません")
        }
    }
#endif
}
#endif
