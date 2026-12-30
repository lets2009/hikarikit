"""検査の種類（規則）の一覧と、理由の番号・日本語、値 1 つの検査（仕様は ``説明書_入力の検査モジュール.md``）。"""

from ..dates_text import DateText
from .. import com_error_codes as com
from ..bizcore import invalid, range_error
from . import error_codes as ec
from ..migrate._core import (CATCH, I, MAX_COLS, MAX_LEN, SN, _isdig, dec_cmp, parse_bool, read_number, strip,
    text_length)
from .value import (ValueCheck, _date_parts, _mask_parse)
from . import error_codes as ek
from ..com_error_detail import look


# ---------------------------------------------------------------- 理由の番号
REASONS = {
    101: "必須項目が空です",
    111: "整数ではありません",
    112: "小数の形（桁数・小数点以下の桁数）が違います",
    113: "日付として読めません",
    114: "時刻として読めません",
    115: "年月として読めません",
    116: "真偽の値として読めません",
    117: "郵便番号の形ではありません",
    118: "電話番号として読めません",
    119: "メールアドレスの形ではありません",
    120: "使えない文字が含まれています",
    121: "CP932 で表せない文字が含まれています",
    131: "個人番号として正しくありません",
    132: "法人番号として正しくありません",
    133: "適格請求書発行事業者の登録番号として正しくありません",
    134: "GTIN（JAN）として正しくありません",
    135: "検査数字（Luhn）が合いません",
    141: "長すぎます",
    142: "短すぎます",
    143: "長さが決まりと違います",
    151: "最小値より小さいです",
    152: "最大値より大きいです",
    153: "日付が早すぎます",
    154: "日付が遅すぎます",
    161: "形式（マスク）に合いません",
    162: "先頭が決まりと違います",
    163: "末尾が決まりと違います",
    171: "選べる値にありません",
    172: "使えない値です",
    181: "前の列が後の列より大きいです",
    182: "前の列が後の列以上です",
    183: "2 つの列が同じではありません",
    184: "2 つの列が同じです",
    185: "値を比べられません",
    186: "合計が各列の和と合いません",
    187: "合計が積と合いません",
    188: "条件の列が決まった値のとき、必須の列が空です",
    189: "どの列も空です（どれか 1 つは必要）",
    191: "参照先にありません",
    201: "合計が明細の和と合いません",
    202: "明細に対応する合計がありません",
    203: "金額として読めません",
}


# ---------------------------------------------------------------- 検査の種類（規則）
def _lib_cd():
    from ..number.check_digits import CheckDigits
    return CheckDigits


def _lib_phone():
    from ..number.phone_numbers import PhoneNumbers
    return PhoneNumbers


def _len_of(v, unit):
    try:
        return text_length(v, unit)
    except CATCH:
        return None


def _date_iso(v):
    try:
        return DateText.parse_date(strip(v)).isoformat()
    except CATCH:
        return None


def _bool_ok(v):
    try:
        return parse_bool(v) is not None
    except CATCH:
        return False


REQ = None


# 種類 -> (引数の仕様, 理由の番号, 検査 f(値, 引数…) -> 真なら合格)。in / notin は引数が 1 個以上の可変長。
RULES = {
    "required": ([], 101, None),
    "int": ([], 111, lambda v: ValueCheck.is_integer(v)),
    "decimal": ([I(1, 38), I(0, 38)], 112, lambda v, p, s: ValueCheck.is_decimal(v, p, s)),
    "date": ([I(0, 2, 0)], 113, lambda v, m: ValueCheck.is_date(v, m)),
    "time": ([I(0, 2, 0)], 114, lambda v, m: ValueCheck.is_time(v, m)),
    "yearmonth": ([], 115, lambda v: ValueCheck.is_year_month(v)),
    "bool": ([], 116, _bool_ok),
    "postal": ([I(0, 1, 0)], 117, lambda v, m: ValueCheck.is_postal(v, m)),
    "phone": ([], 118, lambda v: _lib_phone().is_valid_phone(v)),
    "email": ([I(0, 1, 0)], 119, lambda v, m: ValueCheck.is_email(v, m)),
    "charset": ([I(1, 2047)], 120, lambda v, c: ValueCheck.is_charset(v, c)),
    "cp932": ([], 121, lambda v: _len_of(v, 1) is not None),
    "mynumber": ([], 131, lambda v: _lib_cd().is_valid_my_number(v)),
    "corpno": ([], 132, lambda v: _lib_cd().is_valid_corporate_number(v)),
    "invoice": ([], 133, lambda v: _lib_cd().is_valid_invoice_number(v)),
    "gtin": ([], 134, lambda v: _lib_cd().is_valid_gtin(v)),
    "luhn": ([], 135, lambda v: _lib_cd().is_valid_luhn(v)),
    "maxlen": ([I(0, MAX_LEN), I(0, 2, 0)], 141,
               lambda v, n, u: (_len_of(v, u) is not None and _len_of(v, u) <= n)),
    "minlen": ([I(0, MAX_LEN), I(0, 2, 0)], 142,
               lambda v, n, u: (_len_of(v, u) is not None and _len_of(v, u) >= n)),
    "len": ([I(0, MAX_LEN), I(0, 2, 0)], 143, lambda v, n, u: _len_of(v, u) == n),
    "min": (["dec"], 151, lambda v, b: _num_cmp(v, b) in (0, 1)),
    "max": (["dec"], 152, lambda v, b: _num_cmp(v, b) in (-1, 0)),
    "datemin": (["date"], 153, lambda v, b: _date_iso(v) is not None and _date_iso(v) >= b),
    "datemax": (["date"], 154, lambda v, b: _date_iso(v) is not None and _date_iso(v) <= b),
    "mask": (["mask"], 161, lambda v, m: ValueCheck.matches_mask(v, m)),
    "prefix": ([SN(REQ)], 162, lambda v, p: v.startswith(p)),
    "suffix": ([SN(REQ)], 163, lambda v, p: v.endswith(p)),
    "in": (["list"], 171, lambda v, *xs: v in xs),
    "notin": (["list"], 172, lambda v, *xs: v not in xs),
}


