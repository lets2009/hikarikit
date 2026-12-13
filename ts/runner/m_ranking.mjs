// ranking モジュールの関数の表（日付は 'YYYY-MM-DD' の文字列。int・enum は number、long は bigint）
export default function ranking({ Rank, Abc }) {
  return {
    'ranking.rank.rank': ['list:string enum enum', 'list:string', (a, b, c) => Rank.rank(a, b, c)],
    'ranking.rank.rank_table': ['table enum enum', 'table', (a, b, c) => Rank.rankTable(a, b, c)],
    'ranking.rank.top_n': ['table int enum bool', 'table', (a, b, c, d) => Rank.topN(a, b, c, d)],
    'ranking.rank.percent_rank': ['list:string string int enum', 'string', (a, b, c, d) => Rank.percentRank(a, b, c, d)],
    'ranking.rank.deviation_score': ['list:string int enum', 'list:string', (a, b, c) => Rank.deviationScore(a, b, c)],
    'ranking.abc.classify': ['table string', 'table', (a, b) => Abc.classify(a, b)],
    'ranking.abc.summary': ['table int enum', 'table', (a, b, c) => Abc.summary(a, b, c)],
    'ranking.abc.pareto_count': ['list:string string', 'int', (a, b) => Abc.paretoCount(a, b)],
  };
}
