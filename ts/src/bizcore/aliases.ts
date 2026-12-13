// 別名（グループ A・B どちらの書き方でも使えるように）。内部 API。
import { absB, floorDiv, floorMod } from './num.js';

/** 床の割り算（floorDiv の別名） */
export const fdiv = floorDiv;
/** 割る数と同じ符号の余り（floorMod の別名） */
export const fmod = floorMod;
/** 絶対値（absB の別名） */
export const babs = absB;
