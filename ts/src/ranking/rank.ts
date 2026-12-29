// ranking.rank・ranking.abc。手本は Python 版 hikarikit/ranking/rank.py。
import { invalid, parseSpec, rangeError, specInt } from '../bizcore/index.js';
import {
  DIG_FRAC, N_MAX, fmtAns, fmtDec, needRows, pDigits, pMode, parseDec, parseDlist, pow10, realign, rescale, sDec,
  scaledDiv, sqrtRatioRound,
} from '../bizcore/scaled.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID。 */
function colDec(rows: readonly (readonly string[])[], c: number): [bigint[], number] {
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

function need01(v: number): number {
  if (v < 0 || v > 1) throw invalid(null, '0 か 1 です', com.BAD_ENUM);
  return v;
}

function needTies(v: number): number {
  if (v < 0 || v > 3) throw invalid(null, '同順位の付け方は 0〜3 です', com.BAD_ENUM);
  return v;
}

/** 順位づけの並び（順位 1 が先頭）。同じ値は入力の順。 */
function orderIdx(xs: readonly bigint[], order: number): number[] {
  const idx = xs.map((_, i) => i);
  if (order === 0) {
    return idx.sort((i, j) => (xs[i]! > xs[j]! ? -1 : xs[i]! < xs[j]! ? 1 : i - j));
  }
  return idx.sort((i, j) => (xs[i]! < xs[j]! ? -1 : xs[i]! > xs[j]! ? 1 : i - j));
}

/** 各要素の順位（文字列）を入力の順に返す。 */
function ranks(xs: readonly bigint[], order: number, ties: number): [string[], number[]] {
  const idx = orderIdx(xs, order);
  const out: string[] = new Array<string>(xs.length);
  let pos = 0;
  let dense = 0;
  while (pos < idx.length) {
    let q = pos;
    while (q < idx.length && xs[idx[q]!]! === xs[idx[pos]!]!) q += 1;
    dense += 1;
    const k = q - pos;
    for (let t = pos; t < q; t++) {
      let r: string;
      if (ties === 0) r = String(pos + 1);
      else if (ties === 1) r = String(dense);
      else if (ties === 2) {
        const v2 = 2 * (pos + 1) + k - 1;
        r = `${Math.floor(v2 / 2)}.${v2 % 2 ? 5 : 0}`;
      } else r = String(t + 1);
      out[idx[t]!] = r;
    }
    pos = q;
  }
  return [out, idx];
}

/** n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）と Σ(x−x0)。 */
function ss(xs: readonly bigint[]): [bigint, bigint] {
  const n = BigInt(xs.length);
  let t = 0n;
  let q = 0n;
  for (const x of xs) {
    const r = x - xs[0]!;
    t += r;
    q += r * r;
  }
  return [n * q - t * t, t];
}

function sumB(xs: readonly bigint[]): bigint {
  let t = 0n;
  for (const x of xs) t += x;
  return t;
}

/** 順位づけ（ranking.rank.*） */
export class Rank {
  static rank(values: readonly string[], order: number, ties: number): string[] {
    try {
      const [xs] = parseDlist(values);
      const o = need01(order);
      const t = needTies(ties);
      return ranks(xs, o, t)[0];
    } catch (err) {
      throw lookAt(err, ec.LOOK_RANK_RANK, [values, order, ties]);
    }
  }

  static rankTable(table: readonly (readonly string[])[], order: number, ties: number): string[][] {
    try {
      const rows = needRows(table);
      const o = need01(order);
      const t = needTies(ties);
      const [xs] = colDec(rows, 1);
      const [rk, idx] = ranks(xs, o, t);
      return idx.map((i) => [rows[i]![0]!, rows[i]![1]!, rk[i]!]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RANK_RANK_TABLE, [table, order, ties]);
    }
  }

  static topN(table: readonly (readonly string[])[], n: number, order: number, withTies: boolean): string[][] {
    try {
      const rows = needRows(table);
      if (n < 0) throw invalid(null, '件数が負です', ec.TOP_N_NEGATIVE);
      if (n > N_MAX) throw rangeError('件数が多すぎます', ec.TOP_N_TOO_LARGE);
      const o = need01(order);
      const [xs] = colDec(rows, 1);
      const [rk, idx] = ranks(xs, o, 0);
      if (n === 0 || rows.length === 0) return [];
      let cut = Math.min(n, idx.length);
      if (withTies) {
        while (cut < idx.length && xs[idx[cut]!]! === xs[idx[cut - 1]!]!) cut += 1;
      }
      return idx.slice(0, cut).map((i) => [rk[i]!, rows[i]![0]!, rows[i]![1]!]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RANK_TOP_N, [table, n, order, withTies]);
    }
  }

  static percentRank(values: readonly string[], value: string, digits: number, mode: number): string | null {
    try {
      const [xs, S] = parseDlist(values);
      const [vm, vs] = parseDec(value);
      const d = pDigits(digits);
      const m = pMode(mode);
      const S2 = Math.max(S, vs);
      const xs2 = realign(xs, S, S2);
      const v2 = rescale(vm, vs, S2);
      const n = xs2.length;
      if (n < 2 || !xs2.includes(v2)) return null;
      let less = 0n;
      for (const x of xs2) if (x < v2) less += 1n;
      return fmtDec(scaledDiv(less * 100n, BigInt(n - 1), 0, d, m), d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_RANK_PERCENT_RANK, [values, value, digits, mode]);
    }
  }

  static deviationScore(values: readonly string[], digits: number, mode: number): string[] {
    try {
      const [xs] = parseDlist(values);
      const d = pDigits(digits);
      const m = pMode(mode);
      const n = xs.length;
      if (n === 0) return [];
      const [w, tt] = ss(xs);
      const out: string[] = [];
      const base = 50n * pow10(d);
      const bn = BigInt(n);
      for (const x of xs) {
        if (w === 0n) {
          out.push(fmtDec(base, d));
          continue;
        }
        const dev = bn * (x - xs[0]!) - tt;
        const v = sqrtRatioRound(dev * dev, w, d + 1, m);
        out.push(fmtAns(base + (dev < 0n ? -v : v), d));
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_RANK_DEVIATION_SCORE, [values, digits, mode]);
    }
  }
}

/** spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前。 */
function pct2(sp: Map<string, string>, name: string): bigint {
  const [mm, sc] = sDec(sp, name);
  if (sc > 2) throw invalid(name, '小数点以下は 2 桁までです', ec.PERCENT_TOO_MANY_DECIMALS);
  return mm * 10n ** BigInt(2 - sc);
}

function pct2Arg(s: string): bigint {
  const [mm, sc] = parseDec(s);
  if (sc > 2) throw invalid(null, '小数点以下は 2 桁までです', ec.PERCENT_TOO_MANY_DECIMALS);
  return mm * 10n ** BigInt(2 - sc);
}

const ABC_KNOWN = ['a', 'b', 'edge', 'digits', 'mode'];

/** ABC 分析（ranking.abc.*） */
export class Abc {
  static classify(table: readonly (readonly string[])[], spec: string): string[][] {
    try {
      const rows = needRows(table);
      const sp = parseSpec(spec, ABC_KNOWN, ['a', 'b']);
      const a100 = pct2(sp, 'a');
      const b100 = pct2(sp, 'b');
      if (!(0n < a100 && a100 < b100 && b100 <= 10000n)) throw invalid('b', '境目は 0 < a < b <= 100 です', ec.BAD_ABC_BOUNDARY);
      const edge = Number(specInt(sp, 'edge', { lo: 0, hi: 1, default: 0 }));
      const d = Number(specInt(sp, 'digits', { lo: 0, hi: DIG_FRAC, default: 2 }));
      const m = Number(specInt(sp, 'mode', { lo: 0, hi: 3, default: 1 }));
      const [xs, S] = colDec(rows, 1);
      if (xs.some((x) => x < 0n)) throw invalid(null, '金額が負です', ec.NEGATIVE_AMOUNT);
      if (rows.length === 0) return [];
      const total = sumB(xs);
      if (total === 0n) throw invalid(null, '合計が 0 です', ec.TOTAL_ZERO);
      const idx = xs.map((_, i) => i).sort((i, j) => (xs[i]! > xs[j]! ? -1 : xs[i]! < xs[j]! ? 1 : i - j));
      const out: string[][] = [];
      let cum = 0n;
      let rk = 0;
      for (const i of idx) {
        rk += 1;
        const before = cum;
        cum += xs[i]!;
        const ref = edge === 0 ? cum : before;
        const lhs = ref * 10000n;
        let cls: string;
        if (edge === 0) cls = lhs <= a100 * total ? 'A' : lhs <= b100 * total ? 'B' : 'C';
        else cls = lhs < a100 * total ? 'A' : lhs < b100 * total ? 'B' : 'C';
        const share = scaledDiv(xs[i]! * 100n, total, 0, d, m);
        const cs = scaledDiv(cum * 100n, total, 0, d, m);
        out.push([String(rk), rows[i]![0]!, fmtDec(xs[i]!, S), fmtDec(share, d), fmtDec(cs, d), cls]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_ABC_CLASSIFY, [table, spec]);
    }
  }

  static summary(result: readonly (readonly string[])[], digits: number, mode: number): string[][] | null {
    try {
      const rows = needRows(result);
      const d = pDigits(digits);
      const m = pMode(mode);
      const [xs, S] = colDec(rows, 2);
      for (const r of rows) {
        if (r.length < 6 || !(r[5] === 'A' || r[5] === 'B' || r[5] === 'C')) {
          throw invalid(null, 'classify の結果の形ではありません', ec.BAD_CLASSIFY_RESULT);
        }
      }
      const cnt: Record<string, number> = { A: 0, B: 0, C: 0 };
      const amt: Record<string, bigint> = { A: 0n, B: 0n, C: 0n };
      let total = 0n;
      rows.forEach((r, k) => {
        const c = r[5]!;
        cnt[c]! += 1;
        amt[c]! += xs[k]!;
        total += xs[k]!;
      });
      if (total === 0n) return null;
      return ['A', 'B', 'C'].map((c) => [
        c, String(cnt[c]), fmtAns(amt[c]!, S), fmtDec(scaledDiv(amt[c]! * 100n, total, 0, d, m), d),
      ]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_ABC_SUMMARY, [result, digits, mode]);
    }
  }

  static paretoCount(values: readonly string[], pct: string): number | null {
    try {
      const [xs] = parseDlist(values);
      const p = pct2Arg(pct);
      if (!(0n < p && p <= 10000n)) throw invalid(null, '累積構成比は 0 より大きく 100 以下です', ec.BAD_PARETO_PERCENT);
      if (xs.some((x) => x < 0n)) throw invalid(null, '金額が負です', ec.NEGATIVE_AMOUNT);
      const total = sumB(xs);
      if (total === 0n) return null;
      const ys = [...xs].sort((a, b) => (a < b ? 1 : a > b ? -1 : 0));
      let cum = 0n;
      for (let k = 0; k < ys.length - 1; k++) {
        cum += ys[k]!;
        if (cum * 10000n >= p * total) return k + 1;
      }
      return xs.length; // p が 10000 以下なら、最後の 1 件まで足せば累計が合計に届くので、最後はここで返す
    } catch (err) {
      throw lookAt(err, ec.LOOK_ABC_PARETO_COUNT, [values, pct]);
    }
  }
}
