"""表の検査: 規則による誤りの一覧と集計、キーの重複、参照先の有無、行の中の列の間、合計と明細（仕様は ``説明書_入力の検査モジュール.md``）。"""

from ..bizcore import invalid, range_error, shape_error
from . import error_codes as ec
from ..migrate._core import (CATCH, MAX_COLS, _data_rows, _isdig, cell, check_table, dec_cmp, fmt_dec, fold_key,
    is_blank, opt_int, parse_opts, read_number, strip, sum_scaled)
from .rules import (REASONS, RULES, _date_iso, _run_rule, prep_rules)
from . import error_codes as ek
from ..com_error_detail import look


def _opts_check(options):
    o = parse_opts(options, ("header", "trim", "nulls", "all", "max_errors"))
    return (opt_int(o, "header", 0, 1, 0), opt_int(o, "trim", 0, 1, 0), opt_int(o, "nulls", 0, 1, 0),
            opt_int(o, "all", 0, 1, 0), opt_int(o, "max_errors", 1, 10000000, 1000000))


def _key_cols(cols):
    if not cols or len(cols) > 20:
        raise invalid(code=ec.BAD_KEY_COLUMNS)
    out = []
    for c in cols:
        if not _isdig(c) or len(c) > 4 or c[0] == "0" or int(c) > MAX_COLS or int(c) in out:
            raise invalid(code=ec.BAD_KEY_COLUMNS)
        out.append(int(c))
    return out


# ---- 行の間の検査
ROW_KINDS = ("le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany")


def _prep_row_rules(rr):
    if len(rr) > 10000:
        raise range_error(code=ec.TOO_MANY_RULES)
    out = []

    def col(x, w):
        if not _isdig(x) or len(x) > 4 or x[0] == "0" or int(x) > MAX_COLS:
            raise invalid(w, code=ec.BAD_RULE_ROW)
        return int(x)

    for i, r in enumerate(rr, 1):
        w = "rules:%d" % i
        if not r or r[0] not in ROW_KINDS:
            raise invalid(w, code=ec.BAD_RULE_ROW)
        k = r[0]
        if k in ("le", "lt", "eq", "ne"):
            if len(r) not in (3, 4) or (len(r) == 4 and r[3] not in ("n", "d", "s")):
                raise invalid(w, code=ec.BAD_RULE_ROW)
            out.append((k, [col(r[1], w), col(r[2], w)], r[3] if len(r) == 4 else "n"))
        elif k == "sumeq":
            if len(r) < 3:
                raise invalid(w, code=ec.BAD_RULE_ROW)
            out.append((k, [col(x, w) for x in r[1:]], None))
        elif k == "prodeq":
            if len(r) != 4:
                raise invalid(w, code=ec.BAD_RULE_ROW)
            out.append((k, [col(x, w) for x in r[1:]], None))
        elif k == "reqif":
            if len(r) != 4:
                raise invalid(w, code=ec.BAD_RULE_ROW)
            out.append((k, [col(r[1], w), col(r[3], w)], r[2]))
        else:
            if len(r) < 3:
                raise invalid(w, code=ec.BAD_RULE_ROW)
            out.append((k, [col(x, w) for x in r[1:]], None))
    return out


def _read_cmp(v, t):
    """比べるための値にする。n 数・d 日付・s 文字列。読めなければ None。"""
    if t == "n":
        try:
            return read_number(v, 0)
        except CATCH:
            return None
    if t == "d":
        return _date_iso(v)
    return v


def _cmp(a, b, t):
    if t == "n":
        return dec_cmp(a, b)
    return (a > b) - (a < b)


