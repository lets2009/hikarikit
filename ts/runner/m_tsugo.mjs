// 突合モジュールの関数の表（金額は bigint）
export default function tsugo({ Match, Combination }) {
  const toRows = (rows) => rows.map((r) => [r.status, String(r.left), String(r.right), r.columns]);
  return {
    'tsugo.match.reconcile': ['table table string', 'table', (l, r, spec) => toRows(Match.reconcile(l, r, spec))],
    'tsugo.match.summary': ['table', 'string', (t) => Match.summary(t.map((r) => ({ status: r[0] })))],
    'tsugo.combination.find': ['list:long long string', 'string',
      (amounts, target, spec) => Combination.find(amounts, target, spec).join('|')],
  };
}
