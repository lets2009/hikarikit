#if HAS_DOITSU
import HikariKit

func doitsuErrorCode(_ e: Error) -> (String, String)? {
    if e is HikariKitDoitsuError { return ("!INVALID", "\(e)") }
    return nil
}

private func row(_ a: Args, _ k: Int) throws -> [String] {
    guard k < a.values.count, let v = a.values[k], case .list(let xs) = v else { throw ProtocolError("\(k + 1) 番目の引数はリストではありません") }
    return try xs.map {
        if case .string(let s) = $0 { return s }
        throw ProtocolError("リストの要素が文字列ではありません")
    }
}

func doitsuFunctions() -> [String: Entry] {
    [
        "doitsu.score.pair": entry("list:string list:string string", "string") { a in
            .string(try Score.pair(try row(a, 0), try row(a, 1), try a.string(2)).text)
        },
        "doitsu.cluster.group": entry("table string", "table") { a in
            .table(try Cluster.group(try a.table(0), try a.string(1)).map { $0.toList })
        },
        "doitsu.cluster.pairs": entry("table string", "table") { a in
            .table(try Cluster.pairs(try a.table(0), try a.string(1)).map { $0.toList })
        },
    ]
}
#endif
