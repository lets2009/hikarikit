// JP Hikari Kit Swift 版の実行役（ランナー）の共通部分。取り決めは docs/runner-protocol.md。
// 値の読み書き・関数の表の型・エラーの表記。JP Hikari Kit のモジュールには依存しない（モジュールごとの部分は Modules/）。
import Foundation
import HikariKit

let runnerVersion = "1.0.0"
let nullText = "!NULL"

/// 取り決めの違反（引数の数・型の誤りなど）。`ERR !PROTOCOL` になる
struct ProtocolError: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

/// 実行役が自分で返すエラー（表記 code は !INVALID など）
struct RunnerError: Error {
    let code: String
    let message: String
    init(_ code: String, _ message: String = "") {
        self.code = code
        self.message = message
    }
}

/// 年月日（暦として存在することだけ確かめた値。JP Hikari Kit の日付型への変換は Modules/Dates.swift）
struct RDate: Equatable {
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
indirect enum RValue {
    case null
    case int(Int)
    case string(String)
    case bool(Bool)
    case date(RDate)
    case bytes([UInt8])
    case table([[String]])
    case list([RValue])
}

/// 関数の引数（省略は nil）
struct Args {
    let values: [RValue?]

    private func v(_ i: Int) throws -> RValue {
        guard i < values.count, let x = values[i] else {
            throw ProtocolError("\(i + 1) 番目の引数は省略できません")
        }
        return x
    }

    func int(_ i: Int) throws -> Int {
        if case .int(let n) = try v(i) { return n }
        throw ProtocolError("\(i + 1) 番目の引数は整数ではありません")
    }

    func optInt(_ i: Int) -> Int? {
        if i < values.count, let x = values[i], case .int(let n) = x { return n }
        return nil
    }

    func string(_ i: Int) throws -> String {
        if case .string(let s) = try v(i) { return s }
        throw ProtocolError("\(i + 1) 番目の引数は文字列ではありません")
    }

    func bool(_ i: Int) throws -> Bool {
        if case .bool(let b) = try v(i) { return b }
        throw ProtocolError("\(i + 1) 番目の引数は bool ではありません")
    }

    func date(_ i: Int) throws -> RDate {
        if case .date(let d) = try v(i) { return d }
        throw ProtocolError("\(i + 1) 番目の引数は日付ではありません")
    }

    func dates(_ i: Int) throws -> [RDate] {
        guard case .list(let xs) = try v(i) else { throw ProtocolError("\(i + 1) 番目の引数はリストではありません") }
        return try xs.map {
            if case .date(let d) = $0 { return d }
            throw ProtocolError("リストの要素が日付ではありません")
        }
    }

    func bytes(_ i: Int) throws -> [UInt8] {
        if case .bytes(let b) = try v(i) { return b }
        throw ProtocolError("\(i + 1) 番目の引数は bytes ではありません")
    }

