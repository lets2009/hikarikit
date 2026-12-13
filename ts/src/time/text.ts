// 読み取りの関数が使う小さな部品（内部用）。
import { fullwidthAsciiToHalf, isAsciiDigits } from '../bizcore/index.js';

const WS = ' \t\r\n';

/** 人が書いた文字を読む前の整形: 全角英数を半角にして、前後の空白を取る（NFKC は使わない） */
export function readText(text: string): string {
  const s = fullwidthAsciiToHalf(text);
  let a = 0;
  let b = s.length;
  while (a < b && WS.includes(s[a]!)) a++;
  while (b > a && WS.includes(s[b - 1]!)) b--;
  return s.slice(a, b);
}

/** ASCII の 0〜9 だけか（空は偽） */
export function digits(s: string): boolean {
  return isAsciiDigits(s);
}

/** Python の str.partition(sep): [前, sep か空, 後] */
export function partition(s: string, sep: string): [string, string, string] {
  const i = s.indexOf(sep);
  return i < 0 ? [s, '', ''] : [s.slice(0, i), sep, s.slice(i + sep.length)];
}

export const pad2 = (n: number): string => (n < 10 ? '0' + n : String(n));
