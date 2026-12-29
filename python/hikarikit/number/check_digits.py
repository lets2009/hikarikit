"""番号の検査用数字（チェックデジット）。

``is_valid_*`` は形式の検査だけを行う（実在する番号かどうかは分からない）。
桁数違い・数字以外を含む入力は False。入力の空白やハイフンは取り除かないので、
必要なら先に :meth:`CheckDigits.normalize` を通す。

``*_check_digit`` は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
不正な入力は :class:`HikariKitNumberError`。
"""

from . import error_codes as ec
from .errors import HikariKitNumberError
from . import error_codes as ek
from ..com_error_detail import look

_STRIP = frozenset(" 　-‐−ー－―")


def _is_digits(s, length):
    """半角数字だけで、length 桁（length<0 なら 1 桁以上）。"""
    if not isinstance(s, str) or s == "" or (length >= 0 and len(s) != length):
        return False
    for c in s:
        if c < "0" or c > "9":
            return False
    return True


def _require_digits(s, length, what):
    if not _is_digits(s, length):
        raise HikariKitNumberError(
            "%sは半角数字%sで指定してください" % (what, ("%d 桁" % length) if length >= 0 else ""),
            ec.BAD_DIGITS)


def _d(s, i):
    return ord(s[i]) - 0x30


class CheckDigits:
    """番号の検査用数字（チェックデジット）。"""

    # ---- 個人番号（マイナンバー） ----

    @staticmethod
    @look(ek.LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT)
    def my_number_check_digit(body):
        """個人番号の検査用数字（番号法施行令 第 8 条）。``body`` は先頭 11 桁。"""
        _require_digits(body, 11, "個人番号の先頭 11 桁")
        total = 0
        for n in range(1, 12):
            p = _d(body, 11 - n)
            q = n + 1 if n <= 6 else n - 5
            total += p * q
        r = total % 11
        return 0 if r <= 1 else 11 - r

    @staticmethod
    def is_valid_my_number(s):
        """個人番号（12 桁）として正しいか。"""
        return _is_digits(s, 12) and CheckDigits.my_number_check_digit(s[:11]) == _d(s, 11)

    # ---- 法人番号 ----

    @staticmethod
    @look(ek.LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT)
    def corporate_number_check_digit(body):
        """法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。

        ``body`` は基礎番号 12 桁。
        """
        _require_digits(body, 12, "法人番号の基礎番号 12 桁")
        total = 0
        for n in range(1, 13):
            p = _d(body, 12 - n)
            total += p * (1 if n % 2 == 1 else 2)
        return 9 - total % 9

    @staticmethod
    def is_valid_corporate_number(s):
        """法人番号（13 桁）として正しいか。"""
        return _is_digits(s, 13) and CheckDigits.corporate_number_check_digit(s[1:]) == _d(s, 0)

    @staticmethod
    def is_valid_invoice_number(s):
        """適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ。"""
        return (isinstance(s, str) and len(s) == 14 and s[0] == "T"
                and CheckDigits.is_valid_corporate_number(s[1:]))

    # ---- GTIN（JAN など） ----

    @staticmethod
    @look(ek.LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT)
    def gtin_check_digit(body):
        """GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。

        ``body`` は検査用数字を除いた 7・11・12・13 桁。
        """
        _require_digits(body, -1, "GTIN")
        n_len = len(body)
        if n_len not in (7, 11, 12, 13):
            raise HikariKitNumberError("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）", ec.BAD_GTIN_LENGTH)
        total = 0
        for n in range(1, n_len + 1):
            p = _d(body, n_len - n)
            total += p * (3 if n % 2 == 1 else 1)
        return (10 - total % 10) % 10

    @staticmethod
    def is_valid_gtin(s):
        """GTIN（8・12・13・14 桁）として正しいか。"""
        if not _is_digits(s, -1):
            return False
        n = len(s)
        if n not in (8, 12, 13, 14):
            return False
        return CheckDigits.gtin_check_digit(s[:n - 1]) == _d(s, n - 1)

    # ---- Luhn ----

    @staticmethod
    @look(ek.LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT)
    def luhn_check_digit(body):
        """Luhn（クレジットカード番号など）の検査用数字。``body`` は 1 桁以上。"""
        _require_digits(body, -1, "Luhn")
        n_len = len(body)
        total = 0
        for n in range(1, n_len + 1):
            x = _d(body, n_len - n)
            if n % 2 == 1:
                x *= 2
                if x > 9:
                    x -= 9
            total += x
        return (10 - total % 10) % 10

    @staticmethod
    def is_valid_luhn(s):
        """Luhn で正しいか（2 桁以上）。"""
        if not _is_digits(s, -1) or len(s) < 2:
            return False
        return CheckDigits.luhn_check_digit(s[:-1]) == _d(s, len(s) - 1)

    # ---- 正規化 ----

    @staticmethod
    def normalize(s):
        """全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。None は None。"""
        if s is None:
            return None
        out = []
        for c in s:
            if c in _STRIP:
                continue
            if "０" <= c <= "９" or "Ａ" <= c <= "Ｚ" or "ａ" <= c <= "ｚ":
                c = chr(ord(c) - 0xFEE0)
            out.append(c)
        return "".join(out)
