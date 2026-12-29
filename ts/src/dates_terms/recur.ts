// 繰り返しの予定（関数 id `dates.terms.recur_next`）。
import { invalid, parseSpec, rangeError, specInt } from '../bizcore/index.js';
import {
  HikariKitDateError, LIST_LIMIT as STEP_LIMIT, MAX_ORD, MIN_ORD, dateOf, dim, fdiv, fromOrd, isoWd, mod, ordOf, toOrd,
} from '../dates_calc/core.js';
import { isBd, parseCalendar } from '../dates_calendar/calendar.js';
import type { Cal } from '../dates_calendar/calendar.js';
import { needMonth, needYear } from '../dates_calc/core.js';
import { LIST_LIMIT } from './util.js';
import * as bec from '../bizcore/error_codes.js';
import * as dtec from '../dates/error_codes.js';
import * as calec from '../dates_calendar/error_codes.js';
import * as ec from './error_codes.js';
import { lookAt, lookDate } from '../com_error_detail.js';

const REC_COMMON = ['type', 'include', 'adjust'];
const REC_KEYS: Record<string, string[]> = {
  daily: ['interval'],
  weekly: ['interval', 'weekday'],
  monthly_day: ['interval', 'day', 'short'],
  monthly_end: ['interval'],
  monthly_nth: ['interval', 'nth', 'weekday'],
  monthly_bd: ['interval', 'nth'],
  yearly: ['interval', 'month', 'day', 'short'],
};
const REC_INTERVAL_MAX: Record<string, number> = {
  daily: 3700, weekly: 520, monthly_day: 120, monthly_end: 120, monthly_nth: 120, monthly_bd: 120, yearly: 100,
};
const WD = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const REC_SCAN_LIMIT = 200000;
/** 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか */
const REC_BACK = 62;

interface Rule {
  type: string;
  interval: number;
  include: number;
  adjust: number;
  short?: string;
  weekday?: number[];
  weekday1?: number;
  day?: number;
  nth?: number;
  month?: number;
}

