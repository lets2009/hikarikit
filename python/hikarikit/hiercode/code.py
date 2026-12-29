"""hiercode.code: 階層コード。コードの定義は spec（widths・sep・pad・chars）。"""

from hikarikit.bizcore import invalid, parse_spec, range_error, spec_int
from ..bizcore.scaled import need_list, need_rows
from .. import com_error_codes as com
from . import error_codes as ec
from hikarikit.tree._load import load
from . import error_codes as ek
from ..com_error_detail import look

SEPS = ("", "-", ".", "/", "_", ":")
HC_KNOWN = ("widths", "sep", "pad", "chars")
LEVEL_MAX = 8
WIDTH_MAX = 6
TOTAL_MAX = 24
ALNUM = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"


class _Cfg(object):
    pass


def _cfg(spec):
    sp = parse_spec(spec, HC_KNOWN, required=("widths",))
    c = _Cfg()
    ws = sp["widths"].split(",")
    if not all(len(w) == 1 and "0" <= w <= "9" for w in ws) or len(ws) > LEVEL_MAX:
        raise invalid("widths", "widths の書き方が不正です", ec.BAD_WIDTHS)
    c.w = [int(w) for w in ws]
    if min(c.w) < 1 or max(c.w) > WIDTH_MAX or sum(c.w) > TOTAL_MAX:
        raise invalid("widths", "widths の範囲が不正です", ec.BAD_WIDTHS)
    c.sep = sp.get("sep", "")
    if c.sep not in SEPS:
        raise invalid("sep", "sep が不正です", ec.BAD_SEP)
    c.pad = spec_int(sp, "pad", 0, 1, default=0)
    ch = sp.get("chars", "digit")
    if ch not in ("digit", "alnum"):
        raise invalid("chars", "chars は digit か alnum です", ec.BAD_CHARS)
    c.alnum = ch == "alnum"
    c.K = len(c.w)
    return c


def _okseg(s, w, c):
    if len(s) != w:
        return False
    for ch in s:
        if c.alnum:
            if ch not in ALNUM:
                return False
        elif not ("0" <= ch <= "9"):
            return False
    return True


def _parse_code(code, c):
    """コード → 段ごとの文字列のリスト。誤りは !INVALID。"""
    if code == "":
        raise invalid(message="コードが空です", code=ec.CODE_EMPTY)
    if c.sep != "":
        parts = code.split(c.sep)
    else:
        n = len(code)
        tot = 0
        cuts = []
        for w in c.w:
            tot += w
            cuts.append(tot)
        if c.pad == 1:
            if n != tot:
                raise invalid(message="コードの長さが不正です", code=ec.BAD_CODE_LENGTH)
            L = c.K
        else:
            if n not in cuts:
                raise invalid(message="コードの長さが不正です", code=ec.BAD_CODE_LENGTH)
            L = cuts.index(n) + 1
        parts = []
        pos = 0
        for i in range(L):
            parts.append(code[pos:pos + c.w[i]])
            pos += c.w[i]
    if c.pad == 1:
        if len(parts) != c.K:
            raise invalid(message="段の数が不正です", code=ec.BAD_LEVEL_COUNT)
    elif len(parts) > c.K:
        raise invalid(message="段の数が不正です", code=ec.BAD_LEVEL_COUNT)
    for i, s in enumerate(parts):
        if not _okseg(s, c.w[i], c):
            raise invalid(message="段の書き方が不正です", code=ec.BAD_SEGMENT)
    zero = ["0" * w for w in c.w]
    segs = list(parts)
    if c.pad == 1:
        while segs and segs[-1] == zero[len(segs) - 1]:
            segs.pop()
    if not segs:
        raise invalid(message="コードが全部 0 です", code=ec.ZERO_SEGMENT)
    for i, s in enumerate(segs):
        if s == zero[i]:
            raise invalid(message="段が 0 です", code=ec.ZERO_SEGMENT)
    return segs


def _fmt_code(segs, c):
    parts = list(segs)
    if c.pad == 1:
        parts += ["0" * c.w[i] for i in range(len(parts), c.K)]
    return c.sep.join(parts)


def _segval(s, c):
    return int(s, 36) if c.alnum else int(s)


def _segstr(v, w, c):
    if c.alnum:
        digs = []
        x = v
        while x:
            digs.append(ALNUM[x % 36])
            x //= 36
        s = "".join(reversed(digs))
    else:
        s = str(v)
    if len(s) > w:
        raise range_error("段の桁数に入りません", ec.SEGMENT_OVERFLOW)
    return s.rjust(w, "0")


