"""変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（仕様は ``説明書_データ移行モジュール.md``）。

既存のモジュール（カナ・名寄せ・電話番号・和暦・日付の読み書き・CP932・検査数字）の関数を、種類の名前で呼べる。
"""

from ..dates_text import DateText
from .value import MigrateValue
from ..bizcore import invalid, range_error
from . import error_codes as ec
from ._core import (CATCH, E, I, MAX_COLS, MAX_LEN, REQ, S, SN, _isdig, _surrogate_free, ascii_lower, at, cell,
    check_table, code_of, fold_width, is_blank, lib, need_col, opt_int, parse_bool, parse_opts, strip, text_length,
    width)
from . import error_codes as ek
from ..com_error_detail import look


# 変換の種類（kind）: (引数の仕様, 読み取りの種類か, 関数)
# 引数の仕様: I(下, 上, 既定) 整数・S(既定) 文字列（空を許す）・SN(既定) 文字列（空は不可）・E([候補], 既定) 候補から選ぶ
def _lib_kana():
    from ..text.kana import Kana
    return Kana


def _lib_nayose():
    from ..nayose import Nayose
    return Nayose


def _lib_phone():
    from ..number.phone_numbers import PhoneNumbers
    return PhoneNumbers


def _parse_date(t):
    return DateText.parse_date(strip(t))


def _parse_date_iso(t):
    return _parse_date(t).isoformat()


def _k_trim(t):
    return strip(t)


def _k_hankaku(t, flags):
    return lib(_lib_kana().to_hankaku, t, flags)


def _k_zenkaku(t, flags):
    return lib(_lib_kana().to_zenkaku, t, flags)


def _k_wareki(t):
    from ..dates.wareki import Wareki
    return lib(Wareki.parse, strip(t)).isoformat()


def _k_wareki_format(t, style):
    from ..dates.wareki import Wareki, WarekiStyle
    d = _parse_date(t)
    st = [s for s in WarekiStyle if s.value == style][0]
    return lib(Wareki.format, d, st)


def _k_replace(t, a, b):
    return t.replace(a, b)


def _k_digits(t):
    return "".join(c for c in fold_width(t) if "0" <= c <= "9")


def _k_substr(t, a, n):
    return MigrateValue.substr(t, a, n)


def _k_bool(t, yes, no):
    b = parse_bool(t)
    return yes if b else no


def _k_number(t, mode):
    return MigrateValue.parse_number(t, mode)


def _k_fit(t, mx, unit, mode):
    return MigrateValue.fit_text(t, mx, ("chars", "cp932", "utf8").index(unit), ("cut", "error").index(mode))


def _k_decimal(t, p, s, m):
    return MigrateValue.fit_decimal(t, p, s, m)


def _k_phone(t):
    return lib(_lib_phone().format_phone, strip(t))


def _k_postal(t):
    return lib(_lib_phone().format_postal_code, strip(t))


def _k_cp932_safe(t):
    from ..text.cp932 import Cp932
    return lib(Cp932.to_cp932_safe, t)


def _k_code_normalize(t):
    from ..number.check_digits import CheckDigits
    return lib(CheckDigits.normalize, t)


def _nay(name):
    def f(t, *a):
        N = _lib_nayose()
        return lib(getattr(N, name), t, *a)
    return f


