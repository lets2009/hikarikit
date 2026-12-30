/** 1 つの表の中の「同じ」を束ねる。仕様は 説明書_同一判定モジュール.md。 */
import { fmtPer, prepare, score } from './engine.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。 */
export interface GroupRow {
  readonly index: number;
  readonly cluster: number;
  readonly representative: number;
  readonly representativeScore: number;
  readonly partner: number;
  readonly partnerScore: number;
}

/** しきい値以上だった組。a < b（件番号。1 始まり）。 */
export interface PairRow {
  readonly a: number;
  readonly b: number;
  readonly score: number;
  readonly detail: string;
}

/** 表 rows の各件をまとまりに束ね、件番号の順に返す。 */
export function group(rows: readonly (readonly string[])[], spec: string): GroupRow[] {
  try {
    const { sp, norms, edges } = prepare(rows, spec);
    const n = rows.length;
    const parent = Array.from({ length: n }, (_, i) => i);
    const find = (x: number): number => {
      while (parent[x] !== x) {
        parent[x] = parent[parent[x]!]!;
        x = parent[x]!;
      }
      return x;
    };
    const best: ([number, number] | null)[] = new Array(n).fill(null);
    for (const e of edges) {
      const ri = find(e.i);
      const rj = find(e.j);
      if (ri !== rj) {
        if (ri < rj) parent[rj] = ri;
        else parent[ri] = rj;
      }
      for (const [a, b] of [[e.i, e.j], [e.j, e.i]] as const) {
        const cur = best[a]!;
        if (cur === null || e.score > cur[0] || (e.score === cur[0] && b < cur[1])) best[a] = [e.score, b];
      }
    }
    const out: GroupRow[] = [];
    for (let i = 0; i < n; i++) {
      const rep = find(i);
      const rs = rep === i ? 100 : score(norms[i]!, norms[rep]!, sp.fields).score;
      const b = best[i];
      out.push({
        index: i + 1,
        cluster: rep + 1,
        representative: rep + 1,
        representativeScore: rs,
        partner: b === null ? 0 : b[1] + 1,
        partnerScore: b === null ? 0 : b[0],
      });
    }
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_CLUSTER_GROUP, [rows, spec]);
  }
}

/** 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に返す。 */
export function pairs(rows: readonly (readonly string[])[], spec: string): PairRow[] {
  try {
    const { sp, edges } = prepare(rows, spec);
    return edges.map((e) => ({ a: e.i + 1, b: e.j + 1, score: e.score, detail: fmtPer(sp.fields, e.per) }));
  } catch (err) {
    throw lookAt(err, ec.LOOK_CLUSTER_PAIRS, [rows, spec]);
  }
}

/** GroupRow を結果の行（文字列の並び）にする。 */
export function groupToList(r: GroupRow): string[] {
  return [r.index, r.cluster, r.representative, r.representativeScore, r.partner, r.partnerScore].map(String);
}

/** PairRow を結果の行（文字列の並び）にする。 */
export function pairToList(r: PairRow): string[] {
  return [String(r.a), String(r.b), String(r.score), r.detail];
}
