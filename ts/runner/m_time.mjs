// time モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _time()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function time({ Clock, DateTime, Duration }) {
  return {
    'time.clock.parse': ['string', 'string', (t) => Clock.parse(t)],
    'time.clock.format': ['string enum', 'string', (t, s) => Clock.format(t, s)],
    'time.clock.to_minutes': ['string', 'int', (t) => Clock.toMinutes(t)],
    'time.clock.from_minutes': ['long', 'string', (m) => Clock.fromMinutes(m)],
    'time.clock.diff_minutes': ['string string bool', 'int', (a, b, o) => Clock.diffMinutes(a, b, o)],
    'time.clock.add_minutes': ['string long', 'string', (t, m) => Clock.addMinutes(t, m)],
    'time.clock.overlap_minutes': ['string string string string', 'int', (a, b, c, d) => Clock.overlapMinutes(a, b, c, d)],
    'time.duration.parse': ['string', 'int', (t) => Duration.parse(t)],
    'time.duration.format': ['long enum', 'string', (m, s) => Duration.format(m, s)],
    'time.duration.to_decimal': ['long int enum', 'string', (m, d, r) => Duration.toDecimal(m, d, r)],
    'time.duration.from_decimal': ['string enum', 'int', (t, r) => Duration.fromDecimal(t, r)],
    'time.duration.hms_to_seconds': ['string', 'int', (t) => Duration.hmsToSeconds(t)],
    'time.duration.seconds_to_hms': ['long', 'string', (s) => Duration.secondsToHms(s)],
    'time.duration.round_minutes': ['long int enum', 'long', (m, u, r) => Duration.roundMinutes(m, u, r)],
    'time.datetime.add_minutes': ['string long', 'string', (t, m) => DateTime.addMinutes(t, m)],
    'time.datetime.diff_minutes': ['string string', 'long', (a, b) => DateTime.diffMinutes(a, b)],
  };
}
