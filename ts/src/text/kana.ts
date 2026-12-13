/**
 * 全角⇔半角、ひらがな⇔カタカナの変換。
 *
 * どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。
 */

/** 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9） */
export const ALNUM = 1;
/** 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応） */
export const SYMBOL = 2;
/** 空白（全角空白 U+3000 ⇔ 半角空白） */
export const SPACE = 4;
/** カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ） */
export const KANA = 8;
/** 全部 */
export const ALL = ALNUM | SYMBOL | SPACE | KANA;

/** U+FF61〜U+FF9D の半角カナに対応する全角の文字 */
const FULL_OF_HALF =
  '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
const HALF_DAKUTEN = 0xff9e; // ﾞ
const HALF_HANDAKUTEN = 0xff9f; // ﾟ

/** @internal 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）の文字コード。無ければ 0 */
export function halfOf(full: number): number {
  const i = FULL_OF_HALF.indexOf(String.fromCodePoint(full));
  return i < 0 ? 0 : 0xff61 + i;
}

function str(code: number): string {
  return String.fromCharCode(code);
}

/** @internal 全角カナを半角にする。濁点つきは 2 文字。変換できなければ null */
export function halfKana(c: number): string | null {
  const h = halfOf(c);
  if (h !== 0) {
    return str(h);
  }
  switch (c) {
    case 0x30f4: return 'ｳﾞ'; // ヴ → ｳﾞ
    case 0x30f7: return 'ﾜﾞ'; // ヷ → ﾜﾞ
    case 0x30fa: return 'ｦﾞ'; // ヺ → ｦﾞ
    case 0x309b: // ゛
    case 0x3099: // 結合用の濁点
      return str(HALF_DAKUTEN);
    case 0x309c: // ゜
    case 0x309a: // 結合用の半濁点
      return str(HALF_HANDAKUTEN);
    default:
      break;
  }
  // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
  if (c >= 0x30ac && c <= 0x30c9 && isVoicedKa(c)) {
    return str(halfOf(c - 1)) + 'ﾞ';
  }
  if (c >= 0x30cf && c <= 0x30dd) {
    const k = (c - 0x30cf) % 3;
    const base = c - k;
    if (k === 1) {
      return str(halfOf(base)) + 'ﾞ';
    }
    if (k === 2) {
      return str(halfOf(base)) + 'ﾟ';
    }
  }
  return null;
}

/** カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド） */
function isVoicedKa(c: number): boolean {
  if (c <= 0x30c2) {
    return (c - 0x30ab) % 2 === 1;
  }
  return c === 0x30c5 || c === 0x30c7 || c === 0x30c9;
}

/** 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字コード、できなければ 0 */
function combine(half: number, mark: number): number {
  const i = half - 0xff61;
  /* node:coverage ignore next 3 */
  if (i < 0 || i >= FULL_OF_HALF.length) {
    return 0; // 呼び出し側が半角カナの文字だけを渡すので、表の外は来ない
  }
  const full = FULL_OF_HALF.charCodeAt(i);
  if (mark === HALF_DAKUTEN) {
    if (full === 0x30a6) return 0x30f4; // ウ → ヴ
    if (full === 0x30ef) return 0x30f7; // ワ → ヷ
    if (full === 0x30f2) return 0x30fa; // ヲ → ヺ
    if ((full >= 0x30ab && full <= 0x30c1 && (full - 0x30ab) % 2 === 0)
        || full === 0x30c4 || full === 0x30c6 || full === 0x30c8) {
      return full + 1;
    }
    if (full >= 0x30cf && full <= 0x30db && (full - 0x30cf) % 3 === 0) {
      return full + 1;
    }
  } else if (mark === HALF_HANDAKUTEN) {
    if (full >= 0x30cf && full <= 0x30db && (full - 0x30cf) % 3 === 0) {
      return full + 2;
    }
  }
  return 0;
}

function isAlnum(a: number): boolean {
  return (a >= 0x30 && a <= 0x39) || (a >= 0x41 && a <= 0x5a) || (a >= 0x61 && a <= 0x7a);
}

/** 全角 → 半角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ（既定は ALL） */
export function toHankaku(s: string, flags: number = ALL): string {
  let sb = '';
  for (let i = 0; i < s.length;) {
    const c = s.codePointAt(i)!;
    i += c > 0xffff ? 2 : 1;
    if (c >= 0xff01 && c <= 0xff5e) {
      const a = c - 0xfee0;
      const alnum = isAlnum(a);
      if ((alnum && (flags & ALNUM) !== 0) || (!alnum && (flags & SYMBOL) !== 0)) {
        sb += str(a);
        continue;
      }
    } else if (c === 0x3000) {
      if ((flags & SPACE) !== 0) {
        sb += ' ';
        continue;
      }
    } else if ((flags & KANA) !== 0) {
      const h = halfKana(c);
      if (h !== null) {
        sb += h;
        continue;
      }
    }
    sb += String.fromCodePoint(c);
  }
  return sb;
}

/** 半角 → 全角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ（既定は ALL）。ｶﾞ のような 2 文字は 1 文字にまとめる */
export function toZenkaku(s: string, flags: number = ALL): string {
  let sb = '';
  for (let i = 0; i < s.length;) {
    const c = s.codePointAt(i)!;
    i += c > 0xffff ? 2 : 1;
    if (c >= 0x21 && c <= 0x7e) {
      const alnum = isAlnum(c);
      if ((alnum && (flags & ALNUM) !== 0) || (!alnum && (flags & SYMBOL) !== 0)) {
        sb += str(c + 0xfee0);
        continue;
      }
    } else if (c === 0x20) {
      if ((flags & SPACE) !== 0) {
        sb += '　';
        continue;
      }
    } else if ((flags & KANA) !== 0 && c >= 0xff61 && c <= 0xff9d) {
      if (i < s.length) {
        const m = s.charCodeAt(i);
        if (m === HALF_DAKUTEN || m === HALF_HANDAKUTEN) {
          const comb = combine(c, m);
          if (comb !== 0) {
            sb += str(comb);
            i++;
            continue;
          }
        }
      }
      sb += FULL_OF_HALF.charAt(c - 0xff61);
      continue;
    } else if ((flags & KANA) !== 0 && c === HALF_DAKUTEN) {
      sb += '゛';
      continue;
    } else if ((flags & KANA) !== 0 && c === HALF_HANDAKUTEN) {
      sb += '゜';
      continue;
    }
    sb += String.fromCodePoint(c);
  }
  return sb;
}

/** @internal ひらがな 1 文字 → カタカナ（ぁ〜ゖ、ゝゞ）。文字コードで受けて返す */
export function hiraToKata(c: number): number {
  if ((c >= 0x3041 && c <= 0x3096) || c === 0x309d || c === 0x309e) {
    return c + 0x60;
  }
  return c;
}

/** ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない */
export function hiraganaToKatakana(s: string): string {
  let sb = '';
  for (let i = 0; i < s.length; i++) {
    sb += str(hiraToKata(s.charCodeAt(i)));
  }
  return sb;
}

/** カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま */
export function katakanaToHiragana(s: string): string {
  let sb = '';
  for (let i = 0; i < s.length; i++) {
    let c = s.charCodeAt(i);
    if ((c >= 0x30a1 && c <= 0x30f6) || c === 0x30fd || c === 0x30fe) {
      c -= 0x60;
    }
    sb += str(c);
  }
  return sb;
}
