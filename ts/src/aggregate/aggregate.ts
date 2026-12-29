// aggregate.period・age・histogram・cross・group。手本は Python 版 hikarikit/aggregate/aggregate.py。
// 日付は通日（number）で持つ。月度は dates_terms の Terms.fiscalMonth を使う（グループ A の担当）。
import { floorDiv, invalid, parseSpec, rangeError, specInt } from '../bizcore/index.js';
import {
  DIG_FRAC, ck, fmtAns, fmtDec, needList, needRows, parseDec, parseDlist, realign, rescale, sDec, scaledDiv,
} from '../bizcore/scaled.js';
import { dateOf, dim, fromOrd, toOrd } from '../dates_calc/core.js';
import { fiscalHalf, fiscalQuarter, fiscalYear, isoWeek, isoWeekYear } from '../dates_calc/calc.js';
import { Terms } from '../dates_terms/index.js';
import * as ec from './error_codes.js';
import * as bec from '../bizcore/error_codes.js';
import * as com from '../com_error_codes.js';
import * as cec from '../dates_calc/error_codes.js';
import { lookAt } from '../com_error_detail.js';

type Rows = readonly (readonly string[])[];

const SPAN_MAX = 36600;
const AGE_MAX = 200;
const HIST_MAX = 10000;

const ISO = /^([0-9]{4})-([0-9]{2})-([0-9]{2})$/;

/** コードポイントの順（Python の str の比べ方）。 */
function cmpCp(a: string, b: string): number {
  const x = Array.from(a);
  const y = Array.from(b);
  const n = Math.min(x.length, y.length);
  for (let i = 0; i < n; i++) {
    const p = x[i]!.codePointAt(0)!;
    const q = y[i]!.codePointAt(0)!;
    if (p !== q) return p < q ? -1 : 1;
  }
  return x.length - y.length;
}

function sortedCp(items: Iterable<string>): string[] {
  return [...items].sort(cmpCp);
}

/** YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID。 */
function pdate(s: string): number {
  const m = typeof s === 'string' ? ISO.exec(s) : null;
  if (m === null) throw invalid(null, '日付の形が不正です', cec.DATE_FORMAT);
  const y = Number(m[1]);
  const mo = Number(m[2]);
  const d = Number(m[3]);
  if (y < 1 || mo < 1 || mo > 12 || d < 1 || d > dim(y, mo)) throw invalid(null, '存在しない日付です', com.NO_SUCH_DATE);
  return toOrd(y, mo, d);
}

function colDec(rows: Rows, c: number): [bigint[], number] {
  const ps: [bigint, number][] = [];
  for (const r of rows) {
    if (r.length <= c) throw invalid(null, '行の列が足りません', ec.ROW_TOO_SHORT);
    ps.push(parseDec(r[c]!));
  }
  if (ps.length === 0) return [[], 0];
  let S = 0;
  for (const [, sc] of ps) if (sc > S) S = sc;
  return [ps.map(([m, sc]) => rescale(m, sc, S)), S];
}

function sumB(xs: readonly bigint[]): bigint {
  let t = 0n;
  for (const x of xs) t += x;
  return t;
}

function pad(n: number, w: number): string {
  return String(n).padStart(w, '0');
}

const PERIOD_KNOWN = ['start', 'closing', 'naming', 'fill'];

/** 指定を読む。start は単位 3〜5、closing は単位 7 で必須。 */
function periodArgs(spec: string, unit: number): [number, number, number, number] {
  const sp = parseSpec(spec, PERIOD_KNOWN);
  if ((unit === 3 || unit === 4 || unit === 5) && !sp.has('start')) throw invalid('start', 'start が必要です', bec.SPEC_MISSING_NAME);
  if (unit === 7 && !sp.has('closing')) throw invalid('closing', 'closing が必要です', bec.SPEC_MISSING_NAME);
  const start = Number(specInt(sp, 'start', { lo: 1, hi: 12, default: 4 }));
  const closing = Number(specInt(sp, 'closing', { lo: 0, hi: 31, default: 31 }));
  const naming = Number(specInt(sp, 'naming', { lo: 0, hi: 1, default: 0 }));
  if (unit === 7 && naming === 1 && closing > 28) throw invalid('naming', 'naming=1 の締め日は 0〜28 です', ec.BAD_NAMING_CLOSING);
  const fill = Number(specInt(sp, 'fill', { lo: 0, hi: 1, default: 0 }));
  return [start, closing, naming, fill];
}

function needUnit(unit: number): number {
  if (unit < 0 || unit > 7) throw invalid(null, '単位は 0〜7 です', com.BAD_ENUM);
  return unit;
}

