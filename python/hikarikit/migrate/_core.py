"""移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う内部のモジュール）。

数のゆれの読み取り（``read_number``）・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
浮動小数点は使わない。エラーは ``hikarikit.bizcore`` の ``HikariKitError``（日付の部品のエラー ``HikariKitDateError`` はそのまま通す）。
"""

from ..bizcore import (HikariKitError, ErrorKind, fullwidth_ascii_to_half, invalid, parse_error, parse_spec, range_error,
                       round_div, spec_int)
from ..dates.errors import HikariKitDateError
from . import error_codes as ec

MAX_ROWS = 2000000          # 表の行数
MAX_COLS = 1000             # 列番号・定義の規則の数
MAX_LEN = 1000000           # 長さ・幅・桁位置の引数
MAX_DIGITS = 38             # 小数の桁数の合計
MAX_SCALE_SUM = 9           # 合計の小数点以下の桁数
I63 = (1 << 63) - 1         # 64 ビット符号つき整数の最大（合計の答えの範囲）
MAX_LIST = 1000000          # 一覧の要素数
WS = " \t\r\n　"        # 空白として扱う文字（前後を取る・空の判定）

#: 実行役の取り決めで !RANGE などに書き直されるエラー（このモジュールの例外と、日付の部品の例外）
CATCH = (HikariKitError, HikariKitDateError)


def code_of(e):
    """エラーを実行役の書き方（``!INVALID@場所`` など）にする。"""
    where = getattr(e, "where", None)
    return "!" + e.kind.value + ("@" + where if where is not None else "")


def at(e, where):
    """表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
    !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所（docs/boundary-rules.md §1.2・§2.1: 場所 @ は !INVALID だけ）。"""
    kind = ErrorKind(e.kind.value)
    code = getattr(e, "error_code", None)
    if kind == ErrorKind.RANGE:
        return HikariKitError(ErrorKind.RANGE, "", None, code)
    if kind == ErrorKind.PARSE:
        # 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
        kind = ErrorKind.INVALID
        code = ec.CELL_UNREADABLE
    return HikariKitError(kind, "", where, code)


def lib(f, *args):
    """既存のモジュールの関数を呼ぶ。そのモジュールの例外（ValueError の仲間）は !INVALID にする（日付・このモジュールの例外はそのまま）。"""
    try:
        return f(*args)
    except CATCH:
        raise
    except ValueError as e:
        raise invalid(code=getattr(e, "error_code", None))        # そのモジュールの番号をそのまま引き継ぐ


fold_width = fullwidth_ascii_to_half


def parse_opts(spec, allowed, required=()):
    """``名前=値;…``（``bizcore.parse_spec`` と同じ決まり）。"""
    return parse_spec(spec, allowed, required)


def opt_int(o, name, lo, hi, default):
    """spec の整数（``-?[0-9]+``・18 桁まで）。無ければ default。形・範囲の誤りは !INVALID@名前。"""
    return spec_int(o, name, lo, hi, default)


def opt_cols(o, name, maxn=100):
    """``1,3,5`` の列番号の並び（1〜1000・重なりなし）。無ければ None。誤りは !INVALID@名前。"""
    if name not in o:
        return None
    return parse_cols(o[name], name, maxn)


def _isdig(s):
    return len(s) > 0 and all("0" <= c <= "9" for c in s)


def strip(s):
    return s.strip(WS)


def ascii_lower(s):
    return "".join(chr(ord(c) + 32) if "A" <= c <= "Z" else c for c in s)


def fold_key(s, flags):
    """照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）。"""
    if flags & 2:
        s = fold_width(s)
    if flags & 1:
        s = strip(s)
    if flags & 4:
        s = ascii_lower(s)
    return s


def parse_cols(v, where, maxn=100):
    parts = v.split(",")
    if len(parts) > maxn:
        raise invalid(where, code=ec.BAD_COLUMN_LIST)
    out = []
    for p in parts:
        if not _isdig(p) or len(p) > 4 or p[0] == "0":
            raise invalid(where, code=ec.BAD_COLUMN_LIST)
        n = int(p)
        if n < 1 or n > MAX_COLS or n in out:
            raise invalid(where, code=ec.BAD_COLUMN_LIST)
        out.append(n)
    return out


def check_table(t):
    if len(t) > MAX_ROWS:
        raise range_error(code=ec.TOO_MANY_ROWS)


def cell(row, c):
    """1 始まりの列番号のセル。行が短ければ空。"""
    return row[c - 1] if c <= len(row) else ""


def width(t):
    return max((len(r) for r in t), default=0)


def need_col(c, ncols=None):
    if c < 1:
        raise invalid(code=ec.BAD_COLUMN_NUMBER)
    if c > MAX_COLS:
        raise range_error(code=ec.COLUMN_TOO_LARGE)
    return c


