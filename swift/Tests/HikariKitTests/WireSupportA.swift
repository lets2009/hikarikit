#if HAS_BIZCORE  // 拡充の新しいモジュール用。bizcore を書き出さない組み立てでは丸ごと外す
import Foundation
import XCTest
@testable import HikariKit

// 実行役の共通部分（runner/Core.swift と runner/Modules/Bizcore.swift）の写し。生成。拡充の新しいモジュールのテストが使う。
// JP Hikari Kit Swift 版の実行役（ランナー）の共通部分。取り決めは docs/runner-protocol.md。
// 値の読み書き・関数の表の型・エラーの表記。JP Hikari Kit のモジュールには依存しない（モジュールごとの部分は Modules/）。

let waRunnerVersion = "1.0.0"
let waNullText = "!NULL"

/// 取り決めの違反（引数の数・型の誤りなど）。`ERR !PROTOCOL` になる
struct WAProtocolError: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

/// 実行役が自分で返すエラー（表記 code は !INVALID など）
struct WARunnerError: Error {
    let code: String
    let message: String
    init(_ code: String, _ message: String = "") {
        self.code = code
        self.message = message
    }
}

/// 年月日（暦として存在することだけ確かめた値。JP Hikari Kit の日付型への変換は Modules/Dates.swift）
struct WARDate: Equatable {
    let year: Int
    let month: Int
    let day: Int

    var text: String {
        func pad(_ n: Int, _ w: Int) -> String {
            let s = String(n)
            return String(repeating: "0", count: max(0, w - s.count)) + s
        }
        return pad(year, 4) + "-" + pad(month, 2) + "-" + pad(day, 2)
    }
}

/// 受け渡す値
indirect enum WARValue {
    case null
    case int(Int)
    case string(String)
    case bool(Bool)
    case date(WARDate)
    case bytes([UInt8])
    case table([[String]])
    case list([WARValue])
}

/// 関数の引数（省略は nil）
struct WAArgs {
    let values: [WARValue?]

    private func v(_ i: Int) throws -> WARValue {
        guard i < values.count, let x = values[i] else {
            throw WAProtocolError("\(i + 1) 番目の引数は省略できません")
        }
        return x
    }

    func int(_ i: Int) throws -> Int {
        if case .int(let n) = try v(i) { return n }
        throw WAProtocolError("\(i + 1) 番目の引数は整数ではありません")
    }

    func optInt(_ i: Int) -> Int? {
        if i < values.count, let x = values[i], case .int(let n) = x { return n }
        return nil
    }

    func string(_ i: Int) throws -> String {
        if case .string(let s) = try v(i) { return s }
        throw WAProtocolError("\(i + 1) 番目の引数は文字列ではありません")
    }

    func bool(_ i: Int) throws -> Bool {
        if case .bool(let b) = try v(i) { return b }
        throw WAProtocolError("\(i + 1) 番目の引数は bool ではありません")
    }

    func date(_ i: Int) throws -> WARDate {
        if case .date(let d) = try v(i) { return d }
        throw WAProtocolError("\(i + 1) 番目の引数は日付ではありません")
    }

    func dates(_ i: Int) throws -> [WARDate] {
        guard case .list(let xs) = try v(i) else { throw WAProtocolError("\(i + 1) 番目の引数はリストではありません") }
        return try xs.map {
            if case .date(let d) = $0 { return d }
            throw WAProtocolError("リストの要素が日付ではありません")
        }
    }

    func bytes(_ i: Int) throws -> [UInt8] {
        if case .bytes(let b) = try v(i) { return b }
        throw WAProtocolError("\(i + 1) 番目の引数は bytes ではありません")
    }

    func table(_ i: Int) throws -> [[String]] {
        if case .table(let t) = try v(i) { return t }
        throw WAProtocolError("\(i + 1) 番目の引数は表ではありません")
    }
}