    func table(_ i: Int) throws -> [[String]] {
        if case .table(let t) = try v(i) { return t }
        throw ProtocolError("\(i + 1) 番目の引数は表ではありません")
    }
}

/// 関数の表の 1 行。types は引数の型（"date" "long" "list:date" など。末尾 ? は省略可）、ret は戻り値の型
struct Entry {
    let types: [String]
    let ret: String
    let fn: (Args) throws -> RValue
    /// 拡充の新しいモジュールの関数: long の引数の −2^63 は !INVALID（docs/boundary-rules.md §3.1。引数の読み取りの直後に判定）
    var longMinInvalid = false
}

/// 関数の表の書き方の補助: `entry("date enum", "string") { a in ... }`
func entry(_ types: String, _ ret: String, _ fn: @escaping (Args) throws -> RValue) -> Entry {
    Entry(types: types.split(separator: " ").map(String.init), ret: ret, fn: fn)
}

/// 番号から列挙の値を探す。無ければ !INVALID
func enumValue<T>(_ table: [(Int, T)], _ code: Int) throws -> T {
    for (k, v) in table where k == code { return v }
    throw RunnerError("!INVALID", "[\(ComErrorCodes.badEnum)] 列挙の番号が不正です: \(code)")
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
func unescapeText(_ s: String) -> String {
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

func escapeText(_ s: String) -> String {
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
func parseTable(_ s: String) -> [[String]] {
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

func formatTable(_ rows: [[String]]) -> String {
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
func parseInt(_ s: String, bits: Int = 64) throws -> Int {
    var u = scalars(s)[...]
    if u.first == "-" { u = u.dropFirst() }
    guard isDigits(u) else { throw ProtocolError("整数ではありません: \(s)") }
    guard let n = Int(s) else { throw ProtocolError("整数が大きすぎます: \(s)") }
    if bits == 32 && (n < Int(Int32.min) || n > Int(Int32.max)) {
        throw ProtocolError("整数の範囲を超えています: \(s)")
    }
    return n
}

private func parseDate(_ s: String) throws -> RDate {
    let u = scalars(s)
    guard u.count == 10, u[4] == "-", u[7] == "-", isDigits(u[0..<4]), isDigits(u[5..<7]), isDigits(u[8..<10]) else {
        throw ProtocolError("日付（YYYY-MM-DD）ではありません: \(s)")
    }
    let y = Int(makeString(Array(u[0..<4])))!
    let m = Int(makeString(Array(u[5..<7])))!
    let d = Int(makeString(Array(u[8..<10])))!
    let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
    let days = [0, 31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    // 形は合うが存在しない日（2100-02-29・0000-01-01）は、その言語の「不正な日付」のエラー（!INVALID）
    guard y >= 1, m >= 1, m <= 12, d >= 1, d <= days[m] else { throw RunnerError("!INVALID", "[\(ComErrorCodes.noSuchDate)] 存在しない日付です: \(s)") }
    return RDate(year: y, month: m, day: d)
}

private func parseHex(_ s: String) throws -> [UInt8] {
    let u = Array(s.utf8)
    guard u.count % 2 == 0 else { throw ProtocolError("16 進（小文字・偶数桁）ではありません") }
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
        guard let a = nib(u[i]), let b = nib(u[i + 1]) else { throw ProtocolError("16 進ではありません") }
        out.append(a << 4 | b)
        i += 2
    }
    return out
}

/// 型 t（int long string bool date enum bytes table list:型）の文字列を値にする
func parseValue(_ t: String, _ s: String) throws -> RValue {
    if t.hasPrefix("list:") {
        if s.isEmpty { return .list([]) }
        let inner = String(t.dropFirst(5))
        return .list(try splitCells(Array(s.utf8), 0x7C).map { try parseValue(inner, $0) })
    }
    switch t {
    case "int", "enum": return .int(try parseInt(s, bits: 32))
    case "long": return .int(try parseInt(s))
    case "string": return .string(unescapeText(s))
    case "bool":
        guard s == "true" || s == "false" else { throw ProtocolError("true / false ではありません: \(s)") }
        return .bool(s == "true")
    case "date": return .date(try parseDate(s))
    case "bytes": return .bytes(try parseHex(s))
    case "table": return .table(parseTable(s))
    default: throw ProtocolError("知らない型: \(t)")
    }
}

func formatValue(_ t: String, _ v: RValue) throws -> String {
    switch v {
    case .null: return nullText
    case .int(let n): return String(n)
    case .string(let s): return escapeText(s)
    case .bool(let b): return b ? "true" : "false"
    case .date(let d): return d.text
    case .bytes(let b): return b.map { String(format: "%02x", $0) }.joined()
    case .table(let rows): return formatTable(rows)
    case .list(let xs):
        let inner = t.hasPrefix("list:") ? String(t.dropFirst(5)) : t
        return try xs.map { try formatValue(inner, $0) }.joined(separator: "|")
    }
}

func oneLine(_ s: String) -> String {
    s.replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\r", with: " ")
        .replacingOccurrences(of: "\n", with: " ")
}

// ---------------------------------------------------------------------------
// 1 行の処理
// ---------------------------------------------------------------------------

/// 1 行を処理して、返す 1 行（改行なし）を返す。nil は終了
func handle(_ fields: [String], _ line: String, _ funcs: [String: Entry], errorCode: (Error) -> (String, String)?) -> String? {
    if line == "!quit" { return nil }
    if line == "!hello" { return "OK\thikarikit-runner\tswift\t\(runnerVersion)\t\(funcs.count)" }
    if line == "!list" { return "OK\t" + funcs.keys.sorted().joined(separator: "|") }
    let fid = fields[0]
    guard let e = funcs[fid] else {
        return "ERR\t!PROTOCOL\t" + oneLine("この実行役にない関数です: " + fid)
    }
    let raw = Array(fields.dropFirst())
    var required = 0
    for (i, t) in e.types.enumerated() where !t.hasSuffix("?") { required = i + 1 }
    if raw.count < required || raw.count > e.types.count {
        return "ERR\t!PROTOCOL\t" + oneLine("引数の数が違います（\(required)〜\(e.types.count) 個。受け取ったのは \(raw.count) 個）")
    }
    var args: [RValue?] = []
    do {
        for (i, t0) in e.types.enumerated() {
            let optional = t0.hasSuffix("?")
            let t = optional ? String(t0.dropLast()) : t0
            if i >= raw.count || raw[i] == nullText {
                if !optional { throw ProtocolError("\(i + 1) 番目の引数は省略できません") }
                args.append(nil)
            } else {
                args.append(try parseValue(t, raw[i]))
            }
        }
    } catch let p as ProtocolError {
        return "ERR\t!PROTOCOL\t" + oneLine(p.message)
    } catch let r as RunnerError {
        return "ERR\t\(oneLine(r.code))\t" + oneLine(r.message)
    } catch {
        return "ERR\t!INTERNAL\t" + oneLine("\(error)")
    }
    if e.longMinInvalid {
        for (i, t0) in e.types.enumerated() where t0 == "long" || t0 == "long?" {
            if i < args.count, let x = args[i], case .int(let n) = x, n == Int.min {
                return "ERR\t!INVALID\t" + oneLine("[\(ComErrorCodes.int64Min)] 64 ビットの最小値は受けません")
            }
        }
    }
    do {
        let v = try e.fn(Args(values: args))
        return "OK\t" + (try formatValue(e.ret, v))
    } catch let p as ProtocolError {
        return "ERR\t!PROTOCOL\t" + oneLine(p.message)
    } catch let r as RunnerError {
        return "ERR\t\(oneLine(r.code))\t" + oneLine(r.message)
    } catch {
        if let (code, msg) = errorCode(error) {
            return "ERR\t\(oneLine(code))\t" + oneLine(msg)
        }
        return "ERR\t!INTERNAL\t" + oneLine("\(type(of: error)): \(error)")
    }
}

/// 標準入力から 1 行ずつ（LF 区切り・UTF-8）。バイト列のまま返す
/// （改行を探すのは新しく読んだ分だけ。長い 1 行を読む間、先頭から探し直さないので、行の長さに比例する）
func readLines(_ body: ([UInt8]) -> Bool) {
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

func writeLine(_ s: String) {
    var data = Array(s.utf8)
    data.append(10)
    var off = 0
    while off < data.count {
        let n = data[off...].withUnsafeBytes { write(1, $0.baseAddress, $0.count) }
        if n <= 0 { break }
        off += n
    }
}
