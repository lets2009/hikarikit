// 数値の読み書き（numtext）: 数字のゆれを読む・漢数字を読む・固定小数・単位（千円・万円）・負の金額の書き方。
// 設計書 docs/numtext-design.md・説明書 docs/numtext.md。
//
//   ・Parse: 数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読んで金額・固定小数にする
//   ・Kanji: 漢数字・大字を数にする・位取りの漢数字（二〇二六）にする
//   ・Format: 固定小数の文字列・負の金額の書き方・3億5,000万 の形・千円などの単位の換算
//   ・Fixed: 固定小数の桁数を変える
//
// 依存: bizcore（端数処理・全角の変換・エラー）だけ（漢数字・大字の「書き出し」は既存の money の KanjiNumbers。このモジュールは読み取りの側）。
// 金額（円）は絶対値 10^15 未満、固定小数は 10^18 未満。エラーは bizcore の HikariKitError（!RANGE・!INVALID・!PARSE）。
import { checkLongArg, fullwidthAsciiToHalf, invalid, parseError, rangeError, roundDiv } from '../bizcore/index.js';
import * as bec from '../bizcore/error_codes.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 金額（円）の絶対値はこの値未満（既存の money と同じ） */
const AMOUNT_LIMIT = 10n ** 15n;
/** 固定小数（整数）の絶対値はこの値未満 */
const FIXED_LIMIT = 10n ** 18n;

/** 読み取りの文字列の長さの上限（コードポイント。超えたら !PARSE） */
const TEXT_MAX = 100;
/** 数字の並び 1 つの整数部の桁数の上限 */
const RUN_INT_MAX = 18;
/** parse_amount の数字の並び 1 つの小数部の桁数の上限 */
const RUN_FRAC_AMOUNT = 6;
/** parse_fixed の小数部の桁数の上限 */
const RUN_FRAC_FIXED = 18;
const SPACES = ' 　';
const NUM_SRC = '(?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\\.[0-9]+)?';
const NUM_FULL = new RegExp('^' + NUM_SRC + '$');
const NEG_MARKS = '-▲△';
const SIGNS = '-+▲△';

const cpLen = (s: string): number => Array.from(s).length;

function checkMode(mode: number): void {
  if (!Number.isInteger(mode) || mode < 0 || mode > 3) throw invalid(null, '端数処理の番号が不正です', com.BAD_ENUM);
}

function checkEnum(v: number, n: number): void {
  if (!Number.isInteger(v) || v < 0 || v >= n) throw invalid(null, '番号が不正です', com.BAD_ENUM);
}

/** 全角英数・記号（U+FF01〜U+FF5E）と全角の空白を半角にする。さらに `−`（U+2212）を `-`、`￥`（U+FFE5）を `¥` にする */
function toHalf(s: string): string {
  return fullwidthAsciiToHalf(s).replaceAll('−', '-').replaceAll('￥', '¥');
}

function lstrip(s: string, chars: string): string {
  let i = 0;
  while (i < s.length && chars.includes(s[i]!)) i++;
  return s.slice(i);
}

function rstrip(s: string, chars: string): string {
  let j = s.length;
  while (j > 0 && chars.includes(s[j - 1]!)) j--;
  return s.slice(0, j);
}

const strip = (s: string, chars: string): string => rstrip(lstrip(s, chars), chars);

