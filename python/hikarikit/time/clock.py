"""時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。"""

from ..bizcore import invalid, parse_error, range_error
from .. import com_error_codes as com
from . import error_codes as ec
from ._text import digits, read_text
from . import error_codes as ek
from ..com_error_detail import look

#: 時刻の上限（47:59 を 0:00 からの分で）
CLOCK_MAX = 2879
#: time.clock.add_minutes の分の絶対値の上限（超えたら !RANGE）
ADD_LIMIT = 10 ** 7


def clock_minutes(text):
    """``HH:MM``（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE。"""
    if len(text) != 5 or text[2] != ":" or not digits(text[:2]) or not digits(text[3:]):
        raise invalid(message="HH:MM の形ではありません", code=ec.CLOCK_FORMAT)
    h, m = int(text[:2]), int(text[3:])
    if m > 59:
        raise invalid(message="分は 00〜59 です", code=ec.MINUTE_OVER_59)
    if h > 47:
        raise range_error("時は 00〜47 です", ec.CLOCK_HOUR_OUT_OF_RANGE)
    return h * 60 + m


def format_clock(t):
    return "%02d:%02d" % (t // 60, t % 60)


class Clock:
    """時刻の読み書きと計算（関数 id ``time.clock.*``）。時刻は ``HH:MM`` の文字列。"""

    @staticmethod
    @look(ek.LOOK_CLOCK_PARSE)
    def parse(text):
        """時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を ``HH:MM`` にする。
        読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時。"""
        s = read_text(text)
        ampm = None
        if s.startswith("午前"):
            ampm, s = 0, s[2:]
        elif s.startswith("午後"):
            ampm, s = 1, s[2:]
        if ":" in s:
            h, _, mm = s.partition(":")
            if not (1 <= len(h) <= 2 and digits(h) and len(mm) == 2 and digits(mm)):
                raise parse_error(code=ec.UNREADABLE)
            hh, m = int(h), int(mm)
        elif "時" in s:
            h, _, rest = s.partition("時")
            if not (1 <= len(h) <= 2 and digits(h)):
                raise parse_error(code=ec.UNREADABLE)
            hh = int(h)
            if rest == "":
                m = 0
            elif rest == "半":
                m = 30
            elif rest.endswith("分") and 1 <= len(rest) - 1 <= 2 and digits(rest[:-1]):
                m = int(rest[:-1])
            else:
                raise parse_error(code=ec.UNREADABLE)
        elif len(s) == 4 and digits(s) and ampm is None:
            hh, m = int(s[:2]), int(s[2:])
        else:
            raise parse_error(code=ec.UNREADABLE)
        if m > 59:
            raise invalid(message="分は 00〜59 です", code=ec.MINUTE_OVER_59)
        if ampm is not None:
            if hh > 11:
                raise invalid(message="午前・午後は 0〜11 時です", code=ec.BAD_AMPM_HOUR)
            hh += 12 * ampm
        elif hh > 47:
            raise range_error("時は 00〜47 です", ec.CLOCK_HOUR_OUT_OF_RANGE)
        return format_clock(hh * 60 + m)

    @staticmethod
    @look(ek.LOOK_CLOCK_FORMAT)
    def format(time, style):
        """時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）。"""
        if not 0 <= style <= 4:
            raise invalid(message="書き方の番号が不正です", code=com.BAD_ENUM)
        t = clock_minutes(time)
        h, m = t // 60, t % 60
        if style == 0:
            return "%02d:%02d" % (h, m)
        if style == 1:
            return "%d:%02d" % (h, m)
        if style == 2:
            return "%d時%d分" % (h, m)
        if style == 3:
            if m == 0:
                return "%d時" % h
            if m == 30:
                return "%d時半" % h
            return "%d時%d分" % (h, m)
        if h >= 24:
            raise range_error("午前・午後は 24 時未満だけです", ec.AMPM_NOT_ALLOWED)
        return "%s%d時%d分" % ("午前" if h < 12 else "午後", h % 12, m)

    @staticmethod
    @look(ek.LOOK_CLOCK_TO_MINUTES)
    def to_minutes(time):
        """時刻を 0:00 からの分にする（00:00〜47:59）。"""
        return clock_minutes(time)

    @staticmethod
    @look(ek.LOOK_CLOCK_FROM_MINUTES)
    def from_minutes(minutes):
        """0:00 からの分（0〜2879）を時刻にする。外は !RANGE。"""
        if minutes < 0 or minutes > CLOCK_MAX:
            raise range_error("分は 0〜2879 です", ec.CLOCK_RESULT_OUT_OF_RANGE)
        return format_clock(minutes)

    @staticmethod
    @look(ek.LOOK_CLOCK_DIFF_MINUTES)
    def diff_minutes(from_time, to_time, overnight):
        """2 つの時刻の間の分。overnight が False で終了が前なら !INVALID、True なら翌日とみなす。"""
        x, y = clock_minutes(from_time), clock_minutes(to_time)
        if y < x:
            if not overnight:
                raise invalid(message="終了が開始より前です", code=ec.TIME_PERIOD_REVERSED)
            return y + 1440 - x
        return y - x

    @staticmethod
    @look(ek.LOOK_CLOCK_ADD_MINUTES)
    def add_minutes(time, minutes):
        """時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE。"""
        t = clock_minutes(time)
        if abs(minutes) > ADD_LIMIT:
            raise range_error("分が大きすぎます", ec.ADD_MINUTES_TOO_LARGE)
        r = t + minutes
        if r < 0 or r > CLOCK_MAX:
            raise range_error("結果が 00:00〜47:59 の外です", ec.CLOCK_RESULT_OUT_OF_RANGE)
        return format_clock(r)

    @staticmethod
    @look(ek.LOOK_CLOCK_OVERLAP_MINUTES)
    def overlap_minutes(a_from, a_to, b_from, b_to):
        """2 つの時間帯の重なる分。開始が終了より後なら !INVALID。"""
        x1, x2, y1, y2 = clock_minutes(a_from), clock_minutes(a_to), clock_minutes(b_from), clock_minutes(b_to)
        if x1 > x2 or y1 > y2:
            raise invalid(message="開始が終了より後です", code=ec.TIME_PERIOD_REVERSED)
        return max(0, min(x2, y2) - max(x1, y1))
