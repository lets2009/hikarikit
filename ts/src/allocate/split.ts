// 按分・均等割り・値引きの配分・消費税の明細への戻し（allocate.split）。
import { invalid, rangeError, roundDiv } from '../bizcore/index.js';
import { Tax, roundingOfCode } from '../money/index.js';
import { AMOUNT_LIMIT, amountOk, babs, checkEnum, checkLongs, needItems } from './dec.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

/** 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整 */
const REMAINDER_MODES = 4;

const sum = (xs: readonly bigint[]): bigint => xs.reduce((a, b) => a + b, 0n);

/** total（0 以上）を重み w（0 以上・合計は正）で配る */
function splitAbs(total: bigint, w: readonly bigint[], mode: number): bigint[] {
  const s = sum(w);
  const n = w.length;
  const pos: number[] = [];
  for (let i = 0; i < n; i++) if (w[i]! > 0n) pos.push(i);
  if (mode === 3) {
    const shares = w.map((x) => roundDiv(total * x, s, 1));
    shares[pos[pos.length - 1]!] = shares[pos[pos.length - 1]!]! + (total - sum(shares));
    if (shares[pos[pos.length - 1]!]! < 0n) throw rangeError('調整した値が負になります', ec.ADJUSTED_NEGATIVE);
    return shares;
  }
  const shares = w.map((x) => (total * x) / s);
  const rem = Number(total - sum(shares));
  if (mode === 0) {
    const order = [...pos].sort((a, b) => {
      const ra = (total * w[a]!) % s;
      const rb = (total * w[b]!) % s;
      return ra === rb ? a - b : ra > rb ? -1 : 1;
    });
    for (const i of order.slice(0, rem)) shares[i] = shares[i]! + 1n;
  } else if (mode === 1) {
    shares[pos[0]!] = shares[pos[0]!]! + BigInt(rem);
  } else {
    shares[pos[pos.length - 1]!] = shares[pos[pos.length - 1]!]! + BigInt(rem);
  }
  return shares;
}

function byRatio(total: bigint, weights: readonly bigint[], mode: number): bigint[] {
  checkEnum(mode, REMAINDER_MODES);
  if (weights.length === 0 || weights.some((x) => x < 0n) || sum(weights) === 0n) throw invalid(null, '重みが不正です', ec.WEIGHTS_INVALID);
  amountOk(total);
  if (sum(weights) >= AMOUNT_LIMIT) throw rangeError('重みの合計が範囲の外です', ec.SUM_OUT_OF_RANGE);
  const sh = splitAbs(babs(total), weights, mode);
  return total < 0n ? sh.map((x) => -x) : sh;
}

function discountSharesOf(amounts: bigint[], disc: bigint, mode: number): bigint[] {
  const n = amounts.length;
  const total = sum(amounts);
  if (disc === 0n || total === 0n) return new Array<bigint>(n).fill(0n);
  if (mode === 3) {
    const sh = amounts.map((a) => roundDiv(disc * a, total, 1));
    let carry = disc - sum(sh); // 合計との差を最後の行から。入りきらない分は前の行へ順に回す
    for (let i = n - 1; i >= 0; i--) {
      const v = sh[i]! + carry;
      const c = v < 0n ? 0n : v;
      sh[i] = c < amounts[i]! ? c : amounts[i]!;
      carry = v - sh[i]!;
    }
    return sh;
  }
  const sh = amounts.map((a) => (disc * a) / total);
  let rem = disc - sum(sh);
  if (mode === 0) {
    const idx: number[] = [];
    for (let i = 0; i < n; i++) if (amounts[i]! > 0n) idx.push(i);
    idx.sort((a, b) => {
      const ra = (disc * amounts[a]!) % total;
      const rb = (disc * amounts[b]!) % total;
      return ra === rb ? a - b : ra > rb ? -1 : 1;
    });
    for (const i of idx.slice(0, Number(rem))) sh[i] = sh[i]! + 1n;
  } else {
    for (let k = 0; k < n; k++) {
      const i = mode === 1 ? k : n - 1 - k;
      const room = amounts[i]! - sh[i]!;
      const take = rem < room ? rem : room;
      sh[i] = sh[i]! + take;
      rem -= take;
    }
  }
  return sh;
}

/** 按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円） */
export class Split {
  /**
   * total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。
   * remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
   * 重みが空・負・合計 0 は !INVALID。|total| ≥ 10^15・重みの合計 ≥ 10^15・要素 1000 超は !RANGE（3 は調整が負になっても !RANGE）。
   */
  static byRatio(total: bigint, weights: readonly bigint[], remainder: number): bigint[] {
    try {
      checkEnum(remainder, REMAINDER_MODES);
      checkLongs([total]);
      checkLongs(weights);
      needItems(weights);
      return byRatio(total, weights, remainder);
    } catch (err) {
      throw lookAt(err, ec.LOOK_SPLIT_BY_RATIO, [total, weights, remainder]);
    }
  }

