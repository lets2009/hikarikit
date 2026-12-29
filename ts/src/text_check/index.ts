// 文字の検査（Kind）と文字の整え（Clean）（docs/text-check.md）。既存の text モジュールとは別のモジュール。
//
// 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。言語の文字クラス・地域設定・浮動小数点は使わない。
// 依存: encoding（CP932 の表。検査の 3 関数だけ）。エラーは bizcore の HikariKitError。
import { invalid } from '../bizcore/index.js';
import { Cp932 } from '../encoding/index.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const SPACE_FULL = 0x3000;
const SPACE_HALF = 0x20;
const BOM_CHAR = '﻿';

function range(a: number, b: number): number[] {
  const out: number[] = [];
  for (let i = a; i < b; i++) out.push(i);
  return out;
}

const WS_SPACES = new Set<number>([0x20, 0x3000, 0xa0, 0x09]);
const WS_ALL = new Set<number>([0x09, 0x0a, 0x0b, 0x0c, 0x0d, 0x20, 0x85, 0xa0, 0x1680, 0x2028, 0x2029, 0x202f, 0x205f, 0x3000,
  ...range(0x2000, 0x200b)]);
const INVISIBLE = new Set<number>([0xad, 0x061c, 0x180e, 0xfeff, ...range(0x200b, 0x2010), ...range(0x202a, 0x202f),
  ...range(0x2060, 0x2065), ...range(0x2066, 0x2070)]);

// ---------------------------------------------------------------- 文字の集まり
/** ァ〜ヺ・ー・ヽ・ヾ（中黒 U+30FB は含めない） */
const zkana = (o: number): boolean => (o >= 0x30a1 && o <= 0x30fa) || (o >= 0x30fc && o <= 0x30fe);
/** ｦ〜ﾟ（ｰ ﾞ ﾟ を含む） */
const hkana = (o: number): boolean => o >= 0xff66 && o <= 0xff9f;
/** ぁ〜ゖ・ゝ・ゞ・ー */
const hira = (o: number): boolean => (o >= 0x3041 && o <= 0x3096) || o === 0x309d || o === 0x309e || o === 0x30fc;

function flagsOk(flags: number, mx: number): void {
  if (flags < 0 || flags > mx) throw invalid(null, 'flags が不正です', ec.BAD_FLAGS);
}

function alnumCh(o: number, width: number, letters: boolean): boolean {
  const half = (o >= 0x30 && o <= 0x39) || (letters && ((o >= 0x41 && o <= 0x5a) || (o >= 0x61 && o <= 0x7a)));
  const full = (o >= 0xff10 && o <= 0xff19) || (letters && ((o >= 0xff21 && o <= 0xff3a) || (o >= 0xff41 && o <= 0xff5a)));
  if (width === 0) return half;
  if (width === 1) return full;
  return half || full;
}

/** CP932 の 2 バイトのコード（無い・1 バイト文字は null） */
function codeOf(o: number): number | null {
  const b = Cp932.encodeChar(String.fromCodePoint(o));
  if (b === null || b.length !== 2) return null;
  return (b[0]! << 8) | b[1]!;
}

function levelOf(o: number): number {
  if (o < 0x80 || (o >= 0xff61 && o <= 0xff9f)) return 0;
  const code = codeOf(o);
  if (code === null) return -1;
  const lead = code >> 8;
  const trail = code & 0xff;
  const row = (lead - (lead <= 0x9f ? 0x81 : 0xc1)) * 2 + 1 + (trail >= 0x9f ? 1 : 0);
  if (row >= 1 && row <= 8) return 1;
  if (row >= 16 && row <= 47) return 2;
  if (row >= 48 && row <= 84) return 3;
  return 4;
}

function isCtl(o: number, flags: number): boolean {
  if ((flags & 1) && (((o >= 0 && o <= 0x1f) && o !== 9 && o !== 10 && o !== 13) || o === 0x7f || (o >= 0x80 && o <= 0x9f))) return true;
  if ((flags & 2) && (o === 9 || o === 10 || o === 13)) return true;
  if ((flags & 4) && INVISIBLE.has(o)) return true;
  if ((flags & 8) && ((o >= 0xe000 && o <= 0xf8ff) || (o >= 0xf0000 && o <= 0xffffd) || (o >= 0x100000 && o <= 0x10fffd))) return true;
  return false;
}

