#!/usr/bin/env python3
"""JP Hikari Kit Python 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。

標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
「ERR<TAB>!エラー<TAB>メッセージ」を返す。標準ライブラリだけ・Python 3.9 以上。
選ばれていないモジュール（hikarikit に無いモジュール）の関数は !PROTOCOL で断る。

使い方: python3 runner/runner.py          （python/ フォルダの中から。どこからでも可）
"""
import datetime
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

VERSION = "1.0.0"
NULL = "!NULL"


class ProtocolError(Exception):
    pass


# ---------------------------------------------------------------------------
# 値の読み書き（docs/runner-protocol.md「値の書き方」）
# ---------------------------------------------------------------------------

def unescape(s):
    """文字列の \\t \\n \\r \\\\ をもどす（ほかの「\\」はそのまま）。"""
    if "\\" not in s:
        return s
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s) and s[i + 1] in "tnr\\":
            out.append({"t": "\t", "n": "\n", "r": "\r", "\\": "\\"}[s[i + 1]])
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def escape(s):
    return s.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r")


def _split_unescaped(s, sep):
    """表・リスト用: 「\\」で始まる 2 文字（\\; \\| \\\\）を 1 つとして区切る。要素の「\\」はまだ外さない。"""
    parts, cur, i = [], [], 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            cur.append(s[i:i + 2])
            i += 2
        elif c == sep:
            parts.append("".join(cur))
            cur = []
            i += 1
        else:
            cur.append(c)
            i += 1
    parts.append("".join(cur))
    return parts


