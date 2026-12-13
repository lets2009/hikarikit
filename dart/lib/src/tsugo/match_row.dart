/// 突合の結果の 1 行。状態、左・右の件番号（1 始まり。無い側は 0）、違った比べる項目の番号（`,` でつないだもの。無ければ空）。
class MatchRow {
  /// 状態: 一致
  static const String match = 'MATCH';

  /// 状態: キーは合うが値が違う
  static const String diff = 'DIFF';

  /// 状態: 左にだけある
  static const String left = 'LEFT';

  /// 状態: 右にだけある
  static const String right = 'RIGHT';

  /// 状態: 読めない・キーが空
  static const String bad = 'BAD';

  /// 状態
  final String status;

  /// 左の件番号（無ければ 0）
  final int leftIndex;

  /// 右の件番号（無ければ 0）
  final int rightIndex;

  /// 違った列（`,` でつないだもの）
  final String columns;

  /// 1 行を作る
  const MatchRow(this.status, this.leftIndex, this.rightIndex, this.columns);

  /// 結果の表の 1 行（状態・左の件番号・右の件番号・違った列）
  List<String> toList() => [status, '$leftIndex', '$rightIndex', columns];

  @override
  bool operator ==(Object other) =>
      other is MatchRow &&
      other.status == status &&
      other.leftIndex == leftIndex &&
      other.rightIndex == rightIndex &&
      other.columns == columns;

  @override
  int get hashCode => Object.hash(status, leftIndex, rightIndex, columns);

  @override
  String toString() => 'MatchRow($status, $leftIndex, $rightIndex, $columns)';
}
