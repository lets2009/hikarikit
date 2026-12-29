"""公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。

``is_valid_*`` は形式の検査だけ（実在するかは分からない）。不正な入力は False。
``*_check_digit`` は不正な入力に :class:`HikariKitNumberError`。
"""

from . import error_codes as ec
from .errors import HikariKitNumberError
from . import error_codes as ek
from ..com_error_detail import look

_PREFECTURES = (
    "北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
    "埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
    "岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
    "鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
    "佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県")
_SCHOOL_KINDS = "A1A2B1C1C2D1D2E1F1F2G1H1H2"


def _is_digits(s, length):
    if not isinstance(s, str) or len(s) != length:
        return False
    for c in s:
        if c < "0" or c > "9":
            return False
    return True


def _d(s, i):
    return ord(s[i]) - 0x30


class PublicCodes:
    """公的なコードの検査数字と都道府県コード。"""

    # ---- 都道府県コード ----

    @staticmethod
    def prefecture_name(code):
        """都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら None。"""
        if not _is_digits(code, 2):
            return None
        n = int(code)
        return _PREFECTURES[n - 1] if 1 <= n <= 47 else None

    # ---- 全国地方公共団体コード ----

    @staticmethod
    @look(ek.LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT)
    def local_government_code_check_digit(body):
        """全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。

        ``body`` は第 1〜5 桁。
        """
        if not _is_digits(body, 5):
            raise HikariKitNumberError("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください", ec.BAD_PUBLIC_CODE_BODY)
        w = (6, 5, 4, 3, 2)
        total = 0
        for i in range(5):
            total += _d(body, i) * w[i]
        return (11 - total % 11) % 10

    @staticmethod
    def is_valid_local_government_code(code):
        """全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか。"""
        if not _is_digits(code, 6) or PublicCodes.prefecture_name(code[:2]) is None:
            return False
        return PublicCodes.local_government_code_check_digit(code[:5]) == _d(code, 5)

    # ---- 学校コード ----

    @staticmethod
    @look(ek.LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT)
    def school_code_check_digit(body):
        """学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。

        計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、
        学校種や都道府県番号の範囲は見ない。``body`` は先頭 12 桁（例 "B14821234567"）。
        """
        if (not isinstance(body, str) or len(body) != 12 or body[0] < "A" or body[0] > "H"
                or not _is_digits(body[1:], 11)):
            raise HikariKitNumberError("学校コードの先頭 12 桁が不正です", ec.BAD_PUBLIC_CODE_BODY)
        return _school_cd(body, True)

    @staticmethod
    def is_valid_school_code(code, lenient=False):
        """学校コード（13 桁）として正しいか。

        ``lenient`` が False なら文部科学省の資料どおりの計算だけを正しいとする。
        True なら「積の桁を足さない計算」の検査数字も正しいとする
        （文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある。2023〜2026 年設定）。
        """
        if not isinstance(code, str) or len(code) != 13 or not _school_body_ok(code[:12]):
            return False
        c = code[12]
        if c < "0" or c > "9":
            return False
        cd = ord(c) - 0x30
        return cd == _school_cd(code, True) or (lenient and cd == _school_cd(code, False))

    # ---- 保険者番号 ----

    @staticmethod
    @look(ek.LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT)
    def insurer_number_check_digit(body):
        """保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。

        ``body`` は検証番号を除いた 7 桁（国民健康保険は 5 桁）。
        """
        if not _is_digits(body, 7) and not _is_digits(body, 5):
            raise HikariKitNumberError("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください", ec.BAD_PUBLIC_CODE_BODY)
        total = 0
        for n in range(1, len(body) + 1):
            p = _d(body, len(body) - n) * (2 if n % 2 == 1 else 1)
            total += p // 10 + p % 10
        return (10 - total % 10) % 10

    @staticmethod
    def is_valid_insurer_number(code):
        """保険者番号（8 桁。国民健康保険は 6 桁）として正しいか。"""
        if not _is_digits(code, 8) and not _is_digits(code, 6):
            return False
        return PublicCodes.insurer_number_check_digit(code[:-1]) == _d(code, len(code) - 1)


def _school_body_ok(b):
    """学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）。"""
    k = _SCHOOL_KINDS.find(b[0:2])
    if k < 0 or k % 2 != 0:
        return False
    if PublicCodes.prefecture_name(b[2:4]) is None:
        return False
    div = b[4]
    if div < "1" or div > "3":
        return False
    return _is_digits(b[5:12], 7) and b[5] != "0"


def _school_cd(code, split):
    digits = "%02d" % (ord(code[0]) - ord("A") + 1) + code[1:12]
    total = 0
    for i in range(len(digits)):
        p = _d(digits, i) * (1 if i % 2 == 0 else 2)
        total += (p // 10 + p % 10) if split else p
    return (10 - total % 10) % 10
