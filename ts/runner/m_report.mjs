// report モジュールの関数の表（日付は 'YYYY-MM-DD' の文字列。int・enum は number、long は bigint）
export default function report({ Break, Page, Format }) {
  return {
    'report.break.insert_totals': ['table string', 'table', (a, b) => Break.insertTotals(a, b)],
    'report.break.break_levels': ['table string', 'list:int', (a, b) => Break.breakLevels(a, b)],
    'report.break.running_total': ['table string', 'list:string', (a, b) => Break.runningTotal(a, b)],
    'report.page.breaks': ['list:string int string', 'list:int', (a, b, c) => Page.breaks(a, b, c)],
    'report.page.numbers': ['list:string int string', 'list:int', (a, b, c) => Page.numbers(a, b, c)],
    'report.page.carry': ['list:string list:int', 'table', (a, b) => Page.carry(a, b)],
    'report.format.blank_repeats': ['table string', 'table', (a, b) => Format.blankRepeats(a, b)],
    'report.format.display_width': ['string', 'int', (a) => Format.displayWidth(a)],
    'report.format.fit': ['string int enum enum', 'string', (a, b, c, d) => Format.fit(a, b, c, d)],
    'report.format.amount': ['string int enum bool bool', 'string', (a, b, c, d, e) => Format.amount(a, b, c, d, e)],
  };
}