def _num_cmp(v, bound):
    try:
        return dec_cmp(read_number(v, 0), bound)
    except CATCH:
        return None


def norm_rule_params(kind, params):
    if kind not in RULES:
        raise invalid(code=ec.UNKNOWN_RULE)
    spec = RULES[kind][0]
    if spec == ["list"]:
        if not params:
            raise invalid(code=ec.BAD_RULE_PARAM)
        return list(params)
    if len(params) > len(spec):
        raise invalid(code=ec.BAD_RULE_PARAM)
    out = []
    for i, sp in enumerate(spec):
        if i >= len(params):
            if isinstance(sp, tuple) and sp[0] == "int" and sp[3] is not None:
                out.append(sp[3])
                continue
            raise invalid(code=ec.BAD_RULE_PARAM)
        p = params[i]
        if sp == "dec":
            out.append(read_number(p, 0))
        elif sp == "date":
            if not _date_parts(p, "-"):
                raise invalid(code=ec.BAD_RULE_PARAM)
            out.append(p)
        elif sp == "mask":
            _mask_parse(p)
            if p == "":
                raise invalid(code=ec.BAD_MASK)
            out.append(p)
        elif sp[0] == "int":
            if not _isdig(p) or len(p) > 9 or not sp[1] <= int(p) <= sp[2]:
                raise invalid(code=ec.BAD_RULE_PARAM)
            out.append(int(p))
        else:
            if p == "" and not sp[2]:
                raise invalid(code=ec.BAD_RULE_PARAM)
            out.append(p)
    if kind == "decimal" and out[1] > out[0]:
        raise invalid(code=ec.BAD_RULE_PARAM)
    return out


def _run_rule(kind, v, p):
    return RULES[kind][2](v, *p)


def prep_rules(rules):
    if len(rules) > 10000:
        raise range_error(code=ec.TOO_MANY_RULES)
    cols = {}
    for i, r in enumerate(rules, 1):
        w = "rules:%d" % i
        if len(r) < 2 or not _isdig(r[0]) or len(r[0]) > 4 or r[0][0] == "0" or int(r[0]) > MAX_COLS:
            raise invalid(w, code=ec.BAD_RULE_ROW)
        try:
            p = norm_rule_params(r[1], r[2:])
        except CATCH as e:
            # !INVALID の誤りは番号を引き継ぐ。!RANGE・!PARSE（数の読み取り）は種類が変わるので、この行の番号にする
            raise invalid(w, code=e.error_code if e.kind.value == "INVALID" else ec.BAD_RULE_ROW)
        cols.setdefault(int(r[0]), []).append((r[1], p))
    return cols


class RuleCheck:
    """検査の種類（規則）による値の検査と、検査の定義の確認（関数 id ``validate.rule.*``）。"""

    @staticmethod
    def reasons():
        """理由の番号と日本語の一覧"""
        return [[str(k), REASONS[k]] for k in sorted(REASONS)]

    @staticmethod
    @look(ek.LOOK_RULE_CHECK_VALUE)
    def check_value(text, kind, params):
        """値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）"""
        p = norm_rule_params(kind, params)
        if kind == "required":
            return 101 if strip(text) == "" else 0
        if strip(text) == "":
            return 0
        try:
            ok = _run_rule(kind, text, p)
        except CATCH:
            ok = False
        return 0 if ok else RULES[kind][1]

    @staticmethod
    @look(ek.LOOK_RULE_CHECK_RULES)
    def check_rules(rules):
        """検査の定義の誤りを調べる"""
        prep_rules(rules)
        return len(rules)