/** 符号・かっこ・通貨記号・円 を取り除いて [本体, 負か] を返す。読めなければ !PARSE */
function stripWrappers(text: string): [string, boolean] {
  if (cpLen(text) > TEXT_MAX) throw parseError('文字列が長すぎます', null, ec.TEXT_TOO_LONG);
  let t = strip(toHalf(text), SPACES);
  const signs: string[] = [];
  if (t.startsWith('(') && t.endsWith(')') && t.length >= 2) {
    signs.push('(');
    t = strip(t.slice(1, -1), SPACES);
  }
  if (t !== '' && SIGNS.includes(t[0]!)) {
    signs.push(t[0]!);
    t = lstrip(t.slice(1), SPACES);
  }
  let cur = false;
  if (t.startsWith('¥')) {
    cur = true;
    t = lstrip(t.slice(1), SPACES);
  }
  if (t !== '' && SIGNS.includes(t[0]!)) {
    signs.push(t[0]!);
    t = lstrip(t.slice(1), SPACES);
  }
  if (t.endsWith('円')) {
    if (cur) throw parseError('¥ と 円 が両方あります', null, ec.CURRENCY_MARK_CONFLICT);
    t = rstrip(t.slice(0, -1), SPACES);
  }
  if (signs.length > 1) throw parseError('符号が 2 つあります', null, ec.TOO_MANY_SIGNS);
  const neg = signs.length > 0 && (signs[0] === '(' || NEG_MARKS.includes(signs[0]!));
  return [t, neg];
}

/** 数字の並び（桁区切り・小数点あり）→ [整数部と小数部をつなげた整数, 小数部の桁数]。桁数の上限超過は flags に記録（あとで !RANGE） */
function numValue(text: string, fracMax: number, flags: boolean[]): [bigint, number] {
  const s = text.replaceAll(',', '');
  const i = s.indexOf('.');
  const ip = i < 0 ? s : s.slice(0, i);
  const fp = i < 0 ? '' : s.slice(i + 1);
  if (ip.length > RUN_INT_MAX || fp.length > fracMax) {
    flags.push(true);
    return [0n, 0];
  }
  return [BigInt(ip + fp), fp.length];
}

const SMALL: Record<string, number> = { 千: 3, 百: 2, 十: 1 };
const BIGU: Record<string, number> = { 兆: 3, 億: 2, 万: 1 };
const K = 10n ** BigInt(RUN_FRAC_AMOUNT);
const has = (o: Record<string, number>, c: string): boolean => Object.prototype.hasOwnProperty.call(o, c);

function groupDigits(s: string): string {
  let out = '';
  for (let i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 === 0) out += ',';
    out += s[i];
  }
  return out;
}

const babs = (a: bigint): bigint => (a < 0n ? -a : a);

