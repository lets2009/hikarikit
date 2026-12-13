// decimal_format モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _decimal_format()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function decimal_format({ Binary, Packed, Zoned }) {
  return {
    'decimal_format.packed.encode': ['long int bool enum enum', 'bytes', (v, d, s, p, o) => Packed.encode(v, d, s, p, o)],
    'decimal_format.packed.decode': ['bytes enum bool', 'long', (b, st, s) => Packed.decode(b, st, s)],
    'decimal_format.packed.is_valid': ['bytes enum bool', 'bool', (b, st, s) => Packed.isValid(b, st, s)],
    'decimal_format.zoned.encode': ['long int bool enum enum enum', 'bytes', (v, d, s, st, p, o) => Zoned.encode(v, d, s, st, p, o)],
    'decimal_format.zoned.decode': ['bytes enum bool', 'long', (b, st, s) => Zoned.decode(b, st, s)],
    'decimal_format.zoned.is_valid': ['bytes enum bool', 'bool', (b, st, s) => Zoned.isValid(b, st, s)],
    'decimal_format.binary.size': ['int enum', 'int', (d, t) => Binary.size(d, t)],
    'decimal_format.binary.encode': ['long int bool enum enum enum', 'bytes', (v, d, s, e, t, o) => Binary.encode(v, d, s, e, t, o)],
    'decimal_format.binary.decode': ['bytes int bool enum enum bool', 'long', (b, d, s, e, t, c) => Binary.decode(b, d, s, e, t, c)],
  };
}
