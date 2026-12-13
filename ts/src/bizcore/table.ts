// 表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品。
import { shapeError } from './errors.js';

/**
 * 表の各行の列の数が ncols（整数か、受ける数の集まり）でなければ、表の形の誤り（実行役では !PROTOCOL。§2.1）。
 * 行を上から順に確かめる。rows を返す。
 */
export function needColumns(rows: readonly (readonly string[])[], ncols: number | readonly number[]): string[][] {
  const ok = typeof ncols === 'number' ? [ncols] : ncols;
  for (const r of rows) {
    if (!ok.includes(r.length)) throw shapeError(`表の列の数が ${ok.join('・')} ではありません`);
  }
  return rows as string[][];
}

/** 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（Unicode の正規化 NFKC は使わない） */
export function fullwidthAsciiToHalf(s: string): string {
  let out = '';
  for (const c of s) {
    const o = c.codePointAt(0)!;
    if (o >= 0xff01 && o <= 0xff5e) out += String.fromCodePoint(o - 0xfee0);
    else if (o === 0x3000) out += ' ';
    else out += c;
  }
  return out;
}
