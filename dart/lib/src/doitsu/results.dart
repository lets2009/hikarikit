/// 2 件の点数。[score] は 0〜100、[fields] は項目ごとの（列, 点）。点が null の項目は比べなかった項目。
class PairScore {
  /// 点数（0〜100）
  final int score;

  /// 項目ごとの（列, 点または null）
  final List<(int, int?)> fields;

  /// 結果を作る
  PairScore(this.score, this.fields);

  /// 項目ごとの点を `列:点` を `,` でつないだ文字列にする（比べなかった項目は `列:-`）
  String get detail => fields.map((f) => '${f.$1}:${f.$2 ?? '-'}').join(',');

  /// `点数|項目ごとの点`
  @override
  String toString() => '$score|$detail';

  @override
  bool operator ==(Object other) => other is PairScore && toString() == other.toString();

  @override
  int get hashCode => toString().hashCode;
}

/// 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。
class GroupRow {
  /// 件番号
  final int index;

  /// まとまりの番号（まとまりの中で最も小さい件番号）
  final int cluster;

  /// 代表の件番号
  final int representative;

  /// 代表との点数
  final int representativeScore;

  /// 同じとみなした相手の件番号（無ければ 0）
  final int partner;

  /// その点数
  final int partnerScore;

  /// 結果を作る
  GroupRow(this.index, this.cluster, this.representative, this.representativeScore, this.partner, this.partnerScore);

  /// 結果の表の 1 行
  List<String> toList() => [
        '$index',
        '$cluster',
        '$representative',
        '$representativeScore',
        '$partner',
        '$partnerScore',
      ];
}

/// しきい値以上だった組。[a] < [b]（件番号。1 始まり）。
class PairRow {
  /// 件番号 A
  final int a;

  /// 件番号 B
  final int b;

  /// 点数
  final int score;

  /// 項目ごとの点（`列:点` を `,` でつないだもの）
  final String detail;

  /// 結果を作る
  PairRow(this.a, this.b, this.score, this.detail);

  /// 結果の表の 1 行
  List<String> toList() => ['$a', '$b', '$score', detail];
}