class HierCode(object):
    """階層コード（hiercode.code.*）。"""

    @staticmethod
    @look(ek.LOOK_CODE_VALIDATE)
    def validate(code, spec):
        from hikarikit.bizcore import HikariKitError
        c = _cfg(spec)
        try:
            _parse_code(code, c)
            return True
        except HikariKitError:      # _parse_code の誤りはすべて !INVALID（場所なし）
            return False

    @staticmethod
    @look(ek.LOOK_CODE_LEVEL)
    def level(code, spec):
        c = _cfg(spec)
        return len(_parse_code(code, c))

    @staticmethod
    @look(ek.LOOK_CODE_SEGMENTS)
    def segments(code, spec):
        c = _cfg(spec)
        return _parse_code(code, c)

    @staticmethod
    @look(ek.LOOK_CODE_JOIN)
    def join(segments, spec):
        c = _cfg(spec)
        segs = need_list(segments)
        if not segs or len(segs) > c.K:
            raise invalid(message="段の数が不正です", code=ec.BAD_LEVEL_COUNT)
        for i, s in enumerate(segs):
            if not _okseg(s, c.w[i], c) or s == "0" * c.w[i]:
                raise invalid(message="段の書き方が不正です", code=ec.BAD_SEGMENT)
        return _fmt_code(segs, c)

    @staticmethod
    @look(ek.LOOK_CODE_PARENT)
    def parent(code, spec):
        c = _cfg(spec)
        segs = _parse_code(code, c)
        if len(segs) == 1:
            return None
        return _fmt_code(segs[:-1], c)

    @staticmethod
    @look(ek.LOOK_CODE_ANCESTORS)
    def ancestors(code, spec):
        c = _cfg(spec)
        segs = _parse_code(code, c)
        return [_fmt_code(segs[:k], c) for k in range(len(segs) - 1, 0, -1)]

    @staticmethod
    @look(ek.LOOK_CODE_IS_ANCESTOR)
    def is_ancestor(a, b, spec):
        c = _cfg(spec)
        sa, sb = _parse_code(a, c), _parse_code(b, c)
        return len(sa) < len(sb) and sb[:len(sa)] == sa

    @staticmethod
    @look(ek.LOOK_CODE_SORT)
    def sort(codes, spec):
        c = _cfg(spec)
        cs = need_list(codes)
        keyed = [(_parse_code(x, c), i, x) for i, x in enumerate(cs)]
        keyed.sort(key=lambda t: (t[0], t[1]))
        return [t[2] for t in keyed]

    @staticmethod
    @look(ek.LOOK_CODE_TO_TABLE)
    def to_table(codes, spec):
        c = _cfg(spec)
        cs = need_list(codes)
        out = []
        for x in cs:
            segs = _parse_code(x, c)
            out.append([x, _fmt_code(segs[:-1], c) if len(segs) > 1 else ""])
        return out

    @staticmethod
    @look(ek.LOOK_CODE_FROM_TABLE)
    def from_table(table, spec):
        c = _cfg(spec)
        t = load(need_rows(table))
        out = []
        stack = []
        for i in range(len(t.roots) - 1, -1, -1):
            stack.append((t.roots[i], i + 1, []))
        while stack:
            k, no, psegs = stack.pop()
            L = len(psegs) + 1
            if L > c.K:
                raise range_error("段の数が多すぎます", ec.TOO_MANY_LEVELS)
            segs = psegs + [_segstr(no, c.w[L - 1], c)]
            out.append([k, _fmt_code(segs, c)])
            ch = t.kids[k]
            for i in range(len(ch) - 1, -1, -1):
                stack.append((ch[i], i + 1, segs))
        return out

    @staticmethod
    @look(ek.LOOK_CODE_NEXT_SIBLING)
    def next_sibling(codes, parent, spec, fill):
        c = _cfg(spec)
        if fill < 0 or fill > 1:
            raise invalid(message="fill は 0 か 1 です", code=com.BAD_ENUM)
        cs = [_parse_code(x, c) for x in need_list(codes)]
        psegs = [] if parent == "" else _parse_code(parent, c)
        L = len(psegs) + 1
        if L > c.K:
            raise range_error("段の数が多すぎます", ec.TOO_MANY_LEVELS)
        used = set()
        for s in cs:
            if len(s) == L and s[:L - 1] == psegs:
                used.add(_segval(s[-1], c))
        if fill == 0:
            v = (max(used) if used else 0) + 1
        else:
            v = 1
            while v in used:
                v += 1
        return _fmt_code(psegs + [_segstr(v, c.w[L - 1], c)], c)
