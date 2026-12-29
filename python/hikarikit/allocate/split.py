"""按分・均等割り・値引きの配分・消費税の明細への戻し（allocate.split）。"""

from hikarikit.bizcore import invalid, range_error, round_div
from hikarikit.money import Rounding, Tax

from . import error_codes as ec
from ._dec import AMOUNT_LIMIT, amount_ok, check_enum, check_longs, need_items
from . import error_codes as ek
from ..com_error_detail import look

REMAINDER_MODES = 4     # 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整


def _split_abs(total, w, mode):
    """total（0 以上）を重み w（0 以上・合計は正）で配る。"""
    s = sum(w)
    n = len(w)
    pos = [i for i in range(n) if w[i] > 0]
    if mode == 3:
        shares = [round_div(total * x, s, 1) for x in w]
        shares[pos[-1]] += total - sum(shares)
        if shares[pos[-1]] < 0:
            raise range_error("調整した値が負になります", ec.ADJUSTED_NEGATIVE)
        return shares
    shares = [total * x // s for x in w]
    rem = total - sum(shares)
    if mode == 0:
        order = sorted(pos, key=lambda i: (-(total * w[i] % s), i))
        for i in order[:rem]:
            shares[i] += 1
    elif mode == 1:
        shares[pos[0]] += rem
    else:
        shares[pos[-1]] += rem
    return shares


def _by_ratio(total, weights, mode):
    check_enum(mode, REMAINDER_MODES)
    if not weights or any(x < 0 for x in weights) or sum(weights) == 0:
        raise invalid(message="重みが不正です", code=ec.WEIGHTS_INVALID)
    amount_ok(total)
    if sum(weights) >= AMOUNT_LIMIT:
        raise range_error("重みの合計が範囲の外です", ec.SUM_OUT_OF_RANGE)
    sh = _split_abs(abs(total), weights, mode)
    return [-x for x in sh] if total < 0 else sh


class Split(object):
    """按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）。"""

    @staticmethod
    @look(ek.LOOK_SPLIT_BY_RATIO)
    def by_ratio(total, weights, remainder):
        """total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。

        remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
        重みが空・負・合計 0 は !INVALID。|total| ≥ 10^15・重みの合計 ≥ 10^15・要素 1000 超は !RANGE（3 は調整が負になっても !RANGE）。
        """
        check_enum(remainder, REMAINDER_MODES)
        check_longs([total])
        check_longs(weights)
        need_items(weights)
        return _by_ratio(total, weights, remainder)

    @staticmethod
    @look(ek.LOOK_SPLIT_EQUAL)
    def equal(total, n, remainder):
        """total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
        n < 1 は !INVALID、n > 1000・|total| ≥ 10^15 は !RANGE。負の total は符号を戻す。"""
        check_enum(remainder, 4)
        check_longs([total])
        if n < 1:
            raise invalid(message="人数が 1 未満です", code=ec.PEOPLE_LESS_THAN_1)
        amount_ok(total)
        if n > 1000:
            raise range_error("人数が多すぎます", ec.PEOPLE_TOO_MANY)
        q, r = divmod(abs(total), n)
        out = [q] * n
        if remainder == 0:
            for i in range(r):
                out[i] += 1
        elif remainder == 1:
            for i in range(r):
                out[n - 1 - i] += 1
        elif remainder == 2:
            out[0] += r
        else:
            out[-1] += r
        return [-x for x in out] if total < 0 else out

    @staticmethod
    def discount_shares(amounts, discount, remainder):
        """明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。

        amounts は 0 以上の整数の一覧（空は !INVALID）、0 ≤ discount ≤ 合計（外は !INVALID）。合計が 0 なら全部 0。
        remainder: 0 最大剰余法（切り捨てで配り、余りの円を ``discount×金額 mod 合計`` の大きい行から 1 円ずつ。同点は前の行）・
        1 先頭に寄せる・2 最後に寄せる（切り捨てで配った残りを先頭（最後）の行から入れ、行の金額を超える分は次の行（同じ向き）へ回す）・
        3 四捨五入して最後で調整（各行を四捨五入で配り、合計との差を最後の行で調整。0 未満・行の金額超えは前の行へ順に回す）。
        範囲の上限（10^15 など）は見ない（呼び出し側の関数が決める）。
        """
        check_enum(remainder, REMAINDER_MODES)
        check_longs(amounts)
        check_longs([discount])
        if not amounts or any(x < 0 for x in amounts) or discount < 0 or discount > sum(amounts):
            raise invalid(message="明細・値引きが不正です", code=ec.LINES_DISCOUNT_INVALID)
        return _discount_shares(list(amounts), discount, remainder)

    @staticmethod
    @look(ek.LOOK_SPLIT_DISCOUNT)
    def discount(amounts, discount, remainder):
        """明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、**値引き後の金額**を返す（``discount_shares`` を引いた残り）。
        明細が空・負の金額・値引きが負・値引きが合計より大きいは !INVALID。値引き 0 はそのまま返す。
        値引き ≥ 10^15・明細の合計 ≥ 10^15・明細 1000 超は !RANGE。"""
        check_enum(remainder, REMAINDER_MODES)
        check_longs(amounts)
        check_longs([discount])
        need_items(amounts)
        if not amounts or any(x < 0 for x in amounts) or discount < 0 or discount > sum(amounts):
            raise invalid(message="明細・値引きが不正です", code=ec.LINES_DISCOUNT_INVALID)
        if discount == 0:
            return list(amounts)
        amount_ok(discount)
        if sum(amounts) >= AMOUNT_LIMIT:
            raise range_error("明細の合計が範囲の外です", ec.SUM_OUT_OF_RANGE)
        sh = _discount_shares(list(amounts), discount, remainder)
        return [a - s for a, s in zip(amounts, sh)]

    @staticmethod
    @look(ek.LOOK_SPLIT_TAX_TO_LINES)
    def tax_to_lines(nets, rate, rounding, remainder):
        """税抜の合計に 1 回だけ消費税を計算し（money の ``Tax.tax_of_net``）、その税を明細の税抜金額の比で配る。
        行は ``[税抜, 消費税, 税込]``（文字列）。税率 0〜100 以外・明細が空・負の金額は !INVALID、合計 ≥ 10^15 は !RANGE。合計 0 なら全行 0。"""
        check_enum(rounding, 4)
        check_enum(remainder, REMAINDER_MODES)
        check_longs(nets)
        need_items(nets)
        if not nets or any(x < 0 for x in nets) or rate < 0 or rate > 100:
            raise invalid(message="明細・税率が不正です", code=ec.LINES_TAX_INVALID)
        total = sum(nets)
        amount_ok(total)
        tax = Tax.tax_of_net(total, rate, Rounding.of_code(rounding))
        sh = _by_ratio(tax, nets, remainder) if total > 0 else [0] * len(nets)
        return [[str(n), str(t), str(n + t)] for n, t in zip(nets, sh)]


def _discount_shares(amounts, disc, mode):
    n = len(amounts)
    total = sum(amounts)
    if disc == 0 or total == 0:
        return [0] * n
    if mode == 3:
        sh = [round_div(disc * a, total, 1) for a in amounts]
        carry = disc - sum(sh)
        for i in range(n - 1, -1, -1):          # 合計との差を最後の行から。入りきらない分は前の行へ順に回す
            v = sh[i] + carry
            sh[i] = min(max(v, 0), amounts[i])
            carry = v - sh[i]
        return sh
    sh = [disc * a // total for a in amounts]
    rem = disc - sum(sh)
    if mode == 0:
        order = sorted((i for i in range(n) if amounts[i] > 0), key=lambda i: (-(disc * amounts[i] % total), i))
        for i in order[:rem]:
            sh[i] += 1
    else:
        for i in (range(n) if mode == 1 else range(n - 1, -1, -1)):
            take = min(rem, amounts[i] - sh[i])
            sh[i] += take
            rem -= take
    return sh