function periodLabel(n: number, unit: number, start: number, closing: number, naming: number): string {
  const ds = dateOf(n);
  if (unit === 0) return ds;
  if (unit === 1) return `${pad(isoWeekYear(ds), 4)}-W${pad(isoWeek(ds), 2)}`;
  const [y, mo] = fromOrd(n);
  if (unit === 2) return `${pad(y, 4)}-${pad(mo, 2)}`;
  if (unit === 3) return `${pad(fiscalYear(ds, start), 4)}-Q${fiscalQuarter(ds, start)}`;
  if (unit === 4) return `${pad(fiscalYear(ds, start), 4)}-H${fiscalHalf(ds, start)}`;
  if (unit === 5) return pad(fiscalYear(ds, start), 4);
  if (unit === 6) return pad(y, 4);
  return Terms.fiscalMonth(ds, closing, naming);
}

function allLabels(n1: number, n2: number, unit: number, start: number, closing: number, naming: number): string[] {
  if (n2 - n1 > SPAN_MAX) throw rangeError('期間が長すぎます', ec.PERIOD_TOO_LONG);
  const seen = new Set<string>();
  for (let n = n1; n <= n2; n++) seen.add(periodLabel(n, unit, start, closing, naming));
  return sortedCp(seen);
}

/** 期間の名前（aggregate.period.*） */
export class Period {
  static periodOf(date: string, unit: number, spec: string): string {
    try {
      const d = pdate(date);
      const u = needUnit(unit);
      const [start, closing, naming] = periodArgs(spec, u);
      return periodLabel(d, u, start, closing, naming);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PERIOD_PERIOD_OF, [date, unit, spec]);
    }
  }

  static listPeriods(fromDate: string, toDate: string, unit: number, spec: string): string[] {
    try {
      const a = pdate(fromDate);
      const b = pdate(toDate);
      const u = needUnit(unit);
      const [start, closing, naming] = periodArgs(spec, u);
      if (a > b) throw invalid(null, '開始が終了より後です', cec.PERIOD_REVERSED);
      return allLabels(a, b, u, start, closing, naming);
    } catch (err) {
      throw lookAt(err, ec.LOOK_PERIOD_LIST_PERIODS, [fromDate, toDate, unit, spec]);
    }
  }

  static byPeriod(table: Rows, unit: number, spec: string): string[][] {
    try {
      const rows = needRows(table);
      const u = needUnit(unit);
      const [start, closing, naming, fill] = periodArgs(spec, u);
      const dates: number[] = [];
      for (const r of rows) {
        if (r.length < 2) throw invalid(null, '行の列が足りません', ec.ROW_TOO_SHORT);
        dates.push(pdate(r[0]!));
      }
      const [xs, S] = colDec(rows, 1);
      if (rows.length === 0) return [];
      const agg = new Map<string, [number, bigint]>();
      dates.forEach((d, i) => {
        const lab = periodLabel(d, u, start, closing, naming);
        const cur = agg.get(lab) ?? [0, 0n];
        agg.set(lab, [cur[0] + 1, cur[1] + xs[i]!]);
      });
      let labs: string[];
      if (fill) {
        let mn = dates[0]!;
        let mx = dates[0]!;
        for (const d of dates) {
          if (d < mn) mn = d;
          if (d > mx) mx = d;
        }
        labs = allLabels(mn, mx, u, start, closing, naming);
      } else labs = sortedCp(agg.keys());
      return labs.map((lab) => {
        const v = agg.get(lab) ?? [0, 0n];
        return [lab, String(v[0]), fmtAns(v[1], S)];
      });
    } catch (err) {
      throw lookAt(err, ec.LOOK_PERIOD_BY_PERIOD, [table, unit, spec]);
    }
  }
}

function ageOf(birth: number, on: number): number {
  const [by, bm, bd] = fromOrd(birth);
  const [oy, om, od] = fromOrd(on);
  let a = oy - by;
  if (om * 100 + od < bm * 100 + bd) a -= 1;
  return a;
}

function needBand(width: number, openFrom: number): void {
  if (width < 1 || width > 100) throw invalid(null, '幅は 1〜100 です', ec.BAD_BAND_WIDTH);
  if (openFrom < 0 || openFrom > AGE_MAX) throw invalid(null, 'まとめる年齢は 0〜200 です', ec.BAD_OPEN_FROM);
  if (openFrom > 0 && openFrom % width !== 0) throw invalid(null, 'まとめる年齢は幅の倍数です', ec.BAD_OPEN_FROM);
}

