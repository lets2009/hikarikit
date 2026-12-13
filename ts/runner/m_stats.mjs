// stats モジュールの関数の表（日付は 'YYYY-MM-DD' の文字列。int・enum は number、long は bigint）
export default function stats({ Stats }) {
  return {
    'stats.basic.count': ['list:string', 'int', (a) => Stats.count(a)],
    'stats.basic.sum': ['list:string', 'string', (a) => Stats.sum(a)],
    'stats.basic.min': ['list:string', 'string', (a) => Stats.min(a)],
    'stats.basic.max': ['list:string', 'string', (a) => Stats.max(a)],
    'stats.basic.range': ['list:string', 'string', (a) => Stats.range(a)],
    'stats.basic.mean': ['list:string int enum', 'string', (a, b, c) => Stats.mean(a, b, c)],
    'stats.basic.median': ['list:string int enum', 'string', (a, b, c) => Stats.median(a, b, c)],
    'stats.basic.mode': ['list:string enum', 'string', (a, b) => Stats.mode(a, b)],
    'stats.basic.modes': ['list:string', 'list:string', (a) => Stats.modes(a)],
    'stats.basic.quantile': ['list:string string enum int enum', 'string', (a, b, c, d, e) => Stats.quantile(a, b, c, d, e)],
    'stats.basic.iqr': ['list:string enum int enum', 'string', (a, b, c, d) => Stats.iqr(a, b, c, d)],
    'stats.basic.variance': ['list:string enum int enum', 'string', (a, b, c, d) => Stats.variance(a, b, c, d)],
    'stats.basic.stddev': ['list:string enum int enum', 'string', (a, b, c, d) => Stats.stddev(a, b, c, d)],
    'stats.basic.covariance': ['list:string list:string enum int enum', 'string', (a, b, c, d, e) => Stats.covariance(a, b, c, d, e)],
    'stats.basic.weighted_mean': ['list:string list:string int enum', 'string', (a, b, c, d) => Stats.weightedMean(a, b, c, d)],
    'stats.basic.sqrt': ['string int enum', 'string', (a, b, c) => Stats.sqrt(a, b, c)],
    'stats.basic.round': ['string int enum', 'string', (a, b, c) => Stats.round(a, b, c)],
  };
}
