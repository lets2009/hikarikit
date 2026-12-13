// ratio モジュールの関数の表（日付は 'YYYY-MM-DD' の文字列。int・enum は number、long は bigint）
export default function ratio({ Rate, Series }) {
  return {
    'ratio.rate.percent': ['string string enum int enum', 'string', (a, b, c, d, e) => Rate.percent(a, b, c, d, e)],
    'ratio.rate.share': ['list:string int enum', 'list:string', (a, b, c) => Rate.share(a, b, c)],
    'ratio.rate.share_fit': ['list:string int', 'list:string', (a, b) => Rate.shareFit(a, b)],
    'ratio.rate.growth': ['string string int enum', 'string', (a, b, c, d) => Rate.growth(a, b, c, d)],
    'ratio.rate.achievement': ['string string string int enum', 'string', (a, b, c, d, e) => Rate.achievement(a, b, c, d, e)],
    'ratio.rate.contribution': ['list:string list:string enum int enum', 'list:string', (a, b, c, d, e) => Rate.contribution(a, b, c, d, e)],
    'ratio.rate.series_change': ['table int int enum', 'table', (a, b, c, d) => Rate.seriesChange(a, b, c, d)],
    'ratio.series.moving_average': ['list:string int int int enum', 'list:string', (a, b, c, d, e) => Series.movingAverage(a, b, c, d, e)],
    'ratio.series.cumulative': ['list:string', 'list:string', (a) => Series.cumulative(a)],
    'ratio.series.cumulative_share': ['list:string int enum', 'list:string', (a, b, c) => Series.cumulativeShare(a, b, c)],
    'ratio.series.index': ['list:string int int enum', 'list:string', (a, b, c, d) => Series.index(a, b, c, d)],
  };
}