class TableCheck:
    """表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id ``validate.table.*``）。"""

    @staticmethod
    @look(ek.LOOK_TABLE_CHECK)
    def check(table, rules, options):
        """表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す"""
        header, trim, nulls, allf, maxe = _opts_check(options)
        cols = prep_rules(rules)
        check_table(table)
        out = []
        for ri, row in enumerate(table, 1):
            if header and ri == 1:
                continue
            for col in sorted(cols):
                raw = cell(row, col)
                v = strip(raw) if trim else raw
                blank = is_blank(v) if nulls else strip(v) == ""
                for kind, p in cols[col]:
                    code = RULES[kind][1]
                    if kind == "required":
                        bad = blank
                    elif blank:
                        continue
                    else:
                        try:
                            bad = not _run_rule(kind, v, p)
                        except CATCH:
                            bad = True
                    if bad:
                        out.append([str(ri), str(col), str(code), REASONS[code], raw])
                        if len(out) >= maxe:
                            return out
                        if not allf:
                            break
                        if kind == "required":
                            break
        return out

    @staticmethod
    @look(ek.LOOK_TABLE_SUMMARY)
    def summary(errors):
        """誤りの一覧を理由ごとに数える"""
        cnt = {}
        for r in errors:
            if len(r) != 5:
                raise shape_error()          # 誤りの一覧は 行|列|番号|理由|値 の 5 列（boundary-rules §2.1）
        for r in errors:
            if not _isdig(r[2]):
                raise invalid(code=ec.BAD_ERROR_LIST)
            cnt[int(r[2])] = cnt.get(int(r[2]), 0) + 1
        return [[str(k), REASONS.get(k, ""), str(cnt[k])] for k in sorted(cnt)]

    @staticmethod
    @look(ek.LOOK_TABLE_FIND_DUPLICATES)
    def find_duplicates(table, keys, options):
        """キーの重複を見つける"""
        o = parse_opts(options, ("header", "fold", "skip_blank"))
        header, fold, skip = opt_int(o, "header", 0, 1, 0), opt_int(o, "fold", 0, 7, 0), opt_int(o, "skip_blank", 0, 1, 0)
        kc = _key_cols(keys)
        seen, out = {}, []
        for ri, row in _data_rows(table, header):
            cs = [cell(row, c) for c in kc]
            if skip and all(strip(x) == "" for x in cs):
                continue
            k = tuple(fold_key(x, fold) for x in cs)
            if k in seen:
                out.append([str(ri), str(seen[k])] + cs)
            else:
                seen[k] = ri
        return out

    @staticmethod
    @look(ek.LOOK_TABLE_CHECK_REF)
    def check_ref(table, cols, ref, refcols, options):
        """コードが別の表にあるか調べる（参照の検査）"""
        o = parse_opts(options, ("header", "ref_header", "fold", "skip_blank"))
        header, rheader = opt_int(o, "header", 0, 1, 0), opt_int(o, "ref_header", 0, 1, 0)
        fold, skip = opt_int(o, "fold", 0, 7, 0), opt_int(o, "skip_blank", 0, 1, 1)
        kc, rc = _key_cols(cols), _key_cols(refcols)
        if len(kc) != len(rc):
            raise invalid(code=ec.KEY_COLUMN_COUNT_MISMATCH)
        keys = {tuple(fold_key(cell(r, c), fold) for c in rc) for _, r in _data_rows(ref, rheader)}
        out = []
        for ri, row in _data_rows(table, header):
            cs = [cell(row, c) for c in kc]
            if skip and all(strip(x) == "" for x in cs):
                continue
            if tuple(fold_key(x, fold) for x in cs) not in keys:
                out.append([str(ri), "+".join(str(c) for c in kc), "191", REASONS[191], ",".join(cs)])
        return out

    @staticmethod
    @look(ek.LOOK_TABLE_CHECK_ROWS)
    def check_rows(table, rr, options):
        """行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）"""
        o = parse_opts(options, ("header", "trim"))
        header, trim = opt_int(o, "header", 0, 1, 0), opt_int(o, "trim", 0, 1, 0)
        rules = _prep_row_rules(rr)
        out = []
        for ri, row in _data_rows(table, header):
            def g(c):
                v = cell(row, c)
                return strip(v) if trim else v

            for k, cols, extra in rules:
                vals = [g(c) for c in cols]

                def err(code):
                    out.append([str(ri), "+".join(str(c) for c in cols), str(code), REASONS[code], ",".join(vals)])

                if k in ("le", "lt", "eq", "ne"):
                    a, b = vals
                    if strip(a) == "" or strip(b) == "":
                        continue
                    x, y = _read_cmp(a, extra), _read_cmp(b, extra)
                    if x is None or y is None:
                        err(185)
                        continue
                    c = _cmp(x, y, extra)
                    bad = {"le": c > 0, "lt": c >= 0, "eq": c != 0, "ne": c == 0}[k]
                    if bad:
                        err({"le": 181, "lt": 182, "eq": 183, "ne": 184}[k])
                elif k == "sumeq":
                    if strip(vals[0]) == "":
                        continue
                    try:
                        tot = read_number(vals[0], 0)
                        parts = [read_number(v, 0) for v in vals[1:] if strip(v) != ""]
                    except CATCH:
                        err(185)
                        continue
                    s, sc = sum_scaled(parts + [(0, 0)], check=False)
                    if dec_cmp(tot, (s, sc)) != 0:
                        err(186)
                elif k == "prodeq":
                    if any(strip(v) == "" for v in vals):
                        continue
                    try:
                        tot, a, b = (read_number(v, 0) for v in vals)
                    except CATCH:
                        err(185)
                        continue
                    if dec_cmp(tot, (a[0] * b[0], a[1] + b[1])) != 0:
                        err(187)
                elif k == "reqif":
                    if vals[0] == extra and strip(vals[1]) == "":
                        err(188)
                else:
                    if all(strip(v) == "" for v in vals):
                        err(189)
        return out

    @staticmethod
    @look(ek.LOOK_TABLE_CHECK_SUM)
    def check_sum(detail, totals, spec):
        """合計が明細の和と合うか調べる"""
        o = parse_opts(spec, ("key", "value", "tkey", "tvalue", "header", "total_header", "trim"),
                       required=("key", "value", "tkey", "tvalue"))
        cs = []
        for name in ("key", "value", "tkey", "tvalue"):
            v = o[name]
            if not _isdig(v) or len(v) > 4 or v[0] == "0" or int(v) > MAX_COLS:
                raise invalid(name, code=ec.BAD_SUM_COLUMN)
            cs.append(int(v))
        kcol, vcol, tkcol, tvcol = cs
        h, th, trim = opt_int(o, "header", 0, 1, 0), opt_int(o, "total_header", 0, 1, 0), opt_int(o, "trim", 0, 1, 0)

        def key(r, c):
            v = cell(r, c)
            return strip(v) if trim else v

        sums, bad_rows = {}, []
        for ri, r in _data_rows(detail, h):
            k = key(r, kcol)
            v = cell(r, vcol)
            if strip(v) == "":
                sums.setdefault(k, [])
                continue
            try:
                sums.setdefault(k, []).append(read_number(v, 0))
            except CATCH:
                sums.setdefault(k, [])
                bad_rows.append(ri)
        out203 = [[str(ri), str(vcol), "203", REASONS[203], cell(detail[ri - 1], vcol)] for ri in bad_rows]
        tkeys, e201, t203 = set(), [], []
        for ri, r in _data_rows(totals, th):
            k = key(r, tkcol)
            tkeys.add(k)
            tv = cell(r, tvcol)
            if strip(tv) == "":
                continue
            try:
                t = read_number(tv, 0)
            except CATCH:
                t203.append([str(ri), str(tvcol), "203", REASONS[203], tv])
                continue
            s, sc = sum_scaled(sums.get(k, []) + [(0, 0)], check=False)
            if dec_cmp(t, (s, sc)) != 0:
                e201.append([str(ri), str(tvcol), "201", REASONS[201], "%s/%s" % (tv, fmt_dec(s, sc))])
        e202 = [[str(ri), str(kcol), "202", REASONS[202], cell(r, kcol)]
                for ri, r in _data_rows(detail, h) if key(r, kcol) not in tkeys]
        return e201 + e202 + out203 + t203
