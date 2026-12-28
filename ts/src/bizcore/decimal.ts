// 小数の文字列（`12.345`・`-0.5`）の読み書き。値は 10^scale 倍の整数（bigint）で持つ（浮動小数点を使わない）。
// 書き方は `-?[0-9]+(\.[0-9]+)?`（ASCII の数字だけ。`+`・`.5`・`5.`・指数・全角・桁区切りは不可）。
import { invalid } from './errors.js';
import * as ec from './error_codes.js';

const DEC = /^(-?)([0-9]+)(?:\.([0-9]+))?$/;

/** 小数の文字列 → [符号つきの整数, 小数点以下の桁数]。`-1.50` → [-150n, 2]。形の誤りは !INVALID@where */
export function parseDecimalParts(s: string, where: string | null = null): [bigint, number] {
  const m = typeof s === 'string' ? DEC.exec(s) : null;
  if (m === null) throw invalid(where, '小数ではありません', ec.NOT_DECIMAL);
  const frac = m[3] ?? '';
  const v = BigInt(m[2]! + frac);
  return [m[1] !== '' ? -v : v, frac.length];
}

/**
 * 小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
 * 整数部（先頭の 0 を除く）が maxIntDigits 桁を超えるときは !INVALID@where。
 */
export function parseDecimal(
  s: string,
  scale: number,
  allowNeg = false,
  where: string | null = null,
  maxIntDigits: number | null = null,
): bigint {
  const m = typeof s === 'string' ? DEC.exec(s) : null;
  if (m === null || (m[1] !== '' && !allowNeg)) throw invalid(where, '小数ではありません', ec.NOT_DECIMAL);
  const ip = m[2]!;
  const fp = m[3] ?? '';
  if (fp.length > scale) throw invalid(where, '小数点以下の桁が多すぎます', ec.TOO_MANY_DECIMALS);
  if (maxIntDigits !== null && ip.replace(/^0+/, '').length > maxIntDigits) throw invalid(where, '桁が多すぎます', ec.TOO_MANY_INT_DIGITS);
  const v = BigInt(ip) * 10n ** BigInt(scale) + (fp !== '' ? BigInt(fp.padEnd(scale, '0')) : 0n);
  return m[1] !== '' ? -v : v;
}

/**
 * 10^scale 倍の整数 v を小数の文字列にする（`formatDecimal(-150n, 2)` → `-1.50`）。
 * trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない。
 */
export function formatDecimal(v: bigint, scale: number, trim = false): string {
  const neg = v < 0n;
  const a = neg ? -v : v;
  let s: string;
  if (scale <= 0) {
    s = a.toString();
  } else {
    const p = 10n ** BigInt(scale);
    const ip = a / p;
    let f = (a % p).toString().padStart(scale, '0');
    if (trim) f = f.replace(/0+$/, '');
    s = ip.toString() + (f !== '' ? '.' + f : '');
  }
  return neg && a !== 0n ? '-' + s : s;
}
