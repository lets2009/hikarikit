"""report.break・report.page・report.format。"""

from hikarikit.bizcore import invalid, parse_spec, range_error, spec_int
from ..bizcore.scaled import fmt_ans, fmt_dec, need_list, need_rows, parse_dec, rescale
from .. import com_error_codes as com
from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

KEY_MAX = 8
PER_PAGE_MAX = 1000


def _digits(s):
    return len(s) > 0 and all("0" <= c <= "9" for c in s)


def _cols(s, what):
    """`1,2,3`（1 始まりの列番号）→ リスト。重複・0・形の誤りは !INVALID@what。"""
    if s == "":
        return []
    out = []
    for p in s.split(","):
        if not _digits(p) or len(p) > 4 or int(p) < 1:
            raise invalid(what, "列番号が不正です", ec.BAD_COLUMN_LIST)
        v = int(p)
        if v in out:
            raise invalid(what, "列番号が重複しています", ec.BAD_COLUMN_LIST)
        out.append(v)
    return out


def _rect(rows, minw=1):
    """全部の行の列数が同じであること（列数を返す）。"""
    if not rows:
        return 0
    w = len(rows[0])
    for r in rows:
        if len(r) != w:
            raise invalid(message="行の列数がそろっていません", code=ec.RAGGED_ROWS)
    if w < minw:
        raise invalid(message="列がありません", code=ec.NO_COLUMNS)
    return w


def _levels(rows, keys):
    """各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。"""
    out = []
    for i, r in enumerate(rows):
        lv = 0
        if i > 0:
            for j, k in enumerate(keys):
                if r[k - 1] != rows[i - 1][k - 1]:
                    lv = j + 1
                    break
        out.append(lv)
    return out


BREAK_KNOWN = ("keys", "sum", "grand", "labelcol", "single", "detail", "g") + tuple("s%d" % i for i in range(1, KEY_MAX + 1))
RUN_KNOWN = ("keys", "sum")
PAGE_KNOWN = ("head", "keep", "newpage")
BLANK_KNOWN = ("cols", "mode", "starts")


