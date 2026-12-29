"""時間（長さ）。分の整数で持つ（0〜5,999,999 分＝99999 時間 59 分）。"""

from ..bizcore import check_round_mode, invalid, parse_error, range_error, round_div
from .. import com_error_codes as com
from ..bizcore import error_codes as bec
from . import error_codes as ec
from ._text import digits, read_text
from . import error_codes as ek
from ..com_error_detail import look

#: 時間の上限（99999 時間 59 分）
DUR_MAX = 5999999
#: 秒の上限
SEC_MAX = (DUR_MAX + 1) * 60 - 1


def duration_minutes(text):
    """時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に !RANGE）。"""
    s = read_text(text)
    if ":" in s:
        h, _, mm = s.partition(":")
        if not (1 <= len(h) <= 5 and digits(h) and len(mm) == 2 and digits(mm)):
            raise parse_error(code=ec.UNREADABLE)
        if int(mm) > 59:
            raise invalid(message="分は 00〜59 です", code=ec.MINUTE_OVER_59)
        return int(h) * 60 + int(mm)
    if "時間" in s:
        hp, _, rest = s.partition("時間")
        if "." in hp:
            ip, _, fp = hp.partition(".")
            if rest != "" or not digits(ip) or len(ip) > 5 or not digits(fp):
                raise parse_error(code=ec.UNREADABLE)
            if len(fp) > 4:
                raise invalid(message="小数点以下は 4 桁までです", code=bec.TOO_MANY_DECIMALS)
            d = 10 ** len(fp)
            num = (int(ip) * d + int(fp)) * 60
            if num % d != 0:
                raise invalid(message="分で割り切れません（丸めるなら from_decimal）", code=ec.NOT_WHOLE_MINUTE)
            return num // d
        if not (digits(hp) and len(hp) <= 5):
            raise parse_error(code=ec.UNREADABLE)
        h = int(hp)
        if rest == "":
            return h * 60
        if rest == "半":
            return h * 60 + 30
        if rest.endswith("分") and 1 <= len(rest) - 1 <= 2 and digits(rest[:-1]):
            m = int(rest[:-1])
            if m > 59:
                raise invalid(message="分は 0〜59 です", code=ec.MINUTE_OVER_59)
            return h * 60 + m
        raise parse_error(code=ec.UNREADABLE)
    if s.endswith("分") and 1 <= len(s) - 1 <= 7 and digits(s[:-1]):
        v = int(s[:-1])
        if v > DUR_MAX:
            raise range_error("時間が大きすぎます", ec.DURATION_OUT_OF_RANGE)
        return v
    raise parse_error(code=ec.UNREADABLE)


class Duration:
    """時間（長さ）の読み書きと換算（関数 id ``time.duration.*``）。時間は分の整数。"""

    @staticmethod
    @look(ek.LOOK_DURATION_PARSE)
    def parse(text):
        """時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
        読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE。"""
        return duration_minutes(text)       # 書き方の上限（5 桁の時間）が DUR_MAX を超えないので、ここでは上限を見ない

    @staticmethod
    @look(ek.LOOK_DURATION_FORMAT)
    def format(minutes, style):
        """分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分。"""
        if not 0 <= style <= 3:
            raise invalid(message="書き方の番号が不正です", code=com.BAD_ENUM)
        if minutes < 0 or minutes > DUR_MAX:
            raise range_error("分は 0〜5999999 です", ec.DURATION_OUT_OF_RANGE)
        h, m = minutes // 60, minutes % 60
        if style == 0:
            return "%d:%02d" % (h, m)
        if style == 1:
            return "%02d:%02d" % (h, m)
        if style == 2:
            return "%d時間%d分" % (h, m)
        if h == 0:
            return "%d分" % m
        return "%d時間" % h if m == 0 else "%d時間%d分" % (h, m)

    @staticmethod
    @look(ek.LOOK_DURATION_TO_DECIMAL)
    def to_decimal(minutes, digits_, mode):
        """分を小数の時間にする（例: 465 分 → ``7.75``）。digits_ は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）。"""
        check_round_mode(mode)
        if digits_ < 0 or digits_ > 4:
            raise invalid(message="桁数は 0〜4 です", code=ec.BAD_DECIMAL_DIGITS)
        if minutes < 0 or minutes > DUR_MAX:
            raise range_error("分は 0〜5999999 です", ec.DURATION_OUT_OF_RANGE)
        d = 10 ** digits_
        v = round_div(minutes * d, 60, mode)
        if digits_ == 0:
            return str(v)
        return "%d.%0*d" % (v // d, digits_, v % d)

    @staticmethod
    @look(ek.LOOK_DURATION_FROM_DECIMAL)
    def from_decimal(text, mode):
        """小数の時間（``7.75``。全角数字も読む）を分にする。小数点以下は 4 桁まで。"""
        check_round_mode(mode)
        s = read_text(text)
        ip, dot, fp = s.partition(".")
        if not digits(ip) or (dot and not digits(fp)):
            raise parse_error(code=ec.UNREADABLE)
        if len(fp) > 4:
            raise invalid(message="小数点以下は 4 桁までです", code=bec.TOO_MANY_DECIMALS)
        if len(ip) > 5:
            raise range_error("時間が大きすぎます", ec.DURATION_OUT_OF_RANGE)
        d = 10 ** len(fp)
        return round_div((int(ip) * d + (int(fp) if dot else 0)) * 60, d, mode)

    @staticmethod
    @look(ek.LOOK_DURATION_HMS_TO_SECONDS)
    def hms_to_seconds(text):
        """``H:MM:SS`` を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID。"""
        s = read_text(text)
        parts = s.split(":")
        if len(parts) != 3:
            raise parse_error(code=ec.UNREADABLE)
        h, m, sec = parts
        if not (1 <= len(h) <= 5 and digits(h) and len(m) == 2 and digits(m) and len(sec) == 2 and digits(sec)):
            raise parse_error(code=ec.UNREADABLE)
        if int(m) > 59 or int(sec) > 59:
            raise invalid(message="分・秒は 00〜59 です", code=ec.MINUTE_OVER_59)
        return int(h) * 3600 + int(m) * 60 + int(sec)

    @staticmethod
    @look(ek.LOOK_DURATION_SECONDS_TO_HMS)
    def seconds_to_hms(seconds):
        """秒を ``H:MM:SS`` にする。0〜359,999,999 秒の外は !RANGE。"""
        if seconds < 0 or seconds > SEC_MAX:
            raise range_error("秒は 0〜359999999 です", ec.DURATION_OUT_OF_RANGE)
        return "%d:%02d:%02d" % (seconds // 3600, seconds // 60 % 60, seconds % 60)

    @staticmethod
    @look(ek.LOOK_DURATION_ROUND_MINUTES)
    def round_minutes(minutes, unit, mode):
        """分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）。"""
        check_round_mode(mode)
        if unit < 1 or unit > 1440:
            raise invalid(message="単位は 1〜1440 分です", code=ec.BAD_ROUND_UNIT)
        if minutes < 0 or minutes > DUR_MAX:
            raise range_error("分は 0〜5999999 です", ec.DURATION_OUT_OF_RANGE)
        return round_div(minutes, unit, mode) * unit