/** 数字のゆれを読む */
export class Parse {
  /**
   * 数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。形が読めなければ !PARSE、scale が 0〜9 の外は !INVALID、
   * 10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は !RANGE。例: `¥1,234.567`・scale 2・四捨五入 → 123457。
   */
  static fixed(text: string, scale: number, rounding: number): bigint {
    try {
      checkMode(rounding);
      if (scale < 0 || scale > 9) throw invalid(null, '小数点以下の桁数が 0〜9 の外です', bec.BAD_DIGITS);
      const [body, neg] = stripWrappers(text);
      if (!NUM_FULL.test(body)) throw parseError('数字として読めません', null, ec.NOT_A_NUMBER);
      const flags: boolean[] = [];
      const [u, f] = numValue(body, RUN_FRAC_FIXED, flags);
      if (flags.length > 0) throw rangeError('桁数が多すぎます', ec.TOO_MANY_DIGITS);
      const v = roundDiv(u * 10n ** BigInt(scale), 10n ** BigInt(f), rounding);
      if (v >= FIXED_LIMIT) throw rangeError('範囲の外です', ec.VALUE_OUT_OF_RANGE);
      return neg ? -v : v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PARSE_FIXED, [text, scale, rounding]);
    }
  }

  /**
   * 数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
   * 読めなければ !PARSE。10^15 以上・桁数の上限超過は !RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで。
   */
  static amount(text: string, rounding: number): bigint {
    try {
      checkMode(rounding);
      const [body, neg] = stripWrappers(text);
      if (body === '') throw parseError('数字がありません', null, ec.NOT_A_NUMBER);
      const flags: boolean[] = [];
      const numRe = new RegExp(NUM_SRC, 'y');
      const numAt = (pos: number): [bigint | null, number] => {
        numRe.lastIndex = pos;
        const m = numRe.exec(body);
        if (m === null) return [null, pos];
        const [u, f] = numValue(m[0], RUN_FRAC_AMOUNT, flags);
        return [u * 10n ** BigInt(RUN_FRAC_AMOUNT - f), pos + m[0].length];
      };
      let pos = 0;
      const n = body.length;
      let lastBig = 4;
      let total = 0n;
      for (;;) {
        let sec = 0n;
        let lastSmall = 4;
        let anyTerm = false;
        for (;;) {
          const [num, p2] = numAt(pos);
          pos = p2;
          if (pos < n && has(SMALL, body[pos]!)) {
            const o = SMALL[body[pos]!]!;
            if (o >= lastSmall) throw parseError('単位の順序が不正です', null, ec.BAD_UNIT_ORDER);
            sec += (num === null ? K : num) * 10n ** BigInt(o);
            lastSmall = o;
            pos += 1;
            anyTerm = true;
            continue;
          }
          if (num !== null) {
            sec += num;
            anyTerm = true;
          }
          break;
        }
        if (!anyTerm) throw parseError('数字がありません', null, ec.NOT_A_NUMBER);
        if (pos < n && has(BIGU, body[pos]!)) {
          const o = BIGU[body[pos]!]!;
          if (o >= lastBig) throw parseError('単位の順序が不正です', null, ec.BAD_UNIT_ORDER);
          total += sec * 10n ** BigInt(4 * o);
          lastBig = o;
          pos += 1;
          if (pos === n) break;
          continue;
        }
        total += sec;
        if (pos !== n) throw parseError('読めない文字があります', null, ec.NOT_A_NUMBER);
        break;
      }
      if (flags.length > 0) throw rangeError('桁数が多すぎます', ec.TOO_MANY_DIGITS);
      const v = roundDiv(total, K, rounding);
      if (v >= AMOUNT_LIMIT) throw rangeError('範囲の外です', ec.VALUE_OUT_OF_RANGE);
      return neg ? -v : v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_PARSE_AMOUNT, [text, rounding]);
    }
  }
}

// ---------------------------------------------------------------- 漢数字・大字の読み取り
const KD: Record<string, number> = { 〇: 0, 一: 1, 二: 2, 三: 3, 四: 4, 五: 5, 六: 6, 七: 7, 八: 8, 九: 9, 壱: 1, 弐: 2, 参: 3 };
const KS: Record<string, number> = { 十: 1, 拾: 1, 百: 2, 千: 3 };
const KB: Record<string, number> = { 万: 1, 億: 2, 兆: 3 };
const KANJI_MAX = 60;
const KANJI_VALUE_LIMIT = 10n ** 16n;

