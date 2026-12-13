// CP932（Windows の Shift_JIS）の表と 1 文字の変換。表は tables.ts（tools/embed_encoding.py の生成物）から最初に使うときに読む。
//
// 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
// 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→
// IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う（Windows の変換と同じ）。
import { CP932_TEXT } from './tables.js';

function rank(code: number): number {
  const a = code >> 8;
  if (a === 0x87) return 1;
  if (a >= 0xfa && a <= 0xfc) return 2;
  if (a === 0xed || a === 0xee) return 3;
  return 0;
}

/** 2 バイトのコード → Unicode の 1 文字（BMP）。Unicode → 2 バイトのコード（同じ字は上の順で最初のもの） */
let DEC: Map<number, number> | null = null;
let ENC: Map<number, number> | null = null;

function load(): void {
  const dec = new Map<number, number>();
  for (const line of CP932_TEXT.split('\n')) {
    if (line === '' || line.startsWith('#')) continue;
    const [a, b, n] = line.split(' ') as [string, string, string];
    const code = parseInt(a, 16);
    const uni = parseInt(b, 16);
    const cnt = Number(n);
    for (let k = 0; k < cnt; k++) dec.set(code + k, uni + k);
  }
  // 順位の大きい・コードの大きいものから代入すると、最後に残るのは「順位が小さい・コードが小さい」もの
  const enc = new Map<number, number>();
  const best = new Map<number, [number, number]>();
  for (const [code, uni] of dec) {
    const key: [number, number] = [rank(code), code];
    const old = best.get(uni);
    if (old === undefined || key[0] < old[0] || (key[0] === old[0] && key[1] < old[1])) {
      best.set(uni, key);
      enc.set(uni, code);
    }
  }
  DEC = dec;
  ENC = enc;
}

function dec(): Map<number, number> {
  if (DEC === null) load();
  return DEC!;
}

function enc(): Map<number, number> {
  if (ENC === null) load();
  return ENC!;
}

/** 1 文字（コードポイント）→ バイトの並び（表せなければ null） */
export function encodeChar(o: number): number[] | null {
  if (o < 0x80) return [o];
  if (o >= 0xff61 && o <= 0xff9f) return [o - 0xff61 + 0xa1];
  const code = enc().get(o);
  if (code === undefined) return null;
  return [code >> 8, code & 0xff];
}

/** CP932 のバイト数（1 か 2）。表せない文字は null */
export function width(o: number): number | null {
  if (o < 0x80 || (o >= 0xff61 && o <= 0xff9f)) return 1;
  return enc().has(o) ? 2 : null;
}

export function isLead(b: number): boolean {
  return (b >= 0x81 && b <= 0x9f) || (b >= 0xe0 && b <= 0xfc);
}

export function isTrail(b: number): boolean {
  return (b >= 0x40 && b <= 0x7e) || (b >= 0x80 && b <= 0xfc);
}

/** data[i...] の先頭の 1 文字（コードポイント）を読む。戻りは [文字 か null, 使うバイト数]。null は読めない（使うバイト数は読み飛ばす長さ） */
export function decodeAt(data: Uint8Array, i: number): [number | null, number] {
  const b = data[i]!;
  if (b < 0x80) return [b, 1];
  if (b >= 0xa1 && b <= 0xdf) return [b - 0xa1 + 0xff61, 1];
  if (isLead(b)) {
    if (i + 1 >= data.length) return [null, 1];
    const t = data[i + 1]!;
    if (!isTrail(t)) return [null, 1];
    const u = dec().get((b << 8) | t);
    if (u === undefined) return [null, 2];
    return [u, 2];
  }
  return [null, 1];
}