/// 関数の表の 1 行。types は引数の型（"date" "long" "list:date" など。末尾 ? は省略可）、ret は戻り値の型
struct WAEntry {
    let types: [String]
    let ret: String
    let fn: (WAArgs) throws -> WARValue
    /// 拡充の新しいモジュールの関数: long の引数の −2^63 は !INVALID（docs/boundary-rules.md §3.1。引数の読み取りの直後に判定）
    var longMinInvalid = false
}

/// 関数の表の書き方の補助: `waEntry("date enum", "string") { a in ... }`
func waEntry(_ types: String, _ ret: String, _ fn: @escaping (WAArgs) throws -> WARValue) -> WAEntry {
    WAEntry(types: types.split(separator: " ").map(String.init), ret: ret, fn: fn)
}

/// 番号から列挙の値を探す。無ければ !INVALID
func waEnumValue<T>(_ table: [(Int, T)], _ code: Int) throws -> T {
    for (k, v) in table where k == code { return v }
    throw WARunnerError("!INVALID", "列挙の番号が不正です: \(code)")
}

// ---------------------------------------------------------------------------
// 値の読み書き
// ---------------------------------------------------------------------------

private let bs: UInt8 = 0x5C  // 「\」。特別な文字はすべて ASCII なので、UTF-8 のバイトのまま処理してよい（複数バイトの文字には ASCII のバイトが現れない）

private func scalars(_ s: String) -> [Unicode.Scalar] { Array(s.unicodeScalars) }

private func makeString(_ xs: [Unicode.Scalar]) -> String {
    var v = String.UnicodeScalarView()
    v.append(contentsOf: xs)
    return String(v)
}

private func decodeText(_ b: [UInt8]) -> String { String(decoding: b, as: UTF8.self) }

/// 文字列の \t \n \r \\ をもどす（ほかの「\」はそのまま）
func waUnescapeText(_ s: String) -> String {
    let u = Array(s.utf8)
    if !u.contains(bs) { return s }
    var out: [UInt8] = []
    out.reserveCapacity(u.count)
    var i = 0
    while i < u.count {
        if u[i] == bs, i + 1 < u.count, u[i + 1] == 0x74 || u[i + 1] == 0x6E || u[i + 1] == 0x72 || u[i + 1] == bs {
            out.append(u[i + 1] == 0x74 ? 0x09 : u[i + 1] == 0x6E ? 0x0A : u[i + 1] == 0x72 ? 0x0D : bs)
            i += 2
        } else {
            out.append(u[i])
            i += 1
        }
    }
    return decodeText(out)
}

func waEscapeText(_ s: String) -> String {
    var out: [UInt8] = []
    out.reserveCapacity(s.utf8.count)
    for c in s.utf8 {
        switch c {
        case bs: out.append(bs); out.append(bs)
        case 0x09: out.append(bs); out.append(0x74)
        case 0x0A: out.append(bs); out.append(0x6E)
        case 0x0D: out.append(bs); out.append(0x72)
        default: out.append(c)
        }
    }
    return decodeText(out)
}

/// セルの中の「\」で始まる 2 文字をもどす（; | \ t n r）。ほかの「\」はそのまま
private func cellUnescapeAppend(_ u: [UInt8], _ i: inout Int, _ cell: inout [UInt8]) {
    if u[i] == bs, i + 1 < u.count {
        switch u[i + 1] {
        case 0x3B, 0x7C, bs: cell.append(u[i + 1]); i += 2; return
        case 0x74: cell.append(0x09); i += 2; return
        case 0x6E: cell.append(0x0A); i += 2; return
        case 0x72: cell.append(0x0D); i += 2; return
        default:
            // 特別でない「\」は 1 文字として残す。次の文字は ordinary に処理（「\」の後の文字が区切りなら区切りとして扱わない）
            cell.append(u[i]); cell.append(u[i + 1]); i += 2; return
        }
    }
    cell.append(u[i])
    i += 1
}

