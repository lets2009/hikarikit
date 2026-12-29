// ratio.rate・ratio.series。手本は Python 版 hikarikit/ratio/rate.py。
import { absB, invalid, isAsciiDigits, rangeError } from '../bizcore/index.js';
import {
  N_MAX, divRound, divRoundNock, fmtAns, fmtDec, needRows, pDigits, pMode, parseDec, parseDlist, pow10, realign,
  rescale,
} from '../bizcore/scaled.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const UNITS = [100n, 1000n, 1n];

/**
 * (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
 * 途中（mn × factor × 10^(d+sd−sn)）は 64 ビットを超えてよい。
 */
function decRatio(mn: bigint, sn: number, md: bigint, sd: number, factor: bigint, d: number, mode: number): bigint {
  let num = mn * factor;
  let den = md;
  if (den < 0n) {
    num = -num;
    den = -den;
  }
  return divRound(num, den, d + sd - sn, mode);
}

function colDec(rows: readonly (readonly string[])[], c: number): [bigint[], number] {
  const ps: [bigint, number][] = [];
  for (const r of rows) {
    /* node:coverage ignore next 2 */
    if (r.length <= c) throw invalid(null, '行の列が足りません', ec.ROW_TOO_SHORT); // 呼び出し側が先に列数を検査する
    ps.push(parseDec(r[c]!));
  }
  if (ps.length === 0) return [[], 0];
  let S = 0;
  for (const [, sc] of ps) if (sc > S) S = sc;
  return [ps.map(([m, sc]) => rescale(m, sc, S)), S];
}

function needFlag(v: number): number {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', com.BAD_ENUM);
  return v;
}

function sumB(xs: readonly bigint[]): bigint {
  let t = 0n;
  for (const x of xs) t += x;
  return t;
}

function seriesKey(s: string): [number, number] {
  const cp = Array.from(s);
  if (cp.length === 4 && isAsciiDigits(s)) {
    const y = Number(s);
    if (y < 1) throw rangeError('0000 年は扱えません', ec.YEAR_ZERO);
    return [0, y];
  }
  if (cp.length === 7 && cp[4] === '-' && isAsciiDigits(cp.slice(0, 4).join('')) && isAsciiDigits(cp.slice(5).join(''))) {
    const y = Number(cp.slice(0, 4).join(''));
    const mo = Number(cp.slice(5).join(''));
    if (mo < 1 || mo > 12) throw invalid(null, '月が不正です', ec.BAD_PERIOD_MONTH);
    if (y < 1) throw rangeError('0000 年は扱えません', ec.YEAR_ZERO);
    return [1, y * 12 + mo - 1];
  }
  throw invalid(null, '期の書き方が不正です', ec.BAD_PERIOD_TEXT);
}

/** 割合・伸び率（ratio.rate.*） */
export class Rate {
  static percent(numer: string, denom: string, unit: number, digits: number, mode: number): string | null {
    try {
      const [nm, ns] = parseDec(numer);
      const [dm, ds] = parseDec(denom);
      if (unit < 0 || unit > 2) throw invalid(null, '単位は 0〜2 です', com.BAD_ENUM);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (dm === 0n) return null;
      return fmtDec(decRatio(nm, ns, dm, ds, UNITS[unit]!, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RATE_PERCENT, [numer, denom, unit, digits, mode]);
    }
  }

  static share(values: readonly string[], digits: number, mode: number): string[] | null {
    try {
      const [xs, S] = parseDlist(values);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length === 0) return [];
      const total = sumB(xs);
      if (total === 0n) return null;
      return xs.map((x) => fmtDec(decRatio(x, S, total, S, 100n, d, m), d));
    } catch (err) {
      throw lookAt(err, ec.LOOK_RATE_SHARE, [values, digits, mode]);
    }
  }

