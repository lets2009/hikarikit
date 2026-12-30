/** 2 件の点数。仕様は 説明書_同一判定モジュール.md。 */
import { normRow, parseSpec, score } from './engine.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 2 件の点数。`fields` は項目ごとの 列 と 点（null は比べなかった項目）。 */
export interface PairScore {
  readonly score: number;
  readonly fields: ReadonlyArray<{ readonly column: number; readonly points: number | null }>;
  /** `列:点` を `,` でつないだ文字列（比べなかった項目は `列:-`）。 */
  readonly detail: string;
}

/** 1 件 a・b（文字列の並び）を spec（`fields=列:種類:重み,…`）で比べる。spec が不正なら HikariKitDoitsuError。 */
export function pair(a: readonly string[], b: readonly string[], spec: string): PairScore {
  try {
    const sp = parseSpec(spec, ['fields']);
    const r = score(normRow(a, sp.fields), normRow(b, sp.fields), sp.fields);
    const fields = sp.fields.map((f, i) => ({ column: f.col, points: r.per[i]! }));
    const detail = fields.map((f) => f.column + ':' + (f.points === null ? '-' : f.points)).join(',');
    return { score: r.score, fields, detail };
  } catch (err) {
    throw lookAt(err, ec.LOOK_SCORE_PAIR, [a, b, spec]);
  }
}

/** 結果の文字列（`点数|項目ごとの点`）。 */
export function format(p: PairScore): string {
  return p.score + '|' + p.detail;
}
