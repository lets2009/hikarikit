/**
 * 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
 *
 * 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
 * 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
 * `ext` を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
 *
 * - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
 * - 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
 * - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
 * - それ以外の文字（漢字・、 。 , & など）は {@link HikariKitTextError}。位置は `index` で分かる。
 */
import { halfKana, hiraToKata } from './kana.js';
import { HikariKitTextError } from './error.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const SMALL_FULL = 'ァィゥェォッャュョヮヵヶヰヱ';
const LARGE_FULL = 'アイウエオツヤユヨワカケイエ';
const SMALL_HALF = 'ｧｨｩｪｫｯｬｭｮ';
const LARGE_HALF = 'ｱｲｳｴｵﾂﾔﾕﾖ';
const DASHES = 'ーｰ-‐‑–—―−';

/** 全銀フォーマット用の半角カナにする */
export function toZengin(s: string, ext: boolean = false): string {
  try {
    return convert(s, ext, 0);
  } catch (err) {
    throw lookAt(err, ec.LOOK_ZENGIN_TO_ZENGIN, [s, ext]);
  }
}

/** 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す */
export function toZenginBytes(s: string, ext: boolean = false): Uint8Array {
  try {
    const z = toZengin(s, ext);
    const b = new Uint8Array(z.length);
    for (let i = 0; i < z.length; i++) {
      const c = z.charCodeAt(i);
      b[i] = c < 0x80 ? c : c - 0xff61 + 0xa1;
    }
    return b;
  } catch (err) {
    throw lookAt(err, ec.LOOK_ZENGIN_TO_ZENGIN_BYTES, [s, ext]);
  }
}

function convert(s: string, ext: boolean, offset: number): string {
  let sb = '';
  let idx = 0;
  for (let i = 0; i < s.length; idx++) {
    let c = s.codePointAt(i)!;
    i += c > 0xffff ? 2 : 1;
    if (c >= 0xff01 && c <= 0xff5e) {
      c -= 0xfee0;
    } else if (c === 0x3000) {
      c = 0x20;
    }
    if (c >= 0x61 && c <= 0x7a) {
      c -= 0x20;
    }
    if (c < 0x10000) {
      c = hiraToKata(c);
    }
    if (DASHES.includes(String.fromCodePoint(c))) {
      sb += '-';
      continue;
    }
    if (c === 0x30fb || c === 0xff65) {
      sb += '.';
      continue;
    }
    if (c === 0x5c || c === 0xa5 || c === 0xffe5) {
      if (!ext) {
        throw invalid(offset + idx, c, ec.CHAR_NOT_ZENGIN);
      }
      sb += '\\';
      continue;
    }
    if (c === 0x300c) {
      c = 0xff62;
    } else if (c === 0x300d) {
      c = 0xff63;
    }
    // 全角カナ: 大きい字にしてから半角へ
    let seq: string;
    if (c === 0x30f8) {
      seq = 'ｲﾞ'; // ヸ → ｲﾞ
    } else if (c === 0x30f9) {
      seq = 'ｴﾞ'; // ヹ → ｴﾞ
    } else {
      const k = c < 0x10000 ? SMALL_FULL.indexOf(String.fromCharCode(c)) : -1;
      if (k >= 0) {
        c = LARGE_FULL.charCodeAt(k);
      }
      const h = c < 0x10000 ? halfKana(c) : null;
      seq = h !== null ? h : String.fromCodePoint(c);
    }
    for (let j = 0; j < seq.length; j++) {
      let x = seq.charCodeAt(j);
      const k = SMALL_HALF.indexOf(String.fromCharCode(x));
      if (k >= 0) {
        x = LARGE_HALF.charCodeAt(k);
      }
      if (!allowed(x, ext)) {
        throw invalid(offset + idx, c, ec.CHAR_NOT_ZENGIN);
      }
      sb += String.fromCharCode(x);
    }
  }
  return sb;
}

function allowed(x: number, ext: boolean): boolean {
  if ((x >= 0x30 && x <= 0x39) || (x >= 0x41 && x <= 0x5a)) {
    return true;
  }
  if (x === 0x20 || x === 0x28 || x === 0x29 || x === 0x2d || x === 0x2e) {
    return true;
  }
  if (x >= 0xff66 && x <= 0xff9f && x !== 0xff70) {
    return true; // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
  }
  return ext && (x === 0x5c || x === 0x2f || x === 0xff62 || x === 0xff63);
}

