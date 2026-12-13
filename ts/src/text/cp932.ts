/**
 * CP932（Windows の Shift_JIS）で表せない文字の検出。
 *
 * 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
 * 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
 * Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
 * {@link toCp932Safe} で化けない字に置き換えられる。
 */
import { BITS_BASE64 } from './cp932Table.js';

/** 標準ライブラリに頼らない base64 の復号（Buffer・atob が無い実行環境でも動かすため） */
function decodeBase64(b64: string): Uint8Array {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  const map = new Int16Array(128).fill(-1);
  for (let i = 0; i < 64; i++) {
    map[chars.charCodeAt(i)] = i;
  }
  const clean = b64.replace(/=+$/, '');
  const out = new Uint8Array(Math.floor((clean.length * 6) / 8));
  let acc = 0;
  let bits = 0;
  let o = 0;
  for (let i = 0; i < clean.length; i++) {
    acc = (acc << 6) | map[clean.charCodeAt(i)]!;
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      out[o++] = (acc >> bits) & 0xff;
      acc &= (1 << bits) - 1;
    }
  }
  return out;
}

const BITS = decodeBase64(BITS_BASE64);

/** 化けやすい 7 文字と、その置き換え先 */
const UNSAFE = '〜−‖¢£¬—';
const SAFE = '～－∥￠￡￢―';

/** そのコードポイントを CP932 で表せるか */
export function isCp932Char(codePoint: number): boolean {
  if (!Number.isInteger(codePoint) || codePoint < 0 || codePoint > 0xffff) {
    return false;
  }
  return (BITS[codePoint >> 3]! & (1 << (codePoint & 7))) !== 0;
}

/** 全部 CP932 で表せるなら true */
export function isCp932(s: string): boolean {
  return findNonCp932(s) < 0;
}

/** CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1 */
export function findNonCp932(s: string): number {
  let idx = 0;
  for (let i = 0; i < s.length; idx++) {
    const c = s.codePointAt(i)!;
    if (!isCp932Char(c)) {
      return idx;
    }
    i += c > 0xffff ? 2 : 1;
  }
  return -1;
}

/** 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える */
export function toCp932Safe(s: string): string {
  let sb = '';
  for (let i = 0; i < s.length; i++) {
    const c = s.charAt(i);
    const k = UNSAFE.indexOf(c);
    sb += k >= 0 ? SAFE.charAt(k) : c;
  }
  return sb;
}