class Break(object):
    """キーが変わる所（report.break.*）。"""

    @staticmethod
    @look(ek.LOOK_BREAK_INSERT_TOTALS)
    def insert_totals(table, spec):
        rows = need_rows(table)
        sp = parse_spec(spec, BREAK_KNOWN)
        keys = _cols(sp.get("keys", ""), "keys")
        sums = _cols(sp.get("sum", ""), "sum")
        grand = spec_int(sp, "grand", 0, 1, default=1)
        single = spec_int(sp, "single", 0, 1, default=1)
        detail = spec_int(sp, "detail", 0, 1, default=1)
        lc = sp.get("labelcol")
        labelcol = None
        if lc is not None:
            lcs = _cols(lc, "labelcol")
            if len(lcs) != 1:
                raise invalid("labelcol", "labelcol は列 1 つです", ec.BAD_LABEL_COLUMN)
            labelcol = lcs[0]
        if len(keys) > KEY_MAX:
            raise invalid("keys", "キーは 8 つまでです", ec.TOO_MANY_KEYS)
        if set(keys) & set(sums):
            raise invalid("sum", "キーの列は合計できません", ec.SUM_KEY_OVERLAP)
        if labelcol is not None and (labelcol in keys or labelcol in sums):
            raise invalid("labelcol", "見出しの列がキー・合計の列と重なっています", ec.BAD_LABEL_COLUMN)
        n_keys = len(keys)
        labels = {}
        for j in range(1, n_keys + 1):
            labels[j] = sp.get("s%d" % j, "小計")
        glabel = sp.get("g", "合計")
        for name in sp:
            if name.startswith("s") and _digits(name[1:]) and int(name[1:]) > n_keys:
                raise invalid(name, "キーの数より大きい段の見出しです", ec.BAD_LEVEL_LABEL)
        w = _rect(rows)
        for c in keys + sums + ([labelcol] if labelcol else []):
            if c > w:
                raise invalid(message="列番号が列数を超えています", code=ec.COLUMN_OUT_OF_TABLE)
        if not rows:
            return []
        # 合計する列ごとの桁数
        sc = {}
        xs = {}
        for c in sums:
            ps = [parse_dec(r[c - 1]) for r in rows]
            S = max(s for _, s in ps)
            sc[c] = S
            xs[c] = [rescale(m, s, S) for m, s in ps]
        lv = _levels(rows, keys)
        n = len(rows)
        out = []
        # 段ごとの小計の積み上げ（0 番目は全体の合計）。積み上げは 64 ビットを超えてよい（出力する小計・合計だけ答えとして確かめる）
        acc = [{c: 0 for c in sums} for _ in range(n_keys + 1)]
        cnt = [0] * (n_keys + 1)

        def total_row(level, i_last):
            """level 段目（1〜K）の小計、0 は全体の合計の行"""
            row = [""] * w
            for j in range(level):
                row[keys[j] - 1] = rows[i_last][keys[j] - 1]
            for c in sums:
                row[c - 1] = fmt_ans(acc[level][c], sc[c])
            if labelcol is not None:
                row[labelcol - 1] = labels[level] if level >= 1 else glabel
            return ["S%d" % level if level >= 1 else "G"] + row

        def close(level_from, i_last):
            # level_from 段から K 段までの小計を（深い段から）出して、積み上げを空にする
            for lev in range(n_keys, level_from - 1, -1):
                if cnt[lev] >= 2 or single == 1:
                    out.append(total_row(lev, i_last))
                acc[lev] = {c: 0 for c in sums}
                cnt[lev] = 0

        for i in range(n):
            if i > 0 and lv[i] > 0:
                close(lv[i], i - 1)
            if detail == 1:
                out.append(["D"] + list(rows[i]))
            for lev in range(0, n_keys + 1):
                for c in sums:
                    acc[lev][c] += xs[c][i]
                cnt[lev] += 1
        close(1, n - 1)
        if grand == 1:
            out.append(total_row(0, n - 1))
        return out

    @staticmethod
    @look(ek.LOOK_BREAK_BREAK_LEVELS)
    def break_levels(table, keys):
        rows = need_rows(table)
        ks = _cols(keys, "keys")
        if len(ks) > KEY_MAX:
            raise invalid("keys", "キーは 8 つまでです", ec.TOO_MANY_KEYS)
        w = _rect(rows)
        if any(k > w for k in ks):
            raise invalid(message="列番号が列数を超えています", code=ec.COLUMN_OUT_OF_TABLE)
        return _levels(rows, ks)

    @staticmethod
    @look(ek.LOOK_BREAK_RUNNING_TOTAL)
    def running_total(table, spec):
        rows = need_rows(table)
        sp = parse_spec(spec, RUN_KNOWN)
        keys = _cols(sp.get("keys", ""), "keys")
        sc = _cols(sp.get("sum", ""), "sum")
        if len(sc) != 1:
            raise invalid("sum", "sum は列 1 つです", ec.BAD_SUM_COUNT)
        if len(keys) > KEY_MAX:
            raise invalid("keys", "キーは 8 つまでです", ec.TOO_MANY_KEYS)
        w = _rect(rows)
        if any(k > w for k in keys + sc):
            raise invalid(message="列番号が列数を超えています", code=ec.COLUMN_OUT_OF_TABLE)
        ps = [parse_dec(r[sc[0] - 1]) for r in rows]
        S = max(s for _, s in ps)
        xs = [rescale(m, s, S) for m, s in ps]
        lv = _levels(rows, keys)
        out = []
        t = 0
        for i, x in enumerate(xs):
            if lv[i] > 0:
                t = 0
            t += x
            out.append(fmt_ans(t, S))
        return out


def _kinds(ks):
    for k in ks:
        if not (k == "D" or k == "G" or (len(k) == 2 and k[0] == "S" and "1" <= k[1] <= "8")):
            raise invalid(message="行の種類が不正です", code=ec.BAD_ROW_KIND)
    return ks


