// spec（`名前=値;名前=値`）の読み取り。拡充の新しいモジュールはすべてこの決まりで読む（docs/porting-guide-4.md §3）。
//
// 決まり:
//   - 空の文字列は空の指定。要素は `;` で区切る。空の要素（`;;`・末尾の `;`）は読み飛ばす。空白は取り除かない（値の一部）。
//   - `=` の無い要素・名前が空の要素は `!INVALID@spec`。
//   - 知らない名前・同じ名前が 2 回は `!INVALID@名前`。
//   - 値の誤り（数の形・範囲）・必須の名前が無いときは `!INVALID@名前`。
//   - 数は ASCII の数字だけ（`-?[0-9]+`・18 桁まで。小数は `-?[0-9]+(\.[0-9]+)?`）。
import { invalid } from './errors.js';
import { parseAsciiInt } from './num.js';
import * as ec from './error_codes.js';

/** spec の読み取り結果（名前 → 値の文字列。名前の並びは書いた順） */
export type Spec = Map<string, string>;

/** spec を {名前: 値の文字列} にする。allowed は受ける名前、required は必須の名前 */
export function parseSpec(text: string, allowed: Iterable<string>, required: Iterable<string> = [], where = 'spec'): Spec {
  const ok = new Set(allowed);
  const out: Spec = new Map();
  if (text) {
    for (const part of text.split(';')) {
      if (part === '') continue;
      const i = part.indexOf('=');
      if (i < 0 || i === 0) throw invalid(where, 'spec の書き方が不正です', ec.SPEC_SYNTAX);
      const name = part.slice(0, i);
      const value = part.slice(i + 1);
      if (!ok.has(name) || out.has(name)) throw invalid(name, 'spec の名前が不正です', ec.SPEC_UNKNOWN_NAME);
      out.set(name, value);
    }
  }
  for (const name of required) {
    if (!out.has(name)) throw invalid(name, 'spec に必要な名前がありません', ec.SPEC_MISSING_NAME);
  }
  return out;
}

export interface SpecIntOptions<D> {
  lo?: bigint | number | null;
  hi?: bigint | number | null;
  /** 名前が無いときの値（指定しなければ !INVALID@名前）。null も指定できる */
  default?: D;
  /** hi を超えたときだけ !RANGE にする */
  rangeIsError?: boolean;
}

/** spec の整数。無ければ default（default を指定しなければ !INVALID@名前）。形・範囲の誤りは !INVALID@名前 */
export function specInt<D = never>(spec: Spec, name: string, opts: SpecIntOptions<D> = {}): bigint | D {
  const s = spec.get(name);
  if (s === undefined) {
    if (!('default' in opts)) throw invalid(name, 'spec に必要な名前がありません', ec.SPEC_MISSING_NAME);
    return opts.default as D;
  }
  return parseAsciiInt(s, opts.lo ?? null, opts.hi ?? null, name, opts.rangeIsError ?? false);
}