  static shareFit(values: readonly string[], digits: number): string[] | null {
    try {
      const [xs] = parseDlist(values);
      const d = pDigits(digits);
      if (xs.some((x) => x < 0n)) throw invalid(null, '値が負です', ec.NEGATIVE_VALUE);
      if (xs.length === 0) return [];
      const total = sumB(xs);
      if (total === 0n) return null;
      const u = 100n * pow10(d);
      const fl: bigint[] = [];
      const rem: bigint[] = [];
      for (const x of xs) {
        fl.push((x * u) / total);
        rem.push((x * u) % total);
      }
      const left = u - sumB(fl);
      const order = xs.map((_, i) => i).sort((i, j) => (rem[i]! > rem[j]! ? -1 : rem[i]! < rem[j]! ? 1 : i - j));
      // order[:left]（left は 0 以上で件数未満）
      const n = Number(left);
      for (const i of order.slice(0, n)) fl[i]! += 1n;
      return fl.map((v) => fmtDec(v, d));
    } catch (err) {
      throw lookAt(err, ec.LOOK_RATE_SHARE_FIT, [values, digits]);
    }
  }

  static growth(current: string, previous: string, digits: number, mode: number): string | null {
    try {
      const [cm, cs] = parseDec(current);
      const [pm, ps] = parseDec(previous);
      const d = pDigits(digits);
      const m = pMode(mode);
      const s = Math.max(cs, ps);
      const c = rescale(cm, cs, s);
      const p = rescale(pm, ps, s);
      if (p === 0n) return null;
      return fmtDec(decRatio(c - p, s, absB(p), s, 100n, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RATE_GROWTH, [current, previous, digits, mode]);
    }
  }

  static achievement(actual: string, target: string, cap: string, digits: number, mode: number): string | null {
    try {
      const [am, as_] = parseDec(actual);
      const [tm, ts] = parseDec(target);
      const d = pDigits(digits);
      const m = pMode(mode);
      let capv: bigint | null = null;
      if (cap !== '') {
        const [cm, cs] = parseDec(cap);
        if (cm < 0n) throw invalid(null, '上限が負です', ec.NEGATIVE_VALUE);
        capv = divRoundNock(cm, 1n, d - cs, m);
      }
      if (am < 0n || tm < 0n) throw invalid(null, '実績・目標が負です', ec.NEGATIVE_VALUE);
      if (tm === 0n) return null;
      let v = decRatio(am, as_, tm, ts, 100n, d, m);
      if (capv !== null && v > capv) v = capv;
      return fmtAns(v, d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RATE_ACHIEVEMENT, [actual, target, cap, digits, mode]);
    }
  }

  static contribution(
    current: readonly string[], previous: readonly string[], kind: number, digits: number, mode: number,
  ): string[] | null {
    try {
      const [cs_, sc] = parseDlist(current);
      const [ps_, sp] = parseDlist(previous);
      const k = needFlag(kind);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (cs_.length !== ps_.length) throw invalid(null, '件数が違います', ec.COUNT_MISMATCH);
      if (cs_.length === 0) return [];
      const s = Math.max(sc, sp);
      const cs2 = realign(cs_, sc, s);
      const ps2 = realign(ps_, sp, s);
      const cAll = sumB(cs2);
      const pAll = sumB(ps2);
      const den = k === 0 ? pAll : cAll - pAll;
      if (den === 0n) return null;
      return cs2.map((c, i) => fmtDec(decRatio(c - ps2[i]!, s, den, s, 100n, d, m), d));
    } catch (err) {
      throw lookAt(err, ec.LOOK_RATE_CONTRIBUTION, [current, previous, kind, digits, mode]);
    }
  }

  static seriesChange(table: readonly (readonly string[])[], lag: number, digits: number, mode: number): string[][] {
    try {
      const rows = needRows(table);
      if (lag < 1 || lag > 1200) throw invalid(null, '期数は 1〜1200 です', ec.BAD_LAG);
      const d = pDigits(digits);
      const m = pMode(mode);
      for (const r of rows) {
        if (r.length < 2) throw invalid(null, '行の列が足りません', ec.ROW_TOO_SHORT);
      }
      const keys = rows.map((r) => seriesKey(r[0]!));
      const [xs, S] = colDec(rows, 1);
      if (rows.length === 0) return [];
      if (new Set(keys.map((k) => k[0])).size > 1) throw invalid(null, '期の書き方がそろっていません', ec.PERIOD_STYLE_MIXED);
      const pos = new Map<number, bigint>();
      keys.forEach(([, idx], i) => {
        if (pos.has(idx)) throw invalid(null, '同じ期が 2 回あります', ec.DUPLICATE_PERIOD);
        pos.set(idx, xs[i]!);
      });
      const out: string[][] = [];
      rows.forEach((r, i) => {
        const x = xs[i]!;
        const base = pos.get(keys[i]![1] - lag);
        if (base === undefined) out.push([r[0]!, fmtDec(x, S), '', '', '']);
        else if (base === 0n) out.push([r[0]!, fmtDec(x, S), fmtDec(base, S), '', '']);
        else {
          const ratio = decRatio(x, S, base, S, 100n, d, m);
          const growth = decRatio(x - base, S, absB(base), S, 100n, d, m);
          out.push([r[0]!, fmtDec(x, S), fmtDec(base, S), fmtDec(ratio, d), fmtDec(growth, d)]);
        }
      });
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_RATE_SERIES_CHANGE, [table, lag, digits, mode]);
    }
  }
}

