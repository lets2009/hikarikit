"""移行の照合: 列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ（仕様は ``説明書_データ移行モジュール.md``）。"""

import hashlib

from ..bizcore import invalid, range_error, shape_error
from ..migrate import error_codes as mec
from . import error_codes as ec
from ..migrate._core import (CATCH, MAX_COLS, MAX_LEN, MAX_SCALE_SUM, _data_rows, _isdig, _surrogate_free, at, cell,
    dec_cmp, fmt_dec, need_col, opt_cols, opt_int, parse_opts, read_number, strip, sum_scaled, width)
from . import error_codes as ek
from ..com_error_detail import look


# ================================================================ reconcile_totals（移行の照合）
def sha256(b):
    return hashlib.sha256(b).digest()


def enc(c):
    b = c.encode("utf-8")
    return str(len(b)).encode() + b":" + b


def cell_digest(c):
    """列のセル 1 つのダイジェスト（32 バイト）。"""
    return sha256(b"C" + enc(c))


def row_digest(cells):
    return sha256(b"R" + str(len(cells)).encode() + b";" + b"".join(enc(c) for c in cells))


def set_hash(digests):
    """順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする。"""
    t = 0
    for d in digests:
        t = (t + int.from_bytes(d[:16], "big")) & ((1 << 128) - 1)
    return "%032x" % t


def ordered_hash(digests):
    """順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする。"""
    h = hashlib.sha256()
    for d in digests:
        h.update(d)
    return h.digest()[:16].hex()


def _norm_cell(c, trim, num):
    if trim:
        c = strip(c)
    if num:
        if strip(c) == "":
            return ""
        v, s = read_number(c, 2)
        return fmt_dec(v, s)
    return c


def _colnorm(rows, col, trim, num):
    out = []
    for i, r in rows:
        try:
            out.append(_norm_cell(cell(r, col), trim, num))
        except CATCH as e:
            raise at(e, "%d" % i)
    return out


def _col_opts(options):
    o = parse_opts(options, ("header", "trim", "num"))
    return opt_int(o, "header", 0, 1, 0), opt_int(o, "trim", 0, 1, 0), opt_int(o, "num", 0, 1, 0)


def _row_opts(options, allowed=("header", "trim", "num", "cols")):
    o = parse_opts(options, allowed)
    return (opt_int(o, "header", 0, 1, 0), opt_int(o, "trim", 0, 1, 0),
            opt_cols(o, "num", maxn=MAX_COLS) or [], opt_cols(o, "cols", maxn=MAX_COLS))


def _row_cells(row, cols, ncols_all, trim, num, ri):
    """選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か。"""
    cs = cols if cols is not None else list(range(1, ncols_all + 1))
    out = []
    for p, c in enumerate(cs, 1):
        try:
            out.append(_norm_cell(cell(row, c), trim, p in num))
        except CATCH as e:
            raise at(e, "%d:%d" % (ri, c))
    return out


def _digests(table, h, t, num, cols):
    rows = _data_rows(table, h)
    w = width(table)
    return [row_digest(_row_cells(r, cols, w, t, num, i)) for i, r in rows]


def _read_col_nums(rows, col, blank_mode):
    vals = []
    for i, r in rows:
        c = cell(r, col)
        if strip(c) == "":
            if blank_mode == 1:
                raise invalid("%d" % i, code=ec.BLANK_NUMBER)
            continue
        try:
            vals.append(read_number(c, 0))
        except CATCH as e:
            raise at(e, "%d" % i)
    return vals


CT_KINDS = ("sum", "hash", "ordhash", "nonblank", "blank", "distinct")


def _parse_ct_spec(spec):
    o = parse_opts(spec, ("cols", "table"))
    items = []
    if "cols" in o:
        parts = o["cols"].split(",")
        if len(parts) > MAX_COLS:
            raise invalid("cols", code=ec.BAD_CONTROL_SPEC)
        for p in parts:
            c, _, k = p.partition(":")
            if not _isdig(c) or len(c) > 4 or c[0] == "0" or int(c) > MAX_COLS or k not in CT_KINDS:
                raise invalid("cols", code=ec.BAD_CONTROL_SPEC)
            items.append((int(c), k))
    tk = o.get("table")
    if tk is not None and tk not in ("hash", "ordhash"):
        raise invalid("table", code=ec.BAD_CONTROL_SPEC)
    return items, tk


def _tot_key(r):
    return (int(r[0]) if _isdig(r[0]) else 0, r[1])