/** 漢数字・大字 */
export class Kanji {
  /**
   * 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ !PARSE（60 文字まで）。
   * 位取りの書き方（二〇二六）は 16 桁を超えると !RANGE。
   */
  static parse(text: string): bigint {
    try {
      if (cpLen(text) > KANJI_MAX) throw parseError('文字列が長すぎます', null, ec.TEXT_TOO_LONG);
      let t = text;
      if (t.startsWith('金')) t = t.slice(1);
      if (t.endsWith('円也')) t = t.slice(0, -2);
      else if (t.endsWith('円')) t = t.slice(0, -1);
      if (t === '') throw parseError('数字がありません', null, ec.NOT_A_NUMBER);
      if (t === '零') return 0n;
      if (Array.from(t).every((c) => has(KD, c))) { // 位取りの書き方（二〇二六）。一桁だけ（一）もここ
        if (Array.from(t).length > 16) throw rangeError('桁数が多すぎます', ec.TOO_MANY_DIGITS);
        let v = 0n;
        for (const c of t) v = v * 10n + BigInt(KD[c]!);
        return v;
      }
      let pos = 0;
      const n = t.length;
      let lastBig = 4;
      let total = 0n;
      for (;;) {
        let sec = 0n;
        let lastSmall = 4;
        let anyTerm = false;
        for (;;) {
          let d: number | null = null;
          if (pos < n && has(KD, t[pos]!) && t[pos] !== '〇') {
            d = KD[t[pos]!]!;
            pos += 1;
          }
          if (pos < n && has(KS, t[pos]!)) {
            const o = KS[t[pos]!]!;
            if (o >= lastSmall) throw parseError('単位の順序が不正です', null, ec.BAD_UNIT_ORDER);
            sec += BigInt(d === null ? 1 : d) * 10n ** BigInt(o);
            lastSmall = o;
            pos += 1;
            anyTerm = true;
            continue;
          }
          if (d !== null) {
            sec += BigInt(d);
            anyTerm = true;
          }
          break;
        }
        if (!anyTerm) throw parseError('数字がありません', null, ec.NOT_A_NUMBER);
        if (pos < n && has(KB, t[pos]!)) {
          const o = KB[t[pos]!]!;
          if (o >= lastBig) throw parseError('単位の順序が不正です', null, ec.BAD_UNIT_ORDER);
          total += sec * 10n ** BigInt(4 * o);
          lastBig = o;
          pos += 1;
          if (pos === n) break;
          continue;
        }
        total += sec;
        if (pos !== n) throw parseError('読めない文字があります', null, ec.NOT_A_NUMBER);
        break;
      }
      return total;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KANJI_PARSE, [text]);
    }
  }

  /** 数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE */
  static toPositional(number: bigint): string {
    try {
      checkLongArg(number);
      if (number < 0n || number >= KANJI_VALUE_LIMIT) throw rangeError('範囲の外です', ec.VALUE_OUT_OF_RANGE);
      return Array.from(number.toString(), (c) => '〇一二三四五六七八九'[Number(c)]!).join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_KANJI_TO_POSITIONAL, [number]);
    }
  }
}

// ---------------------------------------------------------------- 書き出し
/** 円・千円・万円・百万円・千万円・億円 */
const UNIT_FACTOR = [1n, 10n ** 3n, 10n ** 4n, 10n ** 6n, 10n ** 7n, 10n ** 8n];

