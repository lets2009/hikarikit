"""全言語共通の正解表（tests/vectors）を読む補助。

場所は環境変数 ``HIKARIKIT_VECTORS``、無ければ ``../tests/vectors``（python/ フォルダから見て）。
"""

import datetime
import os

_PYTHON_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def vectors_dir():
    d = os.environ.get("HIKARIKIT_VECTORS")
    if d:
        return d
    return os.path.join(_PYTHON_DIR, "..", "tests", "vectors")


def read(name, sep, skip_empty=False):
    """見出しとコメント（# で始まる行）を除いた行。各行は列のリスト（末尾の空の列も残す）。"""
    path = os.path.join(vectors_dir(), name)
    rows = []
    header = True
    # newline=None: \n・\r\n・\r を行の区切りとする（Java の readAllLines と同じ）
    with open(path, encoding="utf-8", newline=None) as f:
        for line in f.read().split("\n"):
            line = line.rstrip("\r")
            if line.startswith("#"):
                continue
            if skip_empty and line == "":
                continue
            if header:
                header = False
                continue
            rows.append(line.split(sep))
    # 末尾の改行で生じる空の最終行を除く
    if rows and rows[-1] == [""]:
        rows.pop()
    return rows


def read_csv(name):
    return read(name, ",", skip_empty=True)


def read_tsv(name):
    return read(name, "\t")


def parse_date(s):
    return datetime.date.fromisoformat(s)


# ---- 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）の正解表を、関数ごとに引く補助
def fn_rows(name, fn):
    """正解表（見出し fn・a〜e・expected の tsv）から、関数 fn の行 (a, b, c, d, e, expected) を返す。"""
    out = []
    for r in read(name, "\t"):
        if r and r[0] == fn:
            r = r + [""] * (7 - len(r))
            out.append(tuple(r[1:7]))
    return out


class _InvalidKind:
    value = "INVALID"


class ArgInvalid(ValueError):
    """形は YYYY-MM-DD だが存在しない日（実行役の取り決めでは !INVALID）。outcome() が !INVALID にする。"""

    kind = _InvalidKind()


def date_arg(s):
    """正解表の日付の引数 → datetime.date。存在しない日（2100-02-29 など）は ArgInvalid。"""
    try:
        return datetime.date.fromisoformat(s)
    except ValueError:
        raise ArgInvalid("存在しない日付です: " + s)


def _cell_escape(s):
    return s.replace("\\", "\\\\").replace(";", "\\;").replace("|", "\\|").replace("\t", "\\t").replace("\n", "\\n")


def wire(value):
    """戻り値を、実行役の取り決めと同じ書き方の文字列にする（日付は YYYY-MM-DD・真偽は true/false・
    None は !NULL・一覧は | でつなぐ・表は行を ; 列を | でつなぐ）。"""
    if value is None:
        return "!NULL"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, datetime.date):
        return value.isoformat()
    if isinstance(value, (list, tuple)):
        if value and isinstance(value[0], (list, tuple)):
            return ";".join("|".join(_cell_escape(str(c)) for c in row) for row in value)
        return "|".join(wire(x) for x in value)
    return str(value)


def outcome(f):
    """f() の結果を wire() の書き方で返す。日付モジュールの例外は !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）。"""
    try:
        return wire(f())
    except Exception as e:  # noqa: BLE001
        kind = getattr(e, "kind", None)
        if kind is None or not hasattr(kind, "value"):
            raise
        where = getattr(e, "where", None)
        return "!" + kind.value + ("@" + where if where is not None else "")


def check_functions(test, table, fns):
    """fns（関数 id → 引数の文字列 a〜e を受ける関数）を、正解表 table（ファイル名の並び）の行で全件照合する。
    どの関数にも 1 行以上あること、不一致が無いことを確かめる。"""
    count = 0
    for fid, call in sorted(fns.items()):
        rows = []
        for name in table:
            rows += fn_rows(name, fid)
        test.assertTrue(rows, "正解表に行がありません: " + fid)
        ng = []
        for r in rows:
            got = outcome(lambda: call(*r[:5]))
            if got != r[5]:
                ng.append("%s %s\n  期待=[%s]\n  結果=[%s]" % (fid, list(r[:5]), r[5], got))
        test.assertEqual([], ng[:10], "%s: %d 件の不一致（%d 件中）" % (fid, len(ng), len(rows)))
        count += len(rows)
    return count


# ---- 拡充の新しいモジュール（docs/porting-guide-4.md）の正解表を、関数ごとに引く補助
#      見出しは fn・a〜h（引数の数だけ。少なくとも a〜e）・expected。値は実行役の書き方のまま（文字列の \t \n \r \\、表の \; \| など）。
import re as _re

_INT_RE = _re.compile(r"-?[0-9]+\Z")
_HEX_RE = _re.compile(r"(?:[0-9a-f]{2})*\Z")
_DATE_RE = _re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}\Z")
_ESC = {"t": "\t", "n": "\n", "r": "\r", "\\": "\\"}
_CELL_ESC = {";": ";", "|": "|", "\\": "\\", "t": "\t", "n": "\n", "r": "\r"}


class _ProtocolKind:
    value = "PROTOCOL"


class ArgProtocol(ValueError):
    """実行役が引数の型として読めない（!PROTOCOL）。"""

    kind = _ProtocolKind()


def wire_rows(name):
    """正解表の行を {fn, args（a〜h の文字列の並び。空の列も含む）, expected} にする。"""
    path = os.path.join(vectors_dir(), name)
    out, header = [], None
    with open(path, encoding="utf-8", newline=None) as f:
        for line in f.read().split("\n"):
            line = line.rstrip("\r")
            if line.startswith("#") or (line == "" and header is not None):
                continue
            cols = line.split("\t")
            if header is None:
                header = cols
                continue
            d = {h: (cols[i] if i < len(cols) else "") for i, h in enumerate(header)}
            args = [d[c] for c in "abcdefgh" if c in d]
            out.append({"fn": d["fn"], "args": args, "expected": d["expected"]})
    return out