function parseRule(rule: string): Rule {
  const allowed = new Set<string>(REC_COMMON);
  for (const ks of Object.values(REC_KEYS)) for (const k of ks) allowed.add(k);
  const spec = parseSpec(rule, [...allowed].sort());
  const typ = spec.get('type');
  if (typ === undefined || !Object.prototype.hasOwnProperty.call(REC_KEYS, typ)) throw invalid('type', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
  for (const k of spec.keys()) {
    if (!REC_COMMON.includes(k) && !REC_KEYS[typ]!.includes(k)) throw invalid(k, '一緒に使えない名前が書かれています', ec.SPEC_KEY_NOT_ALLOWED);
  }
  const r: Rule = {
    type: typ,
    interval: Number(specInt(spec, 'interval', { lo: 1, hi: REC_INTERVAL_MAX[typ]!, default: 1n })),
    include: Number(specInt(spec, 'include', { lo: 0, hi: 1, default: 0n })),
    adjust: Number(specInt(spec, 'adjust', { lo: 0, hi: 4, default: 0n })),
  };
  if (REC_KEYS[typ]!.includes('short')) {
    const sh = spec.get('short') ?? 'clip';
    if (sh !== 'clip' && sh !== 'skip') throw invalid('short', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
    r.short = sh;
  }
  if (typ === 'weekly') {
    if (!spec.has('weekday')) throw invalid('weekday', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
    const items = spec.get('weekday')!.split(',');
    if (items.some((t) => !WD.includes(t))) throw invalid('weekday', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
    r.weekday = [...new Set(items.map((t) => WD.indexOf(t) + 1))].sort((a, b) => a - b);
  }
  if (typ === 'monthly_day') r.day = Number(specInt(spec, 'day', { lo: 1, hi: 31 }));
  if (typ === 'monthly_nth') {
    const nth = Number(specInt(spec, 'nth', { lo: -5, hi: 5 }));
    if (nth === 0) throw invalid('nth', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
    r.nth = nth;
    const wd = spec.get('weekday');
    if (wd === undefined || !WD.includes(wd)) throw invalid('weekday', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
    r.weekday1 = WD.indexOf(wd) + 1;
  }
  if (typ === 'monthly_bd') {
    const nth = Number(specInt(spec, 'nth', { lo: -23, hi: 23 }));
    if (nth === 0) throw invalid('nth', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
    r.nth = nth;
  }
  if (typ === 'yearly') {
    r.month = Number(specInt(spec, 'month', { lo: 1, hi: 12 }));
    r.day = Number(specInt(spec, 'day', { lo: 1, hi: 31 }));
    if (r.day > dim(2000, r.month)) throw invalid('day', '繰り返しの規則の種類か値が不正です', ec.BAD_RULE);
  }
  return r;
}

/** anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す。9999-12-31 を超えたら終わり */
function* candidates(r: Rule, anchor: number, lo: number, cal: Budget): Generator<number> {
  const typ = r.type;
  const itv = r.interval;
  let scans = 0;
  if (typ === 'daily') {
    let k = Math.max(0, -fdiv(anchor - lo, itv));
    for (;;) {
      const c = anchor + k * itv;
      if (c > MAX_ORD) return;
      yield c;
      k += 1;
    }
  }
  if (typ === 'weekly') {
    const w0 = anchor - (isoWd(anchor) - 1);
    const stp = 7 * itv;
    let k = Math.max(0, fdiv(lo - w0, stp));
    for (;;) {
      const base = w0 + k * stp;
      if (base > MAX_ORD) return;
      for (const wd of r.weekday!) {
        const c = base + wd - 1;
        if (c >= anchor && c >= lo) {
          if (c > MAX_ORD) return;
          yield c;
        }
      }
      k += 1;
    }
  }
  const [ay, am] = fromOrd(anchor);
  if (typ === 'yearly') {
    let k = Math.max(0, fdiv(fromOrd(lo)[0] - ay, itv));
    for (;;) {
      const y = ay + k * itv;
      if (y > 9999) return;
      scans += 1;
      if (scans > REC_SCAN_LIMIT) throw rangeError('探す範囲が広すぎます', ec.SEARCH_TOO_WIDE);
      const mo = r.month!;
      const d = r.day!;
      let c: number | null;
      if (d <= dim(y, mo)) c = toOrd(y, mo, d);
      else if (r.short === 'clip') c = toOrd(y, mo, dim(y, mo));
      else c = null;
      if (c !== null && c >= anchor && c >= lo) yield c;
      k += 1;
    }
  }
  const idx0 = ay * 12 + am - 1;
  const [ly, lm] = fromOrd(lo);
  let k = Math.max(0, fdiv(ly * 12 + lm - 1 - idx0, itv));
  for (;;) {
    const t = idx0 + k * itv;
    const y = fdiv(t, 12);
    const m = mod(t, 12) + 1;
    if (y > 9999) return;
    scans += 1;
    if (scans > REC_SCAN_LIMIT) throw rangeError('探す範囲が広すぎます', ec.SEARCH_TOO_WIDE);
    const dm = dim(y, m);
    let c: number | null = null;
    if (typ === 'monthly_day') {
      if (r.day! <= dm) c = toOrd(y, m, r.day!);
      else if (r.short === 'clip') c = toOrd(y, m, dm);
    } else if (typ === 'monthly_end') {
      c = toOrd(y, m, dm);
    } else if (typ === 'monthly_nth') {
      const nth = r.nth!;
      const wd = r.weekday1!;
      let day: number;
      if (nth > 0) {
        const first = toOrd(y, m, 1);
        day = 1 + mod(wd - isoWd(first), 7) + (nth - 1) * 7;
      } else {
        const last = toOrd(y, m, dm);
        day = dm - mod(isoWd(last) - wd, 7) - (-nth - 1) * 7;
      }
      if (day >= 1 && day <= dm) c = toOrd(y, m, day);
    } else { // monthly_bd
      try {
        c = cal.nthBd(y, m, r.nth!);
      } catch (e) {
        if (!(e instanceof HikariKitDateError) || e.kind !== 'INVALID') throw e;
      }
    }
    if (c !== null && c >= anchor && c >= lo) yield c;
    k += 1;
  }
}

/**
 * カレンダーを引く回数の上限（1 回の呼び出しで。休みが多い定義でも計算の時間を抑える。超えたら !RANGE）。
 * 数えるのは「その日が営業日か」を調べた回数: 寄せる（その日 1 回＋次・前へ 1 日ずつ）と、第 n 営業日（月の頭か末から 1 日ずつ）。
 */
const REC_BD_BUDGET = 300000;

/** カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本 tools/dates_terms_ref.py の _Budget と同じ順で数える） */
class Budget {
  n = 0;

  constructor(readonly cal: Cal) {}

  bd(d: number): boolean {
    this.n += 1;
    if (this.n > REC_BD_BUDGET) throw rangeError('カレンダーを調べる回数が多すぎます', ec.SEARCH_TOO_WIDE);
    return isBd(this.cal, d);
  }

  step(d: number, direction: number): number {
    let c = d;
    for (let i = 0; i < STEP_LIMIT; i++) {
      c += direction;
      if (c < MIN_ORD || c > MAX_ORD) throw rangeError('日付が扱える範囲の外です', dtec.DATE_OUT_OF_RANGE);
      if (this.bd(c)) return c;
    }
    throw rangeError('3,700 日探しても営業日がありません', calec.NO_BUSINESS_DAY_IN_LIMIT);
  }

  adjust(d: number, mode: number): number {
    if (mode === 0 || this.bd(d)) return d;
    if (mode === 1) return this.step(d, 1);
    if (mode === 2) return this.step(d, -1);
    const ym = fromOrd(d);
    const same = (x: number): boolean => {
      const t = fromOrd(x);
      return t[0] === ym[0] && t[1] === ym[1];
    };
    if (mode === 3) {
      const f = this.step(d, 1);
      return same(f) ? f : this.step(d, -1);
    }
    const p = this.step(d, -1);
    return same(p) ? p : this.step(d, 1);
  }

  nthBd(y: number, m: number, k: number): number {
    // k は 0 でない（規則の読み取りで nth=0 を弾く）
    needMonth(m);
    needYear(y);
    const first = toOrd(y, m, 1);
    const end = first + dim(y, m);
    let c = 0;
    if (k > 0) {
      for (let d = first; d < end; d++) {
        if (this.bd(d)) {
          c += 1;
          if (c === k) return d;
        }
      }
    } else {
      for (let d = end - 1; d >= first; d--) {
        if (this.bd(d)) {
          c += 1;
          if (c === -k) return d;
        }
      }
    }
    throw new HikariKitDateError('INVALID', 'その月に無い営業日です', dtec.NOT_ENOUGH_BUSINESS_DAYS);
  }
}

/** 繰り返しの予定（関数 id `dates.terms.recur_next`） */
export class Recur {
  /**
   * 規則 rule（`type=monthly_nth;nth=2;weekday=tue` など）の予定を、起点 anchor から数えて fromDate より後（`include=1` ならその日も）の
   * n 件（1〜3700）返す。休みの日の寄せ方は規則の `adjust`。9999-12-31 までに n 件なければ !RANGE。
   */
  static recurNext(rule: string, anchor: string, fromDate: string, n: number, calendar: string): string[] {
    try {
      const r = parseRule(rule);
      if (n < 1) throw invalid(null, '個数は 1 以上です', ec.BAD_COUNT);
      if (n > LIST_LIMIT) throw rangeError('個数は 3700 までです', bec.TOO_MANY_ITEMS);
      const cal = new Budget(parseCalendar(calendar));
      const a = ordOf(anchor);
      const f = ordOf(fromDate);
      const lo = Math.max(a, f + (r.include ? 0 : 1));
      const rawLo = Math.max(a, lo - REC_BACK);
      const out: string[] = [];
      let last = 0;
      for (const c of candidates(r, a, rawLo, cal)) {
        const adj = cal.adjust(c, r.adjust);
        if (adj <= last) continue;
        last = adj;
        if (adj >= lo) {
          out.push(dateOf(adj));
          if (out.length === n) return out;
        }
      }
      throw rangeError('予定が 9999-12-31 までに足りません', dtec.DATE_OUT_OF_RANGE);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TERMS_RECUR_NEXT, [rule, lookDate(anchor), lookDate(fromDate), n, calendar]);
    }
  }
}
