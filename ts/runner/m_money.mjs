// 金額モジュールの関数の表（金額は bigint）
import { ProtocolError, cellInt } from './values.mjs';

export default function money({ KanjiNumbers, Tax, roundingOfCode }) {
  const mode = (code) => roundingOfCode(code);
  const invoice = (rows, inclusive, m) => {
    const md = mode(m); // 列挙の番号が先（docs/boundary-rules.md の 4）
    const lines = rows.map((r) => { // 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
      if (r.length !== 2) throw new ProtocolError('行は 税率|金額 の 2 列です');
      return { rate: Number(cellInt(r[0])), amount: cellInt(r[1]) };
    });
    return Tax.invoice(lines, inclusive, md).map((t) => [t.rate, t.net, t.tax, t.gross]);
  };
  return {
    'money.tax.round': ['long long enum', 'long', (n, d, m) => Tax.round(n, d, mode(m))],
    'money.tax.tax_of_net': ['long int enum', 'long', (n, r, m) => Tax.taxOfNet(n, r, mode(m))],
    'money.tax.gross_of_net': ['long int enum', 'long', (n, r, m) => Tax.grossOfNet(n, r, mode(m))],
    'money.tax.tax_in_gross': ['long int enum', 'long', (n, r, m) => Tax.taxInGross(n, r, mode(m))],
    'money.tax.net_of_gross': ['long int enum', 'long', (n, r, m) => Tax.netOfGross(n, r, mode(m))],
    'money.tax.invoice': ['table bool enum', 'table', invoice],
    'money.kanji_numbers.to_kanji': ['long', 'string', (n) => KanjiNumbers.toKanji(n)],
    'money.kanji_numbers.to_daiji': ['long', 'string', (n) => KanjiNumbers.toDaiji(n)],
    'money.kanji_numbers.receipt_amount': ['long', 'string', (n) => KanjiNumbers.receiptAmount(n)],
    'money.kanji_numbers.with_commas': ['long', 'string', (n) => KanjiNumbers.withCommas(n)],
  };
}
