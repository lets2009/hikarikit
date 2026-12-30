/**
 * 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
 *
 * 表（幅・互換・旧字体・法人格・カナ）は tables.ts に埋め込んである。
 * `String.prototype.normalize` は使わない（全言語で同じ結果にするため）。
 * 文字は Unicode の符号位置（コードポイント）で扱うので、𠮷 のような 4 バイトの文字も 1 文字。
 */
import { HikariKitNayoseError } from './error.js';
import * as T from './tables.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 英数字・記号は半角、カナは全角にそろえる */
export const WIDTH = 1;
/** 囲み文字・単位記号・互換漢字などを分解する */
export const COMPAT = 2;
/** 旧字体・異体字を標準の字にする */
export const KANJI = 4;
/** 空白を取り除く */
export const SPACE = 8;
/** 英字を大文字にそろえる */
export const CASE = 16;
/** ハイフン・長音・ダッシュの類を 1 種類にそろえる */
export const HYPHEN = 32;
/** 中黒・読点・括弧などの区切り記号を取り除く */
export const SYMBOL = 64;
/** カナのゆれを吸収する */
export const KANA_LOOSE = 128;
/** WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN */
export const STANDARD = 63;
/** 全部 */
export const LOOSE = 255;

/** corp_mode：法人格はそのまま */
export const CORP_KEEP = 0;
/** corp_mode：法人格を取り除く */
export const CORP_REMOVE = 1;
/** corp_mode：法人格を正式名に統一する */
export const CORP_UNIFY = 2;

/** companyParts の位置：法人格が無い */
export const POSITION_NONE = 0;
/** companyParts の位置：名前の前（株式会社サンプル） */
export const POSITION_FRONT = 1;
/** companyParts の位置：名前の後ろ（サンプル株式会社） */
export const POSITION_BACK = 2;

/** {@link companyParts} の結果：法人格の種類（番号）・位置・本体 */
export interface CompanyParts {
  /** 法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし */
  readonly type: number;
  /** 0 なし、1 前、2 後 */
  readonly position: number;
  /** 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形） */
  readonly body: string;
}

const COMPAT_MAP = new Map<number, number[]>();
const WIDE_MAP = new Map<number, number>();
const NARROW_MAP = new Map<number, number>();
const COMPOSE_MAP = new Map<number, number>(); // 基本の字 * 65536 + 結合用の濁点・半濁点
const KANJI_MAP = new Map<number, number>();
const KANA_FIRST = new Map<number, number>();
const KANA_SMALL = new Map<number, number>();
const KANA_VOICE = new Map<number, number>();
const CORP_FORMAL = new Map<number, number[]>();
/** 法人格の検出に使う形。pos：A 前にも後ろにも、F 前だけ、B 後ろだけ */
const CORP_VARIANTS: { text: number[]; id: number; pos: string }[] = [];

function toCps(s: string): number[] {
  return Array.from(s, (ch) => ch.codePointAt(0)!);
}

function setOf(cps: number[]): Set<number> {
  return new Set(cps);
}

const SYMBOLS = setOf(toCps('・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》'));
const HYPHENS = setOf([0x2d, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xff0d, 0x30fc, 0xff70, 0x2500, 0x2501, 0xfe58, 0xfe63]);
const SPACES = setOf([0x09, 0x0a, 0x0b, 0x0c, 0x0d, 0x20, 0xa0, 0x1680, 0x2028, 0x2029, 0x202f, 0x205f, 0x3000]);
for (let c = 0x2000; c <= 0x200a; c++) {
  SPACES.add(c);
}

function hexList(s: string): number[] {
  return s === '' ? [] : s.split(' ').map((x) => parseInt(x, 16));
}

function lines(chunks: readonly string[]): string[][] {
  const r: string[][] = [];
  for (const chunk of chunks) {
    for (const line of chunk.split('\n')) {
      if (line !== '') {
        r.push(line.split(';'));
      }
    }
  }
  return r;
}

/** 前後に 1 文字ずつ付ける（-1 なら付けない） */
function wrap(before: number, mid: number[], after: number): number[] {
  const r: number[] = [];
  if (before >= 0) {
    r.push(before);
  }
  r.push(...mid);
  if (after >= 0) {
    r.push(after);
  }
  return r;
}