function invalid(index: number, c: number, errorCode: string | null = null): HikariKitTextError {
  return new HikariKitTextError(index,
    '全銀フォーマットで使えない文字です: 位置 ' + index + ' 「' + String.fromCodePoint(c) + '」', errorCode);
}

// ---- 口座名義の略語 --------------------------------------------------

/**
 * 略語の種類。
 * - `'CORP'` 法人略語（株式会社 → ｶ など）。かっこを付ける
 * - `'OFFICE'` 営業所略語（営業所 → ｴｲ など）。かっこを付ける
 * - `'BUSINESS'` 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない
 */
export type Category = 'CORP' | 'OFFICE' | 'BUSINESS';

/** 略語表の 1 行 */
export interface Abbreviation {
  readonly category: Category;
  /** 正式名称（漢字） */
  readonly name: string;
  /** 略語（半角カナ） */
  readonly kana: string;
}

const TABLE: ReadonlyArray<readonly [string, string, string]> = [
  ['C', '株式会社', 'カ'], ['C', '有限会社', 'ユ'], ['C', '合名会社', 'メ'], ['C', '合資会社', 'シ'],
  ['C', '合同会社', 'ド'], ['C', '医療法人', 'イ'], ['C', '医療法人社団', 'イ'], ['C', '医療法人財団', 'イ'],
  ['C', '社会医療法人', 'イ'], ['C', '財団法人', 'ザイ'], ['C', '一般財団法人', 'ザイ'],
  ['C', '公益財団法人', 'ザイ'], ['C', '社団法人', 'シヤ'], ['C', '一般社団法人', 'シヤ'],
  ['C', '公益社団法人', 'シヤ'], ['C', '宗教法人', 'シユウ'], ['C', '学校法人', 'ガク'],
  ['C', '社会福祉法人', 'フク'], ['C', '更生保護法人', 'ホゴ'], ['C', '相互会社', 'ソ'],
  ['C', '特定非営利活動法人', 'トクヒ'], ['C', '独立行政法人', 'ドク'], ['C', '地方独立行政法人', 'チドク'],
  ['C', '中期目標管理法人', 'モク'], ['C', '国立研究開発法人', 'ケン'], ['C', '行政執行法人', 'シツ'],
  ['C', '弁護士法人', 'ベン'], ['C', '有限責任中間法人', 'チユウ'], ['C', '無限責任中間法人', 'チユウ'],
  ['C', '行政書士法人', 'ギヨ'], ['C', '司法書士法人', 'シホウ'], ['C', '税理士法人', 'ゼイ'],
  ['C', '国立大学法人', 'ダイ'], ['C', '公立大学法人', 'ダイ'], ['C', '農事組合法人', 'ノウ'],
  ['C', '管理組合法人', 'カンリ'], ['C', '社会保険労務士法人', 'ロウム'],
  ['O', '営業所', 'エイ'], ['O', '出張所', 'シユツ'],
  ['B', '連合会', 'レン'], ['B', '共済組合', 'キヨウサイ'], ['B', '協同組合', 'キヨウクミ'],
  ['B', '生命保険', 'セイメイ'], ['B', '海上火災保険', 'カイジヨウ'], ['B', '火災海上保険', 'カサイ'],
  ['B', '健康保険組合', 'ケンポ'], ['B', '国民健康保険組合', 'コクホ'],
  ['B', '国民健康保険団体連合会', 'コクホレン'], ['B', '社会保険診療報酬支払基金', 'シヤホ'],
  ['B', '厚生年金基金', 'コウネン'], ['B', '従業員組合', 'ジユウクミ'], ['B', '労働組合', 'ロウクミ'],
  ['B', '生活協同組合', 'セイキヨウ'], ['B', '食糧販売協同組合', 'シヨクハンキヨウ'],
  ['B', '国家公務員共済組合連合会', 'コクキヨウレン'], ['B', '農業協同組合連合会', 'ノウキヨウレン'],
  ['B', '経済農業協同組合連合会', 'ケイザイレン'], ['B', '共済農業協同組合連合会', 'キヨウサイレン'],
  ['B', '漁業協同組合', 'ギヨキヨウ'], ['B', '漁業協同組合連合会', 'ギヨレン'],
  ['B', '公共職業安定所', 'シヨクアン'], ['B', '社会福祉協議会', 'シヤキヨウ'],
  ['B', '特別養護老人ホーム', 'トクヨウ'], ['B', '有限責任事業組合', 'ユウクミ'],
];

