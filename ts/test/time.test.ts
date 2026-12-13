import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Clock, DateTime, Duration } from 'hikarikit/time';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['time_clock.tsv', 'time_duration.tsv', 'time_datetime.tsv'];

// ts/runner/m_time.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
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

test('time: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 16);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 500);
});
