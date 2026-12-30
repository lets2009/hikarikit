#!/usr/bin/env python3
"""SQL 版（MySQL）のテスト用 SQL を、共通の正解表から生成する。

  python3 tools/sql/mysql_gen_tests.py --out DIR [--modules dates,text,number,money,tax,law,medical,finance,nayose] [--vectors tests/vectors]

DIR に tests.sql を 1 つ書き出す（mysql クライアントでそのまま流せる）。流すと、関数ごとに正解表の全行を呼んで
期待値と比べ、最後に「成功 n / 失敗 n」（と失敗の中身）を出す。
- 呼び出しと期待値の展開は tools/vectorlib.py と catalog/functions.json（実行役の適合テストと同じ）を使う。
- 期待値の「!RANGE」「!INVALID」「!PARSE」「!INVALID@位置」は、SIGNAL のメッセージの「: 」（コロンと空白）より前と比べる。
  MySQL の日付の入口が弾く「Incorrect date value」（2100-02-29 のような存在しない日）は !INVALID として扱う。
- エラーの番号: メッセージは `種類: [HK-TAX-0001] 文面`。エラーを期待する件は、手本（Python 版）の実行役に同じ呼び出しを聞いて番号を足し
  （tools/sql/error_codes.py。期待値は `!INVALID[HK-TAX-0001]`）、種類と番号の両方で比べる。正本（catalog/error-codes/）の「起こす例」も足す。
  手本から番号へ戻せない件（NULL を渡す件・日付型に入らない引数など）は種類だけで比べ、その件数を最後に出す（黙って減らさない）。
  手本の実行役が無い場所（組み立てツールで書き出したフォルダなど）では、今までどおり種類だけで比べる。
- --fuzz N: 関数ごとに N 件の入力（tools/diff_fuzz.py と同じ作り方）を手本に聞いて、止まる・止まらない・種類・番号が同じかを確かめる件を足す。
- 関数名は catalog の id の「.」を「_」にしたもの（例 dates.wareki.format → dates_wareki_format）。
  表を返す関数（money.tax.invoice・law.inheritance.*_shares・finance.loan.*・nayose.nayose.company_parts）は、JSON を返す関数と
  「; と | でつないだ文字列」を返す <同じ名前>_text の組で、正解表との照合は _text で行う
  （返済予定表の「件数・初回・最終回・合計」の要約は、JSON 版と _text 版の両方から作る）。
- 祝日は 1955〜2027 年の全日を内閣府の表と照合する（載っていない日は祝日でない）。
Python 3.9 以上・標準ライブラリだけ。生成物は流したら捨てる（コミットしない）。
"""
import argparse
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import vectorlib  # noqa: E402
import runner_conformance as rc  # noqa: E402
from runner_conformance import unescape  # noqa: E402

LANG_KEY = "sql-mysql"
try:   # 手本の実行役と正本があるとき（リポジトリ）だけ、番号まで比べる
    sys.path.insert(0, os.path.join(ROOT, "tools", "sql"))
    import error_codes  # noqa: E402
    _argv, _cwd = error_codes.python_runner()
    HAVE_REF = os.path.isdir(_cwd) and os.path.isdir(os.path.join(ROOT, "catalog", "error-codes"))
except Exception:   # noqa: BLE001
    error_codes, HAVE_REF = None, False

CASES_PER_PROC = 100
# 表を返す関数（正解表の型が string でも、行の並びを返すもの）。JSON 版と _text 版の組
TABLE_FNS = {"money.tax.invoice", "nayose.nayose.company_parts"}
# 日付の拡充の 4 モジュール: returns が list・table の関数は、JSON 版と _text 版の組
EXT_MODULES = {"dates_calc", "dates_text", "dates_calendar", "koyomi"}
SAFE = re.compile(r"^[A-Za-z0-9 .:;|_/,+!@-]*$")


def sql_name(fn, text=False):
    name = fn["id"].replace(".", "_")
    is_table = fn["id"] in TABLE_FNS or (fn["module"] in EXT_MODULES and fn["returns"] in ("list", "table"))
    return name + "_text" if text and is_table else name


def lit(s):
    """文字列リテラル。安全な ASCII はそのまま、それ以外は 16 進（文字化け・エスケープの事故を避ける）。"""
    if SAFE.match(s):
        return "'" + s + "'"
    return "_utf8mb4 X'" + s.encode("utf-8").hex() + "'"


