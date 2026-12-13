// aggregate モジュールの関数の表（日付は 'YYYY-MM-DD' の文字列。int・enum は number、long は bigint）
export default function aggregate({ Period, Age, Histogram, Cross, Group }) {
  return {
    'aggregate.period.period_of': ['string enum string', 'string', (a, b, c) => Period.periodOf(a, b, c)],
    'aggregate.period.list_periods': ['string string enum string', 'list:string', (a, b, c, d) => Period.listPeriods(a, b, c, d)],
    'aggregate.period.by_period': ['table enum string', 'table', (a, b, c) => Period.byPeriod(a, b, c)],
    'aggregate.age.age_band': ['int int int', 'string', (a, b, c) => Age.ageBand(a, b, c)],
    'aggregate.age.by_age_band': ['list:string string int int', 'table', (a, b, c, d) => Age.byAgeBand(a, b, c, d)],
    'aggregate.histogram.bins': ['list:string string', 'table', (a, b) => Histogram.bins(a, b)],
    'aggregate.histogram.class_of': ['string string string int', 'list:string', (a, b, c, d) => Histogram.classOf(a, b, c, d)],
    'aggregate.cross.crosstab': ['table string', 'table', (a, b) => Cross.crosstab(a, b)],
    'aggregate.group.group_by': ['table string', 'table', (a, b) => Group.groupBy(a, b)],
  };
}