# ---------------------------------------------------------------- 10 進数（整数部 × 10^-scale の整数で持つ）
def read_number(text, mode=0):
    """数のゆれを読んで (符号つき整数, 小数点以下の桁数) にする。

    受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: `1234` `1,234`（3 桁区切りだけ）`12.50` `+5` `-5` `−5` `△5` `▲5`
    `(1,234)` `¥1,234` `1,234円` `5-`（末尾のマイナス）`-¥5`。負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。
    mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・2 小数点以下の末尾の 0 を落とす。
    """
    s = fold_width(text)
    s = s.replace("－", "-").replace("−", "-").replace("￥", "¥").replace("，", ",")
    s = strip(s)
    neg = 0
    if s.startswith("(") and s.endswith(")") and len(s) >= 2:
        neg += 1
        s = strip(s[1:-1])
    if s[:1] in ("△", "▲"):
        neg += 1
        s = strip(s[1:])
    if s[:1] in ("+", "-"):
        if s[0] == "-":
            neg += 1
        s = strip(s[1:])
    if s[:1] == "¥":
        s = strip(s[1:])
        if s[:1] in ("+", "-"):
            if s[0] == "-":
                neg += 1
            s = strip(s[1:])
    if s.endswith("円"):
        s = strip(s[:-1])
    if s.endswith("-"):
        neg += 1
        s = strip(s[:-1])
    if neg > 1 or s == "":
        raise parse_error(code=ec.NUMBER_UNREADABLE)
    if "." in s:
        ip, _, fp = s.partition(".")
        if not _isdig(fp):
            raise parse_error(code=ec.NUMBER_UNREADABLE)
    else:
        ip, fp = s, ""
    if "," in ip:
        g = ip.split(",")
        if not (1 <= len(g[0]) <= 3 and all(len(x) == 3 for x in g[1:]) and all(_isdig(x) for x in g)):
            raise parse_error(code=ec.NUMBER_UNREADABLE)
        ip = "".join(g)
    if not _isdig(ip):
        raise parse_error(code=ec.NUMBER_UNREADABLE)
    ip = ip.lstrip("0") or "0"
    if mode == 2:
        fp = fp.rstrip("0")
    elif mode == 1:
        if fp.strip("0") != "":
            raise invalid(code=ec.NOT_WHOLE_NUMBER)
        fp = ""
    if (0 if ip == "0" else len(ip)) + len(fp) > MAX_DIGITS:      # 整数部が 0 だけなら 0 桁と数える
        raise range_error(code=ec.NUMBER_TOO_LONG)
    v = int(ip + fp)
    return (-v if neg and v != 0 else v), len(fp)


def fmt_dec(v, scale):
    a = abs(v)
    s = str(a).rjust(scale + 1, "0")
    body = s if scale == 0 else s[:-scale] + "." + s[-scale:]
    return ("-" + body) if v < 0 else body


def rescale(v, s, new, mode):
    if new >= s:
        return v * 10 ** (new - s)
    return round_div(v, 10 ** (s - new), mode)


def ndigits(v):
    return len(str(abs(v)))


def dec_cmp(a, b):
    (va, sa), (vb, sb) = a, b
    s = max(sa, sb)
    x, y = va * 10 ** (s - sa), vb * 10 ** (s - sb)
    return (x > y) - (x < y)


# ---------------------------------------------------------------- 空・真偽のゆれ
BLANK_TOKENS = ("", "null", "nil", "n/a", "-", "--", "\\n")
TRUE_TOKENS = ("1", "y", "yes", "true", "t", "on", "有", "有り", "あり", "○", "〇", "◯", "◎", "はい", "要", "真")
FALSE_TOKENS = ("0", "n", "no", "false", "f", "off", "無", "無し", "なし", "×", "✕", "いいえ", "不要", "偽")


def _tok(s):
    return ascii_lower(strip(fold_width(s)))


def is_blank(text):
    return _tok(text) in BLANK_TOKENS


def parse_bool(text):
    t = _tok(text)
    if t in BLANK_TOKENS:
        return None
    if t in TRUE_TOKENS:
        return True
    if t in FALSE_TOKENS:
        return False
    raise invalid(code=ec.BAD_BOOL)


# ---------------------------------------------------------------- 長さ・文字
def _cp932_ok(c):
    from ..text.cp932 import Cp932
    return Cp932.is_cp932_char(ord(c))


def char_len(c, unit):
    if unit == 0:
        return 1
    if unit == 2:
        o = ord(c)
        return 1 if o < 0x80 else 2 if o < 0x800 else 3 if o < 0x10000 else 4
    o = ord(c)
    if not _cp932_ok(c):
        raise invalid(code=ec.CHAR_NOT_CP932)
    return 1 if (o <= 0x7F or 0xFF61 <= o <= 0xFF9F) else 2


def text_length(s, unit):
    return sum(char_len(c, unit) for c in s)


def _surrogate_free(s):
    for c in s:
        if 0xD800 <= ord(c) <= 0xDFFF:
            raise invalid(code=ec.SURROGATE_CHAR)


def sum_scaled(vals, check=True):
    """(整数, 桁数) の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
    check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE（答えだけを確かめる。途中の値は見ない）。
    check でない（等しいかを調べるだけの）ときは大きさを見ない。"""
    sc = max((s for _, s in vals), default=0)
    if sc > MAX_SCALE_SUM:
        raise range_error(code=ec.SCALE_TOO_LARGE)
    total = 0
    for v, s in vals:
        total += v * 10 ** (sc - s)
    if check and abs(total) > I63:
        raise range_error(code=ec.SUM_OUT_OF_RANGE)
    return total, sc


def _data_rows(table, header):
    check_table(table)
    return [(i, r) for i, r in enumerate(table, 1) if not (header and i == 1)]


# 変換・検査の種類の引数の仕様: I 整数（下・上・既定）・S 文字列（空を許す）・SN 文字列（空は不可）・E 候補から選ぶ
REQ = None
I = lambda lo, hi, d=None: ("int", lo, hi, d)  # noqa: E731
S = lambda d=None: ("str", d, True)            # noqa: E731
SN = lambda d=None: ("str", d, False)          # noqa: E731
E = lambda cands, d=None: ("enum", cands, d)   # noqa: E731