def arg_sql(param, value):
    if value == "!NULL":
        return "NULL"
    t = param["type"]
    if t in ("int", "long", "enum"):
        if not re.match(r"^-?\d+$", value):
            raise ValueError("整数でない引数: %r" % value)
        return value
    if t == "bool":
        return {"1": "1", "true": "1", "0": "0", "false": "0"}[value]
    return lit(value)


def call_sql(fn, args, entry):
    argl = ", ".join(arg_sql(p, a) for p, a in zip(fn["params"], args))
    call = "hikarikit.%s(%s)" % (sql_name(fn, True), argl)
    if entry and entry.get("summary") == "schedule":
        # 返済予定表: JSON 版と _text 版を両方呼び、件数・初回・最終回・合計に要約して比べる
        call = "hikarikit_test.sched(hikarikit.%s(%s), %s)" % (sql_name(fn), argl, call)
    r = fn["returns"]
    if r == "bool":
        call = "IF(%s, 'true', 'false')" % call
    elif r == "bytes":
        call = "LOWER(HEX(%s))" % call
    else:
        call = "CAST(%s AS CHAR)" % call
    return "IFNULL(%s, %s)" % (call, lit((entry or {}).get("null_as") or "!NULL"))


def case_block(module, label, expect, expr, mode=None, secrets=()):
    """1 件の照合。エラーは種類（`!INVALID@3` など）で、mode が番号まで比べるもの（error_codes.MODE_CODE）なら番号も（`!INVALID@3[HK-TEXT-0001]`）。
    secrets（渡した金額・日付・文字列）のどれかがエラーの文にそのまま入っていれば、不合格にする。"""
    with_code = bool(error_codes) and mode == error_codes.MODE_CODE
    kind = "SUBSTRING_INDEX(@m, ': ', 1)"
    got = "CONCAT('!', @k, %s)" % ("CONCAT('[', IF(LEFT(@r, 4) = '[HK-' AND LOCATE('] ', @r) > 0, SUBSTRING(@r, 2, LOCATE('] ', @r) - 2), '番号なし'), ']')" if with_code else "''")
    if secrets:
        got = "CONCAT(%s, IF(%s, CONCAT(' 値が文に出ている: ', @m), ''))" % (got, " OR ".join("LOCATE(%s, @r) > 0" % lit(x) for x in secrets))
    m = lit(mode) if mode else "NULL"
    return ("  BEGIN\n"
            "    DECLARE EXIT HANDLER FOR SQLEXCEPTION\n"
            "    BEGIN\n"
            "      GET DIAGNOSTICS CONDITION 1 @m = MESSAGE_TEXT;\n"
            "      SET @k = %s;\n"
            "      SET @r = SUBSTRING(@m, CHAR_LENGTH(@k) + 3);\n"
            "      CALL hikarikit_test.rec(%s, %s, %s, IF(LOWER(@m) LIKE 'incorrect date%%', '!INVALID', %s), %s);\n"
            "    END;\n"
            "    CALL hikarikit_test.rec(%s, %s, %s, %s, %s);\n"
            "  END;\n" % (kind, lit(module), lit(label), lit(expect), got, m, lit(module), lit(label), lit(expect), expr, m))


HEADER = """-- JP Hikari Kit SQL 版（MySQL）のテスト（tools/sql/mysql_gen_tests.py で生成。手で編集しない）
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
DROP DATABASE IF EXISTS hikarikit_test;
CREATE DATABASE hikarikit_test DEFAULT CHARACTER SET utf8mb4 DEFAULT COLLATE utf8mb4_0900_bin;
USE hikarikit_test;
CREATE TABLE results (
  id INT AUTO_INCREMENT PRIMARY KEY,
  module VARCHAR(20), label VARCHAR(200), ok TINYINT, n INT DEFAULT 1,
  expected LONGTEXT, got LONGTEXT,
  mode VARCHAR(100)
);
DELIMITER $$
-- 返済予定表の要約: 件数<TAB>初回の行<TAB>最終回の行<TAB>返済総額<TAB>利息総額（JSON から数え、_text の先頭・末尾の行を使う）
CREATE FUNCTION sched(p_j JSON, p_t TEXT) RETURNS TEXT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE c INT;
  DECLARE tp DECIMAL(40, 0);
  DECLARE ti DECIMAL(40, 0);
  SELECT COUNT(*), IFNULL(SUM(pay), 0), IFNULL(SUM(itr), 0) INTO c, tp, ti
    FROM JSON_TABLE(p_j, '$[*]' COLUMNS (pay BIGINT PATH '$.payment', itr BIGINT PATH '$.interest')) t;
  RETURN CONCAT(c, CHAR(9), SUBSTRING_INDEX(p_t, ';', 1), CHAR(9), SUBSTRING_INDEX(p_t, ';', -1), CHAR(9), tp, CHAR(9), ti);
END$$
CREATE PROCEDURE rec(p_module VARCHAR(20), p_label VARCHAR(200), p_expected LONGTEXT, p_got LONGTEXT, p_mode VARCHAR(100))
BEGIN
  INSERT INTO results (module, label, ok, expected, got, mode)
  VALUES (p_module, p_label, IFNULL(BINARY p_expected = BINARY p_got, 0), p_expected, p_got, p_mode);
END$$
DELIMITER ;
"""

