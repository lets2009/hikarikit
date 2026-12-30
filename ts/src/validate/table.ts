// 表の検査: 規則による誤りの一覧と集計、キーの重複、参照先の有無、行の中の列の間、合計と明細（仕様は 説明書_入力の検査モジュール.md）。
import { invalid, rangeError, shapeError } from '../bizcore/index.js';
import {
  MAX_COLS, cell, checkTable, cmpStr, dataRows, decCmp, fmtDec, foldKey, isBlank, isCatch, isDig, optInt, parseOpts, readNumber, strip, sumScaled,
} from '../migrate/core.js';
import { REASONS, RULES, dateIso, prepRules, reasonText, runRule } from './rules.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

type Table = readonly (readonly string[])[];

function optsCheck(options: string): [number, number, number, number, number] {
  const o = parseOpts(options, ['header', 'trim', 'nulls', 'all', 'max_errors']);
  return [optInt(o, 'header', 0, 1, 0), optInt(o, 'trim', 0, 1, 0), optInt(o, 'nulls', 0, 1, 0), optInt(o, 'all', 0, 1, 0),
    optInt(o, 'max_errors', 1, 10000000, 1000000)];
}

function keyCols(cols: readonly string[]): number[] {
  if (cols.length === 0 || cols.length > 20) throw invalid(null, 'キーの列の指定が不正です', ec.BAD_KEY_COLUMNS);
  const out: number[] = [];
  for (const c of cols) {
    if (!isDig(c) || c.length > 4 || c[0] === '0' || Number(c) > MAX_COLS || out.includes(Number(c))) throw invalid(null, 'キーの列の指定が不正です', ec.BAD_KEY_COLUMNS);
    out.push(Number(c));
  }
  return out;
}

// ---- 行の間の検査
const ROW_KINDS = ['le', 'lt', 'eq', 'ne', 'sumeq', 'prodeq', 'reqif', 'reqany'];

type RowRule = [kind: string, cols: number[], extra: string | null];

function prepRowRules(rr: Table): RowRule[] {
  if (rr.length > 10000) throw rangeError('規則の行が多すぎます', ec.TOO_MANY_RULES);
  const out: RowRule[] = [];
  const col = (x: string, w: string): number => {
    if (!isDig(x) || x.length > 4 || x[0] === '0' || Number(x) > MAX_COLS) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
    return Number(x);
  };
  rr.forEach((r, idx) => {
    const w = 'rules:' + (idx + 1);
    if (r.length === 0 || !ROW_KINDS.includes(r[0]!)) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
    const k = r[0]!;
    if (k === 'le' || k === 'lt' || k === 'eq' || k === 'ne') {
      if (!(r.length === 3 || r.length === 4) || (r.length === 4 && !['n', 'd', 's'].includes(r[3]!))) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
      out.push([k, [col(r[1]!, w), col(r[2]!, w)], r.length === 4 ? r[3]! : 'n']);
    } else if (k === 'sumeq') {
      if (r.length < 3) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
      out.push([k, r.slice(1).map((x) => col(x, w)), null]);
    } else if (k === 'prodeq') {
      if (r.length !== 4) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
      out.push([k, r.slice(1).map((x) => col(x, w)), null]);
    } else if (k === 'reqif') {
      if (r.length !== 4) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
      out.push([k, [col(r[1]!, w), col(r[3]!, w)], r[2]!]);
    } else {
      if (r.length < 3) throw invalid(w, '規則の行の形が不正です', ec.BAD_RULE_ROW);
      out.push([k, r.slice(1).map((x) => col(x, w)), null]);
    }
  });
  return out;
}

type Cmp = [bigint, number] | string;