/** 固定小数・負の金額・万億の形・単位の書き出しと換算 */
export class Format {
  /**
   * 固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。withComma なら整数部を 3 桁区切り。
   * -123450・scale 2・区切りあり → `-1,234.50`。
   */
  static fixed(value: bigint, scale: number, withComma: boolean): string {
    try {
      checkLongArg(value);
      if (scale < 0 || scale > 18) throw invalid(null, '小数点以下の桁数が 0〜18 の外です', ec.SCALE_OUT_OF_RANGE);
      const neg = value < 0n;
      const s = babs(value).toString().padStart(scale + 1, '0');
      let ip = scale > 0 ? s.slice(0, s.length - scale) : s;
      const fp = scale > 0 ? s.slice(s.length - scale) : '';
      if (withComma) ip = groupDigits(BigInt(ip).toString());
      return (neg ? '-' : '') + ip + (scale > 0 ? '.' + fp : '');
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_FIXED, [value, scale, withComma]);
    }
  }

  /** 負の金額の書き方（3 桁区切りつき）。style: 0 `-1,234`・1 `▲1,234`・2 `△1,234`・3 `(1,234)`。0 以上は符号なし */
  static negative(amount: bigint, style: number): string {
    try {
      checkEnum(style, 4);
      checkLongArg(amount);
      const s = groupDigits(babs(amount).toString());
      if (amount >= 0n) return s;
      return ['-' + s, '▲' + s, '△' + s, '(' + s + ')'][style]!;
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_NEGATIVE, [amount, style]);
    }
  }

  /** `3億5,000万` の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE） */
  static manOku(amount: bigint, style: number): string {
    try {
      checkEnum(style, 2);
      checkLongArg(amount);
      const a = babs(amount);
      if (a >= KANJI_VALUE_LIMIT) throw rangeError('範囲の外です', ec.VALUE_OUT_OF_RANGE);
      const parts: Array<[bigint, string]> = [
        [a / 10n ** 12n, '兆'], [(a / 10n ** 8n) % 10n ** 4n, '億'], [(a / 10n ** 4n) % 10n ** 4n, '万'], [a % 10n ** 4n, ''],
      ];
      let s = parts.filter(([v]) => v !== 0n).map(([v, u]) => groupDigits(v.toString()) + u).join('');
      if (s === '') s = '0';
      if (style === 1) s += '円';
      return (amount < 0n ? '-' : '') + s;
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_MAN_OKU, [amount, style]);
    }
  }

  /**
   * 金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。
   * |amount| ≥ 10^15・結果 ≥ 10^18 は !RANGE。
   */
  static toUnit(amount: bigint, unit: number, scale: number, rounding: number): bigint {
    try {
      checkEnum(unit, 6);
      checkMode(rounding);
      checkLongArg(amount);
      if (scale < 0 || scale > 9) throw invalid(null, '小数点以下の桁数が 0〜9 の外です', bec.BAD_DIGITS);
      if (babs(amount) >= AMOUNT_LIMIT) throw rangeError('金額が範囲の外です', ec.VALUE_OUT_OF_RANGE);
      const v = roundDiv(amount * 10n ** BigInt(scale), UNIT_FACTOR[unit]!, rounding);
      if (babs(v) >= FIXED_LIMIT) throw rangeError('結果が範囲の外です', ec.VALUE_OUT_OF_RANGE);
      return v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_TO_UNIT, [amount, unit, scale, rounding]);
    }
  }

  /** 単位つきの固定小数（value・小数点以下 scale 桁）を円にする。toUnit の逆。|value| ≥ 10^18・結果 ≥ 10^15 は !RANGE */
  static fromUnit(value: bigint, scale: number, unit: number, rounding: number): bigint {
    try {
      checkEnum(unit, 6);
      checkMode(rounding);
      checkLongArg(value);
      if (scale < 0 || scale > 9) throw invalid(null, '小数点以下の桁数が 0〜9 の外です', bec.BAD_DIGITS);
      if (babs(value) >= FIXED_LIMIT) throw rangeError('値が範囲の外です', ec.VALUE_OUT_OF_RANGE);
      const v = roundDiv(value * UNIT_FACTOR[unit]!, 10n ** BigInt(scale), rounding);
      if (babs(v) >= AMOUNT_LIMIT) throw rangeError('結果が範囲の外です', ec.VALUE_OUT_OF_RANGE);
      return v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_FORMAT_FROM_UNIT, [value, scale, unit, rounding]);
    }
  }
}

/** 固定小数 */
export class Fixed {
  /** 固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE */
  static rescale(value: bigint, fromScale: number, toScale: number, rounding: number): bigint {
    try {
      checkMode(rounding);
      checkLongArg(value);
      if (fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18) throw invalid(null, '小数点以下の桁数が 0〜18 の外です', ec.SCALE_OUT_OF_RANGE);
      if (babs(value) >= FIXED_LIMIT) throw rangeError('値が範囲の外です', ec.VALUE_OUT_OF_RANGE);
      const v = toScale >= fromScale
        ? value * 10n ** BigInt(toScale - fromScale)
        : roundDiv(value, 10n ** BigInt(fromScale - toScale), rounding);
      if (babs(v) >= FIXED_LIMIT) throw rangeError('結果が範囲の外です', ec.VALUE_OUT_OF_RANGE);
      return v;
    } catch (err) {
      throw lookAt(err, ec.LOOK_FIXED_RESCALE, [value, fromScale, toScale, rounding]);
    }
  }
}
