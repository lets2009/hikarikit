// 同一判定モジュールの関数の表
export default function doitsu({ Score, Cluster }) {
  return {
    'doitsu.score.pair': ['list:string list:string string', 'string', (a, b, spec) => Score.format(Score.pair(a, b, spec))],
    'doitsu.cluster.group': ['table string', 'table', (t, spec) => Cluster.group(t, spec).map(Cluster.groupToList)],
    'doitsu.cluster.pairs': ['table string', 'table', (t, spec) => Cluster.pairs(t, spec).map(Cluster.pairToList)],
  };
}
