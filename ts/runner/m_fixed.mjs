// fixed モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _fixed()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function fixed({ Pad, FixedRecord, Width }) {
  return {
    'fixed.width.byte_length': ['string enum', 'long', (a, b) => Width.byteLength(a, b)],
    'fixed.width.fits': ['string long enum', 'bool', (a, b, c) => Width.fits(a, b, c)],
    'fixed.width.truncate': ['string long enum', 'string', (a, b, c) => Width.truncate(a, b, c)],
    'fixed.pad.ljust': ['string long string enum enum', 'string', (a, b, c, d, e) => Pad.ljust(a, b, c, d, e)],
    'fixed.pad.rjust': ['string long string enum enum', 'string', (a, b, c, d, e) => Pad.rjust(a, b, c, d, e)],
    'fixed.pad.zero_pad': ['long long enum', 'string', (a, b, c) => Pad.zeroPad(a, b, c)],
    'fixed.record.record_length': ['string', 'long', (a) => FixedRecord.recordLength(a)],
    'fixed.record.split': ['string string', 'table', (a, b) => FixedRecord.split(a, b)],
    'fixed.record.split_hex': ['bytes string', 'table', (a, b) => FixedRecord.splitHex(a, b)],
    'fixed.record.join_hex': ['string table', 'bytes', (a, b) => FixedRecord.joinHex(a, b)],
    'fixed.record.join': ['string table', 'string', (a, b) => FixedRecord.join(a, b)],
  };
}