def _cell_unescape(s):
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s) and s[i + 1] in ";|\\tnr":
            out.append({";": ";", "|": "|", "\\": "\\", "t": "\t", "n": "\n", "r": "\r"}[s[i + 1]])
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def _cell_escape(s):
    return (s.replace("\\", "\\\\").replace(";", "\\;").replace("|", "\\|")
            .replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r"))


def parse_table(s):
    if s == "":
        return []
    return [[_cell_unescape(c) for c in _split_unescaped(r, "|")] for r in _split_unescaped(s, ";")]


def format_table(rows):
    return ";".join("|".join(_cell_escape(str(c)) for c in r) for r in rows)


# 数字は ASCII の 0〜9 だけ（\d は全角数字などにも当たるので使わない。docs/boundary-rules.md の 2）
_DATE = re.compile(r"\A[0-9]{4}-[0-9]{2}-[0-9]{2}\Z")
_INT = re.compile(r"\A-?[0-9]+\Z")
_HEX = re.compile(r"\A(?:[0-9a-f]{2})*\Z")
#: int は 32 ビット、long・enum は 64 ビットの符号付き整数に入る値だけを受ける（外は !PROTOCOL）
_INT_LIMITS = {"int": 1 << 31, "long": 1 << 63, "enum": 1 << 31}


def _to_int(s):
    """-?[0-9]+ の文字列を int にする。桁が非常に多い入力でも、Python の 4300 桁の制限（ValueError）で実行役が落ちないよう、
    先頭の 0 を読み飛ばし、20 桁を超える大きさは None（範囲外）にする。"""
    neg = s.startswith("-")
    d = (s[1:] if neg else s).lstrip("0")
    if len(d) > 20:
        return None
    v = int(d or "0")
    return -v if neg else v


def parse_value(t, s):
    """型 t（int long string bool date enum bytes table list:型）の文字列を値にする。"""
    if t.startswith("list:"):
        if s == "":
            return []
        return [parse_value(t[5:], _cell_unescape(x)) for x in _split_unescaped(s, "|")]
    if t in ("int", "long", "enum"):
        if not _INT.match(s):
            raise ProtocolError("整数ではありません: " + s)
        lim = _INT_LIMITS[t]
        v = _to_int(s)   # 20 桁を超える大きさは None（範囲外）
        if v is None or not -lim <= v < lim:
            raise ProtocolError("整数の範囲を超えています: " + s[:40])
        return v
    if t == "string":
        return unescape(s)
    if t == "bool":
        if s not in ("true", "false"):
            raise ProtocolError("true / false ではありません: " + s)
        return s == "true"
    if t == "date":
        if not _DATE.match(s):
            raise ProtocolError("日付（YYYY-MM-DD）ではありません: " + s)
        try:
            return datetime.date.fromisoformat(s)
        except ValueError:
            # 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29 など）は、取り決めどおり !INVALID（!PROTOCOL ではない）
            raise Err("!INVALID", "[HK-COM-0002] 存在しない日付です: " + s)
    if t == "bytes":
        # 16 進の小文字・偶数桁だけ（大文字・空白は !PROTOCOL。docs/runner-protocol.md）
        if not _HEX.match(s):
            raise ProtocolError("16 進（小文字・偶数桁）ではありません")
        return bytes.fromhex(s)
    if t == "table":
        return parse_table(s)
    raise ProtocolError("知らない型: " + t)


def format_value(t, v):
    if v is None:
        return NULL
    if t.startswith("list:"):
        return "|".join(format_value(t[5:], x) for x in v)
    if t in ("int", "long", "enum"):
        return str(v)
    if t == "string":
        return escape(v)
    if t == "bool":
        return "true" if v else "false"
    if t == "date":
        return v.isoformat()
    if t == "bytes":
        return bytes(v).hex()
    if t == "table":
        return format_table(v)
    raise ProtocolError("知らない型: " + t)


# ---------------------------------------------------------------------------
# 関数の表: id -> (引数の型の並び, 戻り値の型, 関数)。型の末尾 ? は省略可。
# ---------------------------------------------------------------------------

class Err(Exception):
    """実行役が自分で返すエラー（表記 code は !INVALID など）。"""

    def __init__(self, code, message=""):
        Exception.__init__(self, message)
        self.code = code


def _enum(cls_list, code):
    """番号から列挙の値を探す。無ければ INVALID。"""
    for key, val in cls_list:
        if key == code:
            return val
    raise Err("!INVALID", "[HK-COM-0001] 列挙の番号が不正です: %s" % code)


def _dates():
    from hikarikit.dates import Adjust, Ages, BusinessCalendar, Holidays, Wareki
    from hikarikit.dates.wareki import WarekiStyle

    def cal(flags, closed):
        return BusinessCalendar.of(flags).with_closed_days(closed)

    styles = [(s.value, s) for s in WarekiStyle]

    def adjust(code):
        return Adjust.of_code(code)

    return {
        "dates.wareki.format": ("date enum", "string", lambda d, s: Wareki.format(d, _enum(styles, s))),
        "dates.wareki.parse": ("string", "date", lambda t: Wareki.parse(t)),
        "dates.holidays.name_of": ("date", "string", lambda d: Holidays.name_of(d)),
        "dates.holidays.is_holiday": ("date", "bool", lambda d: Holidays.is_holiday(d)),
        "dates.business_calendar.is_business_day": (
            "date int list:date", "bool", lambda d, f, c: cal(f, c).is_business_day(d)),
        "dates.business_calendar.add_business_days": (
            "date int int list:date", "date", lambda d, n, f, c: cal(f, c).add_business_days(d, n)),
        "dates.business_calendar.adjust": (
            "date enum int list:date", "date", lambda d, m, f, c: cal(f, c).adjust(d, adjust(m))),
        "dates.business_calendar.count_business_days": (
            "date date int list:date", "int", lambda a, b, f, c: cal(f, c).count_business_days(a, b)),
        "dates.business_calendar.payment_date": (
            "date int int int enum int list:date", "date",
            lambda d, cl, ma, pd, m, f, c: cal(f, c).payment_date(d, cl, ma, pd, adjust(m))),
        "dates.business_calendar.nth_business_day_of_month": (
            "int int int int list:date", "date", lambda y, m, n, f, c: cal(f, c).nth_business_day_of_month(y, m, n)),
        "dates.ages.age": ("date date", "int", lambda b, o: Ages.age(b, o)),
        "dates.ages.school_entry_year": ("date", "int", lambda b: Ages.school_entry_year(b)),
    }


def _text():
    from hikarikit.text import Cp932, Kana, Zengin

    return {
        "text.kana.to_hankaku": ("string int", "string", lambda s, f: Kana.to_hankaku(s, f)),
        "text.kana.to_zenkaku": ("string int", "string", lambda s, f: Kana.to_zenkaku(s, f)),
        "text.kana.hiragana_to_katakana": ("string", "string", lambda s: Kana.hiragana_to_katakana(s)),
        "text.kana.katakana_to_hiragana": ("string", "string", lambda s: Kana.katakana_to_hiragana(s)),
        "text.zengin.to_zengin": ("string bool", "string", lambda s, e: Zengin.to_zengin(s, e)),
        "text.zengin.to_zengin_bytes": ("string bool", "bytes", lambda s, e: Zengin.to_zengin_bytes(s, e)),
        "text.zengin.account_name": ("string bool", "string", lambda s, e: Zengin.account_name(s, e)),
        "text.cp932.find_non_cp932": ("string", "int", lambda s: Cp932.find_non_cp932(s)),
        "text.cp932.is_cp932": ("string", "bool", lambda s: Cp932.is_cp932(s)),
        "text.cp932.to_cp932_safe": ("string", "string", lambda s: Cp932.to_cp932_safe(s)),
    }


def _number():
    from hikarikit.number import CheckDigits as C, PhoneNumbers as P, PublicCodes as K

    def prefecture(code):
        n = K.prefecture_name(code)
        return n

    return {
        "number.check_digits.is_valid_my_number": ("string", "bool", lambda s: C.is_valid_my_number(s)),
        "number.check_digits.is_valid_corporate_number": ("string", "bool", lambda s: C.is_valid_corporate_number(s)),
        "number.check_digits.is_valid_invoice_number": ("string", "bool", lambda s: C.is_valid_invoice_number(s)),
        "number.check_digits.is_valid_gtin": ("string", "bool", lambda s: C.is_valid_gtin(s)),
        "number.check_digits.is_valid_luhn": ("string", "bool", lambda s: C.is_valid_luhn(s)),
        "number.check_digits.my_number_check_digit": ("string", "int", lambda s: C.my_number_check_digit(s)),
        "number.check_digits.corporate_number_check_digit": (
            "string", "int", lambda s: C.corporate_number_check_digit(s)),
        "number.check_digits.gtin_check_digit": ("string", "int", lambda s: C.gtin_check_digit(s)),
        "number.check_digits.luhn_check_digit": ("string", "int", lambda s: C.luhn_check_digit(s)),
        "number.check_digits.normalize": ("string", "string", lambda s: C.normalize(s)),
        "number.phone_numbers.format_phone": ("string", "string", lambda s: P.format_phone(s)),
        "number.phone_numbers.is_valid_phone": ("string", "bool", lambda s: P.is_valid_phone(s)),
        "number.phone_numbers.format_postal_code": ("string", "string", lambda s: P.format_postal_code(s)),
        "number.public_codes.prefecture_name": ("string", "string", prefecture),
        "number.public_codes.is_valid_local_government_code": (
            "string", "bool", lambda s: K.is_valid_local_government_code(s)),
        "number.public_codes.local_government_code_check_digit": (
            "string", "int", lambda s: K.local_government_code_check_digit(s)),
        "number.public_codes.is_valid_school_code": ("string bool", "bool", lambda s, l: K.is_valid_school_code(s, l)),
        "number.public_codes.school_code_check_digit": ("string", "int", lambda s: K.school_code_check_digit(s)),
        "number.public_codes.is_valid_insurer_number": ("string", "bool", lambda s: K.is_valid_insurer_number(s)),
        "number.public_codes.insurer_number_check_digit": (
            "string", "int", lambda s: K.insurer_number_check_digit(s)),
    }


def _money():
    from hikarikit.money import KanjiNumbers, Line, Rounding, Tax
    from hikarikit.money import error_codes as mec

    modes = [(m.value, m) for m in Rounding]

    def mode(code):
        return _enum(modes, code)

    def cell(v):
        # 表の欄の整数: 引数の int・long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID
        n = _to_int(v) if _INT.match(v) else None
        if n is None or not -(1 << 63) <= n < (1 << 63):
            raise Err("!INVALID", "[%s] 税率・金額が整数ではありません: %s" % (mec.CELL_NOT_INTEGER, v[:40]))
        return n

    def invoice(rows, inclusive, m):
        md = mode(m)     # 列挙の番号が先（docs/boundary-rules.md の 4）
        lines = []
        for r in rows:   # 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
            if len(r) != 2:
                raise ProtocolError("行は 税率|金額 の 2 列です")
            lines.append(Line(cell(r[0]), cell(r[1])))
        return [[t.rate, t.net, t.tax, t.gross] for t in Tax.invoice(lines, inclusive, md)]

    return {
        "money.tax.round": ("long long enum", "long", lambda n, d, m: Tax.round(n, d, mode(m))),
        "money.tax.tax_of_net": ("long int enum", "long", lambda n, r, m: Tax.tax_of_net(n, r, mode(m))),
        "money.tax.gross_of_net": ("long int enum", "long", lambda n, r, m: Tax.gross_of_net(n, r, mode(m))),
        "money.tax.tax_in_gross": ("long int enum", "long", lambda n, r, m: Tax.tax_in_gross(n, r, mode(m))),
        "money.tax.net_of_gross": ("long int enum", "long", lambda n, r, m: Tax.net_of_gross(n, r, mode(m))),
        "money.tax.invoice": ("table bool enum", "table", invoice),
        "money.kanji_numbers.to_kanji": ("long", "string", lambda n: KanjiNumbers.to_kanji(n)),
        "money.kanji_numbers.to_daiji": ("long", "string", lambda n: KanjiNumbers.to_daiji(n)),
        "money.kanji_numbers.receipt_amount": ("long", "string", lambda n: KanjiNumbers.receipt_amount(n)),
        "money.kanji_numbers.with_commas": ("long", "string", lambda n: KanjiNumbers.with_commas(n)),
    }


def _nayose():
    from hikarikit.nayose import Nayose as N

    def parts(s):
        p = N.company_parts(s)
        return [[p.type, p.position, p.body]]

    return {
        "nayose.nayose.normalize_text": ("string int", "string", lambda s, f: N.normalize_text(s, f)),
        "nayose.nayose.normalize_company": (
            "string int enum", "string", lambda s, f, m: N.normalize_company(s, f, m)),
        "nayose.nayose.company_parts": ("string", "table", parts),
        "nayose.nayose.normalize_person": ("string int", "string", lambda s, f: N.normalize_person(s, f)),
        "nayose.nayose.normalize_kana": ("string int", "string", lambda s, f: N.normalize_kana(s, f)),
        "nayose.nayose.normalize_address": ("string int", "string", lambda s, f: N.normalize_address(s, f)),
        "nayose.nayose.standard_kanji": ("string", "string", lambda s: N.standard_kanji(s)),
    }


def _tsugo():
    from hikarikit.tsugo import Combination, Match, MatchRow

    def reconcile(left, right, spec):
        return [r.to_list() for r in Match.reconcile(left, right, spec)]

    def summary(rows):
        return Match.summary([MatchRow(r[0], 0, 0) for r in rows])

    def find(amounts, target, spec):
        return "|".join(str(i) for i in Combination.find(amounts, target, spec))

    return {
        "tsugo.match.reconcile": ("table table string", "table", reconcile),
        "tsugo.match.summary": ("table", "string", summary),
        "tsugo.combination.find": ("list:long long string", "string", find),
    }


def _doitsu():
    from hikarikit.doitsu import Cluster, Score

    return {
        "doitsu.score.pair": ("list:string list:string string", "string", lambda a, b, s: str(Score.pair(a, b, s))),
        "doitsu.cluster.group": (
            "table string", "table", lambda r, s: [x.to_list() for x in Cluster.group(r, s)]),
        "doitsu.cluster.pairs": (
            "table string", "table", lambda r, s: [x.to_list() for x in Cluster.pairs(r, s)]),
    }


def _dates_calc():
    from hikarikit.dates_calc import DateCalc as C

    return {
        "dates.calc.weekday": ("date enum", "int", lambda d, s: C.weekday(d, s)),
        "dates.calc.weekday_name": ("date enum", "string", lambda d, s: C.weekday_name(d, s)),
        "dates.calc.is_weekend": ("date", "bool", lambda d: C.is_weekend(d)),
        "dates.calc.next_weekday": ("date enum bool", "date", lambda d, w, i: C.next_weekday(d, w, i)),
        "dates.calc.prev_weekday": ("date enum bool", "date", lambda d, w, i: C.prev_weekday(d, w, i)),
        "dates.calc.nth_weekday": ("int int int enum", "date", lambda y, m, n, w: C.nth_weekday(y, m, n, w)),
        "dates.calc.add_days": ("date int", "date", lambda d, n: C.add_days(d, n)),
        "dates.calc.add_weeks": ("date int", "date", lambda d, n: C.add_weeks(d, n)),
        "dates.calc.add_months": ("date int enum", "date", lambda d, n, m: C.add_months(d, n, m)),
        "dates.calc.add_years": ("date int enum", "date", lambda d, n, m: C.add_years(d, n, m)),
        "dates.calc.add_ymd": ("date int int int enum", "date", lambda d, y, m, dd, e: C.add_ymd(d, y, m, dd, e)),
        "dates.calc.diff_days": ("date date", "int", lambda a, b: C.diff_days(a, b)),
        "dates.calc.diff_weeks": ("date date", "int", lambda a, b: C.diff_weeks(a, b)),
        "dates.calc.diff_months": ("date date", "int", lambda a, b: C.diff_months(a, b)),
        "dates.calc.diff_years": ("date date", "int", lambda a, b: C.diff_years(a, b)),
        "dates.calc.diff_ymd": ("date date", "list:int", lambda a, b: C.diff_ymd(a, b)),
        "dates.calc.first_of_month": ("date", "date", lambda d: C.first_of_month(d)),
        "dates.calc.end_of_month": ("date", "date", lambda d: C.end_of_month(d)),
        "dates.calc.days_in_month": ("int int", "int", lambda y, m: C.days_in_month(y, m)),
        "dates.calc.is_leap_year": ("int", "bool", lambda y: C.is_leap_year(y)),
        "dates.calc.day_of_year": ("date", "int", lambda d: C.day_of_year(d)),
        "dates.calc.add_year_month": ("string int", "string", lambda ym, n: C.add_year_month(ym, n)),
        "dates.calc.diff_year_month": ("string string", "int", lambda a, b: C.diff_year_month(a, b)),
        "dates.calc.list_year_months": ("string string", "list:string", lambda a, b: C.list_year_months(a, b)),
        "dates.calc.week_start": ("date enum", "date", lambda d, s: C.week_start(d, s)),
        "dates.calc.week_end": ("date enum", "date", lambda d, s: C.week_end(d, s)),
        "dates.calc.iso_week": ("date", "int", lambda d: C.iso_week(d)),
        "dates.calc.iso_week_year": ("date", "int", lambda d: C.iso_week_year(d)),
        "dates.calc.week_of_month": ("date enum", "int", lambda d, s: C.week_of_month(d, s)),
        "dates.calc.fiscal_year": ("date int", "int", lambda d, s: C.fiscal_year(d, s)),
        "dates.calc.fiscal_year_start": ("int int", "date", lambda y, s: C.fiscal_year_start(y, s)),
        "dates.calc.fiscal_year_end": ("int int", "date", lambda y, s: C.fiscal_year_end(y, s)),
        "dates.calc.fiscal_quarter": ("date int", "int", lambda d, s: C.fiscal_quarter(d, s)),
        "dates.calc.quarter_start": ("date int", "date", lambda d, s: C.quarter_start(d, s)),
        "dates.calc.quarter_end": ("date int", "date", lambda d, s: C.quarter_end(d, s)),
        "dates.calc.fiscal_half": ("date int", "int", lambda d, s: C.fiscal_half(d, s)),
        "dates.calc.overlaps": ("date date date date", "bool", lambda a, b, c, d: C.overlaps(a, b, c, d)),
        "dates.calc.overlap_days": ("date date date date", "int", lambda a, b, c, d: C.overlap_days(a, b, c, d)),
        "dates.calc.list_days": ("date date int", "list:date", lambda a, b, w: C.list_days(a, b, w)),
        "dates.calc.is_valid_date": ("string", "bool", lambda t: C.is_valid_date(t)),
        "dates.wareki.era_of": ("date", "string", lambda d: C.era_of(d)),
        "dates.wareki.era_year": ("date", "int", lambda d: C.era_year(d)),
        "dates.wareki.eras": ("", "table", lambda: C.eras()),
        "dates.wareki.to_seireki": ("string int", "int", lambda e, y: C.to_seireki(e, y)),
        "dates.wareki.year_from_code": ("string enum", "int", lambda t, r: C.year_from_code(t, r)),
        "dates.wareki.from_code": ("string enum", "date", lambda t, r: C.from_code(t, r)),
        "dates.wareki.to_code": ("date enum", "string", lambda d, r: C.to_code(d, r)),
        "dates.wareki.code_to_ymd": ("string enum", "string", lambda t, r: C.code_to_ymd(t, r)),
        "dates.wareki.ymd_to_code": ("string enum", "string", lambda t, r: C.ymd_to_code(t, r)),
        "dates.wareki.format_with_rule": ("date enum enum", "string", lambda d, s, r: C.format_with_rule(d, s, r)),
        "dates.calc.eto_of_year": ("int", "string", lambda y: C.eto_of_year(y)),
        "dates.calc.eto_of_day": ("date", "string", lambda d: C.eto_of_day(d)),
        "dates.ages.school_grade": ("date date", "int", lambda b, o: C.school_grade(b, o)),
    }


def _dates_text():
    from hikarikit.dates_text import DateText as T

    return {
        "dates.text.parse_date": ("string", "date", lambda t: T.parse_date(t)),
        "dates.text.format_date": ("date string", "string", lambda d, p: T.format_date(d, p)),
        "dates.text.format_range": ("date date enum", "string", lambda a, b, s: T.format_range(a, b, s)),
        "dates.text.parse_year_month": ("string", "string", lambda t: T.parse_year_month(t)),
        "dates.text.format_year_month": ("string enum", "string", lambda ym, s: T.format_year_month(ym, s)),
    }


def _dates_calendar():
    from hikarikit.dates_calendar import Calendar as K
    from hikarikit.dates_calendar import HolidayList as H

    return {
        "dates.calendar.normalize": ("string", "string", lambda c: K.normalize(c)),
        "dates.calendar.is_business_day": ("date string", "bool", lambda d, c: K.is_business_day(d, c)),
        "dates.calendar.closed_reason": ("date string", "string", lambda d, c: K.closed_reason(d, c)),
        "dates.calendar.next_business_day": ("date string", "date", lambda d, c: K.next_business_day(d, c)),
        "dates.calendar.prev_business_day": ("date string", "date", lambda d, c: K.prev_business_day(d, c)),
        "dates.calendar.add_business_days": ("date int string", "date", lambda d, n, c: K.add_business_days(d, n, c)),
        "dates.calendar.adjust": ("date enum string", "date", lambda d, m, c: K.adjust(d, m, c)),
        "dates.calendar.count_business_days": ("date date string", "int", lambda a, b, c: K.count_business_days(a, b, c)),
        "dates.calendar.list_business_days": (
            "date date string", "list:date", lambda a, b, c: K.list_business_days(a, b, c)),
        "dates.calendar.list_closed_days": ("date date string", "table", lambda a, b, c: K.list_closed_days(a, b, c)),
        "dates.calendar.business_days_in_month": (
            "int int string", "int", lambda y, m, c: K.business_days_in_month(y, m, c)),
        "dates.calendar.nth_business_day": (
            "int int int string", "date", lambda y, m, n, c: K.nth_business_day(y, m, n, c)),
        "dates.calendar.last_business_day": ("int int string", "date", lambda y, m, c: K.last_business_day(y, m, c)),
        "dates.calendar.add_business_minutes": (
            "string int string string", "string", lambda t, n, h, c: K.add_business_minutes(t, n, h, c)),
        "dates.calendar.business_minutes_between": (
            "string string string string", "int", lambda a, b, h, c: K.business_minutes_between(a, b, h, c)),
        "dates.holidays.list_year": ("int", "table", lambda y: H.list_year(y)),
        "dates.holidays.list_range": ("date date", "table", lambda a, b: H.list_range(a, b)),
        "dates.holidays.next_holiday": ("date", "table", lambda d: [H.next_holiday(d)]),
    }


# ---------------------------------------------------------------------------
# 拡充の新しいモジュール（docs/porting-guide-4.md）。関数 id → (引数の型, 戻り値の型, 関数)
# ---------------------------------------------------------------------------

def _time():
    from hikarikit.time import Clock, DateTime, Duration

    return {
        "time.clock.parse": ("string", "string", lambda t: Clock.parse(t)),
        "time.clock.format": ("string enum", "string", lambda t, s: Clock.format(t, s)),
        "time.clock.to_minutes": ("string", "int", lambda t: Clock.to_minutes(t)),
        "time.clock.from_minutes": ("long", "string", lambda m: Clock.from_minutes(m)),
        "time.clock.diff_minutes": ("string string bool", "int", lambda a, b, o: Clock.diff_minutes(a, b, o)),
        "time.clock.add_minutes": ("string long", "string", lambda t, m: Clock.add_minutes(t, m)),
        "time.clock.overlap_minutes": ("string string string string", "int", lambda a, b, c, d: Clock.overlap_minutes(a, b, c, d)),
        "time.duration.parse": ("string", "int", lambda t: Duration.parse(t)),
        "time.duration.format": ("long enum", "string", lambda m, s: Duration.format(m, s)),
        "time.duration.to_decimal": ("long int enum", "string", lambda m, d, r: Duration.to_decimal(m, d, r)),
        "time.duration.from_decimal": ("string enum", "int", lambda t, r: Duration.from_decimal(t, r)),
        "time.duration.hms_to_seconds": ("string", "int", lambda t: Duration.hms_to_seconds(t)),
        "time.duration.seconds_to_hms": ("long", "string", lambda s: Duration.seconds_to_hms(s)),
        "time.duration.round_minutes": ("long int enum", "long", lambda m, u, r: Duration.round_minutes(m, u, r)),
        "time.datetime.add_minutes": ("string long", "string", lambda t, m: DateTime.add_minutes(t, m)),
        "time.datetime.diff_minutes": ("string string", "long", lambda a, b: DateTime.diff_minutes(a, b)),
    }


def _dates_terms():
    from hikarikit.dates_terms import Contract, Prorate, Recur, Terms

    return {
        "dates.terms.parse": ("string", "string", lambda t: Terms.parse(t)),
        "dates.terms.format": ("string", "string", lambda t: Terms.format(t)),
        "dates.terms.closing_date": ("date long", "date", lambda d, c: Terms.closing_date(d, c)),
        "dates.terms.closing_period": ("date long", "list:date", lambda d, c: Terms.closing_period(d, c)),
        "dates.terms.closing_dates": ("string string int", "list:date", lambda a, b, c: Terms.closing_dates(a, b, c)),
        "dates.terms.fiscal_month": ("date int enum", "string", lambda d, c, n: Terms.fiscal_month(d, c, n)),
        "dates.terms.fiscal_month_range": ("string int enum", "list:date", lambda ym, c, n: Terms.fiscal_month_range(ym, c, n)),
        "dates.terms.payment_date": ("date string string enum", "date", lambda d, t, c, a: Terms.payment_date(d, t, c, a)),
        "dates.terms.payment_dates": ("string string string string enum", "list:date",
                                      lambda a, b, t, c, j: Terms.payment_dates(a, b, t, c, j)),
        "dates.terms.bill_due_date": ("date string string enum", "date", lambda d, s, c, a: Terms.bill_due_date(d, s, c, a)),
        "dates.terms.contract_end": ("date string enum", "date", lambda d, t, f: Contract.contract_end(d, t, f)),
        "dates.terms.warranty_end": ("date string", "date", lambda d, t: Contract.warranty_end(d, t)),
        "dates.terms.renewal_end": ("date string int enum", "date", lambda d, t, n, f: Contract.renewal_end(d, t, n, f)),
        "dates.terms.current_term": ("date string date enum", "list:date", lambda d, t, o, f: Contract.current_term(d, t, o, f)),
        "dates.terms.notice_deadline": ("date string enum string enum", "date",
                                        lambda d, n, e, c, a: Contract.notice_deadline(d, n, e, c, a)),
        "dates.terms.prorate": ("long date date enum enum", "long", lambda m, a, b, bs, r: Prorate.prorate(m, a, b, bs, r)),
        "dates.terms.prorate_business": ("long date date string enum", "long",
                                         lambda m, a, b, c, r: Prorate.prorate_business(m, a, b, c, r)),
        "dates.terms.recur_next": ("string date date int string", "list:date", lambda r, a, f, n, c: Recur.recur_next(r, a, f, n, c)),
    }


def _encoding():
    from hikarikit.encoding import Bom, Convert, Cp932, Custom, Ebcdic, Utf16, Utf8

    return {
        "encoding.convert.apply_replace_table": ("string string", "string", lambda a, b: Convert.apply_replace_table(a, b)),
        "encoding.utf8.encode": ("string", "bytes", lambda a: Utf8.encode(a)),
        "encoding.utf8.decode": ("bytes", "string", lambda a: Utf8.decode(a)),
        "encoding.utf8.is_valid": ("bytes", "bool", lambda a: Utf8.is_valid(a)),
        "encoding.utf16.encode": ("string enum bool", "bytes", lambda a, b, c: Utf16.encode(a, b, c)),
        "encoding.utf16.decode": ("bytes enum", "string", lambda a, b: Utf16.decode(a, b)),
        "encoding.bom.detect": ("bytes", "string", lambda a: Bom.detect(a)),
        "encoding.bom.strip": ("bytes", "bytes", lambda a: Bom.strip(a)),
        "encoding.cp932.encode": ("string enum string", "bytes", lambda a, b, c: Cp932.encode(a, b, c)),
        "encoding.cp932.find_unconvertible": ("string string", "long", lambda a, b: Cp932.find_unconvertible(a, b)),
        "encoding.cp932.decode": ("bytes enum", "string", lambda a, b: Cp932.decode(a, b)),
        "encoding.ebcdic.encode": ("string enum enum", "bytes", lambda a, b, c: Ebcdic.encode(a, b, c)),
        "encoding.ebcdic.decode": ("bytes enum enum", "string", lambda a, b, c: Ebcdic.decode(a, b, c)),
        "encoding.ebcdic.find_unconvertible": ("string enum", "long", lambda a, b: Ebcdic.find_unconvertible(a, b)),
        "encoding.ebcdic.is_valid": ("bytes enum", "bool", lambda a, b: Ebcdic.is_valid(a, b)),
        "encoding.custom.check_table": ("string", "long", lambda a: Custom.check_table(a)),
        "encoding.custom.encode": ("string string enum", "bytes", lambda a, b, c: Custom.encode(a, b, c)),
        "encoding.custom.decode": ("bytes string enum", "string", lambda a, b, c: Custom.decode(a, b, c)),
    }


def _text_check():
    from hikarikit.text_check import Clean, Kind

    return {
        "text_check.kind.is_zenkaku_kana": ("string int", "bool", lambda a, b: Kind.is_zenkaku_kana(a, b)),
        "text_check.kind.is_hankaku_kana": ("string int", "bool", lambda a, b: Kind.is_hankaku_kana(a, b)),
        "text_check.kind.is_hiragana": ("string int", "bool", lambda a, b: Kind.is_hiragana(a, b)),
        "text_check.kind.is_alnum": ("string enum", "bool", lambda a, b: Kind.is_alnum(a, b)),
        "text_check.kind.is_digits": ("string enum", "bool", lambda a, b: Kind.is_digits(a, b)),
        "text_check.kind.find_platform_dependent": ("string", "long", lambda a: Kind.find_platform_dependent(a)),
        "text_check.kind.jis_level": ("string", "int", lambda a: Kind.jis_level(a)),
        "text_check.kind.is_jis_x0208": ("string int bool", "bool", lambda a, b, c: Kind.is_jis_x0208(a, b, c)),
        "text_check.kind.find_nonbmp": ("string", "long", lambda a: Kind.find_nonbmp(a)),
        "text_check.kind.count_nonbmp": ("string", "long", lambda a: Kind.count_nonbmp(a)),
        "text_check.kind.find_control": ("string int", "long", lambda a, b: Kind.find_control(a, b)),
        "text_check.kind.is_postal_code": ("string enum", "bool", lambda a, b: Kind.is_postal_code(a, b)),
        "text_check.kind.format_postal_code": ("string bool", "string", lambda a, b: Kind.format_postal_code(a, b)),
        "text_check.kind.is_email": ("string bool", "bool", lambda a, b: Kind.is_email(a, b)),
        "text_check.kind.is_kana_name": ("string enum enum", "bool", lambda a, b, c: Kind.is_kana_name(a, b, c)),
        "text_check.clean.trim": ("string enum enum", "string", lambda a, b, c: Clean.trim(a, b, c)),
        "text_check.clean.squeeze_spaces": ("string enum enum", "string", lambda a, b, c: Clean.squeeze_spaces(a, b, c)),
        "text_check.clean.normalize_newline": ("string enum", "string", lambda a, b: Clean.normalize_newline(a, b)),
        "text_check.clean.has_bom": ("string", "bool", lambda a: Clean.has_bom(a)),
        "text_check.clean.strip_bom": ("string", "string", lambda a: Clean.strip_bom(a)),
        "text_check.clean.add_bom": ("string", "string", lambda a: Clean.add_bom(a)),
        "text_check.clean.remove_control": ("string int", "string", lambda a, b: Clean.remove_control(a, b)),
    }


def _fixed():
    from hikarikit.fixed import Pad, Record, Width

    return {
        "fixed.width.byte_length": ("string enum", "long", lambda a, b: Width.byte_length(a, b)),
        "fixed.width.fits": ("string long enum", "bool", lambda a, b, c: Width.fits(a, b, c)),
        "fixed.width.truncate": ("string long enum", "string", lambda a, b, c: Width.truncate(a, b, c)),
        "fixed.pad.ljust": ("string long string enum enum", "string", lambda a, b, c, d, e: Pad.ljust(a, b, c, d, e)),
        "fixed.pad.rjust": ("string long string enum enum", "string", lambda a, b, c, d, e: Pad.rjust(a, b, c, d, e)),
        "fixed.pad.zero_pad": ("long long enum", "string", lambda a, b, c: Pad.zero_pad(a, b, c)),
        "fixed.record.record_length": ("string", "long", lambda a: Record.record_length(a)),
        "fixed.record.split": ("string string", "table", lambda a, b: Record.split(a, b)),
        "fixed.record.split_hex": ("bytes string", "table", lambda a, b: Record.split_hex(a, b)),
        "fixed.record.join_hex": ("string table", "bytes", lambda a, b: Record.join_hex(a, b)),
        "fixed.record.join": ("string table", "string", lambda a, b: Record.join(a, b)),
    }


def _csv():
    from hikarikit.csv import Cell, Line, Sheet

    return {
        "csv.line.quote_field": ("string enum enum", "string", lambda a, b, c: Line.quote_field(a, b, c)),
        "csv.line.neutralize_formula": ("string bool", "string", lambda a, b: Line.neutralize_formula(a, b)),
        "csv.line.parse_record": ("string enum", "table", lambda a, b: Line.parse_record(a, b)),
        "csv.line.format_record": ("table enum enum", "string", lambda a, b, c: Line.format_record(a, b, c)),
        "csv.sheet.parse": ("string enum bool", "table", lambda a, b, c: Sheet.parse(a, b, c)),
        "csv.sheet.format": ("table enum enum enum int", "string", lambda a, b, c, d, e: Sheet.format(a, b, c, d, e)),
        "csv.sheet.detect_delimiter": ("string", "int", lambda a: Sheet.detect_delimiter(a)),
        "csv.sheet.record_count": ("string enum", "long", lambda a, b: Sheet.record_count(a, b)),
        "csv.sheet.column_counts": ("string enum", "list:int", lambda a, b: Sheet.column_counts(a, b)),
        "csv.sheet.check_columns": ("string enum long", "long", lambda a, b, c: Sheet.check_columns(a, b, c)),
        "csv.sheet.get_cell": ("string enum long long", "string", lambda a, b, c, d: Sheet.get_cell(a, b, c, d)),
        "csv.cell.column_to_number": ("string", "int", lambda a: Cell.column_to_number(a)),
        "csv.cell.number_to_column": ("long", "string", lambda a: Cell.number_to_column(a)),
        "csv.cell.parse_ref": ("string", "list:int", lambda a: Cell.parse_ref(a)),
        "csv.cell.format_ref": ("long long enum", "string", lambda a, b, c: Cell.format_ref(a, b, c)),
        "csv.cell.parse_range": ("string", "list:int", lambda a: Cell.parse_range(a)),
    }


def _numtext():
    from hikarikit.numtext import Fixed, Format, Kanji, Parse

    return {
        "numtext.parse.amount": ("string enum", "long", lambda t, m: Parse.amount(t, m)),
        "numtext.parse.fixed": ("string int enum", "long", lambda t, s, m: Parse.fixed(t, s, m)),
        "numtext.kanji.parse": ("string", "long", lambda t: Kanji.parse(t)),
        "numtext.kanji.to_positional": ("long", "string", lambda n: Kanji.to_positional(n)),
        "numtext.format.fixed": ("long int bool", "string", lambda v, s, c: Format.fixed(v, s, c)),
        "numtext.format.negative": ("long enum", "string", lambda a, s: Format.negative(a, s)),
        "numtext.format.man_oku": ("long enum", "string", lambda a, s: Format.man_oku(a, s)),
        "numtext.format.to_unit": ("long enum int enum", "long", lambda a, u, s, m: Format.to_unit(a, u, s, m)),
        "numtext.format.from_unit": ("long int enum enum", "long", lambda v, s, u, m: Format.from_unit(v, s, u, m)),
        "numtext.fixed.rescale": ("long int int enum", "long", lambda v, f, t, m: Fixed.rescale(v, f, t, m)),
    }


def _allocate():
    from hikarikit.allocate import Average, Price, Split

    return {
        "allocate.split.by_ratio": ("long list:long enum", "list:long", lambda t, w, r: Split.by_ratio(t, w, r)),
        "allocate.split.equal": ("long int enum", "list:long", lambda t, n, r: Split.equal(t, n, r)),
        "allocate.split.discount": ("list:long long enum", "list:long", lambda a, d, r: Split.discount(a, d, r)),
        "allocate.split.tax_to_lines": ("list:long int enum enum", "table", lambda n, rate, m, r: Split.tax_to_lines(n, rate, m, r)),
        "allocate.price.line_total": ("string string enum", "long", lambda p, q, m: Price.line_total(p, q, m)),
        "allocate.price.apply_rate": ("long string enum", "long", lambda a, r, m: Price.apply_rate(a, r, m)),
        "allocate.price.discount": ("long enum string enum", "long", lambda a, k, v, m: Price.discount(a, k, v, m)),
        "allocate.price.margin_to_markup": ("string int enum", "string", lambda x, s, m: Price.margin_to_markup(x, s, m)),
        "allocate.price.markup_to_margin": ("string int enum", "string", lambda x, s, m: Price.markup_to_margin(x, s, m)),
        "allocate.price.price_from_cost": ("long enum string enum", "long", lambda c, k, p, m: Price.price_from_cost(c, k, p, m)),
        "allocate.average.weighted": ("list:string list:string int enum", "string", lambda p, q, s, m: Average.weighted(p, q, s, m)),
        "allocate.average.moving": ("table int enum", "table", lambda r, s, m: Average.moving(r, s, m)),
        "allocate.average.total": ("table string int enum", "list:string", lambda r, i, s, m: Average.total(r, i, s, m)),
    }


def _decimal_format():
    from hikarikit.decimal_format import Binary, Packed, Zoned

    return {
        "decimal_format.packed.encode": ("long int bool enum enum", "bytes", lambda v, d, s, p, o: Packed.encode(v, d, s, p, o)),
        "decimal_format.packed.decode": ("bytes enum bool", "long", lambda b, st, s: Packed.decode(b, st, s)),
        "decimal_format.packed.is_valid": ("bytes enum bool", "bool", lambda b, st, s: Packed.is_valid(b, st, s)),
        "decimal_format.zoned.encode": ("long int bool enum enum enum", "bytes", lambda v, d, s, st, p, o: Zoned.encode(v, d, s, st, p, o)),
        "decimal_format.zoned.decode": ("bytes enum bool", "long", lambda b, st, s: Zoned.decode(b, st, s)),
        "decimal_format.zoned.is_valid": ("bytes enum bool", "bool", lambda b, st, s: Zoned.is_valid(b, st, s)),
        "decimal_format.binary.size": ("int enum", "int", lambda d, t: Binary.size(d, t)),
        "decimal_format.binary.encode": ("long int bool enum enum enum", "bytes", lambda v, d, s, e, t, o: Binary.encode(v, d, s, e, t, o)),
        "decimal_format.binary.decode": ("bytes int bool enum enum bool", "long", lambda b, d, s, e, t, c: Binary.decode(b, d, s, e, t, c)),
    }


def _migrate():
    from hikarikit.migrate import MigrateConvert, MigrateValue

    return {
        "migrate.convert.apply": ("table table string", "table", lambda a, b, c: MigrateConvert.apply(a, b, c)),
        "migrate.convert.apply_column": ("table int string list:string string", "table", lambda a, b, c, d, e: MigrateConvert.apply_column(a, b, c, d, e)),
        "migrate.convert.check_defs": ("table int", "int", lambda a, b: MigrateConvert.check_defs(a, b)),
        "migrate.convert.errors": ("table table string", "table", lambda a, b, c: MigrateConvert.errors(a, b, c)),
        "migrate.convert.find_overflow": ("table table string", "table", lambda a, b, c: MigrateConvert.find_overflow(a, b, c)),
        "migrate.convert.kinds": ("", "list:string", lambda: MigrateConvert.kinds()),
        "migrate.convert.value": ("string string list:string", "string", lambda a, b, c: MigrateConvert.value(a, b, c)),
        "migrate.value.fit_decimal": ("string int int enum", "string", lambda a, b, c, d: MigrateValue.fit_decimal(a, b, c, d)),
        "migrate.value.fit_int": ("string int bool", "string", lambda a, b, c: MigrateValue.fit_int(a, b, c)),
        "migrate.value.fit_text": ("string int enum enum", "string", lambda a, b, c, d: MigrateValue.fit_text(a, b, c, d)),
        "migrate.value.is_blank": ("string", "bool", lambda a: MigrateValue.is_blank(a)),
        "migrate.value.length": ("string enum", "int", lambda a, b: MigrateValue.length(a, b)),
        "migrate.value.pad": ("string int string enum", "string", lambda a, b, c, d: MigrateValue.pad(a, b, c, d)),
        "migrate.value.parse_bool": ("string", "bool", lambda a: MigrateValue.parse_bool(a)),
        "migrate.value.parse_number": ("string enum", "string", lambda a, b: MigrateValue.parse_number(a, b)),
        "migrate.value.set_scale": ("string int enum", "string", lambda a, b, c: MigrateValue.set_scale(a, b, c)),
        "migrate.value.split_part": ("string string int", "string", lambda a, b, c: MigrateValue.split_part(a, b, c)),
        "migrate.value.substr": ("string int int", "string", lambda a, b, c: MigrateValue.substr(a, b, c)),
    }


def _codemap():
    from hikarikit.codemap import CodeMap

    return {
        "codemap.map.apply": ("string table string", "string", lambda a, b, c: CodeMap.apply(a, b, c)),
        "codemap.map.apply_all": ("list:string table string", "list:string", lambda a, b, c: CodeMap.apply_all(a, b, c)),
        "codemap.map.apply_column": ("table int table string", "table", lambda a, b, c, d: CodeMap.apply_column(a, b, c, d)),
        "codemap.map.check": ("table string", "table", lambda a, b: CodeMap.check(a, b)),
        "codemap.map.compose": ("table table string", "table", lambda a, b, c: CodeMap.compose(a, b, c)),
        "codemap.map.find_cycles": ("table string", "table", lambda a, b: CodeMap.find_cycles(a, b)),
        "codemap.map.invert": ("table string", "table", lambda a, b: CodeMap.invert(a, b)),
        "codemap.map.many_to_one": ("table string", "table", lambda a, b: CodeMap.many_to_one(a, b)),
        "codemap.map.normalize_key": ("string int", "string", lambda a, b: CodeMap.normalize_key(a, b)),
        "codemap.map.one_to_many": ("table string", "table", lambda a, b: CodeMap.one_to_many(a, b)),
        "codemap.map.unmapped": ("list:string table string", "list:string", lambda a, b, c: CodeMap.unmapped(a, b, c)),
        "codemap.map.unused": ("list:string table string", "list:string", lambda a, b, c: CodeMap.unused(a, b, c)),
    }


def _reconcile_totals():
    from hikarikit.reconcile_totals import Totals

    return {
        "reconcile_totals.total.block_hashes": ("table int string", "table", lambda a, b, c: Totals.block_hashes(a, b, c)),
        "reconcile_totals.total.column_hash": ("table int string", "string", lambda a, b, c: Totals.column_hash(a, b, c)),
        "reconcile_totals.total.column_hash_ordered": ("table int string", "string", lambda a, b, c: Totals.column_hash_ordered(a, b, c)),
        "reconcile_totals.total.column_sum": ("table int string", "string", lambda a, b, c: Totals.column_sum(a, b, c)),
        "reconcile_totals.total.compare_totals": ("table table", "table", lambda a, b: Totals.compare_totals(a, b)),
        "reconcile_totals.total.control_totals": ("table string string", "table", lambda a, b, c: Totals.control_totals(a, b, c)),
        "reconcile_totals.total.group_totals": ("table int int string", "table", lambda a, b, c, d: Totals.group_totals(a, b, c, d)),
        "reconcile_totals.total.row_hash": ("list:string string", "string", lambda a, b: Totals.row_hash(a, b)),
        "reconcile_totals.total.sha256_hex": ("string", "string", lambda a: Totals.sha256_hex(a)),
        "reconcile_totals.total.table_hash": ("table string", "string", lambda a, b: Totals.table_hash(a, b)),
        "reconcile_totals.total.table_hash_ordered": ("table string", "string", lambda a, b: Totals.table_hash_ordered(a, b)),
        "reconcile_totals.total.unmatched_rows": ("table table string", "table", lambda a, b, c: Totals.unmatched_rows(a, b, c)),
    }


def _delta():
    from hikarikit.delta import Diff

    return {
        "delta.diff.added": ("table table string", "table", lambda a, b, c: Diff.added(a, b, c)),
        "delta.diff.changed_columns": ("table table string", "table", lambda a, b, c: Diff.changed_columns(a, b, c)),
        "delta.diff.changed_rows": ("table table string", "table", lambda a, b, c: Diff.changed_rows(a, b, c)),
        "delta.diff.deleted": ("table table string", "table", lambda a, b, c: Diff.deleted(a, b, c)),
        "delta.diff.diff": ("table table string", "table", lambda a, b, c: Diff.diff(a, b, c)),
        "delta.diff.is_same": ("table table string", "bool", lambda a, b, c: Diff.is_same(a, b, c)),
        "delta.diff.summary": ("table table string", "list:int", lambda a, b, c: Diff.summary(a, b, c)),
    }


def _validate():
    from hikarikit.validate import RuleCheck, TableCheck, ValueCheck

    return {
        "validate.rule.check_rules": ("table", "int", lambda a: RuleCheck.check_rules(a)),
        "validate.rule.check_value": ("string string list:string", "int", lambda a, b, c: RuleCheck.check_value(a, b, c)),
        "validate.rule.reasons": ("", "table", lambda: RuleCheck.reasons()),
        "validate.table.check": ("table table string", "table", lambda a, b, c: TableCheck.check(a, b, c)),
        "validate.table.check_ref": ("table list:string table list:string string", "table", lambda a, b, c, d, e: TableCheck.check_ref(a, b, c, d, e)),
        "validate.table.check_rows": ("table table string", "table", lambda a, b, c: TableCheck.check_rows(a, b, c)),
        "validate.table.check_sum": ("table table string", "table", lambda a, b, c: TableCheck.check_sum(a, b, c)),
        "validate.table.find_duplicates": ("table list:string string", "table", lambda a, b, c: TableCheck.find_duplicates(a, b, c)),
        "validate.table.summary": ("table", "table", lambda a: TableCheck.summary(a)),
        "validate.value.compare_decimal": ("string string", "int", lambda a, b: ValueCheck.compare_decimal(a, b)),
        "validate.value.is_charset": ("string int", "bool", lambda a, b: ValueCheck.is_charset(a, b)),
        "validate.value.is_date": ("string enum", "bool", lambda a, b: ValueCheck.is_date(a, b)),
        "validate.value.is_decimal": ("string int int", "bool", lambda a, b, c: ValueCheck.is_decimal(a, b, c)),
        "validate.value.is_email": ("string enum", "bool", lambda a, b: ValueCheck.is_email(a, b)),
        "validate.value.is_integer": ("string", "bool", lambda a: ValueCheck.is_integer(a)),
        "validate.value.is_postal": ("string enum", "bool", lambda a, b: ValueCheck.is_postal(a, b)),
        "validate.value.is_time": ("string enum", "bool", lambda a, b: ValueCheck.is_time(a, b)),
        "validate.value.is_year_month": ("string", "bool", lambda a: ValueCheck.is_year_month(a)),
        "validate.value.matches_mask": ("string string", "bool", lambda a, b: ValueCheck.matches_mask(a, b)),
    }


def _stats():
    from hikarikit.stats import Stats

    return {
        "stats.basic.count": ("list:string", "int", lambda a: Stats.count(a)),
        "stats.basic.sum": ("list:string", "string", lambda a: Stats.sum(a)),
        "stats.basic.min": ("list:string", "string", lambda a: Stats.min(a)),
        "stats.basic.max": ("list:string", "string", lambda a: Stats.max(a)),
        "stats.basic.range": ("list:string", "string", lambda a: Stats.range(a)),
        "stats.basic.mean": ("list:string int enum", "string", lambda a, b, c: Stats.mean(a, b, c)),
        "stats.basic.median": ("list:string int enum", "string", lambda a, b, c: Stats.median(a, b, c)),
        "stats.basic.mode": ("list:string enum", "string", lambda a, b: Stats.mode(a, b)),
        "stats.basic.modes": ("list:string", "list:string", lambda a: Stats.modes(a)),
        "stats.basic.quantile": ("list:string string enum int enum", "string", lambda a, b, c, d, e: Stats.quantile(a, b, c, d, e)),
        "stats.basic.iqr": ("list:string enum int enum", "string", lambda a, b, c, d: Stats.iqr(a, b, c, d)),
        "stats.basic.variance": ("list:string enum int enum", "string", lambda a, b, c, d: Stats.variance(a, b, c, d)),
        "stats.basic.stddev": ("list:string enum int enum", "string", lambda a, b, c, d: Stats.stddev(a, b, c, d)),
        "stats.basic.covariance": ("list:string list:string enum int enum", "string", lambda a, b, c, d, e: Stats.covariance(a, b, c, d, e)),
        "stats.basic.weighted_mean": ("list:string list:string int enum", "string", lambda a, b, c, d: Stats.weighted_mean(a, b, c, d)),
        "stats.basic.sqrt": ("string int enum", "string", lambda a, b, c: Stats.sqrt(a, b, c)),
        "stats.basic.round": ("string int enum", "string", lambda a, b, c: Stats.round(a, b, c)),
    }


def _ranking():
    from hikarikit.ranking import Rank, Abc

    return {
        "ranking.rank.rank": ("list:string enum enum", "list:string", lambda a, b, c: Rank.rank(a, b, c)),
        "ranking.rank.rank_table": ("table enum enum", "table", lambda a, b, c: Rank.rank_table(a, b, c)),
        "ranking.rank.top_n": ("table int enum bool", "table", lambda a, b, c, d: Rank.top_n(a, b, c, d)),
        "ranking.rank.percent_rank": ("list:string string int enum", "string", lambda a, b, c, d: Rank.percent_rank(a, b, c, d)),
        "ranking.rank.deviation_score": ("list:string int enum", "list:string", lambda a, b, c: Rank.deviation_score(a, b, c)),
        "ranking.abc.classify": ("table string", "table", lambda a, b: Abc.classify(a, b)),
        "ranking.abc.summary": ("table int enum", "table", lambda a, b, c: Abc.summary(a, b, c)),
        "ranking.abc.pareto_count": ("list:string string", "int", lambda a, b: Abc.pareto_count(a, b)),
    }


def _aggregate():
    from hikarikit.aggregate import Period, Age, Histogram, Cross, Group

    return {
        "aggregate.period.period_of": ("string enum string", "string", lambda a, b, c: Period.period_of(a, b, c)),
        "aggregate.period.list_periods": ("string string enum string", "list:string", lambda a, b, c, d: Period.list_periods(a, b, c, d)),
        "aggregate.period.by_period": ("table enum string", "table", lambda a, b, c: Period.by_period(a, b, c)),
        "aggregate.age.age_band": ("int int int", "string", lambda a, b, c: Age.age_band(a, b, c)),
        "aggregate.age.by_age_band": ("list:string string int int", "table", lambda a, b, c, d: Age.by_age_band(a, b, c, d)),
        "aggregate.histogram.bins": ("list:string string", "table", lambda a, b: Histogram.bins(a, b)),
        "aggregate.histogram.class_of": ("string string string int", "list:string", lambda a, b, c, d: Histogram.class_of(a, b, c, d)),
        "aggregate.cross.crosstab": ("table string", "table", lambda a, b: Cross.crosstab(a, b)),
        "aggregate.group.group_by": ("table string", "table", lambda a, b: Group.group_by(a, b)),
    }


def _ratio():
    from hikarikit.ratio import Rate, Series

    return {
        "ratio.rate.percent": ("string string enum int enum", "string", lambda a, b, c, d, e: Rate.percent(a, b, c, d, e)),
        "ratio.rate.share": ("list:string int enum", "list:string", lambda a, b, c: Rate.share(a, b, c)),
        "ratio.rate.share_fit": ("list:string int", "list:string", lambda a, b: Rate.share_fit(a, b)),
        "ratio.rate.growth": ("string string int enum", "string", lambda a, b, c, d: Rate.growth(a, b, c, d)),
        "ratio.rate.achievement": ("string string string int enum", "string", lambda a, b, c, d, e: Rate.achievement(a, b, c, d, e)),
        "ratio.rate.contribution": ("list:string list:string enum int enum", "list:string", lambda a, b, c, d, e: Rate.contribution(a, b, c, d, e)),
        "ratio.rate.series_change": ("table int int enum", "table", lambda a, b, c, d: Rate.series_change(a, b, c, d)),
        "ratio.series.moving_average": ("list:string int int int enum", "list:string", lambda a, b, c, d, e: Series.moving_average(a, b, c, d, e)),
        "ratio.series.cumulative": ("list:string", "list:string", lambda a: Series.cumulative(a)),
        "ratio.series.cumulative_share": ("list:string int enum", "list:string", lambda a, b, c: Series.cumulative_share(a, b, c)),
        "ratio.series.index": ("list:string int int enum", "list:string", lambda a, b, c, d: Series.index(a, b, c, d)),
    }


def _tree():
    from hikarikit.tree import Tree

    return {
        "tree.tree.check": ("table", "table", lambda a: Tree.check(a)),
        "tree.tree.has_cycle": ("table", "bool", lambda a: Tree.has_cycle(a)),
        "tree.tree.cycle_members": ("table", "list:string", lambda a: Tree.cycle_members(a)),
        "tree.tree.roots": ("table", "list:string", lambda a: Tree.roots(a)),
        "tree.tree.orphans": ("table", "list:string", lambda a: Tree.orphans(a)),
        "tree.tree.children": ("table string", "list:string", lambda a, b: Tree.children(a, b)),
        "tree.tree.descendants": ("table string bool", "list:string", lambda a, b, c: Tree.descendants(a, b, c)),
        "tree.tree.ancestors": ("table string", "list:string", lambda a, b: Tree.ancestors(a, b)),
        "tree.tree.path": ("table string string", "string", lambda a, b, c: Tree.path(a, b, c)),
        "tree.tree.depth": ("table string enum", "int", lambda a, b, c: Tree.depth(a, b, c)),
        "tree.tree.is_leaf": ("table string", "bool", lambda a, b: Tree.is_leaf(a, b)),
        "tree.tree.leaves": ("table", "list:string", lambda a: Tree.leaves(a)),
        "tree.tree.subtree_size": ("table string", "int", lambda a, b: Tree.subtree_size(a, b)),
        "tree.tree.is_descendant": ("table string string", "bool", lambda a, b, c: Tree.is_descendant(a, b, c)),
        "tree.tree.lowest_common_ancestor": ("table string string", "string", lambda a, b, c: Tree.lowest_common_ancestor(a, b, c)),
        "tree.tree.would_cycle": ("table string string", "bool", lambda a, b, c: Tree.would_cycle(a, b, c)),
        "tree.tree.dfs_order": ("table enum", "table", lambda a, b: Tree.dfs_order(a, b)),
        "tree.tree.rollup": ("table enum", "table", lambda a, b: Tree.rollup(a, b)),
    }


def _hiercode():
    from hikarikit.hiercode import HierCode

    return {
        "hiercode.code.validate": ("string string", "bool", lambda a, b: HierCode.validate(a, b)),
        "hiercode.code.level": ("string string", "int", lambda a, b: HierCode.level(a, b)),
        "hiercode.code.segments": ("string string", "list:string", lambda a, b: HierCode.segments(a, b)),
        "hiercode.code.join": ("list:string string", "string", lambda a, b: HierCode.join(a, b)),
        "hiercode.code.parent": ("string string", "string", lambda a, b: HierCode.parent(a, b)),
        "hiercode.code.ancestors": ("string string", "list:string", lambda a, b: HierCode.ancestors(a, b)),
        "hiercode.code.is_ancestor": ("string string string", "bool", lambda a, b, c: HierCode.is_ancestor(a, b, c)),
        "hiercode.code.sort": ("list:string string", "list:string", lambda a, b: HierCode.sort(a, b)),
        "hiercode.code.to_table": ("list:string string", "table", lambda a, b: HierCode.to_table(a, b)),
        "hiercode.code.from_table": ("table string", "table", lambda a, b: HierCode.from_table(a, b)),
        "hiercode.code.next_sibling": ("list:string string string enum", "string", lambda a, b, c, d: HierCode.next_sibling(a, b, c, d)),
    }


def _report():
    from hikarikit.report import Break, Page, Format

    return {
        "report.break.insert_totals": ("table string", "table", lambda a, b: Break.insert_totals(a, b)),
        "report.break.break_levels": ("table string", "list:int", lambda a, b: Break.break_levels(a, b)),
        "report.break.running_total": ("table string", "list:string", lambda a, b: Break.running_total(a, b)),
        "report.page.breaks": ("list:string int string", "list:int", lambda a, b, c: Page.breaks(a, b, c)),
        "report.page.numbers": ("list:string int string", "list:int", lambda a, b, c: Page.numbers(a, b, c)),
        "report.page.carry": ("list:string list:int", "table", lambda a, b: Page.carry(a, b)),
        "report.format.blank_repeats": ("table string", "table", lambda a, b: Format.blank_repeats(a, b)),
        "report.format.display_width": ("string", "int", lambda a: Format.display_width(a)),
        "report.format.fit": ("string int enum enum", "string", lambda a, b, c, d: Format.fit(a, b, c, d)),
        "report.format.amount": ("string int enum bool bool", "string", lambda a, b, c, d, e: Format.amount(a, b, c, d, e)),
    }


MODULE_LOADERS = [("dates", _dates), ("text", _text), ("number", _number), ("money", _money), ("nayose", _nayose), ("tsugo", _tsugo), ("doitsu", _doitsu),
                  ("dates_calc", _dates_calc), ("dates_text", _dates_text), ("dates_calendar", _dates_calendar),
                  ] + [
    (m, globals()["_" + m]) for m in ("time", "dates_terms", "encoding", "text_check", "fixed", "csv", "numtext", "allocate", "decimal_format", "migrate", "codemap", "reconcile_totals", "delta", "validate", "stats", "ranking", "aggregate", "ratio", "tree", "hiercode", "report")]


#: 拡充の新しいモジュール（docs/porting-guide-4.md）。この関数たちは long の引数の −2^63 を !INVALID にする（docs/boundary-rules.md §3.1）
EXPANSION_MODULES = {name for name, _ in MODULE_LOADERS[10:]}
_LONG_MIN_INVALID: set = set()
_INT64_MIN = -(1 << 63)


def load_functions():
    """呼べる関数の表と、読み込めなかったモジュールの一覧を返す。"""
    funcs, missing = {}, []
    for name, loader in MODULE_LOADERS:
        try:
            table = loader()
        except ImportError:
            missing.append(name)
            continue
        for fid, (types, ret, fn) in table.items():
            funcs[fid] = (types.split(), ret, fn)
            if name in EXPANSION_MODULES:
                _LONG_MIN_INVALID.add(fid)
    return funcs, missing


# ---------------------------------------------------------------------------
# エラーの表記
# ---------------------------------------------------------------------------

def error_code(e):
    if isinstance(e, Err):
        return e.code
    kind = getattr(e, "kind", None)
    if kind is not None and hasattr(kind, "value") and isinstance(kind.value, str):
        where = getattr(e, "where", None)            # 会社のカレンダーの定義の誤り: !INVALID@yearly:2
        return "!" + kind.value + ("@" + where if where is not None else "")   # 日付: !RANGE !INVALID !PARSE
    if hasattr(e, "record") and hasattr(e, "field"):
        return "!INVALID@%d:%s" % (e.record, e.field)   # 全銀ファイル
    if hasattr(e, "index"):
        return "!INVALID@%d" % e.index                  # 文字
    return "!INVALID"


def is_hikarikit_error(e):
    return type(e).__name__.startswith("HikariKit") or isinstance(e, Err)


def one_line(s):
    return str(s).replace("\t", " ").replace("\r", " ").replace("\n", " ")


# ---------------------------------------------------------------------------
# 1 行の処理
# ---------------------------------------------------------------------------

def handle(line, funcs, missing):
    """1 行を処理して、返す 1 行（改行なし）を返す。None は終了。"""
    if line == "!quit":
        return None
    if line == "!hello":
        return "OK\thikarikit-runner\tpython\t%s\t%d" % (VERSION, len(funcs))
    if line == "!list":
        return "OK\t" + "|".join(sorted(funcs))
    fields = line.split("\t")
    fid = fields[0]
    if fid not in funcs:
        return "ERR\t!PROTOCOL\t" + one_line("この実行役にない関数です: " + fid)
    types, ret, fn = funcs[fid]
    raw = fields[1:]
    required = max([i + 1 for i, t in enumerate(types) if not t.endswith("?")] or [0])
    if len(raw) < required or len(raw) > len(types):
        return "ERR\t!PROTOCOL\t" + one_line("引数の数が違います（%d〜%d 個。受け取ったのは %d 個）"
                                              % (required, len(types), len(raw)))
    try:
        args = []
        for i, t in enumerate(types):
            optional = t.endswith("?")
            t = t.rstrip("?")
            if i >= len(raw) or raw[i] == NULL:
                if not optional:
                    raise ProtocolError("%d 番目の引数は省略できません" % (i + 1))
                args.append(None)
            else:
                args.append(parse_value(t, raw[i]))
    except ProtocolError as e:
        return "ERR\t!PROTOCOL\t" + one_line(e)
    except Err as e:   # 形は合うが存在しない日付（!INVALID）
        return "ERR\t%s\t%s" % (e.code, one_line(e))
    if fid in _LONG_MIN_INVALID and any(t.rstrip("?") == "long" and a == _INT64_MIN for t, a in zip(types, args)):
        return "ERR\t!INVALID\t[HK-COM-0005] 64 ビットの最小値は受けません"
    try:
        value = fn(*args)
        return "OK\t" + format_value(ret, value)
    except ProtocolError as e:
        return "ERR\t!PROTOCOL\t" + one_line(e)
    except Exception as e:  # noqa: BLE001 - 1 行の失敗で止まらない
        if is_hikarikit_error(e) or isinstance(e, ValueError):
            return "ERR\t%s\t%s" % (one_line(error_code(e)), one_line(e))   # 名前つきの誤り（!INVALID@名前）の名前に改行（\\n）が入っても 1 行に保つ
        return "ERR\t!INTERNAL\t" + one_line("%s: %s" % (type(e).__name__, e))


def main():
    funcs, missing = load_functions()
    stdin = sys.stdin.buffer
    stdout = sys.stdout.buffer
    for raw in stdin:
        line = raw.rstrip(b"\n").decode("utf-8", errors="replace")
        out = handle(line, funcs, missing)
        if out is None:
            break
        stdout.write(out.encode("utf-8") + b"\n")
        stdout.flush()


if __name__ == "__main__":
    main()
