import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  Ages, BusinessCalendar, Holidays, REIWA, SHOWA, HikariKitDateError, Wareki, adjustOfCode, fromJsDate,
} from 'hikarikit/dates';
import type { Adjust, DateInput, WarekiStyle } from 'hikarikit/dates';
import { Mismatches, readVectors } from './vectors.js';

/** 成功なら結果、HikariKitDateError なら種類名 */
function run(f: () => string | number | boolean | null): string {
  try {
    return String(f());
  } catch (e) {
    if (e instanceof HikariKitDateError) {
      return e.kind;
    }
    throw e;
  }
}

function kindOf(f: () => unknown): string {
  try {
    f();
  } catch (e) {
    if (e instanceof HikariKitDateError) {
      return e.kind;
    }
    throw e;
  }
  return 'OK';
}

function extra(s: string): string[] {
  return s === '' ? [] : s.split(';');
}

function calendar(flags: string, ex: string): BusinessCalendar {
  return BusinessCalendar.of(Number(flags)).withClosedDays(extra(ex));
}

test('和暦の書式', () => {
  const ng = new Mismatches();
  const styles: WarekiStyle[] = ['KANJI', 'KANJI_NUM', 'ALPHA', 'ALPHA_PAD'];
  for (const r of readVectors('wareki.csv')) {
    styles.forEach((st, i) => {
      ng.check(r[1 + i]!, run(() => Wareki.format(r[0]!, st)), r[0] + ' ' + st);
    });
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('和暦の読み取り', () => {
  const ng = new Mismatches();
  for (const r of readVectors('wareki_parse.csv')) {
    ng.check(r[1]!, run(() => Wareki.parse(r[0]!)), '[' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('元号と年', () => {
  assert.equal(Wareki.eraOf('2019-05-01'), REIWA);
  assert.equal(Wareki.eraYear('2019-05-01'), 1);
  assert.equal(Wareki.toDate(SHOWA, 64, 1, 7), '1989-01-07');
  assert.equal(kindOf(() => Wareki.toDate(SHOWA, 64, 1, 8)), 'INVALID');
  assert.equal(kindOf(() => Wareki.parse(null as unknown as string)), 'PARSE');
  assert.equal(Wareki.format('2026-12-08'), '令和8年12月8日');
  assert.equal(Wareki.format({ year: 2026, month: 12, day: 8 }, 'ALPHA_PAD'), 'R08.12.08');
  assert.equal(REIWA.code, 5);
});

test('日付の渡し方の誤りは INVALID', () => {
  assert.equal(kindOf(() => Wareki.format('2026-2-30')), 'INVALID');
  assert.equal(kindOf(() => Wareki.format('2026-02-30')), 'INVALID');
  assert.equal(kindOf(() => Wareki.format('20261208')), 'INVALID');
  assert.equal(kindOf(() => Wareki.format({ year: 2026, month: 13, day: 1 })), 'INVALID');
  assert.equal(kindOf(() => Wareki.format({ year: 2026.5, month: 1, day: 1 })), 'INVALID');
  assert.equal(kindOf(() => Wareki.format('1873-01-01')), 'OK');
  assert.equal(kindOf(() => Wareki.format('1872-12-31')), 'RANGE');
});

test('Date からの変換はローカルの年月日だけを使う', () => {
  assert.equal(fromJsDate(new Date(2026, 11, 31, 23, 59, 59)), '2026-12-31');
  assert.equal(fromJsDate(new Date(2026, 0, 1, 0, 0, 0)), '2026-01-01');
  assert.equal(fromJsDate(new Date(Date.UTC(2026, 11, 31, 23, 59, 59)), true), '2026-12-31');
});

test('祝日が内閣府の表と全日一致する', () => {
  const expect = new Map<string, string>();
  let maxYear = 0;
  for (const r of readVectors('holidays.csv')) {
    expect.set(r[0]!, r[1]!);
    maxYear = Math.max(maxYear, Number(r[0]!.substring(0, 4)));
  }
  const ng: string[] = [];
  let days = 0;
  // 1955-01-01 から maxYear-12-31 まで 1 日ずつ（月ごとの日数は Date に頼らず自前で数える）
  for (let y = Holidays.MIN_YEAR; y <= maxYear; y++) {
    for (let m = 1; m <= 12; m++) {
      const len = [31, (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0 ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]!;
      for (let d = 1; d <= len; d++) {
        const s = String(y) + '-' + String(m).padStart(2, '0') + '-' + String(d).padStart(2, '0');
        const e = expect.get(s) ?? null;
        const g = Holidays.nameOf(s);
        if (e !== g) {
          ng.push(s + ' 期待=' + e + ' 結果=' + g);
        }
        if (Holidays.isHoliday(s) !== (e !== null)) {
          ng.push(s + ' isHoliday');
        }
        days++;
      }
    }
  }
  assert.equal(ng.length, 0, ng.slice(0, 20).join('\n'));
  assert.ok(days > 26000);
});

test('祝日の範囲外は RANGE', () => {
  assert.equal(kindOf(() => Holidays.nameOf('1954-12-31')), 'RANGE');
  assert.equal(kindOf(() => Holidays.isHoliday('2100-01-01')), 'RANGE');
});

test('公表前の年の祝日は予測として妥当な数', () => {
  for (let y = 2028; y <= Holidays.MAX_YEAR; y++) {
    let cnt = 0;
    for (let m = 1; m <= 12; m++) {
      for (let d = 1; d <= 31; d++) {
        const s = String(y) + '-' + String(m).padStart(2, '0') + '-' + String(d).padStart(2, '0');
        try {
          if (Holidays.isHoliday(s)) {
            cnt++;
          }
        } catch (e) {
          if (!(e instanceof HikariKitDateError) || e.kind !== 'INVALID') {
            throw e; // 存在しない日（2/30 など）の INVALID だけは飛ばす
          }
        }
      }
    }
    assert.ok(cnt >= 16 && cnt <= 22, y + ' 年 ' + cnt);
  }
  assert.equal(Holidays.nameOf('2028-01-10'), '成人の日');
  assert.equal(Holidays.nameOf('2032-09-21'), '休日');
});

test('営業日の判定', () => {
  const ng = new Mismatches();
  for (const r of readVectors('bd_is.csv')) {
    ng.check(r[3]!, run(() => (calendar(r[1]!, r[2]!).isBusinessDay(r[0]!) ? 1 : 0)), 'is ' + r[0] + ' flags=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('n 営業日後', () => {
  const ng = new Mismatches();
  for (const r of readVectors('bd_add.csv')) {
    ng.check(r[4]!, run(() => calendar(r[2]!, r[3]!).addBusinessDays(r[0]!, Number(r[1]))), 'add ' + r[0] + ' n=' + r[1] + ' flags=' + r[2]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('休みの日を寄せる', () => {
  const ng = new Mismatches();
  for (const r of readVectors('bd_adjust.csv')) {
    ng.check(r[4]!, run(() => calendar(r[2]!, r[3]!).adjust(r[0]!, adjustOfCode(Number(r[1])))), 'adjust ' + r[0] + ' mode=' + r[1]);
    ng.check(r[4]!, run(() => calendar(r[2]!, r[3]!).adjust(r[0]!, Number(r[1]))), 'adjust(番号) ' + r[0] + ' mode=' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('営業日数', () => {
  const ng = new Mismatches();
  for (const r of readVectors('bd_count.csv')) {
    ng.check(r[4]!, run(() => calendar(r[2]!, r[3]!).countBusinessDays(r[0]!, r[1]!)), 'count ' + r[0] + '〜' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('締め日と支払日', () => {
  const ng = new Mismatches();
  for (const r of readVectors('payment.csv')) {
    ng.check(r[7]!, run(() => calendar(r[5]!, r[6]!).paymentDate(
      r[0]!, Number(r[1]), Number(r[2]), Number(r[3]), adjustOfCode(Number(r[4])))), 'payment ' + r.join(','));
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('月の n 番目の営業日', () => {
  const ng = new Mismatches();
  for (const r of readVectors('bd_nth.csv')) {
    ng.check(r[5]!, run(() => calendar(r[3]!, r[4]!).nthBusinessDayOfMonth(Number(r[0]), Number(r[1]), Number(r[2]))),
      'nth ' + r[0] + '-' + r[1] + ' n=' + r[2] + ' flags=' + r[3]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
  assert.equal(BusinessCalendar.GOVERNMENT.lastBusinessDayOfMonth(2026, 12), '2026-12-28');
  assert.equal(BusinessCalendar.GOVERNMENT.firstBusinessDayOfMonth(2027, 1), '2027-01-04');
});

test('営業日カレンダーのエラー', () => {
  assert.equal(kindOf(() => BusinessCalendar.STANDARD.isBusinessDay('2100-01-04')), 'RANGE');
  assert.ok(BusinessCalendar.of(0).isBusinessDay('2100-01-04'));
  assert.equal(kindOf(() => BusinessCalendar.STANDARD.addBusinessDays('2099-12-30', 5)), 'RANGE');
  assert.equal(kindOf(() => adjustOfCode(9)), 'INVALID');
  assert.equal(kindOf(() => BusinessCalendar.STANDARD.paymentDate('2026-01-01', -1, 1, 0, 'NONE')), 'INVALID');
  // 毎日休み → 無限ループせず INVALID
  const all: DateInput[] = [];
  for (let m = 1; m <= 12; m++) {
    const len = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]!;
    for (let d = 1; d <= len; d++) {
      all.push({ year: 2026, month: m, day: d });
    }
  }
  all.push('2027-01-01');
  assert.equal(kindOf(() => BusinessCalendar.of(0).withClosedDays(all).addBusinessDays('2025-12-31', 1)), 'INVALID');
  const modes: Adjust[] = ['NONE', 'FOLLOWING', 'PRECEDING', 'MODIFIED_FOLLOWING', 'MODIFIED_PRECEDING'];
  assert.equal(modes.map((m) => adjustOfCode(modes.indexOf(m))).join(), modes.join());
});

test('満年齢', () => {
  const ng = new Mismatches();
  for (const r of readVectors('age.csv')) {
    ng.check(r[2]!, run(() => Ages.age(r[0]!, r[1]!)), r[0] + ' ' + r[1]);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
  assert.equal(kindOf(() => Ages.age('2026-12-09', '2026-12-08')), 'INVALID');
});

test('小学校の入学年', () => {
  const ng = new Mismatches();
  for (const r of readVectors('school_entry.csv')) {
    ng.check(r[1]!, run(() => Ages.schoolEntryYear(r[0]!)), r[0]!);
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});
