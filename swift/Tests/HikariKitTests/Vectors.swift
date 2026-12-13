import Foundation
@testable import HikariKit

/// 全言語共通の正解表を読む（環境変数 HIKARIKIT_VECTORS、無ければ ../tests/vectors）
enum Vectors {
    static var dir: String {
        ProcessInfo.processInfo.environment["HIKARIKIT_VECTORS"] ?? "../tests/vectors"
    }

    /// 見出しとコメント（# で始まる行）を除いた行。各行は列の配列（末尾の空の列も残す）。
    /// バイト単位で行・列に分けるので、改行コードや結合文字に左右されない。
    static func read(_ name: String, separator: UInt8, skipEmptyLines: Bool) throws -> [[String]] {
        let path = dir + "/" + name
        guard let data = FileManager.default.contents(atPath: path) else {
            throw NSError(domain: "Vectors", code: 1, userInfo: [NSLocalizedDescriptionKey: "正解表が読めません: \(path)"])
        }
        var lines = data.split(separator: 10, omittingEmptySubsequences: false).map { Array($0) }
        if let last = lines.last, last.isEmpty { lines.removeLast() }
        var rows: [[String]] = []
        var header = true
        for var line in lines {
            if line.last == 13 { line.removeLast() }
            if line.isEmpty && skipEmptyLines { continue }
            if line.first == 0x23 { continue }
            if header {
                header = false
                continue
            }
            rows.append(line.split(separator: separator, omittingEmptySubsequences: false)
                .map { String(decoding: $0, as: UTF8.self) })
        }
        return rows
    }

    /// 日付の CSV
    static func csv(_ name: String) throws -> [[String]] {
        try read(name, separator: 44, skipEmptyLines: true)
    }

    /// 文字・番号の TSV
    static func tsv(_ name: String) throws -> [[String]] {
        try read(name, separator: 9, skipEmptyLines: false)
    }
}
