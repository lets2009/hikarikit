// delta モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _delta()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function delta({ Diff }) {
  return {
    'delta.diff.added': ['table table string', 'table', (a, b, c) => Diff.added(a, b, c)],
    'delta.diff.changed_columns': ['table table string', 'table', (a, b, c) => Diff.changedColumns(a, b, c)],
    'delta.diff.changed_rows': ['table table string', 'table', (a, b, c) => Diff.changedRows(a, b, c)],
    'delta.diff.deleted': ['table table string', 'table', (a, b, c) => Diff.deleted(a, b, c)],
    'delta.diff.diff': ['table table string', 'table', (a, b, c) => Diff.diff(a, b, c)],
    'delta.diff.is_same': ['table table string', 'bool', (a, b, c) => Diff.isSame(a, b, c)],
    'delta.diff.summary': ['table table string', 'list:int', (a, b, c) => Diff.summary(a, b, c)],
  };
}