KINDS = {
    "copy": ([], False, lambda t: t),
    "trim": ([], False, _k_trim),
    "const": ([S(REQ)], False, lambda t, v: v),
    "default": ([S(REQ)], False, lambda t, v: v if is_blank(t) else t),
    "blank": ([], False, lambda t: "" if is_blank(t) else t),
    "upper": ([], False, lambda t: "".join(chr(ord(c) - 32) if "a" <= c <= "z" else c for c in t)),
    "lower": ([], False, ascii_lower),
    "substr": ([I(1, MAX_LEN), I(0, MAX_LEN)], False, _k_substr),
    "split": ([SN(REQ), I(1, MAX_LEN)], False, lambda t, d, i: MigrateValue.split_part(t, d, i)),
    "pad": ([I(0, MAX_LEN), S("0"), E(["L", "R"], "L")], False,
            lambda t, w, fch, side: MigrateValue.pad(t, w, fch, 0 if side == "L" else 1)),
    "replace": ([SN(REQ), S(REQ)], False, _k_replace),
    "digits": ([], False, _k_digits),
    "fit": ([I(1, MAX_LEN), E(["chars", "cp932", "utf8"], "chars"), E(["cut", "error"], "cut")], False, _k_fit),
    "bool": ([S("true"), S("false")], True, _k_bool),
    "number": ([I(0, 2, 0)], True, _k_number),
    "scale": ([I(0, 18), I(0, 3, 1)], True, lambda t, s, m: MigrateValue.set_scale(t, s, m)),
    "decimal": ([I(1, 38), I(0, 38), I(0, 3, 1)], True, _k_decimal),
    "int": ([E(["8", "16", "32", "64"], "64"), E(["0", "1"], "1")], True,
            lambda t, b, sg: MigrateValue.fit_int(t, int(b), sg == "1")),
    "date": ([], True, lambda t: _parse_date_iso(t)),
    "wareki": ([], True, _k_wareki),
    "date_format": ([SN(REQ)], True, lambda t, p: DateText.format_date(_parse_date(t), p)),
    "year_month": ([], True, lambda t: DateText.parse_year_month(strip(t))),
    "wareki_format": ([I(0, 3, 0)], True, _k_wareki_format),
    "hankaku": ([I(0, 15, 15)], False, _k_hankaku),
    "zenkaku": ([I(0, 15, 15)], False, _k_zenkaku),
    "hira2kata": ([], False, lambda t: lib(_lib_kana().hiragana_to_katakana, t)),
    "kata2hira": ([], False, lambda t: lib(_lib_kana().katakana_to_hiragana, t)),
    "nayose_text": ([I(0, 255, 63)], False, _nay("normalize_text")),
    "nayose_company": ([I(0, 255, 63), I(0, 2, 0)], False, _nay("normalize_company")),
    "nayose_person": ([I(0, 255, 63)], False, _nay("normalize_person")),
    "nayose_kana": ([I(0, 255, 63)], False, _nay("normalize_kana")),
    "nayose_address": ([I(0, 255, 63)], False, _nay("normalize_address")),
    "kanji": ([], False, _nay("standard_kanji")),
    "phone": ([], True, _k_phone),
    "postal": ([], True, _k_postal),
    "cp932_safe": ([], False, _k_cp932_safe),
    "code_normalize": ([], False, _k_code_normalize),
    "concat": ([S("")], False, None),       # 複数の元の列をつなぐ（apply だけ）
}


def norm_params(kind, params):
    """引数の並びを検査して、既定値を補った型つきの並びにする。誤りは !INVALID。"""
    if kind not in KINDS:
        raise invalid(code=ec.BAD_PARAM)
    spec = KINDS[kind][0]
    if len(params) > len(spec):
        raise invalid(code=ec.BAD_PARAM)
    out = []
    for i, sp in enumerate(spec):
        if i < len(params):
            p = params[i]
            if sp[0] == "int":
                if not _isdig(p) or len(p) > 9 or not sp[1] <= int(p) <= sp[2]:
                    raise invalid(code=ec.BAD_PARAM)
                out.append(int(p))
            elif sp[0] == "enum":
                if p not in sp[1]:
                    raise invalid(code=ec.BAD_PARAM)
                out.append(p)
            else:
                if p == "" and not sp[2]:
                    raise invalid(code=ec.BAD_PARAM)
                out.append(p)
        else:
            if sp[0] == "int":
                d = sp[3]
            elif sp[0] == "enum":
                d = sp[2]
            else:
                d = sp[1]
            if d is None:
                raise invalid(code=ec.BAD_PARAM)
            out.append(d)
    if kind == "decimal" and out[1] > out[0]:
        raise invalid(code=ec.BAD_PARAM)
    return out


def convert_value(text, kind, params):
    p = norm_params(kind, params)
    spec_fn = KINDS[kind][2]
    if spec_fn is None:
        raise invalid(code=ec.CONCAT_NEEDS_TABLE)
    if KINDS[kind][1] and is_blank(text):
        return ""
    _surrogate_free(text)
    return spec_fn(text, *p)


# ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
def prep_defs(defs, ncols):
    if len(defs) > MAX_COLS:
        raise range_error(code=ec.TOO_MANY_RULES)
    if not defs:
        raise invalid("defs:0", code=ec.EMPTY_DEFS)
    rules = []
    for i, r in enumerate(defs, 1):
        w = "defs:%d" % i
        if len(r) < 3:
            raise invalid(w, code=ec.BAD_DEF_ROW)
        name, src, kind = r[0], r[1], r[2]
        if kind not in KINDS:
            raise invalid(w, code=ec.BAD_DEF_ROW)
        srcs = []
        if src == "0":
            if kind != "const":
                raise invalid(w, code=ec.BAD_DEF_ROW)
        else:
            parts = src.split("+")
            if len(parts) > 1 and kind != "concat":
                raise invalid(w, code=ec.BAD_DEF_ROW)
            for p in parts:
                if not _isdig(p) or len(p) > 4 or p[0] == "0" or int(p) > MAX_COLS:
                    raise invalid(w, code=ec.BAD_DEF_SOURCE)
                if ncols and int(p) > ncols:
                    raise invalid(w, code=ec.BAD_DEF_SOURCE)
                srcs.append(int(p))
            if len(parts) > MAX_LEN:
                raise invalid(w, code=ec.BAD_DEF_SOURCE)
        try:
            params = norm_params(kind, r[3:])
        except CATCH as e:
            raise invalid(w, code=getattr(e, "error_code", None))       # 引数の誤りの番号を引き継ぐ
        rules.append((name, srcs, kind, params))
    return rules


def _apply_rule(row, rule):
    name, srcs, kind, params = rule
    if kind == "concat":
        for c in srcs:
            _surrogate_free(cell(row, c))
        return params[0].join(cell(row, c) for c in srcs)
    text = cell(row, srcs[0]) if srcs else ""
    spec = KINDS[kind]
    if spec[1] and is_blank(text):
        return ""
    _surrogate_free(text)
    return spec[2](text, *params)


def _convert_table(table, rules, header, on_error, errs):
    check_table(table)
    out = []
    if header and table:
        out.append([r[0] for r in rules])
    for ri, row in enumerate(table, 1):
        if header and ri == 1:
            continue
        new = []
        for k, rule in enumerate(rules, 1):
            try:
                new.append(_apply_rule(row, rule))
            except CATCH as e:
                if errs is not None:
                    src = cell(row, rule[1][0]) if rule[1] else ""
                    errs.append([str(ri), str(k), rule[0], code_of(e), src])
                if errs is None and on_error == 0:
                    raise at(e, "%d:%d" % (ri, k))
                if on_error == 2 and rule[1]:
                    new.append(cell(row, rule[1][0]))
                else:
                    new.append("")
        out.append(new)
    return out


def _conv_opts(options):
    o = parse_opts(options, ("header", "on_error"))
    return opt_int(o, "header", 0, 1, 0), opt_int(o, "on_error", 0, 2, 0)


# ---- 桁あふれ・文字数あふれの検出
LIMIT_KINDS = {"chars": 1, "cp932": 1, "utf8": 1, "decimal": 2, "int": 2}


def _prep_limits(limits):
    if len(limits) > MAX_COLS:
        raise range_error(code=ec.TOO_MANY_RULES)
    out = []
    for i, r in enumerate(limits, 1):
        w = "limits:%d" % i
        if len(r) < 3 or not _isdig(r[0]) or len(r[0]) > 4 or r[0][0] == "0" or int(r[0]) > MAX_COLS:
            raise invalid(w, code=ec.BAD_LIMIT_ROW)
        k = r[1]
        if k not in LIMIT_KINDS or len(r) != 2 + LIMIT_KINDS[k] or not all(_isdig(x) and len(x) <= 9 for x in r[2:]):
            raise invalid(w, code=ec.BAD_LIMIT_ROW)
        a = [int(x) for x in r[2:]]
        if k in ("chars", "cp932", "utf8") and not 1 <= a[0] <= MAX_LEN:
            raise invalid(w, code=ec.BAD_LIMIT_ROW)
        if k == "decimal" and not (1 <= a[0] <= 38 and 0 <= a[1] <= a[0]):
            raise invalid(w, code=ec.BAD_LIMIT_ROW)
        if k == "int" and not (a[0] in (8, 16, 32, 64) and a[1] in (0, 1)):
            raise invalid(w, code=ec.BAD_LIMIT_ROW)
        out.append((int(r[0]), k, a))
    return out