function str(cps: number[]): string {
  let s = '';
  for (let i = 0; i < cps.length; i += 4096) {
    s += String.fromCodePoint(...cps.slice(i, i + 4096));
  }
  return s;
}

function checkFlags(flags: number): void {
  if (!Number.isInteger(flags) || flags < 0 || flags > 255) {
    throw new HikariKitNayoseError('flags は 0〜255', ec.BAD_FLAGS);
  }
}

function isKana(c: number): boolean {
  return (c >= 0x3041 && c <= 0x3096) || (c >= 0x309d && c <= 0x309f) || (c >= 0x30a1 && c <= 0x30fa)
    || (c >= 0x30fc && c <= 0x30ff) || (c >= 0x31f0 && c <= 0x31ff) || (c >= 0xff66 && c <= 0xff9f);
}

function isKanji(c: number): boolean {
  return (c >= 0x3400 && c <= 0x4dbf) || (c >= 0x4e00 && c <= 0x9fff) || (c >= 0xf900 && c <= 0xfaff)
    || (c >= 0x20000 && c <= 0x2fa1f) || c === 0x3005;
}

// ------------------------------------------------------------ normalize_text

function compat(input: number[]): number[] {
  const out: number[] = [];
  for (const c of input) {
    const to = COMPAT_MAP.get(c);
    if (to !== undefined) {
      out.push(...to);
    } else {
      out.push(c);
    }
  }
  return out;
}

function width(input: number[]): number[] {
  const out: number[] = [];
  for (const c of input) {
    const w = WIDE_MAP.get(c);
    if (w !== undefined) {
      out.push(w);
      continue;
    }
    const m = NARROW_MAP.get(c);
    if (m === undefined) {
      out.push(c);
      continue;
    }
    if ((c === 0xff9e || c === 0xff9f) && out.length > 0) {
      const mark = c === 0xff9e ? 0x3099 : 0x309a;
      const comp = COMPOSE_MAP.get(out[out.length - 1]! * 65536 + mark);
      if (comp !== undefined) {
        out[out.length - 1] = comp;
        continue;
      }
    }
    out.push(m);
  }
  return out;
}

function kanji(input: number[]): number[] {
  return input.map((c) => KANJI_MAP.get(c) ?? c);
}

function hyphen(input: number[]): number[] {
  const out: number[] = [];
  for (const c of input) {
    if (HYPHENS.has(c)) {
      out.push(out.length > 0 && isKana(out[out.length - 1]!) ? 0x30fc : 0x2d);
    } else {
      out.push(c);
    }
  }
  return out;
}

function looseOne(c0: number): number {
  let c = c0;
  const hira = (c >= 0x3041 && c <= 0x3096) || c === 0x309d || c === 0x309e;
  if (hira) {
    c += 0x60;
  }
  c = KANA_FIRST.get(c) ?? c;
  c = KANA_SMALL.get(c) ?? c;
  c = KANA_VOICE.get(c) ?? c;
  if (hira) {
    c -= 0x60;
  }
  return c;
}

function loose(input: number[]): number[] {
  const out: number[] = [];
  for (const c of input) {
    if (c === 0x30fc || (c >= 0x3099 && c <= 0x309c)) {
      continue;
    }
    out.push(looseOne(c));
  }
  return out;
}

function upper(input: number[]): number[] {
  return input.map((c) => ((c >= 0x61 && c <= 0x7a) || (c >= 0xff41 && c <= 0xff5a) ? c - 0x20 : c));
}

function remove(input: number[], set: Set<number>): number[] {
  return input.filter((c) => !set.has(c));
}

function normalizeCps(input: number[], flags: number): number[] {
  let cps = input;
  if ((flags & COMPAT) !== 0) {
    cps = compat(cps);
  }
  if ((flags & WIDTH) !== 0) {
    cps = width(cps);
  }
  if ((flags & KANJI) !== 0) {
    cps = kanji(cps);
  }
  if ((flags & HYPHEN) !== 0) {
    cps = hyphen(cps);
  }
  if ((flags & KANA_LOOSE) !== 0) {
    cps = loose(cps);
  }
  if ((flags & SYMBOL) !== 0) {
    cps = remove(cps, SYMBOLS);
  }
  if ((flags & SPACE) !== 0) {
    cps = remove(cps, SPACES);
  }
  if ((flags & CASE) !== 0) {
    cps = upper(cps);
  }
  return cps;
}