/// 表・リスト用: 「\」で始まる 2 文字を 1 つとして区切る。区切りごとの要素は「\」を外したセルの文字列
private func splitCells(_ u: [UInt8], _ sep: UInt8) -> [String] {
    var parts: [String] = []
    var cur: [UInt8] = []
    var i = 0
    while i < u.count {
        if u[i] == sep {
            parts.append(decodeText(cur))
            cur.removeAll(keepingCapacity: true)
            i += 1
        } else {
            cellUnescapeAppend(u, &i, &cur)
        }
    }
    parts.append(decodeText(cur))
    return parts
}

private func cellEscape(_ s: String) -> String {
    var out: [UInt8] = []
    out.reserveCapacity(s.utf8.count)
    for c in s.utf8 {
        switch c {
        case bs: out.append(bs); out.append(bs)
        case 0x3B: out.append(bs); out.append(0x3B)
        case 0x7C: out.append(bs); out.append(0x7C)
        case 0x09: out.append(bs); out.append(0x74)
        case 0x0A: out.append(bs); out.append(0x6E)
        case 0x0D: out.append(bs); out.append(0x72)
        default: out.append(c)
        }
    }
    return decodeText(out)
}

/// 表を行（;）と列（|）に分ける。1 回なめるだけ（行・列の数に比例する）
func waParseTable(_ s: String) -> [[String]] {
    if s.isEmpty { return [] }
    let u = Array(s.utf8)
    var rows: [[String]] = []
    var row: [String] = []
    var cell: [UInt8] = []
    var i = 0
    while i < u.count {
        let c = u[i]
        if c == 0x7C {
            row.append(decodeText(cell))
            cell.removeAll(keepingCapacity: true)
            i += 1
        } else if c == 0x3B {
            row.append(decodeText(cell))
            cell.removeAll(keepingCapacity: true)
            rows.append(row)
            row = []
            i += 1
        } else {
            cellUnescapeAppend(u, &i, &cell)
        }
    }
    row.append(decodeText(cell))
    rows.append(row)
    return rows
}

func waFormatTable(_ rows: [[String]]) -> String {
    var out: [UInt8] = []
    for (ri, r) in rows.enumerated() {
        if ri > 0 { out.append(0x3B) }
        for (ci, c) in r.enumerated() {
            if ci > 0 { out.append(0x7C) }
            out.append(contentsOf: cellEscape(c).utf8)
        }
    }
    return decodeText(out)
}

private func isDigits(_ u: ArraySlice<Unicode.Scalar>) -> Bool {
    !u.isEmpty && u.allSatisfy { $0.value >= 0x30 && $0.value <= 0x39 }
}

/// 整数。形は -?[0-9]+（ASCII の数字だけ）。int・enum は 32 ビット、long は 64 ビットに入る値だけ（外は !PROTOCOL）
func waParseInt(_ s: String, bits: Int = 64) throws -> Int {
    var u = scalars(s)[...]
    if u.first == "-" { u = u.dropFirst() }
    guard isDigits(u) else { throw WAProtocolError("整数ではありません: \(s)") }
    guard let n = Int(s) else { throw WAProtocolError("整数が大きすぎます: \(s)") }
    if bits == 32 && (n < Int(Int32.min) || n > Int(Int32.max)) {
        throw WAProtocolError("整数の範囲を超えています: \(s)")
    }
    return n
}