/** 比べるための値にする。n 数・d 日付・s 文字列。読めなければ null */
function readCmp(v: string, t: string): Cmp | null {
  if (t === 'n') {
    try {
      return readNumber(v, 0);
    } catch (e) {
      /* node:coverage ignore next 4 */
      if (isCatch(e)) return null;
      throw e; // 想定外の例外（この版の関数が投げない型）はそのまま投げる
    }
  }
  if (t === 'd') return dateIso(v);
  return v;
}

function cmpOf(a: Cmp, b: Cmp, t: string): number {
  if (t === 'n') return decCmp(a as [bigint, number], b as [bigint, number]);
  return cmpStr(a as string, b as string);
}

const tkey = (xs: readonly string[]): string => JSON.stringify(xs);

/** 表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id `validate.table.*`） */
export class TableCheck {
  /** 表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す */
  static check(table: Table, rules: Table, options: string): string[][] {
    try {
      const [header, trim, nulls, allf, maxe] = optsCheck(options);
      const cols = prepRules(rules);
      checkTable(table);
      const out: string[][] = [];
      const colList = [...cols.keys()].sort((a, b) => a - b);
      for (let k = 0; k < table.length; k++) {
        const ri = k + 1;
        const row = table[k]!;
        if (header && ri === 1) continue;
        for (const col of colList) {
          const raw = cell(row, col);
          const v = trim ? strip(raw) : raw;
          const blank = nulls ? isBlank(v) : strip(v) === '';
          for (const [kind, p] of cols.get(col)!) {
            const code = RULES[kind]!.code;
            let bad: boolean;
            if (kind === 'required') {
              bad = blank;
            } else if (blank) {
              continue;
            } else {
              try {
                bad = !runRule(kind, v, p);
                /* node:coverage ignore next 7 */
              } catch (e) {
                if (!isCatch(e)) throw e; // 各規則の関数が読み取りの失敗を自分で偽にするので、ここまで例外は来ない
                bad = true;
              }
            }
            if (bad) {
              out.push([String(ri), String(col), String(code), reasonText(code), raw]);
              if (out.length >= maxe) return out;
              if (!allf) break;
              if (kind === 'required') break;
            }
          }
        }
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TABLE_CHECK, [table, rules, options]);
    }
  }

  /** 誤りの一覧を理由ごとに数える */
  static summary(errors: Table): string[][] {
    try {
      const cnt = new Map<bigint, number>();
      for (const r of errors) if (r.length !== 5) throw shapeError(); // 誤りの一覧は 行|列|番号|理由|値 の 5 列（boundary-rules §2.1）
      for (const r of errors) {
        if (!isDig(r[2]!)) throw invalid(null, '誤りの一覧の番号が数字ではありません', ec.BAD_ERROR_LIST);
        const k = BigInt(r[2]!);
        cnt.set(k, (cnt.get(k) ?? 0) + 1);
      }
      return [...cnt.keys()].sort((a, b) => (a < b ? -1 : a > b ? 1 : 0)).map((k) => [k.toString(), REASONS.get(Number(k)) ?? '', String(cnt.get(k)!)]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_TABLE_SUMMARY, [errors]);
    }
  }

  /** キーの重複を見つける */
  static findDuplicates(table: Table, keys: readonly string[], options: string): string[][] {
    try {
      const o = parseOpts(options, ['header', 'fold', 'skip_blank']);
      const header = optInt(o, 'header', 0, 1, 0);
      const fold = optInt(o, 'fold', 0, 7, 0);
      const skip = optInt(o, 'skip_blank', 0, 1, 0);
      const kc = keyCols(keys);
      const seen = new Map<string, number>();
      const out: string[][] = [];
      for (const [ri, row] of dataRows(table, header)) {
        const cs = kc.map((c) => cell(row, c));
        if (skip && cs.every((x) => strip(x) === '')) continue;
        const k = tkey(cs.map((x) => foldKey(x, fold)));
        const prev = seen.get(k);
        if (prev !== undefined) out.push([String(ri), String(prev), ...cs]);
        else seen.set(k, ri);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TABLE_FIND_DUPLICATES, [table, keys, options]);
    }
  }