const cpsOf = (s: string): number[] => Array.from(s, (c) => c.codePointAt(0)!);

function postalDigits(s: string, style: number): string | null {
  if (style !== 0 && style !== 1 && style !== 2) throw invalid(null, '形の番号が不正です', com.BAD_ENUM);
  const cs = Array.from(s);
  let d: string;
  if (cs.length === 8 && cs[3] === '-' && (style === 0 || style === 2)) d = cs.slice(0, 3).join('') + cs.slice(4).join('');
  else if (cs.length === 7 && (style === 1 || style === 2)) d = s;
  else return null;
  for (const c of d) if (!(c >= '0' && c <= '9')) return null;
  return d;
}

const ATEXT = new Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~");
const LABEL = new Set('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-');

/** 文字の検査。`is*` は空の文字列なら false。位置を返す関数は、無ければ -1。flags は足し合わせる整数（決めたビット以外は !INVALID） */
export class Kind {
  /** 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す */
  static isZenkakuKana(s: string, flags: number): boolean {
    try {
      flagsOk(flags, 3);
      if (s === '') return false;
      for (const o of cpsOf(s)) {
        if (zkana(o)) continue;
        if ((flags & 1) && (o === SPACE_FULL || o === SPACE_HALF)) continue;
        if ((flags & 2) && o === 0x30fb) continue;
        return false;
      }
      return true;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_ZENKAKU_KANA, [s, flags]);
    }
  }

  /** 全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7） */
  static isHankakuKana(s: string, flags: number): boolean {
    try {
      flagsOk(flags, 7);
      if (s === '') return false;
      for (const o of cpsOf(s)) {
        if (hkana(o)) continue;
        if ((flags & 1) && o === SPACE_HALF) continue;
        if ((flags & 2) && o === 0xff65) continue;
        if ((flags & 4) && o >= 0xff61 && o <= 0xff64) continue;
        return false;
      }
      return true;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_HANKAKU_KANA, [s, flags]);
    }
  }

  /** 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・） */
  static isHiragana(s: string, flags: number): boolean {
    try {
      flagsOk(flags, 3);
      if (s === '') return false;
      for (const o of cpsOf(s)) {
        if (hira(o)) continue;
        if ((flags & 1) && (o === SPACE_FULL || o === SPACE_HALF)) continue;
        if ((flags & 2) && o === 0x30fb) continue;
        return false;
      }
      return true;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_HIRAGANA, [s, flags]);
    }
  }

  /** 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも */
  static isAlnum(s: string, width: number): boolean {
    try {
      if (width !== 0 && width !== 1 && width !== 2) throw invalid(null, '幅の番号が不正です', com.BAD_ENUM);
      return s !== '' && cpsOf(s).every((o) => alnumCh(o, width, true));
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_ALNUM, [s, width]);
    }
  }

  /** 数字だけ。width は isAlnum と同じ */
  static isDigits(s: string, width: number): boolean {
    try {
      if (width !== 0 && width !== 1 && width !== 2) throw invalid(null, '幅の番号が不正です', com.BAD_ENUM);
      return s !== '' && cpsOf(s).every((o) => alnumCh(o, width, false));
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_DIGITS, [s, width]);
    }
  }

  /** 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1 */
  static findPlatformDependent(s: string): bigint {
    const cps = cpsOf(s);
    for (let i = 0; i < cps.length; i++) {
      const code = codeOf(cps[i]!);
      if (code !== null) {
        const a = code >> 8;
        if (a === 0x87 || a === 0xfa || a === 0xfb || a === 0xfc) return BigInt(i);
      }
    }
    return -1n;
  }

  /**
   * 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い。
   * 1 文字でなければ !INVALID。
   */
  static jisLevel(ch: string): number {
    try {
      const cs = Array.from(ch);
      if (cs.length !== 1) throw invalid(null, '1 文字ではありません', ec.NOT_ONE_CHAR);
      return levelOf(cs[0]!.codePointAt(0)!);
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_JIS_LEVEL, [ch]);
    }
  }

  /** 全部が JIS X 0208 の字。maxLevel 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。singleByte が true なら半角（ASCII・半角カナ）も許す */
  static isJisX0208(s: string, maxLevel: number, singleByte: boolean): boolean {
    try {
      if (maxLevel !== 1 && maxLevel !== 2) throw invalid(null, '水準が不正です', ec.BAD_LEVEL);
      if (s === '') return false;
      for (const o of cpsOf(s)) {
        const lv = levelOf(o);
        if (lv === 0) {
          if (!singleByte) return false;
        } else if (lv === 1 || lv === 2) {
          // 許す
        } else if (lv === 3) {
          if (maxLevel < 2) return false;
        } else {
          return false;
        }
      }
      return true;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_JIS_X0208, [s, maxLevel, singleByte]);
    }
  }

  /** U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1 */
  static findNonbmp(s: string): bigint {
    const cps = cpsOf(s);
    for (let i = 0; i < cps.length; i++) if (cps[i]! >= 0x10000) return BigInt(i);
    return -1n;
  }

  /** U+10000 以上の字の数 */
  static countNonbmp(s: string): bigint {
    return BigInt(cpsOf(s).filter((o) => o >= 0x10000).length);
  }

  /** flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1 */
  static findControl(s: string, flags: number): bigint {
    try {
      flagsOk(flags, 15);
      const cps = cpsOf(s);
      for (let i = 0; i < cps.length; i++) if (isCtl(cps[i]!, flags)) return BigInt(i);
      return -1n;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_FIND_CONTROL, [s, flags]);
    }
  }

  /** 半角数字 3 桁＋4 桁。style 0 `123-4567`・1 `1234567`・2 どちらでも。実在は調べない */
  static isPostalCode(s: string, style: number): boolean {
    try {
      return postalDigits(s, style) !== null;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_POSTAL_CODE, [s, style]);
    }
  }

  /** どちらの形も受けて、hyphen が true なら `123-4567`、false なら `1234567`。形が違えば !INVALID */
  static formatPostalCode(s: string, hyphen: boolean): string {
    try {
      const d = postalDigits(s, 2);
      if (d === null) throw invalid(null, '郵便番号の形ではありません', ec.BAD_POSTAL_FORMAT);
      return hyphen ? d.slice(0, 3) + '-' + d.slice(3) : d;
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_FORMAT_POSTAL_CODE, [s, hyphen]);
    }
  }

  /** 実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す */
  static isEmail(s: string, legacy: boolean): boolean {
    const at = s.split('@').length - 1;
    if (at !== 1 || Array.from(s).length > 254) return false;
    const [local, domain] = s.split('@') as [string, string];
    const ll = Array.from(local).length;
    const dl = Array.from(domain).length;
    if (!(ll >= 1 && ll <= 64) || !(dl >= 1 && dl <= 253)) return false;
    for (const c of local) if (c !== '.' && !ATEXT.has(c)) return false;
    if (!legacy && (local[0] === '.' || local[local.length - 1] === '.' || local.includes('..'))) return false;
    const labels = domain.split('.');
    if (labels.length < 2) return false;
    for (const lb of labels) {
      const n = Array.from(lb).length;
      if (!(n >= 1 && n <= 63) || lb[0] === '-' || lb[lb.length - 1] === '-') return false;
      for (const c of lb) if (!LABEL.has(c)) return false;
    }
    const last = labels[labels.length - 1]!;
    return !Array.from(last).every((c) => c >= '0' && c <= '9');
  }

  /** カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも */
  static isKanaName(s: string, kind: number, sep: number): boolean {
    try {
      if ((kind !== 0 && kind !== 1 && kind !== 2) || (sep !== 0 && sep !== 1 && sep !== 2)) throw invalid(null, '種類・区切りの番号が不正です', com.BAD_ENUM);
      const ok = [zkana, hkana, hira][kind]!;
      const cps = cpsOf(s);
      const part = (p: number[]): boolean => p.length > 0 && p.every((o) => ok(o));
      const spaces: number[] = [];
      cps.forEach((o, i) => {
        if (o === SPACE_HALF || o === SPACE_FULL) spaces.push(i);
      });
      if (spaces.length === 0) return (sep === 1 || sep === 2) && part(cps);
      if (spaces.length !== 1 || sep === 1) return false;
      const i = spaces[0]!;
      return part(cps.slice(0, i)) && part(cps.slice(i + 1));
    } catch (err) {
      throw lookAt(err, ec.LOOK_KIND_IS_KANA_NAME, [s, kind, sep]);
    }
  }
}

