// numtext モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _numtext()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function numtext({ Fixed, Format, Kanji, Parse }) {
  return {
    'numtext.parse.amount': ['string enum', 'long', (t, m) => Parse.amount(t, m)],
    'numtext.parse.fixed': ['string int enum', 'long', (t, s, m) => Parse.fixed(t, s, m)],
    'numtext.kanji.parse': ['string', 'long', (t) => Kanji.parse(t)],
    'numtext.kanji.to_positional': ['long', 'string', (n) => Kanji.toPositional(n)],
    'numtext.format.fixed': ['long int bool', 'string', (v, s, c) => Format.fixed(v, s, c)],
    'numtext.format.negative': ['long enum', 'string', (a, s) => Format.negative(a, s)],
    'numtext.format.man_oku': ['long enum', 'string', (a, s) => Format.manOku(a, s)],
    'numtext.format.to_unit': ['long enum int enum', 'long', (a, u, s, m) => Format.toUnit(a, u, s, m)],
    'numtext.format.from_unit': ['long int enum enum', 'long', (v, s, u, m) => Format.fromUnit(v, s, u, m)],
    'numtext.fixed.rescale': ['long int int enum', 'long', (v, f, t, m) => Fixed.rescale(v, f, t, m)],
  };
}
