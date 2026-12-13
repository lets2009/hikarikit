import { toDays } from './civil.js';

/** 元号 */
export interface Era {
  /** 識別名（'MEIJI' など。Java の列挙名と同じ） */
  readonly name: 'MEIJI' | 'TAISHO' | 'SHOWA' | 'HEISEI' | 'REIWA';
  /** "令和" */
  readonly kanji: string;
  /** 'R' */
  readonly letter: string;
  /** 元号の始まりの日（'YYYY-MM-DD'） */
  readonly start: string;
  /** 元号の始まりの年（西暦） */
  readonly startYear: number;
  /** C 版の元号番号（明治=1 … 令和=5） */
  readonly code: number;
  /** @internal 元号の始まりの通算日数 */
  readonly startDays: number;
}

function era(name: Era['name'], kanji: string, letter: string, y: number, m: number, d: number, code: number): Era {
  const s = (n: number, w: number): string => String(n).padStart(w, '0');
  return Object.freeze({
    name, kanji, letter, start: s(y, 4) + '-' + s(m, 2) + '-' + s(d, 2), startYear: y, code,
    startDays: toDays(y, m, d),
  });
}

/** 明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う） */
export const MEIJI: Era = era('MEIJI', '明治', 'M', 1868, 1, 25, 1);
export const TAISHO: Era = era('TAISHO', '大正', 'T', 1912, 7, 30, 2);
export const SHOWA: Era = era('SHOWA', '昭和', 'S', 1926, 12, 25, 3);
export const HEISEI: Era = era('HEISEI', '平成', 'H', 1989, 1, 8, 4);
export const REIWA: Era = era('REIWA', '令和', 'R', 2019, 5, 1, 5);

/** 元号の一覧（古い順） */
export const ERAS: readonly Era[] = Object.freeze([MEIJI, TAISHO, SHOWA, HEISEI, REIWA]);