class MigrateConvert:
    """変換の種類・定義の表による値・列・表の一括変換（関数 id ``migrate.convert.*``）。"""

    @staticmethod
    @look(ek.LOOK_CONVERT_VALUE)
    def value(text, kind, params):
        """値を 1 つ、名前で選んだ変換にかける"""
        return convert_value(text, kind, params)

    @staticmethod
    def kinds():
        """変換の種類の一覧"""
        return sorted(KINDS)

    @staticmethod
    @look(ek.LOOK_CONVERT_APPLY)
    def apply(table, defs, options):
        """表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する"""
        header, on_error = _conv_opts(options)
        rules = prep_defs(defs, width(table))
        return _convert_table(table, rules, header, on_error, None)

    @staticmethod
    @look(ek.LOOK_CONVERT_CHECK_DEFS)
    def check_defs(defs, ncols):
        """変換の定義の誤りを調べる"""
        if ncols < 0:
            raise invalid(code=ec.BAD_ARGUMENT)
        return len(prep_defs(defs, ncols))

    @staticmethod
    @look(ek.LOOK_CONVERT_ERRORS)
    def errors(table, defs, options):
        """変換で誤りになったセルの一覧（移行の報告書の材料）"""
        header, _ = _conv_opts(options)
        rules = prep_defs(defs, width(table))
        errs = []
        _convert_table(table, rules, header, 1, errs)
        return errs

    @staticmethod
    @look(ek.LOOK_CONVERT_APPLY_COLUMN)
    def apply_column(table, col, kind, params, options):
        """表の 1 列だけを変換する"""
        header, on_error = _conv_opts(options)
        need_col(col)
        norm_params(kind, params)
        if KINDS[kind][2] is None:
            raise invalid(code=ec.CONCAT_NEEDS_TABLE)
        check_table(table)
        out = []
        for ri, row in enumerate(table, 1):
            row = list(row)
            if not (header and ri == 1):
                text = cell(row, col)
                try:
                    v = convert_value(text, kind, params)
                except CATCH as e:
                    if on_error == 0:
                        raise at(e, "%d:%d" % (ri, col))
                    v = text if on_error == 2 else ""
                if col > len(row):
                    row += [""] * (col - len(row))
                row[col - 1] = v
            out.append(row)
        return out

    @staticmethod
    @look(ek.LOOK_CONVERT_FIND_OVERFLOW)
    def find_overflow(table, limits, options):
        """桁あふれ・文字数あふれのセルを探す"""
        o = parse_opts(options, ("header",))
        header = opt_int(o, "header", 0, 1, 0)
        lim = _prep_limits(limits)
        check_table(table)
        out = []
        for ri, row in enumerate(table, 1):
            if header and ri == 1:
                continue
            for col, k, a in lim:
                t = cell(row, col)
                if is_blank(t) and k in ("decimal", "int"):
                    continue
                if t == "" and k in ("chars", "cp932", "utf8"):
                    continue
                if k in ("chars", "cp932", "utf8"):
                    unit = ("chars", "cp932", "utf8").index(k)
                    try:
                        n = text_length(t, unit)
                    except CATCH:
                        out.append([str(ri), str(col), k, "-", str(a[0])])
                        continue
                    if n > a[0]:
                        out.append([str(ri), str(col), k, str(n), str(a[0])])
                elif k == "decimal":
                    try:
                        MigrateValue.fit_decimal(t, a[0], a[1], 0)     # 小数点以下は切り捨てて入るか（整数部の桁あふれ・読めない値を見る）
                    except CATCH:
                        out.append([str(ri), str(col), k, t, "%d,%d" % (a[0], a[1])])
                else:
                    try:
                        MigrateValue.fit_int(t, a[0], a[1] == 1)
                    except CATCH:
                        out.append([str(ri), str(col), k, t, ("s" if a[1] else "u") + str(a[0])])
        return out