// 表の読み込み
for (const f of lines(T.COMPAT)) {
  const cp = parseInt(f[0]!, 16);
  const to = hexList(f[2]!);
  switch (f[1]) {
    case 'wide':
      WIDE_MAP.set(cp, to[0]!);
      break;
    case 'narrow':
      NARROW_MAP.set(cp, to[0]!);
      break;
    case 'compose':
      COMPOSE_MAP.set(to[0]! * 65536 + to[1]!, cp);
      break;
    default:
      COMPAT_MAP.set(cp, to);
      break;
  }
}
for (const f of lines(T.KANJI)) {
  KANJI_MAP.set(parseInt(f[0]!, 16), parseInt(f[1]!, 16));
}
for (const f of lines(T.KANA)) {
  const m = f[0] === 'first' ? KANA_FIRST : f[0] === 'small' ? KANA_SMALL : KANA_VOICE;
  m.set(parseInt(f[1]!, 16), parseInt(f[2]!, 16));
}
for (const f of lines(T.CORP)) {
  const id = parseInt(f[0]!, 10);
  const formal = hexList(f[1]!);
  CORP_FORMAL.set(id, formal);
  const add: { text: number[]; pos: string }[] = [{ text: formal, pos: 'A' }];
  if (f[2] !== '') {
    for (const sh of f[2]!.split('|')) {
      add.push({ text: wrap(0x28, hexList(sh), 0x29), pos: 'A' });
    }
  }
  if (f[3] !== '') {
    const z = hexList(f[3]!);
    add.push({ text: wrap(-1, z, 0x29), pos: 'F' });
    add.push({ text: wrap(0x28, z, -1), pos: 'B' });
  }
  for (const v of add) {
    // 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）
    CORP_VARIANTS.push({ text: normalizeCps(v.text, COMPAT | WIDTH | KANJI), id, pos: v.pos });
  }
}

/**
 * 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。
 *
 * @throws HikariKitNayoseError flags が 0〜255 でないとき
 */
export function normalizeText(s: string, flags: number): string {
  try {
    checkFlags(flags);
    return str(normalizeCps(toCps(s), flags));
  } catch (err) {
    throw lookAt(err, ec.LOOK_NAYOSE_NORMALIZE_TEXT, [s, flags]);
  }
}

/** 旧字体・異体字を標準の字に置き換えるだけ */
export function standardKanji(s: string): string {
  return str(kanji(toCps(s)));
}

function trim(input: number[]): number[] {
  let a = 0;
  let b = input.length;
  while (a < b && SPACES.has(input[a]!)) {
    a++;
  }
  while (b > a && SPACES.has(input[b - 1]!)) {
    b--;
  }
  return input.slice(a, b);
}

// ------------------------------------------------------------ 会社・法人

function startsWith(s: number[], p: number[]): boolean {
  return p.length <= s.length && p.every((c, i) => s[i] === c);
}

function endsWith(s: number[], p: number[]): boolean {
  const off = s.length - p.length;
  return off >= 0 && p.every((c, i) => s[off + i] === c);
}

/** 法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。 */
export function companyParts(s: string): CompanyParts {
  const d = trim(normalizeCps(toCps(s), COMPAT | WIDTH | KANJI));
  let bestLen = -1;
  let bestId = 0;
  for (const v of CORP_VARIANTS) {
    if ((v.pos === 'A' || v.pos === 'F') && startsWith(d, v.text)) {
      if (v.text.length > bestLen || (v.text.length === bestLen && v.id < bestId)) {
        bestLen = v.text.length;
        bestId = v.id;
      }
    }
  }
  if (bestLen >= 0) {
    return { type: bestId, position: POSITION_FRONT, body: str(trim(d.slice(bestLen))) };
  }
  for (const v of CORP_VARIANTS) {
    if ((v.pos === 'A' || v.pos === 'B') && endsWith(d, v.text)) {
      if (v.text.length > bestLen || (v.text.length === bestLen && v.id < bestId)) {
        bestLen = v.text.length;
        bestId = v.id;
      }
    }
  }
  if (bestLen >= 0) {
    return { type: bestId, position: POSITION_BACK, body: str(trim(d.slice(0, d.length - bestLen))) };
  }
  return { type: 0, position: POSITION_NONE, body: str(d) };
}

