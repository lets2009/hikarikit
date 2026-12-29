"""消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない。"""

from collections import namedtuple

from .errors import HikariKitMoneyError
from .. import com_error_codes as com
from . import error_codes as ec
from .rounding import Rounding
from . import error_codes as ek
from ..com_error_detail import look

#: 扱う金額の絶対値の上限（この値未満）
LIMIT = 1_000_000_000_000_000
#: long の引数の絶対値の上限（2^63−1。−2^63 は受けない）
_LONG_MAX = (1 << 63) - 1


class Line(object):
    """インボイスの明細 1 行（税率と金額）。"""

    def __init__(self, rate, amount):
        self.rate = rate
        self.amount = amount


#: 税率ごとの合計（rate=税率、net=税抜の合計、tax=消費税、gross=税込の合計）
RateTotal = namedtuple("RateTotal", ["rate", "net", "tax", "gross"])


def _check_amount(a):
    if a <= -LIMIT or a >= LIMIT:
        raise HikariKitMoneyError("金額が範囲外です（絶対値 1,000 兆円未満）", ec.AMOUNT_OUT_OF_RANGE)


def _check_rate(rate):
    if rate < 0 or rate > 100:
        raise HikariKitMoneyError("税率が範囲外です（0〜100）", ec.RATE_OUT_OF_RANGE)


class Tax(object):
    """消費税と端数処理。金額の絶対値は 1,000 兆円未満、税率は 0〜100（%）の整数。

    範囲外は :class:`HikariKitMoneyError`。
    """

    LIMIT = LIMIT
    Line = Line
    RateTotal = RateTotal

    @staticmethod
    @look(ek.LOOK_TAX_ROUND)
    def round(numerator, denominator, mode):
        """numerator / denominator を端数処理して整数にする（denominator は正）。"""
        if denominator <= 0:
            raise HikariKitMoneyError("割る数は正にしてください", ec.DENOMINATOR_NOT_POSITIVE)
        if numerator < -_LONG_MAX:
            # 64 ビットの最小値は符号を変えられない（多くの言語であふれる）。整数の引数は ±(2^63−1) まで（docs/boundary-rules.md の 3）
            raise HikariKitMoneyError("範囲外です: %d" % numerator, com.INT64_MIN)
        a = abs(numerator)
        q, r = divmod(a, denominator)
        if mode is Rounding.DOWN:
            up = False
        elif mode is Rounding.UP:
            up = r > 0
        elif mode is Rounding.HALF_UP:
            up = r >= denominator - r
        elif mode is Rounding.HALF_EVEN:
            up = r > denominator - r or (r == denominator - r and q % 2 == 1)
        else:
            raise HikariKitMoneyError("端数処理の指定が不正です: %r" % (mode,), com.BAD_ENUM)
        v = q + 1 if up else q
        return -v if numerator < 0 else v

    @staticmethod
    @look(ek.LOOK_TAX_TAX_OF_NET)
    def tax_of_net(net, rate, mode):
        """税抜金額の消費税（外税）。税込は net ＋ 戻り値。"""
        _check_amount(net)
        _check_rate(rate)
        return Tax.round(net * rate, 100, mode)

    @staticmethod
    @look(ek.LOOK_TAX_GROSS_OF_NET)
    def gross_of_net(net, rate, mode):
        """税抜 → 税込。"""
        return net + Tax.tax_of_net(net, rate, mode)

    @staticmethod
    @look(ek.LOOK_TAX_TAX_IN_GROSS)
    def tax_in_gross(gross, rate, mode):
        """税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値。"""
        _check_amount(gross)
        _check_rate(rate)
        return Tax.round(gross * rate, 100 + rate, mode)

    @staticmethod
    @look(ek.LOOK_TAX_NET_OF_GROSS)
    def net_of_gross(gross, rate, mode):
        """税込 → 税抜。"""
        return gross - Tax.tax_in_gross(gross, rate, mode)

    @staticmethod
    @look(ek.LOOK_TAX_INVOICE)
    def invoice(lines, inclusive, mode):
        """インボイス（適格請求書）の消費税。

        明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
        ``inclusive`` が True なら明細の金額は税込、False なら税抜。
        戻り値は税率の大きい順の :class:`RateTotal` のリスト（10% → 8% → …）。
        """
        totals = {}
        for ln in lines:
            _check_amount(ln.amount)
            _check_rate(ln.rate)
            totals[ln.rate] = totals.get(ln.rate, 0) + ln.amount
        out = []
        for rate in sorted(totals, reverse=True):
            t = totals[rate]
            if inclusive:
                tax = Tax.tax_in_gross(t, rate, mode)
                out.append(RateTotal(rate, t - tax, tax, t))
            else:
                tax = Tax.tax_of_net(t, rate, mode)
                out.append(RateTotal(rate, t, tax, t + tax))
        return out