function wsOf(scope: number): ReadonlySet<number> {
  if (scope === 0) return WS_SPACES;
  if (scope === 1) return WS_ALL;
  throw invalid(null, '空白の範囲の番号が不正です', com.BAD_ENUM);
}

/** 文字の整え。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部 */
export class Clean {
  /** 前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ */
  static trim(s: string, scope: number, mode: number): string {
    try {
      const ws = wsOf(scope);
      if (mode !== 0 && mode !== 1 && mode !== 2) throw invalid(null, '取り除く側の番号が不正です', com.BAD_ENUM);
      let a = 0;
      let b = s.length;
      if (mode === 0 || mode === 1) while (a < b && ws.has(s.charCodeAt(a))) a++;
      if (mode === 0 || mode === 2) while (b > a && ws.has(s.charCodeAt(b - 1))) b--;
      return s.slice(a, b);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLEAN_TRIM, [s, scope, mode]);
    }
  }

  /** 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す */
  static squeezeSpaces(s: string, scope: number, keep: number): string {
    try {
      const ws = wsOf(scope);
      if (keep !== 0 && keep !== 1) throw invalid(null, '残し方の番号が不正です', com.BAD_ENUM);
      const out: string[] = [];
      let i = 0;
      while (i < s.length) {
        if (ws.has(s.charCodeAt(i))) {
          let j = i;
          while (j < s.length && ws.has(s.charCodeAt(j))) j++;
          out.push(keep === 0 ? ' ' : s[i]!);
          i = j;
        } else {
          out.push(s[i]!);
          i += 1;
        }
      }
      return out.join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLEAN_SQUEEZE_SPACES, [s, scope, keep]);
    }
  }

  /** CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない */
  static normalizeNewline(s: string, style: number): string {
    try {
      if (style !== 0 && style !== 1 && style !== 2) throw invalid(null, '改行の番号が不正です', com.BAD_ENUM);
      const nl = ['\r\n', '\n', '\r'][style]!;
      const out: string[] = [];
      let i = 0;
      while (i < s.length) {
        const c = s[i]!;
        if (c === '\r') {
          out.push(nl);
          i += s[i + 1] === '\n' ? 2 : 1;
        } else if (c === '\n') {
          out.push(nl);
          i += 1;
        } else {
          out.push(c);
          i += 1;
        }
      }
      return out.join('');
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLEAN_NORMALIZE_NEWLINE, [s, style]);
    }
  }

  /** 先頭が U+FEFF か */
  static hasBom(s: string): boolean {
    return s.startsWith(BOM_CHAR);
  }

  /** 先頭の U+FEFF を 1 つだけ取り除く */
  static stripBom(s: string): string {
    return s.startsWith(BOM_CHAR) ? s.slice(1) : s;
  }

  /** 先頭が U+FEFF でなければ付ける */
  static addBom(s: string): string {
    return s.startsWith(BOM_CHAR) ? s : BOM_CHAR + s;
  }

  /** findControl と同じ種類の文字を取り除く */
  static removeControl(s: string, flags: number): string {
    try {
      flagsOk(flags, 15);
      let out = '';
      for (const c of s) if (!isCtl(c.codePointAt(0)!, flags)) out += c;
      return out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_CLEAN_REMOVE_CONTROL, [s, flags]);
    }
  }
}