/** 時系列（ratio.series.*） */
export class Series {
  static movingAverage(values: readonly string[], window: number, partial: number, digits: number, mode: number): string[] {
    try {
      const [xs, S] = parseDlist(values);
      if (window < 1 || window > N_MAX) throw invalid(null, '窓は 1〜100000 です', ec.BAD_WINDOW);
      const pt = needFlag(partial);
      const d = pDigits(digits);
      const m = pMode(mode);
      const pre: bigint[] = [0n];
      for (const x of xs) pre.push(pre[pre.length - 1]! + x);
      const out: string[] = [];
      for (let i = 0; i < xs.length; i++) {
        const lo = Math.max(0, i - window + 1);
        const cnt = i - lo + 1;
        if (cnt < window && pt === 0) out.push('');
        else out.push(fmtDec(divRound(pre[i + 1]! - pre[lo]!, BigInt(cnt), d - S, m), d));
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_SERIES_MOVING_AVERAGE, [values, window, partial, digits, mode]);
    }
  }

  static cumulative(values: readonly string[]): string[] {
    try {
      const [xs, S] = parseDlist(values);
      const out: string[] = [];
      let t = 0n;
      for (const x of xs) {
        t += x;
        out.push(fmtAns(t, S));
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_SERIES_CUMULATIVE, [values]);
    }
  }

  static cumulativeShare(values: readonly string[], digits: number, mode: number): string[] | null {
    try {
      const [xs, S] = parseDlist(values);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length === 0) return [];
      const total = sumB(xs);
      if (total === 0n) return null;
      const out: string[] = [];
      let t = 0n;
      for (const x of xs) {
        t += x;
        out.push(fmtDec(decRatio(t, S, total, S, 100n, d, m), d));
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_SERIES_CUMULATIVE_SHARE, [values, digits, mode]);
    }
  }

  static index(values: readonly string[], basePos: number, digits: number, mode: number): string[] | null {
    try {
      const [xs, S] = parseDlist(values);
      if (basePos < 1) throw invalid(null, '基準の位置は 1 以上です', ec.BAD_BASE_POSITION);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (basePos > xs.length) throw invalid(null, '基準の位置が件数を超えています', ec.BAD_BASE_POSITION);
      const base = xs[basePos - 1]!;
      if (base === 0n) return null;
      return xs.map((x) => fmtDec(decRatio(x, S, base, S, 100n, d, m), d));
    } catch (err) {
      throw lookAt(err, ec.LOOK_SERIES_INDEX, [values, basePos, digits, mode]);
    }
  }
}
