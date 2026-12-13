// allocate モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _allocate()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function allocate({ Average, Price, Split }) {
  return {
    'allocate.split.by_ratio': ['long list:long enum', 'list:long', (t, w, r) => Split.byRatio(t, w, r)],
    'allocate.split.equal': ['long int enum', 'list:long', (t, n, r) => Split.equal(t, n, r)],
    'allocate.split.discount': ['list:long long enum', 'list:long', (a, d, r) => Split.discount(a, d, r)],
    'allocate.split.tax_to_lines': ['list:long int enum enum', 'table', (n, rate, m, r) => Split.taxToLines(n, rate, m, r)],
    'allocate.price.line_total': ['string string enum', 'long', (p, q, m) => Price.lineTotal(p, q, m)],
    'allocate.price.apply_rate': ['long string enum', 'long', (a, r, m) => Price.applyRate(a, r, m)],
    'allocate.price.discount': ['long enum string enum', 'long', (a, k, v, m) => Price.discount(a, k, v, m)],
    'allocate.price.margin_to_markup': ['string int enum', 'string', (x, s, m) => Price.marginToMarkup(x, s, m)],
    'allocate.price.markup_to_margin': ['string int enum', 'string', (x, s, m) => Price.markupToMargin(x, s, m)],
    'allocate.price.price_from_cost': ['long enum string enum', 'long', (c, k, p, m) => Price.priceFromCost(c, k, p, m)],
    'allocate.average.weighted': ['list:string list:string int enum', 'string', (p, q, s, m) => Average.weighted(p, q, s, m)],
    'allocate.average.moving': ['table int enum', 'table', (r, s, m) => Average.moving(r, s, m)],
    'allocate.average.total': ['table string int enum', 'list:string', (r, i, s, m) => Average.total(r, i, s, m)],
  };
}