/** 年齢階級（aggregate.age.*） */
export class Age {
  static ageBand(age: number, width: number, openFrom: number): string {
    try {
      if (age < 0) throw invalid(null, '年齢が負です', ec.AGE_NEGATIVE);
      if (age > AGE_MAX) throw rangeError('年齢は 200 までです', ec.AGE_TOO_LARGE);
      needBand(width, openFrom);
      if (openFrom > 0 && age >= openFrom) return `${openFrom}+`;
      const lo = Math.floor(age / width) * width;
      return `${lo}-${lo + width - 1}`;
    } catch (err) {
      throw lookAt(err, ec.LOOK_AGE_AGE_BAND, [age, width, openFrom]);
    }
  }

  static byAgeBand(births: readonly string[], asof: string, width: number, openFrom: number): string[][] {
    try {
      const bs = needList(births);
      const on = pdate(asof);
      needBand(width, openFrom);
      const ds = bs.map((b) => pdate(b));
      if (ds.some((d) => d > on)) throw invalid(null, '基準日より後の生年月日があります', ec.BIRTH_AFTER_BASE_DATE);
      if (ds.length === 0) return [];
      const ages = ds.map((d) => ageOf(d, on));
      if (Math.max(...ages) > AGE_MAX) throw rangeError('年齢は 200 までです', ec.AGE_TOO_LARGE);
      const key = ages.map((a) => (openFrom > 0 && a >= openFrom ? openFrom : Math.floor(a / width) * width));
      const lo = Math.min(...key);
      const hi = Math.max(...key);
      const cnt = new Map<number, number>();
      for (const k of key) cnt.set(k, (cnt.get(k) ?? 0) + 1);
      const out: string[][] = [];
      let k = lo;
      while (k <= hi) {
        const lab = openFrom > 0 && k >= openFrom ? `${openFrom}+` : `${k}-${k + width - 1}`;
        out.push([lab, String(cnt.get(k) ?? 0)]);
        k += width;
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_AGE_BY_AGE_BAND, [births, asof, width, openFrom]);
    }
  }
}

const HIST_KNOWN = ['width', 'start', 'right'];

function classIndex(x: bigint, w: bigint, st: bigint, right: number): bigint {
  const q = x - st;
  if (right === 0) return floorDiv(q, w);
  return -floorDiv(-q, w) - 1n;
}

function maxN(...v: number[]): number {
  return Math.max(...v);
}

