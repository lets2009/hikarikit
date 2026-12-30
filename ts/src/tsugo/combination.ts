/** 合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。 */
import { HikariKitTsugoError } from './error.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const AMOUNT_MAX = 1000000000000000n;
const MAX_RE = /^[1-9][0-9]{0,2}$/;
const TOL_RE = /^(0|[1-9][0-9]{0,14})$/;
const LIMIT_RE = /^[1-9][0-9]{0,11}$/;

/**
 * amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
 * 見つからなければ空の配列。spec は `max=件数の上限;tol=許容（円）;limit=調べる組み合わせの上限`（省略できる）。
 *
 * @throws HikariKitTsugoError spec が不正、金額が 0〜10^15 の外のとき
 */
export function find(amounts: readonly bigint[], target: bigint, spec = ''): number[] {
  try {
    let mx = 5;
    let tol = 0n;
    let limit = 1000000;
    if (spec !== '') {
      const seen = new Set<string>();
      for (const part of spec.split(';')) {
        const i = part.indexOf('=');
        if (i < 0) {
          throw new HikariKitTsugoError('spec は 名前=値 を ; でつなぐ', ec.SPEC_SYNTAX);
        }
        const name = part.slice(0, i);
        const v = part.slice(i + 1);
        if (!seen.has(name) && name === 'max' && MAX_RE.test(v)) {
          mx = Number(v);
        } else if (!seen.has(name) && name === 'tol' && TOL_RE.test(v)) {
          tol = BigInt(v);
        } else if (!seen.has(name) && name === 'limit' && LIMIT_RE.test(v)) {
          limit = Number(v);
        } else {
          throw new HikariKitTsugoError('spec が不正です: ' + part, ec.BAD_FIND_SPEC);
        }
        seen.add(name);
      }
      if (mx > 100) {
        throw new HikariKitTsugoError('max は 1〜100', ec.MAX_TOO_LARGE);
      }
    }
    if (target < 0n || target > AMOUNT_MAX) {
      throw new HikariKitTsugoError('金額は 0〜10^15', ec.AMOUNT_OUT_OF_RANGE);
    }
    for (const a of amounts) {
      if (a < 0n || a > AMOUNT_MAX) {
        throw new HikariKitTsugoError('金額は 0〜10^15', ec.AMOUNT_OUT_OF_RANGE);
      }
    }
    const n = amounts.length;
    let examined = 0;
    for (let k = 1; k <= Math.min(mx, n); k++) {
      const idx: number[] = [];
      for (let i = 0; i < k; i++) {
        idx.push(i);
      }
      for (;;) {
        examined++;
        let total = 0n;
        for (const i of idx) {
          total += amounts[i]!;
        }
        const d = total > target ? total - target : target - total;
        if (d <= tol) {
          return idx.map((i) => i + 1);
        }
        if (examined >= limit) {
          return [];
        }
        let p = k - 1;
        while (p >= 0 && idx[p] === n - k + p) {
          p--;
        }
        if (p < 0) {
          break;
        }
        idx[p] = idx[p]! + 1;
        for (let q = p + 1; q < k; q++) {
          idx[q] = idx[q - 1]! + 1;
        }
      }
    }
    return [];
  } catch (err) {
    throw lookAt(err, ec.LOOK_COMBINATION_FIND, [amounts, target, spec]);
  }
}