const ABBREVIATIONS: readonly Abbreviation[] = Object.freeze(TABLE.map((r) => Object.freeze({
  category: (r[0] === 'C' ? 'CORP' : r[0] === 'O' ? 'OFFICE' : 'BUSINESS') as Category,
  name: r[1],
  kana: convert(r[2], false, 0),
})));

/** 長い名称から順に（「医療法人社団」を「医療法人」より先に見る） */
const BY_LENGTH: readonly Abbreviation[] = [...ABBREVIATIONS].sort((a, b) => b.name.length - a.name.length);

/** 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語） */
export function abbreviations(): readonly Abbreviation[] {
  return ABBREVIATIONS;
}

/** 正式名称（漢字）から略語を探す。無ければ null */
export function findAbbreviation(name: string): Abbreviation | null {
  for (const a of ABBREVIATIONS) {
    if (a.name === name) {
      return a;
    }
  }
  return null;
}

function isSpace(c: number): boolean {
  return c === 0x20 || c === 0x3000;
}

/**
 * 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
 *
 *     株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
 *     ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
 *
 * 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
 * 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら {@link HikariKitTextError}。
 * 漢字の名称（商事 など）が残っていても {@link HikariKitTextError}（名称部分はカナで渡す）。
 */
export function accountName(s: string, ext: boolean = false): string {
  try {
    const cps: number[] = Array.from(s, (ch) => ch.codePointAt(0)!);
    let start = 0;
    let end = cps.length;
    while (start < end && isSpace(cps[start]!)) {
      start++;
    }
    while (end > start && isSpace(cps[end - 1]!)) {
      end--;
    }
    let out = '';
    const used = new Set<Category>();
    let bufStart = start;
    let afterAbbrev = false;
    let i = start;
    while (i < end) {
      let hit: Abbreviation | null = null;
      for (const a of BY_LENGTH) {
        if (matches(cps, i, end, a.name)) {
          hit = a;
          break;
        }
      }
      if (hit === null) {
        i++;
        continue;
      }
      if (used.has(hit.category)) {
        throw new HikariKitTextError(i, '同じ種類の略語が 2 回あります: 位置 ' + i + ' 「' + hit.name + '」', ec.DUPLICATE_ABBREVIATION);
      }
      used.add(hit.category);
      out += appendText(cps, bufStart, i, afterAbbrev, true, ext);
      const len = Array.from(hit.name).length;
      const head = i === start;
      const tail = i + len === end;
      if (hit.category === 'BUSINESS') {
        out += hit.kana;
      } else if (head) {
        out += hit.kana + ')';
      } else if (tail) {
        out += '(' + hit.kana;
      } else {
        out += '(' + hit.kana + ')';
      }
      i += len;
      bufStart = i;
      afterAbbrev = true;
    }
    out += appendText(cps, bufStart, end, afterAbbrev, false, ext);
    return out;
  } catch (err) {
    throw lookAt(err, ec.LOOK_ZENGIN_ACCOUNT_NAME, [s, ext]);
  }
}

function matches(cps: readonly number[], at: number, end: number, word: string): boolean {
  const w = Array.from(word, (ch) => ch.codePointAt(0)!);
  if (at + w.length > end) {
    return false;
  }
  for (let k = 0; k < w.length; k++) {
    if (cps[at + k] !== w[k]) {
      return false;
    }
  }
  return true;
}

/** cps[from, to) を全銀カナにして返す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす */
function appendText(cps: readonly number[], from: number, to: number,
                    afterAbbrev: boolean, beforeAbbrev: boolean, ext: boolean): string {
  let f = from;
  let t = to;
  if (afterAbbrev) {
    while (f < t && isSpace(cps[f]!)) {
      f++;
    }
  }
  if (beforeAbbrev) {
    while (t > f && isSpace(cps[t - 1]!)) {
      t--;
    }
  }
  let sub = '';
  for (let k = f; k < t; k++) {
    sub += String.fromCodePoint(cps[k]!);
  }
  return convert(sub, ext, f);
}
