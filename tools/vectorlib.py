"""functions.json の vectors（正解表との対応）を、呼び出しと期待値の組に展開する部品。

tools/gen_functions.py（列の名前の検査）と tools/runner_conformance.py（実行役の適合テスト）が使う。
書き方の取り決めは docs/runner-protocol.md の「vectors の書き方」。Python 3.9 以上・標準ライブラリだけ。
"""
import os
import re

PLACEHOLDER = re.compile(r"\{([A-Za-z0-9_]+)(?::([^}]*))?\}")
ERRORS = ("RANGE", "INVALID", "PARSE")


def read_table(path):
    """正解表を読む。(見出し, 行のリスト)。# で始まる行は除く。csv は空行も除く（各言語のテストと同じ）。"""
    sep = "," if path.endswith(".csv") else "\t"
    header, rows = None, []
    with open(path, encoding="utf-8", newline=None) as f:
        for line in f.read().split("\n"):
            line = line.rstrip("\r")
            if line.startswith("#"):
                continue
            if sep == "," and line == "":
                continue
            if header is None:
                header = line.split(sep)
                continue
            rows.append(line.split(sep))
    if rows and rows[-1] == [""]:
        rows.pop()
    return header, rows


def _filter(name, arg, value, group):
    if name == "bool":
        return {"1": "true", "0": "false"}.get(value, value)
    if name == "list":
        return value.replace(";", "|")
    if name == "table":
        return value.replace(":", "|")
    if name == "lower":
        return value if value.startswith("!") else value.lower()
    if name == "isneg1":
        return "true" if value == "-1" else "false"
    if name == "ok":
        return "false" if value.startswith("!") else "true"
    if name == "null":
        return "!NULL" if value == "" else value
    if name == "join":
        return ";".join(group)
    if name == "map":
        table = dict(p.split(">", 1) for p in arg.split(","))
        return table.get(value, table.get("*", value))
    if name == "split":
        sep, idx = arg.rsplit("|", 1)
        parts = value.split(sep)
        i = int(idx)
        return parts[i] if i < len(parts) else ""
    raise ValueError("知らないフィルタ: " + name)


def fill(template, row, group_rows=None, datdir=None):
    """{列} と {列:フィルタ} を入れる。datfile は全銀ファイル（datdir 内）の 16 進。"""
    def sub(m):
        col, spec = m.group(1), m.group(2)
        if col not in row:
            raise KeyError(col)
        value = row[col]
        if spec:
            name, _, arg = spec.partition("=")
            if name == "datfile":
                if value.startswith("!"):
                    return value
                # datfile=shokomi のように書くと、tests/vectors/<名前>/ の中のファイル（既定は全銀ファイルの zengin/）
                base = os.path.join(os.path.dirname(datdir), arg) if arg else datdir
                with open(os.path.join(base, value), "rb") as f:
                    return f.read().hex()
            group = [r[col] for r in group_rows] if group_rows is not None else [value]
            return _filter(name, arg, value, group)
        return value
    return PLACEHOLDER.sub(sub, template)


def placeholders(template):
    return [m.group(1) for m in PLACEHOLDER.finditer(template)]


def summarize_schedule(table):
    """返済予定表（回|返済額|元金|利息|残高 の行を ; でつないだもの）→ 件数・初回・最終回・返済総額・利息総額。"""
    rows = [r.split("|") for r in table.split(";")] if table else []
    if not rows:
        return "0\t\t\t0\t0"
    tp = sum(int(r[1]) for r in rows)
    ti = sum(int(r[3]) for r in rows)
    return "\t".join([str(len(rows)), "|".join(rows[0]), "|".join(rows[-1]), str(tp), str(ti)])


def expand(entry, vectors_dir, fn_id=""):
    """vectors の 1 つの書き方 → [ {args, expect, label, row} ]（正解表の行ごと）。"""
    path = os.path.join(vectors_dir, entry["file"])
    header, rows = read_table(path)
    datdir = os.path.join(vectors_dir, "zengin")
    dicts = []
    for r in rows:
        d = {h: (r[i] if i < len(r) else "") for i, h in enumerate(header)}
        dicts.append(d)
    for new, spec in (entry.get("lookup") or {}).items():
        _, lrows = read_table(os.path.join(vectors_dir, spec["file"]))
        lh = read_table(os.path.join(vectors_dir, spec["file"]))[0]
        groups = {}
        for r in lrows:
            ld = {h: (r[i] if i < len(r) else "") for i, h in enumerate(lh)}
            groups.setdefault(ld[spec["key"]], []).append(ld[spec["value"]])
        for d in dicts:
            d[new] = spec.get("sep", ";").join(groups.get(d[spec["key"]], []))
    when, unless = entry.get("when") or {}, entry.get("unless") or {}
    sel = [d for d in dicts
           if all(d.get(k) == v for k, v in when.items()) and not any(d.get(k) == v for k, v in unless.items())]
    group_by = entry.get("group_by")
    groups = None
    if group_by:
        groups, order = {}, []
        for d in sel:
            if d[group_by] not in groups:
                order.append(d[group_by])
            groups.setdefault(d[group_by], []).append(d)
        sel = [groups[k][0] for k in order]
    cases = []
    for n, d in enumerate(sel):
        g = groups[d[group_by]] if group_by else None
        args = [fill(a, d, g, datdir) for a in entry["args"]]
        expect = fill(entry["expect"], d, g, datdir)
        if entry.get("summary") == "schedule":
            first = expect.split("\t")[0]
            if first.startswith("!"):
                expect = first
        if entry.get("calc"):
            if "!" in expect:
                continue
            m = re.match(r"^(-?\d+)([+-])(-?\d+)$", expect)
            a, op, b = int(m.group(1)), m.group(2), int(m.group(3))
            expect = str(a + b if op == "+" else a - b)
        if expect in ERRORS:
            expect = "!" + expect
        label = "%s:%d" % (entry["file"], n + 1)
        cases.append({"args": args, "expect": expect, "label": label, "entry": entry})
    return cases