def _unescape(s):
    out, i = [], 0
    while i < len(s):
        if s[i] == "\\" and i + 1 < len(s) and s[i + 1] in _ESC:
            out.append(_ESC[s[i + 1]])
            i += 2
        else:
            out.append(s[i])
            i += 1
    return "".join(out)


def _split(s, sep):
    parts, cur, i = [], [], 0
    while i < len(s):
        if s[i] == "\\" and i + 1 < len(s):
            cur.append(s[i:i + 2])
            i += 2
        elif s[i] == sep:
            parts.append("".join(cur))
            cur = []
            i += 1
        else:
            cur.append(s[i])
            i += 1
    parts.append("".join(cur))
    return parts


def _cell(s):
    out, i = [], 0
    while i < len(s):
        if s[i] == "\\" and i + 1 < len(s) and s[i + 1] in _CELL_ESC:
            out.append(_CELL_ESC[s[i + 1]])
            i += 2
        else:
            out.append(s[i])
            i += 1
    return "".join(out)


def wire_arg(t, s):
    """実行役と同じ読み方で、型 t の引数の文字列を値にする（docs/runner-protocol.md・python/runner/runner.py の parse_value）。"""
    if t.endswith("?"):
        if s == "!NULL":
            return None
        t = t[:-1]
    if t.startswith("list:"):
        return [] if s == "" else [wire_arg(t[5:], _cell(x)) for x in _split(s, "|")]
    if t in ("int", "long", "enum"):
        if not _INT_RE.match(s):
            raise ArgProtocol("整数ではありません: " + s)
        v = int(s)
        lim = 1 << 63 if t == "long" else 1 << 31
        if not -lim <= v < lim:
            raise ArgProtocol("整数の範囲を超えています: " + s)
        return v
    if t == "string":
        return _unescape(s)
    if t == "bool":
        if s not in ("true", "false"):
            raise ArgProtocol("true / false ではありません: " + s)
        return s == "true"
    if t == "date":
        if not _DATE_RE.match(s):
            raise ArgProtocol("日付ではありません: " + s)
        return date_arg(s)
    if t == "bytes":
        if not _HEX_RE.match(s):
            raise ArgProtocol("16 進（小文字・偶数桁）ではありません")
        return bytes.fromhex(s)
    if t == "table":
        return [] if s == "" else [[_cell(c) for c in _split(r, "|")] for r in _split(s, ";")]
    raise AssertionError("知らない型: " + t)


def _cell_escape_r(s):
    return _cell_escape(s).replace("\r", "\\r")


def wire_value(t, v):
    """戻り値を実行役の書き方にする（python/runner/runner.py の format_value と同じ）。"""
    if v is None:
        return "!NULL"
    if t.startswith("list:"):
        return "|".join(wire_value(t[5:], x) for x in v)
    if t in ("int", "long", "enum"):
        return str(v)
    if t == "string":
        return v.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r")
    if t == "bool":
        return "true" if v else "false"
    if t == "date":
        return v.isoformat()
    if t == "bytes":
        return bytes(v).hex()
    if t == "table":
        return ";".join("|".join(_cell_escape_r(str(c)) for c in row) for row in v)
    raise AssertionError("知らない型: " + t)


def wire_outcome(types, ret, fn, args):
    """引数の文字列 args を型 types（空白区切り）で読み、fn を呼んで、実行役の書き方の答え（エラーは !RANGE・!INVALID@場所 など）を返す。"""
    ts = types.split()
    try:
        vals = [wire_arg(t, a) for t, a in zip(ts, args)]
        if any(t.rstrip("?") == "long" and v == -(1 << 63) for t, v in zip(ts, vals)):
            raise ArgInvalid("64 ビットの最小値は受けません")   # docs/boundary-rules.md §3.1（実行役と同じ）
        return wire_value(ret, fn(*vals))
    except Exception as e:  # noqa: BLE001
        kind = getattr(e, "kind", None)
        if kind is None or not hasattr(kind, "value"):
            raise
        where = getattr(e, "where", None)
        return "!" + kind.value + ("@" + where if where is not None else "")


def check_wire(test, tables, fns, minimum=1):
    """fns（関数 id → (引数の型, 戻り値の型, 関数)。python/runner/runner.py の表と同じ形）を、正解表 tables の行で全件照合する。
    どの関数にも minimum 行以上あること、正解表に fns に無い関数の行が無いこと、不一致が無いことを確かめる。照合した行の数を返す。"""
    rows = []
    for name in tables:
        rows += wire_rows(name)
    by_fn = {}
    for r in rows:
        by_fn.setdefault(r["fn"], []).append(r)
    test.assertEqual([], sorted(set(by_fn) - set(fns)), "正解表にあるのに照合していない関数")
    count = 0
    for fid in sorted(fns):
        types, ret, fn = fns[fid]
        rs = by_fn.get(fid, [])
        test.assertTrue(len(rs) >= minimum, "正解表に行がありません: " + fid)
        nargs = len(types.split())
        ng = []
        for r in rs:
            args = (r["args"] + [""] * 8)[:nargs]
            got = wire_outcome(types, ret, fn, args)
            if got != r["expected"]:
                ng.append("%s %s\n  期待=[%s]\n  結果=[%s]" % (fid, args, r["expected"], got))
        test.assertEqual([], ng[:10], "%s: %d 件の不一致（%d 件中）" % (fid, len(ng), len(rs)))
        count += len(rs)
    return count
