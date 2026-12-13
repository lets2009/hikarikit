/// 2 件の点数。`score` は 0〜100、`fields` は項目ごとの（列, 点）。点が nil の項目は比べなかった項目。
public struct PairScore: Equatable {
    public let score: Int
    public let fields: [(column: Int, points: Int?)]

    public init(score: Int, fields: [(column: Int, points: Int?)]) {
        self.score = score
        self.fields = fields
    }

    public static func == (a: PairScore, b: PairScore) -> Bool {
        a.score == b.score && a.fields.count == b.fields.count
            && zip(a.fields, b.fields).allSatisfy { $0.column == $1.column && $0.points == $1.points }
    }

    /// 項目ごとの点を `列:点` を `,` でつないだ文字列にする（比べなかった項目は `列:-`）
    public var detail: String {
        fields.map { "\($0.column):" + ($0.points.map { String($0) } ?? "-") }.joined(separator: ",")
    }

    /// `点数|項目ごとの点`
    public var text: String { "\(score)|\(detail)" }
}

/// 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。
public struct GroupRow: Equatable {
    public let index: Int
    public let cluster: Int
    public let representative: Int
    public let representativeScore: Int
    public let partner: Int
    public let partnerScore: Int

    public init(index: Int, cluster: Int, representative: Int, representativeScore: Int, partner: Int, partnerScore: Int) {
        self.index = index
        self.cluster = cluster
        self.representative = representative
        self.representativeScore = representativeScore
        self.partner = partner
        self.partnerScore = partnerScore
    }

    /// 結果の表の 1 行
    public var toList: [String] {
        [String(index), String(cluster), String(representative), String(representativeScore), String(partner), String(partnerScore)]
    }
}

/// しきい値以上だった組。`a` < `b`（件番号。1 始まり）。
public struct PairRow: Equatable {
    public let a: Int
    public let b: Int
    public let score: Int
    public let detail: String

    public init(a: Int, b: Int, score: Int, detail: String) {
        self.a = a
        self.b = b
        self.score = score
        self.detail = detail
    }

    /// 結果の表の 1 行
    public var toList: [String] { [String(a), String(b), String(score), detail] }
}