/** 度数分布（aggregate.histogram.*） */
export class Histogram {
  static bins(values: readonly string[], spec: string): string[][] {
    try {
      const [xs, S] = parseDlist(values);
      const sp = parseSpec(spec, HIST_KNOWN, ['width']);
      const [wm, ws] = sDec(sp, 'width');
      const [sm, ss] = sp.has('start') ? sDec(sp, 'start') : ([0n, 0] as [bigint, number]);
      const right = Number(specInt(sp, 'right', { lo: 0, hi: 1, default: 0 }));
      if (wm <= 0n) throw invalid('width', '階級の幅は正です', ec.BAD_CLASS_WIDTH);
      if (xs.length === 0) return [];
      const sh = maxN(S, ws, ss);
      const xs2 = realign(xs, S, sh);
      const w = rescale(wm, ws, sh);
      const st = rescale(sm, ss, sh);
      const ks = xs2.map((x) => classIndex(x, w, st, right));
      let k0 = ks[0]!;
      let k1 = ks[0]!;
      for (const k of ks) {
        if (k < k0) k0 = k;
        if (k > k1) k1 = k;
      }
      if (k1 - k0 + 1n > BigInt(HIST_MAX)) throw rangeError('階級が多すぎます', ec.TOO_MANY_CLASSES);
      const cnt = new Map<bigint, number>();
      for (const k of ks) cnt.set(k, (cnt.get(k) ?? 0) + 1);
      const out: string[][] = [];
      for (let k = k0; k <= k1; k++) {
        const lo = st + k * w;
        out.push([fmtAns(lo, sh), fmtAns(lo + w, sh), String(cnt.get(k) ?? 0)]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_HISTOGRAM_BINS, [values, spec]);
    }
  }

  static classOf(value: string, width: string, start: string, right: number): string[] {
    try {
      const [vm, vs] = parseDec(value);
      const [wm, ws] = parseDec(width);
      const [sm, ss] = parseDec(start);
      if (right < 0 || right > 1) throw invalid(null, 'right は 0 か 1 です', com.BAD_ENUM);
      if (wm <= 0n) throw invalid(null, '階級の幅は正です', ec.BAD_CLASS_WIDTH);
      const sh = maxN(vs, ws, ss);
      const x = rescale(vm, vs, sh);
      const w = rescale(wm, ws, sh);
      const st = rescale(sm, ss, sh);
      const k = classIndex(x, w, st, right);
      const lo = st + k * w;
      return [fmtAns(lo, sh), fmtAns(lo + w, sh)];
    } catch (err) {
      throw lookAt(err, ec.LOOK_HISTOGRAM_CLASS_OF, [value, width, start, right]);
    }
  }
}

const CROSS_KNOWN = ['agg', 'order', 'total', 'label'];
const GROUP_KNOWN = ['order', 'digits', 'mode'];

function orderKeys(keysInOrder: Iterable<string>, order: string): string[] {
  return order === 'first' ? [...keysInOrder] : sortedCp(keysInOrder);
}

/** クロス集計（aggregate.cross.*） */
export class Cross {
  static crosstab(table: Rows, spec: string): string[][] {
    try {
      const rows = needRows(table);
      const sp = parseSpec(spec, CROSS_KNOWN);
      const agg = sp.get('agg') ?? 'sum';
      const order = sp.get('order') ?? 'first';
      const total = Number(specInt(sp, 'total', { lo: 0, hi: 1, default: 0 }));
      const label = sp.get('label') ?? '合計';
      if (agg !== 'sum' && agg !== 'count') throw invalid('agg', 'agg は sum か count です', ec.BAD_AGG);
      if (order !== 'first' && order !== 'asc') throw invalid('order', 'order は first か asc です', ec.BAD_ORDER);
      for (const r of rows) {
        if (r.length < (agg === 'sum' ? 3 : 2)) throw invalid(null, '行の列が足りません', ec.ROW_TOO_SHORT);
      }
      let xs: bigint[];
      let S: number;
      if (agg === 'sum') [xs, S] = colDec(rows, 2);
      else [xs, S] = [new Array<bigint>(rows.length).fill(0n), 0];
      if (rows.length === 0) return [];
      const rk = new Set<string>();
      const ckk = new Set<string>();
      for (const r of rows) {
        rk.add(r[0]!);
        ckk.add(r[1]!);
      }
      const rkeys = orderKeys(rk, order);
      const ckeys = orderKeys(ckk, order);
      const cell = new Map<string, Map<string, bigint>>();
      rows.forEach((r, i) => {
        let m = cell.get(r[0]!);
        if (m === undefined) {
          m = new Map();
          cell.set(r[0]!, m);
        }
        m.set(r[1]!, (m.get(r[1]!) ?? 0n) + (agg === 'sum' ? xs[i]! : 1n));
      });
      const f = (v: bigint): string => (agg === 'sum' ? fmtAns(v, S) : String(ck(v)));
      const out: string[][] = [['', ...ckeys, ...(total ? [label] : [])]];
      const coltot: bigint[] = new Array<bigint>(ckeys.length).fill(0n);
      let grand = 0n;
      for (const rkey of rkeys) {
        const line = [rkey];
        let rt = 0n;
        ckeys.forEach((ckey, j) => {
          const v = cell.get(rkey)?.get(ckey) ?? 0n;
          line.push(f(v));
          rt += v;
          coltot[j]! += v;
        });
        grand += rt;
        if (total) line.push(f(rt));
        out.push(line);
      }
      if (total) out.push([label, ...coltot.map((v) => f(v)), f(grand)]);
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CROSS_CROSSTAB, [table, spec]);
    }
  }
}

/** キーごとの集計（aggregate.group.*） */
export class Group {
  static groupBy(table: Rows, spec: string): string[][] {
    try {
      const rows = needRows(table);
      const sp = parseSpec(spec, GROUP_KNOWN);
      const order = sp.get('order') ?? 'first';
      const d = Number(specInt(sp, 'digits', { lo: 0, hi: DIG_FRAC, default: 2 }));
      const m = Number(specInt(sp, 'mode', { lo: 0, hi: 3, default: 1 }));
      if (order !== 'first' && order !== 'asc') throw invalid('order', 'order は first か asc です', ec.BAD_ORDER);
      const [xs, S] = colDec(rows, 1);
      if (rows.length === 0) return [];
      const g = new Map<string, bigint[]>();
      rows.forEach((r, i) => {
        const k = r[0]!;
        const l = g.get(k);
        if (l === undefined) g.set(k, [xs[i]!]);
        else l.push(xs[i]!);
      });
      const out: string[][] = [];
      for (const key of orderKeys(g.keys(), order)) {
        const v = g.get(key)!;
        const t = sumB(v);
        let mn = v[0]!;
        let mx = v[0]!;
        for (const x of v) {
          if (x < mn) mn = x;
          if (x > mx) mx = x;
        }
        out.push([key, String(v.length), fmtAns(t, S), fmtDec(mn, S), fmtDec(mx, S), fmtDec(scaledDiv(t, BigInt(v.length), S, d, m), d)]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_GROUP_GROUP_BY, [table, spec]);
    }
  }
}
