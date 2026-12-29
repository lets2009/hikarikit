// stats.basic: 基本の統計。値の一覧は小数の文字列の配列（空の配列は 0 件）。手本は Python 版 hikarikit/stats/basic.py。
// 小数は bizcore.scaled の「整数（bigint）＋桁数」で持つ。途中の値は bigint なので 64 ビットを超えてよい。
import { invalid, roundDiv } from '../bizcore/index.js';
import {
  ck, fmtAns, fmtDec, pDigits, pMode, parseDec, parseDlist, pow10, scaledDiv, sqrtRatioRound,
} from '../bizcore/scaled.js';
import * as bec from '../bizcore/error_codes.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

function cmp(a: bigint, b: bigint): number {
  return a < b ? -1 : a > b ? 1 : 0;
}

function modeCounts(xs: readonly bigint[]): Map<bigint, number> {
  const cnt = new Map<bigint, number>();
  for (const x of xs) cnt.set(x, (cnt.get(x) ?? 0) + 1);
  return cnt;
}

/**
 * 昇順の ys（整数）の p=a/b 分位を有理数 [分子, 分母] で返す。方法 1〜9 は Hyndman & Fan (1996)。
 * 途中の積（値 × 分母）は 64 ビットを超えてよい。
 */
function quantileRat(ys: readonly bigint[], a: bigint, b: bigint, method: number): [bigint, bigint] {
  const n = BigInt(ys.length);
  const X = (k: bigint): bigint => {
    if (k < 1n) return ys[0]!;
    if (k > n) return ys[ys.length - 1]!;
    return ys[Number(k) - 1]!;
  };
  const fdiv = (x: bigint, y: bigint): [bigint, bigint] => {
    let q = x / y;
    let r = x % y;
    if (r < 0n) {
      q -= 1n;
      r += y;
    }
    return [q, r];
  };
  if (method === 1) {
    const j = (n * a + b - 1n) / b;
    return [X(j), 1n];
  }
  if (method === 2) {
    const na2 = n * a;
    if (na2 % b === 0n) {
      const j = na2 / b;
      return [X(j) + X(j + 1n), 2n];
    }
    return [X((na2 + b - 1n) / b), 1n];
  }
  if (method === 3) {
    const H = 2n * n * a - b;
    const D2 = 2n * b;
    const [j, r] = fdiv(H, D2);
    const gamma0 = r === 0n && j % 2n === 0n;
    return [gamma0 ? X(j) : X(j + 1n), 1n];
  }
  const na = n * a;
  let H: bigint;
  let Dn: bigint;
  if (method === 4) {
    H = na;
    Dn = b;
  } else if (method === 5) {
    H = 2n * na + b;
    Dn = 2n * b;
  } else if (method === 6) {
    H = (n + 1n) * a;
    Dn = b;
  } else if (method === 7) {
    H = (n - 1n) * a + b;
    Dn = b;
  } else if (method === 8) {
    H = (3n * n + 1n) * a + b;
    Dn = 3n * b;
  } else {
    H = (8n * n + 2n) * a + 3n * b;
    Dn = 8n * b;
  }
  const [j, r] = fdiv(H, Dn);
  return [X(j) * (Dn - r) + X(j + 1n) * r, Dn];
}

/** 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ [分子, 分母] */
function parseP(p: string): [bigint, bigint] {
  const [m, s] = parseDec(p);
  if (s > 4 || m < 0n || m > 10n ** BigInt(s)) throw invalid(null, '位置は 0〜1（小数点以下 4 桁まで）です', ec.BAD_QUANTILE_POSITION);
  return [m, 10n ** BigInt(s)];
}

function needMethod(method: number): number {
  if (method < 1 || method > 9) throw invalid(null, '方法は 1〜9 です', com.BAD_ENUM);
  return method;
}

function needFlag(v: number): number {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', com.BAD_ENUM);
  return v;
}

