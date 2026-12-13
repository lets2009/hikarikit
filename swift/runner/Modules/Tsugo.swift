#if HAS_TSUGO
import HikariKit

func tsugoErrorCode(_ e: Error) -> (String, String)? {
    if e is HikariKitTsugoError { return ("!INVALID", "\(e)") }
    return nil
}

func tsugoFunctions() -> [String: Entry] {
    [
        "tsugo.match.reconcile": entry("table table string", "table") { a in
            .table(try Match.reconcile(try a.table(0), try a.table(1), try a.string(2)).map { $0.toList })
        },
        "tsugo.match.summary": entry("table", "string") { a in
            .string(try Match.summary(try a.table(0).map { MatchRow(status: $0.first ?? "", leftIndex: 0, rightIndex: 0, columns: "") }))
        },
        "tsugo.combination.find": entry("list:long long string", "string") { a in
            guard let v0 = a.values.first, let v1 = v0, case .list(let xs) = v1 else { throw ProtocolError("1 番目の引数はリストではありません") }
            let amounts: [Int] = try xs.map {
                if case .int(let n) = $0 { return n }
                throw ProtocolError("金額が整数ではありません")
            }
            return .string(try Combination.find(amounts, try a.int(1), try a.string(2)).map { String($0) }.joined(separator: "|"))
        },
    ]
}
#endif