  /** コードが別の表にあるか調べる（参照の検査） */
  static checkRef(table: Table, cols: readonly string[], ref: Table, refcols: readonly string[], options: string): string[][] {
    try {
      const o = parseOpts(options, ['header', 'ref_header', 'fold', 'skip_blank']);
      const header = optInt(o, 'header', 0, 1, 0);
      const rheader = optInt(o, 'ref_header', 0, 1, 0);
      const fold = optInt(o, 'fold', 0, 7, 0);
      const skip = optInt(o, 'skip_blank', 0, 1, 1);
      const kc = keyCols(cols);
      const rc = keyCols(refcols);
      if (kc.length !== rc.length) throw invalid(null, 'キーの列の数が合いません', ec.KEY_COLUMN_COUNT_MISMATCH);
      const keys = new Set<string>();
      for (const [, r] of dataRows(ref, rheader)) keys.add(tkey(rc.map((c) => foldKey(cell(r, c), fold))));
      const out: string[][] = [];
      for (const [ri, row] of dataRows(table, header)) {
        const cs = kc.map((c) => cell(row, c));
        if (skip && cs.every((x) => strip(x) === '')) continue;
        if (!keys.has(tkey(cs.map((x) => foldKey(x, fold))))) out.push([String(ri), kc.map(String).join('+'), '191', reasonText(191), cs.join(',')]);
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TABLE_CHECK_REF, [table, cols, ref, refcols, options]);
    }
  }