/**
 * n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい。
 * 最大で n=10^5・|x−x0|<2×10^15 のとき約 4×10^40（136 ビット）。
 */
function ss(xs: readonly bigint[]): bigint {
  const n = BigInt(xs.length);
  let t = 0n;
  let q = 0n;
  for (const x of xs) {
    const r = x - xs[0]!;
    t += r;
    q += r * r;
  }
  return n * q - t * t;
}

function varDen(n: number, kind: number): bigint {
  const b = BigInt(n);
  return kind === 0 ? b * b : b * (b - 1n);
}

function sumB(xs: readonly bigint[]): bigint {
  let t = 0n;
  for (const x of xs) t += x;
  return t;
}

/** 基本の統計（stats.basic.*） */
export class Stats {
  static count(values: readonly string[]): number {
    try {
      const [xs] = parseDlist(values);
      return xs.length;
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_COUNT, [values]);
    }
  }

  static sum(values: readonly string[]): string {
    try {
      const [xs, S] = parseDlist(values);
      return fmtAns(sumB(xs), S);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_SUM, [values]);
    }
  }

  static min(values: readonly string[]): string | null {
    try {
      const [xs, S] = parseDlist(values);
      return xs.length > 0 ? fmtDec(xs.reduce((a, b) => (b < a ? b : a)), S) : null;
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_MIN, [values]);
    }
  }

  static max(values: readonly string[]): string | null {
    try {
      const [xs, S] = parseDlist(values);
      return xs.length > 0 ? fmtDec(xs.reduce((a, b) => (b > a ? b : a)), S) : null;
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_MAX, [values]);
    }
  }

  static range(values: readonly string[]): string | null {
    try {
      const [xs, S] = parseDlist(values);
      if (xs.length === 0) return null;
      const mx = xs.reduce((a, b) => (b > a ? b : a));
      const mn = xs.reduce((a, b) => (b < a ? b : a));
      return fmtDec(mx - mn, S);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_RANGE, [values]);
    }
  }

  static mean(values: readonly string[], digits: number, mode: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length === 0) return null;
      return fmtDec(scaledDiv(sumB(xs), BigInt(xs.length), S, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_MEAN, [values, digits, mode]);
    }
  }

  static median(values: readonly string[], digits: number, mode: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length === 0) return null;
      const ys = [...xs].sort(cmp);
      const n = ys.length;
      const h = Math.floor(n / 2);
      if (n % 2 === 1) return fmtDec(scaledDiv(ys[h]!, 1n, S, d, m), d);
      return fmtDec(scaledDiv(ys[h - 1]! + ys[h]!, 2n, S, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_MEDIAN, [values, digits, mode]);
    }
  }

  static mode(values: readonly string[], tie: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const t = needFlag(tie);
      if (xs.length === 0) return null;
      const cnt = modeCounts(xs);
      const mx = Math.max(...cnt.values());
      if (mx === 1) return null;
      const cands = [...cnt].filter(([, c]) => c === mx).map(([k]) => k).sort(cmp);
      return fmtDec(t === 0 ? cands[0]! : cands[cands.length - 1]!, S);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_MODE, [values, tie]);
    }
  }

  static modes(values: readonly string[]): string[] | null {
    try {
      const [xs, S] = parseDlist(values);
      if (xs.length === 0) return null;
      const cnt = modeCounts(xs);
      const mx = Math.max(...cnt.values());
      if (mx === 1) return null;
      return [...cnt].filter(([, c]) => c === mx).map(([k]) => k).sort(cmp).map((k) => fmtDec(k, S));
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_MODES, [values]);
    }
  }

  static quantile(values: readonly string[], p: string, method: number, digits: number, mode: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const [num, den] = parseP(p);
      const meth = needMethod(method);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length === 0) return null;
      const [n, dn] = quantileRat([...xs].sort(cmp), num, den, meth);
      return fmtDec(scaledDiv(n, dn, S, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_QUANTILE, [values, p, method, digits, mode]);
    }
  }

  static iqr(values: readonly string[], method: number, digits: number, mode: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const meth = needMethod(method);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length === 0) return null;
      const ys = [...xs].sort(cmp);
      const [n1, d1] = quantileRat(ys, 1n, 4n, meth);
      const [n3, d3] = quantileRat(ys, 3n, 4n, meth);
      return fmtDec(scaledDiv(n3 * d1 - n1 * d3, d1 * d3, S, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_IQR, [values, method, digits, mode]);
    }
  }

  static variance(values: readonly string[], kind: number, digits: number, mode: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const k = needFlag(kind);
      const d = pDigits(digits);
      const m = pMode(mode);
      const n = xs.length;
      if (n === 0 || (k === 1 && n < 2)) return null;
      return fmtDec(scaledDiv(ss(xs), varDen(n, k), 2 * S, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_VARIANCE, [values, kind, digits, mode]);
    }
  }

  static stddev(values: readonly string[], kind: number, digits: number, mode: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const k = needFlag(kind);
      const d = pDigits(digits);
      const m = pMode(mode);
      const n = xs.length;
      if (n === 0 || (k === 1 && n < 2)) return null;
      return fmtDec(sqrtRatioRound(ss(xs), varDen(n, k) * pow10(2 * S), d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_STDDEV, [values, kind, digits, mode]);
    }
  }

  static covariance(xs_: readonly string[], ys_: readonly string[], kind: number, digits: number, mode: number): string | null {
    try {
      const [xs, sx] = parseDlist(xs_);
      const [ys, sy] = parseDlist(ys_);
      const k = needFlag(kind);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length !== ys.length) throw invalid(null, '件数が違います', ec.COUNT_MISMATCH);
      const n = xs.length;
      if (n === 0 || (k === 1 && n < 2)) return null;
      let tx = 0n;
      let ty = 0n;
      let q = 0n;
      for (let i = 0; i < n; i++) {
        const rx = xs[i]! - xs[0]!;
        const ry = ys[i]! - ys[0]!;
        tx += rx;
        ty += ry;
        q += rx * ry;
      }
      const nb = BigInt(n);
      return fmtDec(scaledDiv(nb * q - tx * ty, varDen(n, k), sx + sy, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_COVARIANCE, [xs_, ys_, kind, digits, mode]);
    }
  }

  static weightedMean(values: readonly string[], weights: readonly string[], digits: number, mode: number): string | null {
    try {
      const [xs, sx] = parseDlist(values);
      const [ws] = parseDlist(weights);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (xs.length !== ws.length) throw invalid(null, '件数が違います', ec.COUNT_MISMATCH);
      if (ws.some((w) => w < 0n)) throw invalid(null, '重みが負です', ec.NEGATIVE_WEIGHT);
      if (xs.length === 0) return null;
      let num = 0n;
      for (let i = 0; i < xs.length; i++) num += xs[i]! * ws[i]!;
      const tw = sumB(ws);
      if (tw === 0n) return null;
      return fmtDec(scaledDiv(num, tw, sx, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_WEIGHTED_MEAN, [values, weights, digits, mode]);
    }
  }

  static sqrt(value: string, digits: number, mode: number): string {
    try {
      const [mm, s] = parseDec(value);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (mm < 0n) throw invalid(null, '負の値の平方根です', bec.NEGATIVE_SQRT);
      return fmtDec(sqrtRatioRound(mm, pow10(s), d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_SQRT, [value, digits, mode]);
    }
  }

  static round(value: string, digits: number, mode: number): string {
    try {
      const [mm, s] = parseDec(value);
      const d = pDigits(digits);
      const m = pMode(mode);
      if (d >= s) return fmtDec(ck(mm * pow10(d - s)), d);
      return fmtDec(roundDiv(mm, pow10(s - d), m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_BASIC_ROUND, [value, digits, mode]);
    }
  }
}