/**
 * 会社・法人名のそろえ。corpMode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける
 * （flags に含まれていなくても本体に反映される）。
 *
 * @param corpMode 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）
 * @throws HikariKitNayoseError flags・corpMode が範囲外のとき
 */
export function normalizeCompany(s: string, flags: number, corpMode: number): string {
  try {
    checkFlags(flags);
    if (!Number.isInteger(corpMode) || corpMode < 0 || corpMode > 2) {
      throw new HikariKitNayoseError('corp_mode は 0〜2', com.BAD_ENUM);
    }
    if (corpMode === CORP_KEEP) {
      return normalizeText(s, flags);
    }
    const p = companyParts(s);
    let body = p.body;
    if (corpMode === CORP_UNIFY && p.type !== 0) {
      const formal = str(CORP_FORMAL.get(p.type)!);
      body = p.position === POSITION_FRONT ? formal + body : body + formal;
    }
    return normalizeText(body, flags);
  } catch (err) {
    throw lookAt(err, ec.LOOK_NAYOSE_NORMALIZE_COMPANY, [s, flags, corpMode]);
  }
}

// ------------------------------------------------------------ 個人・カナ・住所

/** 個人の氏名のそろえ。前後の空白を取り除いてから {@link normalizeText}。 */
export function normalizePerson(s: string, flags: number): string {
  try {
    checkFlags(flags);
    return str(normalizeCps(trim(toCps(s)), flags));
  } catch (err) {
    throw lookAt(err, ec.LOOK_NAYOSE_NORMALIZE_PERSON, [s, flags]);
  }
}

/** 読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて {@link normalizeText}。 */
export function normalizeKana(s: string, flags: number): string {
  try {
    checkFlags(flags);
    const cps = toCps(s).map((c) => ((c >= 0x3041 && c <= 0x3096) || c === 0x309d || c === 0x309e ? c + 0x60 : c));
    return str(normalizeCps(cps, flags | WIDTH));
  } catch (err) {
    throw lookAt(err, ec.LOOK_NAYOSE_NORMALIZE_KANA, [s, flags]);
  }
}

const KNUM = toCps('〇一二三四五六七八九十百千');
const KDIGITS = toCps('〇一二三四五六七八九');
const NO_CHARS = toCps('のノ之');

function isKNum(c: number): boolean {
  return KNUM.includes(c);
}

function isDigit(c: number | undefined): boolean {
  return c !== undefined && c >= 0x30 && c <= 0x39;
}

function isNoChar(c: number | undefined): boolean {
  return c !== undefined && NO_CHARS.includes(c);
}

/** t の i 番目から文字列 lit があるか */
function has(t: number[], i: number, lit: string): boolean {
  const l = toCps(lit);
  return i + l.length <= t.length && l.every((c, k) => t[i + k] === c);
}

function kunit(c: number): number {
  return c === 0x5341 ? 10 : c === 0x767e ? 100 : c === 0x5343 ? 1000 : 0;
}

/** 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ null。 */
function kanjiNumber(t: number[], from: number, to: number): string | null {
  let pos = false;
  for (let i = from; i < to; i++) {
    if (kunit(t[i]!) !== 0) {
      pos = true;
    }
  }
  if (!pos) {
    let s = '';
    for (let i = from; i < to; i++) {
      s += String(KDIGITS.indexOf(t[i]!));
    }
    return s;
  }
  let total = 0;
  let cur = -1;
  let last = 10000;
  for (let i = from; i < to; i++) {
    const c = t[i]!;
    const u = kunit(c);
    if (u === 0) {
      if (cur !== -1) {
        return null;
      }
      cur = KDIGITS.indexOf(c);
    } else {
      if (u >= last) {
        return null;
      }
      total += (cur === -1 ? 1 : cur) * u;
      cur = -1;
      last = u;
    }
  }
  if (cur !== -1) {
    total += cur;
  }
  return String(total);
}