  /** 行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など） */
  static checkRows(table: Table, rr: Table, options: string): string[][] {
    try {
      const o = parseOpts(options, ['header', 'trim']);
      const header = optInt(o, 'header', 0, 1, 0);
      const trim = optInt(o, 'trim', 0, 1, 0);
      const rules = prepRowRules(rr);
      const out: string[][] = [];
      for (const [ri, row] of dataRows(table, header)) {
        const g = (c: number): string => {
          const v = cell(row, c);
          return trim ? strip(v) : v;
        };
        for (const [k, cols, extra] of rules) {
          const vals = cols.map(g);
          const err = (code: number): void => {
            out.push([String(ri), cols.map(String).join('+'), String(code), reasonText(code), vals.join(',')]);
          };
          if (k === 'le' || k === 'lt' || k === 'eq' || k === 'ne') {
            const [a, b] = vals as [string, string];
            if (strip(a) === '' || strip(b) === '') continue;
            const x = readCmp(a, extra!);
            const y = readCmp(b, extra!);
            if (x === null || y === null) {
              err(185);
              continue;
            }
            const c = cmpOf(x, y, extra!);
            const bad = k === 'le' ? c > 0 : k === 'lt' ? c >= 0 : k === 'eq' ? c !== 0 : c === 0;
            if (bad) err(k === 'le' ? 181 : k === 'lt' ? 182 : k === 'eq' ? 183 : 184);
          } else if (k === 'sumeq') {
            if (strip(vals[0]!) === '') continue;
            let tot: [bigint, number];
            let parts: Array<[bigint, number]>;
            try {
              tot = readNumber(vals[0]!, 0);
              parts = vals.slice(1).filter((v) => strip(v) !== '').map((v) => readNumber(v, 0));
            } catch (e) {
              /* node:coverage ignore next 2 */
              if (!isCatch(e)) throw e;
              err(185);
              continue;
            }
            const [s, sc] = sumScaled([...parts, [0n, 0]], false);
            if (decCmp(tot, [s, sc]) !== 0) err(186);
          } else if (k === 'prodeq') {
            if (vals.some((v) => strip(v) === '')) continue;
            let tot: [bigint, number];
            let a: [bigint, number];
            let b: [bigint, number];
            try {
              tot = readNumber(vals[0]!, 0);
              a = readNumber(vals[1]!, 0);
              b = readNumber(vals[2]!, 0);
            } catch (e) {
              /* node:coverage ignore next 2 */
              if (!isCatch(e)) throw e;
              err(185);
              continue;
            }
            if (decCmp(tot, [a[0] * b[0], a[1] + b[1]]) !== 0) err(187);
          } else if (k === 'reqif') {
            if (vals[0] === extra && strip(vals[1]!) === '') err(188);
          } else if (vals.every((v) => strip(v) === '')) {
            err(189);
          }
        }
      }
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_TABLE_CHECK_ROWS, [table, rr, options]);
    }
  }

  /** 合計が明細の和と合うか調べる */
  static checkSum(detail: Table, totals: Table, spec: string): string[][] {
    try {
      const o = parseOpts(spec, ['key', 'value', 'tkey', 'tvalue', 'header', 'total_header', 'trim'], ['key', 'value', 'tkey', 'tvalue']);
      const cs: number[] = [];
      for (const name of ['key', 'value', 'tkey', 'tvalue']) {
        const v = o.get(name)!;
        if (!isDig(v) || v.length > 4 || v[0] === '0' || Number(v) > MAX_COLS) throw invalid(name, '合計の突き合わせの列の指定が不正です', ec.BAD_SUM_COLUMN);
        cs.push(Number(v));
      }
      const [kcol, vcol, tkcol, tvcol] = cs as [number, number, number, number];
      const h = optInt(o, 'header', 0, 1, 0);
      const th = optInt(o, 'total_header', 0, 1, 0);
      const trim = optInt(o, 'trim', 0, 1, 0);
      const key = (r: readonly string[], c: number): string => {
        const v = cell(r, c);
        return trim ? strip(v) : v;
      };
      const sums = new Map<string, Array<[bigint, number]>>();
      const badRows: number[] = [];
      const slot = (k: string): Array<[bigint, number]> => {
        let l = sums.get(k);
        if (l === undefined) {
          l = [];
          sums.set(k, l);
        }
        return l;
      };
      for (const [ri, r] of dataRows(detail, h)) {
        const k = key(r, kcol);
        const v = cell(r, vcol);
        if (strip(v) === '') {
          slot(k);
          continue;
        }
        try {
          slot(k).push(readNumber(v, 0));
        } catch (e) {
          /* node:coverage ignore next 2 */
          if (!isCatch(e)) throw e;
          slot(k);
          badRows.push(ri);
        }
      }
      const out203 = badRows.map((ri) => [String(ri), String(vcol), '203', reasonText(203), cell(detail[ri - 1]!, vcol)]);
      const tkeys = new Set<string>();
      const e201: string[][] = [];
      const t203: string[][] = [];
      for (const [ri, r] of dataRows(totals, th)) {
        const k = key(r, tkcol);
        tkeys.add(k);
        const tv = cell(r, tvcol);
        if (strip(tv) === '') continue;
        let t: [bigint, number];
        try {
          t = readNumber(tv, 0);
        } catch (e) {
          /* node:coverage ignore next 2 */
          if (!isCatch(e)) throw e;
          t203.push([String(ri), String(tvcol), '203', reasonText(203), tv]);
          continue;
        }
        const [s, sc] = sumScaled([...(sums.get(k) ?? []), [0n, 0]], false);
        if (decCmp(t, [s, sc]) !== 0) e201.push([String(ri), String(tvcol), '201', reasonText(201), `${tv}/${fmtDec(s, sc)}`]);
      }
      const e202 = dataRows(detail, h).filter(([, r]) => !tkeys.has(key(r, kcol))).map(([ri, r]) => [String(ri), String(kcol), '202', reasonText(202), cell(r, kcol)]);
      return [...e201, ...e202, ...out203, ...t203];
    } catch (err) {
      throw lookAt(err, ec.LOOK_TABLE_CHECK_SUM, [detail, totals, spec]);
    }
  }
}
