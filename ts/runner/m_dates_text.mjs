// 日付の読み書きモジュールの関数の表
export default function datesText({ DateText: T }) {
  return {
    'dates.text.parse_date': ['string', 'date', (t) => T.parseDate(t)],
    'dates.text.format_date': ['date string', 'string', (d, p) => T.formatDate(d, p)],
    'dates.text.format_range': ['date date enum', 'string', (a, b, s) => T.formatRange(a, b, s)],
    'dates.text.parse_year_month': ['string', 'string', (t) => T.parseYearMonth(t)],
    'dates.text.format_year_month': ['string enum', 'string', (ym, s) => T.formatYearMonth(ym, s)],
  };
}