FOOTER = """
SELECT CONCAT('MODULE ', module, ' 成功 ', SUM(n * ok), ' / 失敗 ', SUM(n * (1 - ok))) FROM results GROUP BY module ORDER BY MIN(id);
SELECT CONCAT('FAIL ', label, ' | 期待 ', IFNULL(expected, 'NULL'), ' | 結果 ', IFNULL(got, 'NULL')) FROM results WHERE ok = 0 ORDER BY id LIMIT @@FAILMAX@@;
SELECT CONCAT('MODE ', mode, ' ', SUM(n), ' 件（成功 ', SUM(n * ok), ' / 失敗 ', SUM(n * (1 - ok)), '）') FROM results WHERE mode IS NOT NULL GROUP BY mode ORDER BY (mode <> '番号まで'), mode;
SELECT CONCAT('TOTAL 成功 ', IFNULL(SUM(n * ok), 0), ' / 失敗 ', IFNULL(SUM(n * (1 - ok)), 0)) FROM results;
DROP DATABASE hikarikit_test;
"""


def holidays_all_days(vectors_dir):
    """祝日の全日照合: 内閣府の表の全行を入れて、1955-01-01〜2027-12-31 の毎日を name_of と is_holiday で確かめる。"""
    header, rows = vectorlib.read_table(os.path.join(vectors_dir, "holidays.csv"))
    ins = ",\n".join("('%s', %s)" % (r[0], lit(r[1])) for r in rows)
    return """
CREATE TABLE holidays_expected (d DATE PRIMARY KEY, name VARCHAR(40));
INSERT INTO holidays_expected (d, name) VALUES
%s;
DELIMITER $$
CREATE PROCEDURE check_all_days()
BEGIN
  DECLARE d DATE DEFAULT '1955-01-01';
  DECLARE e VARCHAR(40);
  DECLARE g VARCHAR(40);
  DECLARE g2 TINYINT;
  DECLARE n INT DEFAULT 0;
  DECLARE bad INT DEFAULT 0;
  WHILE d <= '2027-12-31' DO
    SET e = (SELECT name FROM holidays_expected WHERE holidays_expected.d = d);
    SET g = hikarikit.dates_holidays_name_of(d);
    SET g2 = hikarikit.dates_holidays_is_holiday(d);
    IF NOT (g <=> e) OR g2 <> (e IS NOT NULL) THEN
      SET bad = bad + 1;
      INSERT INTO results (module, label, ok, expected, got)
      VALUES ('dates', CONCAT('holidays:all-days:', d), 0, e, g);
    END IF;
    SET n = n + 1;
    SET d = DATE_ADD(d, INTERVAL 1 DAY);
  END WHILE;
  INSERT INTO results (module, label, ok, n, expected, got) VALUES ('dates', 'holidays:all-days (1955-2027 の全日)', 1, n - bad, 'ok', 'ok');
END$$
DELIMITER ;
CALL check_all_days();
DROP PROCEDURE check_all_days;
""" % ins