def _page_starts(kinds, per_page, sp):
    head = spec_int(sp, "head", 0, PER_PAGE_MAX, default=0)
    keep = spec_int(sp, "keep", 0, 1, default=1)
    newpage = spec_int(sp, "newpage", 0, KEY_MAX, default=0)
    cap = per_page - head
    if cap < 1:
        raise invalid("head", "見出しの行数が 1 ページの行数以上です", ec.HEAD_TOO_LARGE)
    n = len(kinds)
    starts = []
    if n == 0:
        return starts
    page_start = 0          # 0 始まりの行番号
    starts.append(0)
    forced = False
    for i in range(n):
        if i > page_start:
            cnt = i - page_start
            newp = False
            if forced:
                newp = True
                j = i
            elif cnt >= cap:
                newp = True
                j = i
                if keep == 1 and kinds[i] != "D":
                    t = i
                    while t > page_start + 1 and kinds[t] != "D":
                        t -= 1
                    if kinds[t] == "D":
                        j = t
            if newp:
                starts.append(j)
                page_start = j
        k = kinds[i]
        forced = (newpage > 0 and k[0] == "S" and int(k[1]) <= newpage)
    return starts


def _per_page(v):
    if v < 1:
        raise invalid(message="1 ページの行数は 1 以上です", code=ec.PER_PAGE_TOO_SMALL)
    if v > PER_PAGE_MAX:
        raise range_error("1 ページの行数は 1000 までです", ec.PER_PAGE_TOO_LARGE)
    return v


class Page(object):
    """改ページ（report.page.*）。"""

    @staticmethod
    @look(ek.LOOK_PAGE_BREAKS)
    def breaks(kinds, per_page, spec):
        ks = _kinds(need_list(kinds))
        pp = _per_page(per_page)
        sp = parse_spec(spec, PAGE_KNOWN)
        return [s + 1 for s in _page_starts(ks, pp, sp)]

    @staticmethod
    @look(ek.LOOK_PAGE_NUMBERS)
    def numbers(kinds, per_page, spec):
        ks = _kinds(need_list(kinds))
        pp = _per_page(per_page)
        sp = parse_spec(spec, PAGE_KNOWN)
        starts = _page_starts(ks, pp, sp)
        out = []
        pg = 0
        nxt = 0
        for i in range(len(ks)):
            while nxt < len(starts) and starts[nxt] <= i:
                pg += 1
                nxt += 1
            out.append(pg)
        return out

    @staticmethod
    @look(ek.LOOK_PAGE_CARRY)
    def carry(amounts, pages):
        items = need_list(amounts)
        ps = need_list(pages)
        if len(items) != len(ps):
            raise invalid(message="件数が違います", code=ec.COUNT_MISMATCH)
        if not ps:
            return []
        if ps[0] != 1 or any(b - a not in (0, 1) for a, b in zip(ps, ps[1:])):
            raise invalid(message="ページ番号は 1 から 0 か 1 ずつ増えます", code=ec.BAD_PAGE_NUMBERS)
        parsed = [parse_dec(a) if a != "" else None for a in items]
        S = max([s for pr in parsed if pr for s in [pr[1]]], default=0)
        xs = [rescale(pr[0], pr[1], S) if pr else 0 for pr in parsed]
        npage = ps[-1]
        tot = [0] * (npage + 1)
        for p, x in zip(ps, xs):
            tot[p] += x
        out = []
        cin = 0
        for p in range(1, npage + 1):
            cout = cin + tot[p]
            out.append([str(p), fmt_ans(cin, S), fmt_ans(tot[p], S), fmt_ans(cout, S)])
            cin = cout
        return out


def _cp_width(ch):
    o = ord(ch)
    if o < 0x20 or o == 0x7F:
        raise invalid(message="制御文字は幅を決められません", code=ec.CONTROL_CHAR)
    if 0x20 <= o <= 0x7E or 0xFF61 <= o <= 0xFF9F:
        return 1
    return 2


