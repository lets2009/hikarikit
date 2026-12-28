"""小数の一覧・固定小数の計算の部品（集計・分析・階層・帳票の 8 モジュール stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。

2026-12-11 に stats/_fixed.py から bizcore へ移した（モジュールをまたいで使う部品は bizcore に置く）。

小数は「整数 ＋ 小数点以下の桁数」で持つ（浮動小数点は使わない）。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
途中の計算は 64 ビットを超えてよい（docs/boundary-rules.md §3.3・§3.3a。Python は整数に上限が無いのでそのまま計算する）。
**答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す**。答えと範囲だけを :func:`ck` で確かめる。
"""

import re

from . import error_codes as ec
from .errors import HikariKitError, invalid, range_error
from .num import check_i64, check_round_mode, isqrt, round_div

I64 = (1 << 63) - 1
N_MAX = 100000            # 一覧の長さ・表の行数の上限
DIG_TOTAL = 15            # 小数 1 つの数字の個数の上限
DIG_FRAC = 9              # 小数点以下の桁数の上限
SCALED_MAX = 10 ** 15     # 共通の桁数にそろえた値の絶対値の上限（これ未満）

_DEC = re.compile(r"(-?)([0-9]+)(?:\.([0-9]+))?\Z")


def ck(x):
    """答えの確かめ。|x| が 2^63−1 を超えたら !RANGE（途中の値には使わない）。x を返す。"""
    return check_i64(x)


def parse_dec(s):
    """小数の文字列 → (整数, 小数点以下の桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE。"""
    m = _DEC.match(s) if isinstance(s, str) else None
    if not m:
        raise invalid(message="小数ではありません", code=ec.NOT_DECIMAL)
    ip, fp = m.group(2), m.group(3) or ""
    if len(ip) + len(fp) > DIG_TOTAL or len(fp) > DIG_FRAC:
        raise range_error("小数の桁が多すぎます", ec.DECIMAL_TOO_LONG)
    v = int(ip + fp)
    return (-v if m.group(1) else v), len(fp)


def s_dec(spec, name):
    """spec の小数 → (整数, 桁数)。形・桁数の誤りは !INVALID@名前。"""
    try:
        return parse_dec(spec[name])
    except HikariKitError:
        raise invalid(name, "小数の指定が不正です", ec.BAD_DECIMAL_SPEC)


def rescale(m, sc, S):
    """桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE。"""
    x = m * 10 ** (S - sc)
    if abs(x) >= SCALED_MAX:
        raise range_error("値が大きすぎます", ec.VALUE_TOO_LARGE)
    return x


def parse_dlist(items, nmax=N_MAX):
    """小数の文字列の一覧 → (共通の桁数にそろえた整数のリスト, S)。空の一覧は ([], 0)。件数が nmax を超えれば !RANGE。"""
    if not items:
        return [], 0
    ps = [parse_dec(p) for p in items]
    if len(ps) > nmax:
        raise range_error("件数が多すぎます", ec.TOO_MANY_ITEMS)
    S = max(sc for _, sc in ps)
    return [rescale(m, sc, S) for m, sc in ps], S


def realign(xs, S, S2):
    """桁数 S の整数のリストを桁数 S2（>= S）にそろえる。"""
    return [rescale(x, S, S2) for x in xs]


def need_list(items, nmax=N_MAX):
    """文字列の一覧の件数を確かめる（nmax を超えたら !RANGE）。"""
    if len(items) > nmax:
        raise range_error("件数が多すぎます", ec.TOO_MANY_ITEMS)
    return items


def need_rows(rows, nmax=N_MAX):
    """表の行数を確かめる（nmax を超えたら !RANGE）。"""
    if len(rows) > nmax:
        raise range_error("行が多すぎます", ec.TOO_MANY_ROWS)
    return rows


def fmt_dec(m, sc):
    """(整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）。"""
    neg = m < 0
    a = -m if neg else m
    body = str(a)
    if sc > 0:
        body = body.rjust(sc + 1, "0")
        body = body[:-sc] + "." + body[-sc:]
    return ("-" + body) if (neg and a != 0) else body


def fmt_ans(m, sc):
    """答えの書き出し。|m| が 2^63−1 を超えたら !RANGE。"""
    return fmt_dec(ck(m), sc)


def p_mode(mode):
    """端数処理の番号 0〜3（外は !INVALID）。"""
    return check_round_mode(mode)


def p_digits(d):
    """小数点以下の桁数 0〜9（外は !INVALID）。"""
    if not isinstance(d, int) or isinstance(d, bool) or d < 0 or d > DIG_FRAC:
        raise invalid(message="桁数が 0〜9 ではありません", code=ec.BAD_DIGITS)
    return d


def div_round_nock(num, den, e, mode):
    """num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし。上限と比べるだけの値に使う）。"""
    if e >= 0:
        return round_div(num * 10 ** e, den, mode)
    return round_div(num, den * 10 ** (-e), mode)


def div_round(num, den, e, mode):
    """num ÷ den × 10^e を端数処理した整数。途中（num×10^e）は 64 ビットを超えてよい。答えが 64 ビットに入らなければ !RANGE。"""
    return ck(div_round_nock(num, den, e, mode))


def scaled_div(num, den, s_from, d, mode):
    """値 num ÷ (den × 10^s_from)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。"""
    return div_round(num, den, d - s_from, mode)


def sqrt_ratio_round(W, D, e, mode):
    """sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。浮動小数点を使わず、整数の平方根で正確に。
    r = isqrt(⌊W×10^2e ÷ D⌋)。四捨五入・銀行型の半分の判定は 4×W×10^2e と D×(2r+1)^2 の比べ。答えが 64 ビットに入らなければ !RANGE。"""
    X = W * 10 ** (2 * e)
    r = isqrt(X // D)
    if mode == 0:
        return ck(r)
    exact = (r * r * D == X)
    if mode == 2:
        return ck(r + (0 if exact else 1))
    lhs, rhs = 4 * X, D * (2 * r + 1) ** 2
    if mode == 1:
        up = lhs >= rhs
    else:
        up = lhs > rhs or (lhs == rhs and r % 2 == 1)
    return ck(r + (1 if up else 0))


def pow10(k):
    """10^k（k は 0〜9。呼ぶ側が p_digits で確かめた桁数だけを渡す）。"""
    return 10 ** k