HOLIDAY_TABLE_CHECK = """
-- 祝日の表 calendar_holiday と既存の dates_holidays_name_of が、1955〜2099 年の全日で同じ（不一致の数を 1 つの SELECT で数える）
SET SESSION cte_max_recursion_depth = 100000;
INSERT INTO results (module, label, ok, n, expected, got)
SELECT 'dates_calendar', 'calendar_holiday_table (1955-2099 の全日で dates_holidays_name_of と同じ)', IF(x.bad = 0, 1, 0), x.total, '0', CAST(x.bad AS CHAR)
FROM (
  WITH RECURSIVE days (d) AS (
    SELECT CAST('1955-01-01' AS DATE) UNION ALL SELECT d + INTERVAL 1 DAY FROM days WHERE d < '2099-12-31'
  )
  SELECT COUNT(*) AS total, SUM(NOT (hikarikit.dates_holidays_name_of(days.d) <=> h.hname)) AS bad
  FROM days LEFT JOIN hikarikit.calendar_holiday h ON h.hday = days.d
) x;
"""


EXTRA = [
    # SQL 版だけの追加の確認: (module, label, expected, expr)
    ("money", "extra:invoice-json", "[{\"net\": 3000, \"tax\": 300, \"rate\": 10, \"gross\": 3300}, {\"net\": 500, \"tax\": 40, \"rate\": 8, \"gross\": 540}]",
     "CAST(hikarikit.money_tax_invoice('10|1000;10|2000;8|500', 0, 0) AS CHAR)"),
    ("money", "extra:invoice-json-table", "10:3000:300:3300;8:500:40:540",
     "(SELECT GROUP_CONCAT(CONCAT(rate, ':', net, ':', tax, ':', gross) ORDER BY ord SEPARATOR ';') FROM JSON_TABLE(hikarikit.money_tax_invoice('10|1000;10|2000;8|500', 0, 0), '$[*]' COLUMNS (ord FOR ORDINALITY, rate INT PATH '$.rate', net BIGINT PATH '$.net', tax BIGINT PATH '$.tax', gross BIGINT PATH '$.gross')) t)"),
    ("nayose", "extra:parts-json-keys", "{\"body\": \"サンプル商事\", \"corp_type\": 1, \"corp_position\": 2}",
     "CAST(hikarikit.nayose_nayose_company_parts('サンプル商事株式会社') AS CHAR)"),
    ("money", "extra:invoice-empty", "", "hikarikit.money_tax_invoice_text('', 0, 0)"),
    ("dates", "extra:closed-days-comma", "0", "CAST(hikarikit.dates_business_calendar_is_business_day('2026-12-08', 7, '2026-12-07,2026-12-08') AS CHAR)"),
    ("text", "extra:null-in-null-out", "!NULL", "IFNULL(CAST(hikarikit.text_kana_to_hankaku(NULL, 15) AS CHAR), '!NULL')"),
]


MODE_UNTYPED = "種類だけ（引数が型つきで書けない）"
MODE_FUZZ = "fuzz"


class VCase(object):
    """tools/sql/error_codes.py に渡す 1 件（手本に聞く入力と、期待値）"""

    def __init__(self, suite, fn, args, expect, null_as=None):
        self.suite, self.fn, self.args, self.expect, self.null_as = suite, fn, args, expect, null_as
        self.code = None
        self.mode = None


def raw_from_typed(args):
    """型つきの引数（error_codes の Case.args）→ call_sql が受ける値（文字列はそのまま・日付や数は文字列）"""
    out = []
    for t, v in args:
        if t == "text" or t == "date":
            out.append(v)
        elif t in ("int", "long"):
            out.append(str(v))
        elif t == "bool":
            out.append("true" if v else "false")
        elif t == "null":
            out.append("!NULL")
        elif t == "dates":
            out.append("|".join(x[1] for x in v))
        elif t == "lines":
            out.append(";".join("%d|%d" % x for x in v))
        else:
            raise ValueError(t)
    return out


def raw_from_wire(fn, wire):
    """実行役に送る書き方（文字列は \\t などで書く）→ call_sql が受ける値"""
    return [unescape(v) if p["type"] == "string" and v != "!NULL" else v for p, v in zip(fn["params"], wire)]