class Totals:
    """移行の前後の照合: ハッシュ・合計・コントロールトータル・突き合わせ（関数 id ``reconcile_totals.total.*``）。"""

    @staticmethod
    def sha256_hex(t):
        """SHA-256 を 16 進で出す（UTF-8）"""
        _surrogate_free(t)
        return sha256(t.encode("utf-8")).hex()

    @staticmethod
    @look(ek.LOOK_TOTAL_COLUMN_HASH)
    def column_hash(table, col, options):
        """列のハッシュ（行の順によらない）"""
        need_col(col)
        h, t, n = _col_opts(options)
        vals = _colnorm(_data_rows(table, h), col, t, n)
        return set_hash(cell_digest(v) for v in vals)

    @staticmethod
    @look(ek.LOOK_TOTAL_COLUMN_HASH_ORDERED)
    def column_hash_ordered(table, col, options):
        """列のハッシュ（行の順を含む）"""
        need_col(col)
        h, t, n = _col_opts(options)
        vals = _colnorm(_data_rows(table, h), col, t, n)
        return ordered_hash([cell_digest(v) for v in vals])

    @staticmethod
    @look(ek.LOOK_TOTAL_ROW_HASH)
    def row_hash(cells, options):
        """1 行のハッシュ"""
        o = parse_opts(options, ("trim", "num"))
        t = opt_int(o, "trim", 0, 1, 0)
        num = opt_cols(o, "num", maxn=MAX_COLS) or []
        if len(cells) > MAX_COLS:
            raise range_error(code=ec.ROW_TOO_WIDE)
        return row_digest(_row_cells(cells, None, len(cells), t, num, 1)).hex()[:32]

    @staticmethod
    @look(ek.LOOK_TOTAL_TABLE_HASH)
    def table_hash(table, options):
        """表のハッシュ（行の順によらない）"""
        h, t, num, cols = _row_opts(options)
        return set_hash(_digests(table, h, t, num, cols))

    @staticmethod
    @look(ek.LOOK_TOTAL_TABLE_HASH_ORDERED)
    def table_hash_ordered(table, options):
        """表のハッシュ（行の順を含む）"""
        h, t, num, cols = _row_opts(options)
        return ordered_hash(_digests(table, h, t, num, cols))

    @staticmethod
    @look(ek.LOOK_TOTAL_COLUMN_SUM)
    def column_sum(table, col, options):
        """列の合計（小数も正確に）"""
        need_col(col)
        o = parse_opts(options, ("header", "blank"))
        h, b = opt_int(o, "header", 0, 1, 0), opt_int(o, "blank", 0, 1, 0)
        t, s = sum_scaled(_read_col_nums(_data_rows(table, h), col, b))
        return fmt_dec(t, s)

    @staticmethod
    @look(ek.LOOK_TOTAL_GROUP_TOTALS)
    def group_totals(table, kcol, vcol, options):
        """キーごとの件数と合計"""
        need_col(kcol)
        need_col(vcol)
        o = parse_opts(options, ("header", "trim"))
        h, tr = opt_int(o, "header", 0, 1, 0), opt_int(o, "trim", 0, 1, 0)
        rows = _data_rows(table, h)
        groups = {}
        allv = []
        for i, r in rows:
            k = cell(r, kcol)
            if tr:
                k = strip(k)
            g = groups.setdefault(k, [0, []])
            g[0] += 1
            c = cell(r, vcol)
            if strip(c) != "":
                try:
                    v = read_number(c, 0)
                except CATCH as e:
                    raise at(e, "%d" % i)
                g[1].append(v)
                allv.append(v)
        sc = max((s for _, s in allv), default=0)
        if sc > MAX_SCALE_SUM:
            raise range_error(code=mec.SCALE_TOO_LARGE)
        out = []
        for k in sorted(groups):
            n, vs = groups[k]
            tot, _ = sum_scaled(vs + [(0, sc)])
            out.append([k, str(n), fmt_dec(tot, sc)])
        return out

    @staticmethod
    @look(ek.LOOK_TOTAL_CONTROL_TOTALS)
    def control_totals(table, spec, options):
        """コントロールトータル（件数・合計・ハッシュ）を出す"""
        items, tk = _parse_ct_spec(spec)
        h, t, num, _ = _row_opts(options, ("header", "trim", "num"))
        rows = _data_rows(table, h)
        out = [["0", "rows", str(len(rows))]]
        for col, k in items:
            if k == "sum":
                ts, sc = sum_scaled(_read_col_nums(rows, col, 0))
                out.append([str(col), k, fmt_dec(ts, sc)])
                continue
            vals = _colnorm(rows, col, t, col in num)
            if k == "hash":
                out.append([str(col), k, set_hash(cell_digest(v) for v in vals)])
            elif k == "ordhash":
                out.append([str(col), k, ordered_hash([cell_digest(v) for v in vals])])
            elif k == "nonblank":
                out.append([str(col), k, str(sum(1 for v in vals if strip(v) != ""))])
            elif k == "blank":
                out.append([str(col), k, str(sum(1 for v in vals if strip(v) == ""))])
            else:
                out.append([str(col), k, str(len({v for v in vals if strip(v) != ""}))])
        if tk:
            pos_num = num
            ds = _digests(table, h, t, pos_num, None)
            out.append(["0", "table" + tk, set_hash(ds) if tk == "hash" else ordered_hash(ds)])
        return out

    @staticmethod
    @look(ek.LOOK_TOTAL_COMPARE_TOTALS)
    def compare_totals(a, b):
        """移行の前後のコントロールトータルを突き合わせる"""
        for r in a + b:
            if len(r) != 3:
                raise shape_error()          # 表の列の数が決まった形（列|種類|値）と違う（boundary-rules §2.1）
        for r in a + b:
            if not _isdig(r[0]):
                raise invalid(code=ec.BAD_TOTAL_COLUMN)
        da = {_tot_key(r): r[2] for r in a}
        db = {_tot_key(r): r[2] for r in b}
        out = []
        for k in sorted(set(da) | set(db)):
            if k in da and k in db:
                x, y = da[k], db[k]
                same = x == y
                if not same and k[1] == "sum":
                    try:
                        same = dec_cmp(read_number(x), read_number(y)) == 0
                    except CATCH:
                        same = False
                out.append([str(k[0]), k[1], x, y, "OK" if same else "NG"])
            elif k in da:
                out.append([str(k[0]), k[1], da[k], "", "前のみ"])
            else:
                out.append([str(k[0]), k[1], "", db[k], "後のみ"])
        return out

    @staticmethod
    @look(ek.LOOK_TOTAL_UNMATCHED_ROWS)
    def unmatched_rows(before, after, options):
        """移行の前後で、相手のない行を特定する"""
        o = parse_opts(options, ("header", "trim", "num", "cols", "cols_b"))
        h, t = opt_int(o, "header", 0, 1, 0), opt_int(o, "trim", 0, 1, 0)
        num = opt_cols(o, "num", maxn=MAX_COLS) or []
        ca = opt_cols(o, "cols", maxn=MAX_COLS)
        cb = opt_cols(o, "cols_b", maxn=MAX_COLS) or ca

        def digs(table, cols):
            w = width(table)
            return [(i, row_digest(_row_cells(r, cols, w, t, num, i)).hex()[:32]) for i, r in _data_rows(table, h)]

        da, db = digs(before, ca), digs(after, cb)
        # ハッシュを並べ替えて、同じものどうしを順に組にする（同じ値が複数あるときは行の若い順）
        sa = sorted(da, key=lambda x: (x[1], x[0]))
        sb = sorted(db, key=lambda x: (x[1], x[0]))
        i = j = 0
        ua, ub = [], []
        while i < len(sa) and j < len(sb):
            if sa[i][1] == sb[j][1]:
                i += 1
                j += 1
            elif sa[i][1] < sb[j][1]:
                ua.append(sa[i])
                i += 1
            else:
                ub.append(sb[j])
                j += 1
        ua += sa[i:]
        ub += sb[j:]
        return [["前", str(r), hx] for r, hx in sorted(ua)] + [["後", str(r), hx] for r, hx in sorted(ub)]

    @staticmethod
    @look(ek.LOOK_TOTAL_BLOCK_HASHES)
    def block_hashes(table, size, options):
        """行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）"""
        if size < 1:
            raise invalid(code=ec.BAD_BLOCK_SIZE)
        if size > MAX_LEN * 10:
            raise range_error(code=ec.BLOCK_SIZE_TOO_LARGE)
        h, t, num, cols = _row_opts(options)
        rows = _data_rows(table, h)
        w = width(table)
        out = []
        for s in range(0, len(rows), size):
            blk = rows[s:s + size]
            ds = [row_digest(_row_cells(r, cols, w, t, num, i)) for i, r in blk]
            out.append([str(blk[0][0]), str(blk[-1][0]), ordered_hash(ds)])
        return out