def _width(s):
    return sum(_cp_width(c) for c in s)


FW_DIGIT = "０１２３４５６７８９"


def _need_range(v, lo, hi, code=com.BAD_ENUM):
    if v < lo or v > hi:
        raise invalid(message="範囲の外です", code=code)
    return v


class Format(object):
    """表示の整え（report.format.*）。"""

    @staticmethod
    @look(ek.LOOK_FORMAT_BLANK_REPEATS)
    def blank_repeats(table, spec):
        rows = need_rows(table)
        sp = parse_spec(spec, BLANK_KNOWN)
        cols = _cols(sp.get("cols", ""), "cols")
        mode = spec_int(sp, "mode", 0, 1, default=0)
        st = _cols(sp.get("starts", ""), "starts")
        w = _rect(rows)
        if any(c > w for c in cols):
            raise invalid(message="列番号が列数を超えています", code=ec.COLUMN_OUT_OF_TABLE)
        starts = set(st)
        out = []
        for i, r in enumerate(rows):
            row = list(r)
            if i > 0 and (i + 1) not in starts:
                prev = rows[i - 1]
                same = True
                for c in cols:
                    eq = (r[c - 1] == prev[c - 1])
                    if mode == 0:
                        same = same and eq
                        if same:
                            row[c - 1] = ""
                    elif eq:
                        row[c - 1] = ""
            out.append(row)
        return out

    @staticmethod
    @look(ek.LOOK_FORMAT_DISPLAY_WIDTH)
    def display_width(text):
        return _width(text)

    @staticmethod
    @look(ek.LOOK_FORMAT_FIT)
    def fit(text, width, align, overflow):
        w = _need_range(width, 0, 1000, ec.BAD_WIDTH)
        al = _need_range(align, 0, 2)
        ov = _need_range(overflow, 0, 1)
        tw = _width(text)
        if tw > w:
            if ov == 0:
                raise range_error("幅に入りません", ec.TEXT_TOO_WIDE)
            n, acc = 0, 0
            while acc + _cp_width(text[n]) <= w:      # 全体の幅は w を超えているので、text の終わりまでは進まない
                acc += _cp_width(text[n])
                n += 1
            text, tw = text[:n], acc
        extra = w - tw
        if al == 0:
            return text + " " * extra
        if al == 1:
            return " " * extra + text
        left = extra // 2
        return " " * left + text + " " * (extra - left)

    @staticmethod
    @look(ek.LOOK_FORMAT_AMOUNT)
    def amount(value, width, neg_style, comma, fullwidth):
        m, sc = parse_dec(value)
        w = _need_range(width, 0, 1000, ec.BAD_WIDTH)
        ns = _need_range(neg_style, 0, 4)
        neg = m < 0
        body = fmt_dec(abs(m), sc)
        ip, _, fp = body.partition(".")
        if comma:
            g = []
            while len(ip) > 3:
                g.append(ip[-3:])
                ip = ip[:-3]
            g.append(ip)
            ip = ",".join(reversed(g))
        s = ip + ("." + fp if fp else "")
        if fullwidth:
            res = []
            for ch in s:
                if ch == ",":
                    res.append("，")
                elif ch == ".":
                    res.append("．")
                else:
                    res.append(FW_DIGIT[int(ch)])
            s = "".join(res)
        if neg:
            if ns == 0:
                s = ("－" if fullwidth else "-") + s
            elif ns == 1:
                s = "▲" + s
            elif ns == 2:
                s = "△" + s
            elif ns == 3:
                s = ("（" + s + "）") if fullwidth else ("(" + s + ")")
            else:
                s = s + ("－" if fullwidth else "-")
        tw = _width(s)
        if tw > w and w > 0:
            raise range_error("幅に入りません", ec.TEXT_TOO_WIDE)
        pad = " " if not fullwidth else "　"
        if w > 0:
            k = (w - tw) // (2 if fullwidth else 1)
            s = pad * k + s
            if (w - tw) % (2 if fullwidth else 1):
                s = " " + s
        return s