def fuzz_cases(functions, n, seed, mods):
    """関数ごとに n 件の入力（tools/diff_fuzz.py と同じ作り方）を手本に聞き、(関数, 送る書き方の引数, 期待値, 番号まで比べるか) を返す。
    手本が答えた値そのものは比べない（書式は正解表の件が確かめる）。比べるのは「止まる・止まらない」・種類・番号。"""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import diff_fuzz  # noqa: E402
    argv, cwd = error_codes.python_runner()
    runner = rc.Runner(argv, cwd)
    out = []
    try:
        supported = set(runner.send(["!list"], 60)[0].split("\t")[1].split("|"))
        for f in functions:
            if f["id"] not in supported or not f["params"]:
                continue
            hooks = diff_fuzz.load_hooks(f["module"])
            lines = diff_fuzz.make_inputs(f, n, seed, diff_fuzz.build_seeds(f), hooks)
            keep = []
            for l in lines:
                a = l.split("\t")[1:]
                bad = False
                for p, v in zip(f["params"], a):
                    if v == "!NULL" or (p["type"] == "date" and not error_codes._date_ok(v)):
                        bad = True
                    if p["type"] == "list" and p.get("item") == "date" and v and any(not error_codes._date_ok(x) for x in v.split("|")):
                        bad = True
                    if p["type"] in ("table", "bytes"):
                        bad = True
                if not bad:
                    keep.append(l)
            for i in range(0, len(keep), rc.BATCH):
                part = keep[i:i + rc.BATCH]
                for l, reply in zip(part, runner.send(part, 300)):
                    r = reply.split("\t")
                    if r[0] == "ERR":
                        if r[1].startswith("!PROTOCOL") or r[1].startswith("!UNSUPPORTED"):
                            continue
                        import re as _re
                        m = _re.match(r"^\[(HK-[A-Z]+-[0-9]{4})\] ", r[2]) if len(r) > 2 else None
                        if not m:
                            continue
                        out.append((f, l.split("\t")[1:], r[1] + "[" + m.group(1) + "]", True))
                    elif r[0] == "OK":
                        out.append((f, l.split("\t")[1:], "!OK", False))
    finally:
        runner.close()
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--modules", default="dates,text,number,money,tax,law,medical,finance,nayose")
    ap.add_argument("--vectors", default=os.environ.get("HIKARIKIT_VECTORS") or os.path.join(ROOT, "tests", "vectors"))
    ap.add_argument("--fuzz", type=int, default=0, help="関数ごとの入力の件数（手本と突き合わせる。0 なら足さない）")
    ap.add_argument("--fuzz-seed", type=int, default=20261228)
    a = ap.parse_args()
    mods = a.modules.split(",")
    with open(os.path.join(ROOT, "catalog", "functions.json"), encoding="utf-8") as f:
        functions = [fn for fn in json.load(f)["functions"] if fn["module"] in mods]
    fn_by_id = {fn["id"]: fn for fn in functions}

    cases = []  # (module, label, expect, expr, VCase か None)
    for fn in functions:
        for v in fn["vectors"]:
            for c in vectorlib.expand(v, a.vectors, fn["id"]):
                cases.append([fn["module"], "%s %s" % (fn["id"], c["label"]), c["expect"], call_sql(fn, c["args"], v), None, fn,
                              [rc.wire_arg(p, x) for p, x in zip(fn["params"], c["args"])], v])
        ex = fn.get("example")
        if ex:
            exp = ex["result"] if "result" in ex else ex["error"]
            if fn["returns"] == "string" and "result" in ex:
                exp = unescape(exp)
            if fn["returns"] == "bool" and "result" in ex:
                pass
            cases.append([fn["module"], "%s example" % fn["id"], exp, call_sql(fn, ex["args"], None), None, fn, list(ex["args"]), None])

    stats = {}
    if HAVE_REF:
        # エラーを期待する件に、手本の番号を足す（tools/sql/error_codes.py）
        groups = {"vectors": []}
        for c in cases:
            vc = VCase(c[1], c[5]["id"], None, c[2], (c[7] or {}).get("null_as"))
            if error_codes.is_error(vc):
                try:
                    vc.args = error_codes.typed_args(c[5], c[6])   # c[6] は実行役に送る書き方
                except (error_codes.NotTyped, ValueError):
                    vc.args = None
                    c[4] = vc
                    vc.mode = MODE_UNTYPED
                    continue
                c[4] = vc
                groups["vectors"].append(vc)
        # 正本の「起こす例」（番号ごと）のうち、この版が持つ関数のぶん
        import error_codes_sql  # noqa: E402
        have = error_codes_sql.Sql("sql/mysql/src", r"CREATE FUNCTION (\w+)").have()

        def make_case(suite, fid, args, expect):
            return VCase(suite, fid, args, expect)

        n_catalog = error_codes.add_catalog_cases(groups, make_case, {h for h in have if h in fn_by_id}, LANG_KEY, lambda module: "catalog" if module in mods else "_skip")
        groups.pop("_skip", None)
        stats = error_codes.annotate({k: v for k, v in groups.items()})
        kept, dropped = error_codes.finalize_catalog_cases(groups)
        stats = error_codes.count(groups)
        for vc in groups.get("catalog", []):
            fn = fn_by_id[vc.fn]
            raw = raw_from_typed(vc.args)
            cases.append([fn["module"], ("errcode %s %s" % (vc.fn, "|".join(raw)))[:190], vc.expect, call_sql(fn, raw, None), vc, fn, raw, None])
        untyped = sum(1 for c in cases if c[4] is not None and c[4].mode == MODE_UNTYPED)
        if untyped:
            stats[MODE_UNTYPED] = untyped
        print("エラー番号: 正本の例 %d 件のうち %d 件を試験に足した（番号まで比べられない %d 件は足さない）" % (n_catalog, kept, dropped))
    else:
        print("エラー番号: 手本の実行役・正本が無いので、種類だけで比べます")

    if HAVE_REF and a.fuzz > 0:
        n0 = len(cases)
        for fn, wire, expect, with_code in fuzz_cases(functions, a.fuzz, a.fuzz_seed, mods):
            vc = None
            if with_code:
                vc = VCase("fuzz", fn["id"], None, expect)
                vc.mode = error_codes.MODE_CODE
                vc.code = True
                try:
                    vc.args = error_codes.typed_args(fn, wire)
                except (error_codes.NotTyped, ValueError):
                    pass
            call = call_sql(fn, raw_from_wire(fn, wire), None)
            if expect == "!OK":   # 止まらないこと（値は比べない）
                call = "IFNULL(CONCAT(LEFT(%s, 0), '!OK'), '!OK')" % call
            cases.append(["fuzz", ("fuzz %s %s" % (fn["id"], "|".join(wire)))[:190], expect, call, vc, fn, wire, None])
        print("fuzz: %d 件を足した（関数ごとに最大 %d 件）" % (len(cases) - n0, a.fuzz))

    for m, label, exp, expr in EXTRA:
        if m in mods:
            cases.append([m, label, exp, expr, None, None, None, None])

    # 期待値に番号を足す
    final = []
    for m, label, exp, expr, vc, fn, wire, entry in cases:
        mode = None
        if vc is not None and error_codes is not None and vc.mode:
            mode = vc.mode
            if vc.mode == error_codes.MODE_CODE and vc.code and vc.code is not True:
                exp = exp + "[" + vc.code + "]"
        if m == "fuzz":   # MESSAGE_TEXT は 3 バイト文字までなので、4 バイト文字（𠮷・絵文字）は「?」で返る
            exp = "".join("?" if ord(ch) > 0xFFFF else ch for ch in exp)
        final.append((m, label, exp, expr, mode, error_codes.secrets(vc) if mode else []))
    if error_codes:
        print("エラーの文に値が出ていないかも見る件: %d 件" % sum(1 for x in final if x[5]))
    if stats:
        print("エラーを期待した件の比べ方（番号まで比べた件と、種類だけで比べた件）:")
        for k, v in sorted(stats.items(), key=lambda x: (x[0] != (error_codes.MODE_CODE if error_codes else ""), x[0])):
            print("  %s: %d 件" % (k, v))

    out = [HEADER]
    for k in range(0, len(final), CASES_PER_PROC):
        chunk = final[k:k + CASES_PER_PROC]
        name = "chunk_%d" % (k // CASES_PER_PROC + 1)
        out.append("DELIMITER $$\nCREATE PROCEDURE %s()\nBEGIN\n" % name)
        for m, label, exp, expr, mode, sec in chunk:
            out.append(case_block(m, label, exp, expr, mode, sec))
        out.append("END$$\nDELIMITER ;\nCALL %s();\nDROP PROCEDURE %s;\n" % (name, name))
    if "dates" in mods:
        out.append(holidays_all_days(a.vectors))
    if "dates" in mods and "dates_calendar" in mods:
        out.append(HOLIDAY_TABLE_CHECK)
    out.append(FOOTER.replace("@@FAILMAX@@", str(int(os.environ.get("HIKARIKIT_FAIL_MAX", "30")))))
    os.makedirs(a.out, exist_ok=True)
    path = os.path.join(a.out, "tests.sql")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("".join(out))
    print("書き出し: %s（%d 件 + 祝日の全日）" % (path, len(final)))


if __name__ == "__main__":
    main()