  /**
   * total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
   * n < 1 は !INVALID、n > 1000・|total| ≥ 10^15 は !RANGE。負の total は符号を戻す。
   */
  static equal(total: bigint, n: number, remainder: number): bigint[] {
    try {
      checkEnum(remainder, 4);
      checkLongs([total]);
      if (n < 1) throw invalid(null, '人数が 1 未満です', ec.PEOPLE_LESS_THAN_1);
      amountOk(total);
      if (n > 1000) throw rangeError('人数が多すぎます', ec.PEOPLE_TOO_MANY);
      const q = babs(total) / BigInt(n);
      const r = Number(babs(total) % BigInt(n));
      const out: bigint[] = new Array<bigint>(n).fill(q);
      if (remainder === 0) {
        for (let i = 0; i < r; i++) out[i] = out[i]! + 1n;
      } else if (remainder === 1) {
        for (let i = 0; i < r; i++) out[n - 1 - i] = out[n - 1 - i]! + 1n;
      } else if (remainder === 2) {
        out[0] = out[0]! + BigInt(r);
      } else {
        out[n - 1] = out[n - 1]! + BigInt(r);
      }
      return total < 0n ? out.map((x) => -x) : out;
    } catch (err) {
      throw lookAt(err, ec.LOOK_SPLIT_EQUAL, [total, n, remainder]);
    }
  }

  /**
   * 明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。
   * amounts は 0 以上の整数の一覧（空は !INVALID）、0 ≤ discount ≤ 合計（外は !INVALID）。合計が 0 なら全部 0。
   * remainder: 0 最大剰余法（切り捨てで配り、余りの円を `discount×金額 mod 合計` の大きい行から 1 円ずつ。同点は前の行）・
   * 1 先頭に寄せる・2 最後に寄せる（切り捨てで配った残りを先頭（最後）の行から入れ、行の金額を超える分は次の行（同じ向き）へ回す）・
   * 3 四捨五入して最後で調整（各行を四捨五入で配り、合計との差を最後の行で調整。0 未満・行の金額超えは前の行へ順に回す）。
   * 範囲の上限（10^15 など）は見ない（呼び出し側の関数が決める）。
   */
  static discountShares(amounts: readonly bigint[], discount: bigint, remainder: number): bigint[] {
    checkEnum(remainder, REMAINDER_MODES);
    checkLongs(amounts);
    checkLongs([discount]);
    if (amounts.length === 0 || amounts.some((x) => x < 0n) || discount < 0n || discount > sum(amounts)) {
      throw invalid(null, '明細・値引きが不正です', ec.LINES_DISCOUNT_INVALID);
    }
    return discountSharesOf([...amounts], discount, remainder);
  }

  /**
   * 明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、**値引き後の金額**を返す（discountShares を引いた残り）。
   * 明細が空・負の金額・値引きが負・値引きが合計より大きいは !INVALID。値引き 0 はそのまま返す。
   * 値引き ≥ 10^15・明細の合計 ≥ 10^15・明細 1000 超は !RANGE。
   */
  static discount(amounts: readonly bigint[], discount: bigint, remainder: number): bigint[] {
    try {
      checkEnum(remainder, REMAINDER_MODES);
      checkLongs(amounts);
      checkLongs([discount]);
      needItems(amounts);
      if (amounts.length === 0 || amounts.some((x) => x < 0n) || discount < 0n || discount > sum(amounts)) {
        throw invalid(null, '明細・値引きが不正です', ec.LINES_DISCOUNT_INVALID);
      }
      if (discount === 0n) return [...amounts];
      amountOk(discount);
      if (sum(amounts) >= AMOUNT_LIMIT) throw rangeError('明細の合計が範囲の外です', ec.SUM_OUT_OF_RANGE);
      const sh = discountSharesOf([...amounts], discount, remainder);
      return amounts.map((a, i) => a - sh[i]!);
    } catch (err) {
      throw lookAt(err, ec.LOOK_SPLIT_DISCOUNT, [amounts, discount, remainder]);
    }
  }

  /**
   * 税抜の合計に 1 回だけ消費税を計算し（money の `Tax.taxOfNet`）、その税を明細の税抜金額の比で配る。
   * 行は `[税抜, 消費税, 税込]`（文字列）。税率 0〜100 以外・明細が空・負の金額は !INVALID、合計 ≥ 10^15 は !RANGE。合計 0 なら全行 0。
   */
  static taxToLines(nets: readonly bigint[], rate: number, rounding: number, remainder: number): string[][] {
    try {
      checkEnum(rounding, 4);
      checkEnum(remainder, REMAINDER_MODES);
      checkLongs(nets);
      needItems(nets);
      if (nets.length === 0 || nets.some((x) => x < 0n) || rate < 0 || rate > 100) throw invalid(null, '明細・税率が不正です', ec.LINES_TAX_INVALID);
      const total = sum(nets);
      amountOk(total);
      const tax = Tax.taxOfNet(total, rate, roundingOfCode(rounding));
      const sh = total > 0n ? byRatio(tax, nets, remainder) : new Array<bigint>(nets.length).fill(0n);
      return nets.map((n, i) => [n.toString(), sh[i]!.toString(), (n + sh[i]!).toString()]);
    } catch (err) {
      throw lookAt(err, ec.LOOK_SPLIT_TAX_TO_LINES, [nets, rate, rounding, remainder]);
    }
  }
}