private func parseDate(_ s: String) throws -> WARDate {
    let u = scalars(s)
    guard u.count == 10, u[4] == "-", u[7] == "-", isDigits(u[0..<4]), isDigits(u[5..<7]), isDigits(u[8..<10]) else {
        throw WAProtocolError("日付（YYYY-MM-DD）ではありません: \(s)")
    }
    let y = Int(makeString(Array(u[0..<4])))!
    let m = Int(makeString(Array(u[5..<7])))!
    let d = Int(makeString(Array(u[8..<10])))!
    let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
    let days = [0, 31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    // 形は合うが存在しない日（2100-02-29・0000-01-01）は、その言語の「不正な日付」のエラー（!INVALID）
    guard y >= 1, m >= 1, m <= 12, d >= 1, d <= days[m] else { throw WARunnerError("!INVALID", "存在しない日付です: \(s)") }
    return WARDate(year: y, month: m, day: d)
}

private func parseHex(_ s: String) throws -> [UInt8] {
    let u = Array(s.utf8)
    guard u.count % 2 == 0 else { throw WAProtocolError("16 進（小文字・偶数桁）ではありません") }
    func nib(_ c: UInt8) -> UInt8? {
        switch c {
        case 0x30...0x39: return c - 0x30
        case 0x61...0x66: return c - 0x61 + 10
        default: return nil
        }
    }
    var out: [UInt8] = []
    var i = 0
    while i < u.count {
        guard let a = nib(u[i]), let b = nib(u[i + 1]) else { throw WAProtocolError("16 進ではありません") }
        out.append(a << 4 | b)
        i += 2
    }
    return out
}

/// 型 t（int long string bool date enum bytes table list:型）の文字列を値にする
func waParseValue(_ t: String, _ s: String) throws -> WARValue {
    if t.hasPrefix("list:") {
        if s.isEmpty { return .list([]) }
        let inner = String(t.dropFirst(5))
        return .list(try splitCells(Array(s.utf8), 0x7C).map { try waParseValue(inner, $0) })
    }
    switch t {
    case "int", "enum": return .int(try waParseInt(s, bits: 32))
    case "long": return .int(try waParseInt(s))
    case "string": return .string(waUnescapeText(s))
    case "bool":
        guard s == "true" || s == "false" else { throw WAProtocolError("true / false ではありません: \(s)") }
        return .bool(s == "true")
    case "date": return .date(try parseDate(s))
    case "bytes": return .bytes(try parseHex(s))
    case "table": return .table(waParseTable(s))
    default: throw WAProtocolError("知らない型: \(t)")
    }
}

func waFormatValue(_ t: String, _ v: WARValue) throws -> String {
    switch v {
    case .null: return waNullText
    case .int(let n): return String(n)
    case .string(let s): return waEscapeText(s)
    case .bool(let b): return b ? "true" : "false"
    case .date(let d): return d.text
    case .bytes(let b): return b.map { String(format: "%02x", $0) }.joined()
    case .table(let rows): return waFormatTable(rows)
    case .list(let xs):
        let inner = t.hasPrefix("list:") ? String(t.dropFirst(5)) : t
        return try xs.map { try waFormatValue(inner, $0) }.joined(separator: "|")
    }
}

func waOneLine(_ s: String) -> String {
    s.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\r", with: " ")
        .replacingOccurrences(of: "\n", with: " ")
}

// ---------------------------------------------------------------------------
// 1 行の処理
// ---------------------------------------------------------------------------

/// 1 行を処理して、返す 1 行（改行なし）を返す。nil は終了
func waHandle(_ fields: [String], _ line: String, _ funcs: [String: WAEntry], errorCode: (Error) -> (String, String)?) -> String? {
    if line == "!quit" { return nil }
    if line == "!hello" { return "OK\thikarikit-runner\tswift\t\(waRunnerVersion)\t\(funcs.count)" }
    if line == "!list" { return "OK\t" + funcs.keys.sorted().joined(separator: "|") }
    let fid = fields[0]
    guard let e = funcs[fid] else {
        return "ERR\t!PROTOCOL\t" + waOneLine("この実行役にない関数です: " + fid)
    }
    let raw = Array(fields.dropFirst())
    var required = 0
    for (i, t) in e.types.enumerated() where !t.hasSuffix("?") { required = i + 1 }
    if raw.count < required || raw.count > e.types.count {
        return "ERR\t!PROTOCOL\t" + waOneLine("引数の数が違います（\(required)〜\(e.types.count) 個。受け取ったのは \(raw.count) 個）")
    }
    var args: [WARValue?] = []
    do {
        for (i, t0) in e.types.enumerated() {
            let optional = t0.hasSuffix("?")
            let t = optional ? String(t0.dropLast()) : t0
            if i >= raw.count || raw[i] == waNullText {
                if !optional { throw WAProtocolError("\(i + 1) 番目の引数は省略できません") }
                args.append(nil)
            } else {
                args.append(try waParseValue(t, raw[i]))
            }
        }
    } catch let p as WAProtocolError {
        return "ERR\t!PROTOCOL\t" + waOneLine(p.message)
    } catch let r as WARunnerError {
        return "ERR\t\(r.code)\t" + waOneLine(r.message)
    } catch {
        return "ERR\t!INTERNAL\t" + waOneLine("\(error)")
    }
    if e.longMinInvalid {
        for (i, t0) in e.types.enumerated() where t0 == "long" || t0 == "long?" {
            if i < args.count, let x = args[i], case .int(let n) = x, n == Int.min {
                return "ERR\t!INVALID\t" + waOneLine("64 ビットの最小値は受けません")
            }
        }
    }
    do {
        let v = try e.fn(WAArgs(values: args))
        return "OK\t" + (try waFormatValue(e.ret, v))
    } catch let p as WAProtocolError {
        return "ERR\t!PROTOCOL\t" + waOneLine(p.message)
    } catch let r as WARunnerError {
        return "ERR\t\(r.code)\t" + waOneLine(r.message)
    } catch {
        if let (code, msg) = errorCode(error) {
            return "ERR\t\(code)\t" + waOneLine(msg)
        }
        return "ERR\t!INTERNAL\t" + waOneLine("\(type(of: error)): \(error)")
    }
}

/// 標準入力から 1 行ずつ（LF 区切り・UTF-8）。バイト列のまま返す
/// （改行を探すのは新しく読んだ分だけ。長い 1 行を読む間、先頭から探し直さないので、行の長さに比例する）
func waReadLines(_ body: ([UInt8]) -> Bool) {
    var buf = [UInt8]()
    var chunk = [UInt8](repeating: 0, count: 1 << 20)
    var scanned = 0
    while true {
        let n = read(0, &chunk, chunk.count)
        if n <= 0 { break }
        buf.append(contentsOf: chunk[0..<n])
        var start = 0
        var i = scanned
        while i < buf.count {
            if buf[i] == 10 {
                if !body(Array(buf[start..<i])) { return }
                start = i + 1
            }
            i += 1
        }
        if start > 0 { buf.removeFirst(start) }
        scanned = buf.count
    }
    if !buf.isEmpty { _ = body(buf) }
}

func waWriteLine(_ s: String) {
    var data = Array(s.utf8)
    data.append(10)
    var off = 0
    while off < data.count {
        let n = data[off...].withUnsafeBytes { write(1, $0.baseAddress, $0.count) }
        if n <= 0 { break }
        off += n
    }
}


// 拡充の新しいモジュール（docs/porting-guide-4.md）の実行役の共通部分: エラーの表記・引数の取り出し・関数の表の書き方。

/// 拡充の新しいモジュールのエラー（BizError）と、日付の部品（dates_calc）のエラーを `!種類@場所` にする
func waBizErrorCode(_ e: Error) -> (String, String)? {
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
func waEntryX(_ types: String, _ ret: String, _ fn: @escaping (WAArgs) throws -> WARValue) -> WAEntry {
    var e = waEntry(types, ret, fn)
    e.longMinInvalid = true
    return e
}

#if HAS_DATES
/// 日付（JP Hikari Kit の日付 → 実行役の日付）
func waBzDate(_ d: CalendarDate) -> WARValue { .date(WARDate(year: d.year, month: d.month, day: d.day)) }
#endif

extension WAArgs {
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

    private func items(_ n: Int) throws -> [WARValue] {
        guard n < values.count, let x = values[n], case .list(let xs) = x else {
            throw WAProtocolError("\(n + 1) 番目の引数はリストではありません")
        }
        return xs
    }

    /// list:string
    func ls(_ n: Int) throws -> [String] {
        try items(n).map {
            if case .string(let s) = $0 { return s }
            throw WAProtocolError("リストの要素が文字列ではありません")
        }
    }

    /// list:int・list:long
    func li(_ n: Int) throws -> [Int] {
        try items(n).map {
            if case .int(let v) = $0 { return v }
            throw WAProtocolError("リストの要素が整数ではありません")
        }
    }

#if HAS_DATES
    /// list:date
    func ld(_ n: Int) throws -> [CalendarDate] {
        try items(n).map {
            if case .date(let x) = $0 { return try CalendarDate(year: x.year, month: x.month, day: x.day) }
            throw WAProtocolError("リストの要素が日付ではありません")
        }
    }
#endif
}
/// 正解表（見出し fn・a〜h・expected の tsv）を、関数の表 fns で全件照合する。照合した行の数を返す。
/// 値は実行役の書き方のまま。実行役の 1 行の処理（waHandle）をそのまま通す。
func waCheck(_ fns: [String: WAEntry], _ tables: [String]) throws -> Int {
    struct Row { let fn: String; let args: [String]; let expected: String }
    var rows: [Row] = []
    for name in tables {
        let path = Vectors.dir + "/" + name
        guard let data = FileManager.default.contents(atPath: path) else {
            throw NSError(domain: "Vectors", code: 1, userInfo: [NSLocalizedDescriptionKey: "正解表が読めません: \(path)"])
        }
        var header: [String]? = nil
        for var line in data.split(separator: 10, omittingEmptySubsequences: false).map({ Array($0) }) {
            if line.last == 13 { line.removeLast() }
            if line.first == 0x23 || (line.isEmpty && header != nil) { continue }
            let cols = line.split(separator: 9, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
            guard let h = header else { header = cols; continue }
            var d: [String: String] = [:]
            for (i, k) in h.enumerated() { d[k] = i < cols.count ? cols[i] : "" }
            let args = ["a", "b", "c", "d", "e", "f", "g", "h"].compactMap { d[$0] }
            rows.append(Row(fn: d["fn"]!, args: args, expected: d["expected"]!))
        }
    }
    var byFn: [String: [Row]] = [:]
    for r in rows { byFn[r.fn, default: []].append(r) }
    let extra = Set(byFn.keys).subtracting(fns.keys)
    XCTAssertTrue(extra.isEmpty, "正解表にあるのに照合していない関数: \(extra.sorted())")
    var count = 0
    var ng: [String] = []
    for fid in fns.keys.sorted() {
        let e = fns[fid]!
        let rs = byFn[fid] ?? []
        if rs.isEmpty { ng.append("正解表に行がありません: \(fid)") }
        for r in rs {
            let n = e.types.count
            let args = Array((r.args + [String](repeating: "", count: 8)).prefix(n))
            let line = ([fid] + args).joined(separator: "\t")
            let fields = Array(line.utf8).split(separator: 9, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
            let out = waHandle(fields, line, fns) { err in waBizErrorCode(err) } ?? ""
            var got = out
            if out.hasPrefix("OK\t") {
                got = String(out.dropFirst(3))
            } else if out.hasPrefix("ERR\t") {
                let rest = Array(out.utf8.dropFirst(4))
                let code = rest.split(separator: 9, maxSplits: 1, omittingEmptySubsequences: false).first.map { Array($0) } ?? []
                got = String(decoding: code, as: UTF8.self)
            }
            if !got.utf8.elementsEqual(r.expected.utf8) {
                ng.append("\(fid) \(args)\n  期待=[\(r.expected)]\n  結果=[\(got)] \(out.hasPrefix("ERR") ? out : "")")
            }
        }
        count += rs.count
    }
    XCTAssertTrue(ng.isEmpty, "\(ng.count) 件の不一致（\(count) 件中）\n" + ng.prefix(12).joined(separator: "\n"))
    return count
}
#endif