function afterHyphen(out: number[]): boolean {
  let k = out.length;
  while (k > 0 && isDigit(out[k - 1])) {
    k--;
  }
  return k > 0 && out[k - 1] === 0x2d;
}

function addressRules(input: number[]): number[] {
  // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
  let t = input;
  let out: number[] = [];
  let i = 0;
  while (i < t.length) {
    if (isKNum(t[i]!)) {
      let j = i;
      while (j < t.length && isKNum(t[j]!)) {
        j++;
      }
      let conv: string | null = null;
      const n = out.length;
      const afterNo = n >= 2 && isNoChar(out[n - 1])
        && (out[n - 2] === 0x756a // 番
          || (n >= 3 && out[n - 3] === 0x4e01 && out[n - 2] === 0x76ee) // 丁目
          || (n >= 3 && out[n - 3] === 0x756a && out[n - 2] === 0x5730)); // 番地
      if (afterNo) {
        conv = kanjiNumber(t, i, j);
      } else if (has(t, j, '丁目') || has(t, j, '番地') || has(t, j, '号') || has(t, j, '階')) {
        conv = kanjiNumber(t, i, j);
      } else if (has(t, j, '番') && !(j - i === 1 && t[i] === 0x5341)) {
        if (j + 1 < t.length && (isDigit(t[j + 1]) || isKNum(t[j + 1]!))) {
          conv = kanjiNumber(t, i, j);
        }
      }
      if (conv !== null) {
        out.push(...toCps(conv));
      } else {
        for (let k = i; k < j; k++) {
          out.push(t[k]!);
        }
      }
      i = j;
    } else {
      out.push(t[i]!);
      i++;
    }
  }
  t = out;
  // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
  out = [];
  i = 0;
  while (i < t.length) {
    const c = t[i]!;
    if (i > 0 && isDigit(t[i - 1])) {
      let unit: string | null = null;
      if (has(t, i, '丁目')) {
        unit = '丁目';
      } else if (has(t, i, '番地')) {
        unit = '番地';
      } else if (has(t, i, '番')) {
        unit = '番';
      }
      if (unit !== null) {
        const k = i + unit.length;
        if (k < t.length && isDigit(t[k])) {
          out.push(0x2d);
          i = k;
          continue;
        }
        if (k + 1 < t.length && isNoChar(t[k]) && isDigit(t[k + 1])) {
          out.push(0x2d);
          i = k + 1;
          continue;
        }
      }
      if (isNoChar(c) && i + 1 < t.length && isDigit(t[i + 1])) {
        out.push(0x2d);
        i++;
        continue;
      }
      if (c === 0x53f7 && (i + 1 === t.length || (t[i + 1] !== 0x5ba4 && afterHyphen(out)))) { // 号・室
        i++;
        continue;
      }
    }
    out.push(c);
    i++;
  }
  t = out;
  // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
  out = [];
  for (i = 0; i < t.length; i++) {
    const c = t[i]!;
    const prevK = i > 0 && isKanji(t[i - 1]!);
    const nextK = i + 1 < t.length && isKanji(t[i + 1]!);
    if (c === 0x30f6 || c === 0x3096) { // ヶ ゖ
      out.push(0x30b1); // ケ
    } else if (c === 0x304c && prevK && nextK) { // が
      out.push(0x30b1);
    } else if (isNoChar(c) && prevK && nextK) {
      out.push(0x30ce); // ノ
    } else {
      out.push(c);
    }
  }
  return out;
}

/** 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalizeText し、漢数字・丁目番地号・ヶ・ノ をそろえる。 */
export function normalizeAddress(s: string, flags: number): string {
  try {
    checkFlags(flags);
    return str(addressRules(normalizeCps(toCps(s), flags | WIDTH | COMPAT | HYPHEN)));
  } catch (err) {
    throw lookAt(err, ec.LOOK_NAYOSE_NORMALIZE_ADDRESS, [s, flags]);
  }
}
