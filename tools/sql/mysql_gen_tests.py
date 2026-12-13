#!/usr/bin/env python3
"""SQL 版（MySQL）のテスト用 SQL を、共通の正解表から生成する。

  python3 tools/sql/mysql_gen_tests.py --out DIR [--modules dates,text,number,money,tax,law,medical,finance,nayose] [--vectors tests/vectors]

DIR に tests.sql を 1 つ書き出す（mysql クライアントでそのまま流せる）。流すと、関数ごとに正解表の全行を呼んで
期待値と比べ、最後に「成功 n / 失敗 n」（と失敗の中身）を出す。
- 呼び出しと期待値の展開は tools/vectorlib.py と catalog/functions.json（実行役の適合テストと同じ）を使う。
- 期待値の「!RANGE」「!INVALID」「!PARSE」「!INVALID@位置」は、SIGNAL のメッセージの「: 」（コロンと空白）より前と比べる。
  MySQL の日付の入口が弾く「Incorrect date value」（2100-02-29 のような存在しない日）は !INVALID として扱う。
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
from runner_conformance import unescape  # noqa: E402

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


def case_block(module, label, expect, expr):
    return ("  BEGIN\n"
            "    DECLARE EXIT HANDLER FOR SQLEXCEPTION\n"
            "    BEGIN\n"
            "      GET DIAGNOSTICS CONDITION 1 @m = MESSAGE_TEXT;\n"
            "      CALL hikarikit_test.rec(%s, %s, %s, IF(LOWER(@m) LIKE 'incorrect date%%', '!INVALID', CONCAT('!', SUBSTRING_INDEX(@m, ': ', 1))));\n"
            "    END;\n"
            "    CALL hikarikit_test.rec(%s, %s, %s, %s);\n"
            "  END;\n" % (lit(module), lit(label), lit(expect), lit(module), lit(label), lit(expect), expr))


HEADER = """-- JP Hikari Kit SQL 版（MySQL）のテスト（tools/sql/mysql_gen_tests.py で生成。手で編集しない）
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
DROP DATABASE IF EXISTS hikarikit_test;
CREATE DATABASE hikarikit_test DEFAULT CHARACTER SET utf8mb4 DEFAULT COLLATE utf8mb4_0900_bin;
USE hikarikit_test;
CREATE TABLE results (
  id INT AUTO_INCREMENT PRIMARY KEY,
  module VARCHAR(20), label VARCHAR(200), ok TINYINT, n INT DEFAULT 1,
  expected LONGTEXT, got LONGTEXT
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
CREATE PROCEDURE rec(p_module VARCHAR(20), p_label VARCHAR(200), p_expected LONGTEXT, p_got LONGTEXT)
BEGIN
  INSERT INTO results (module, label, ok, expected, got)
  VALUES (p_module, p_label, IFNULL(BINARY p_expected = BINARY p_got, 0), p_expected, p_got);
END$$
DELIMITER ;
"""

FOOTER = """
SELECT CONCAT('MODULE ', module, ' 成功 ', SUM(n * ok), ' / 失敗 ', SUM(n * (1 - ok))) FROM results GROUP BY module ORDER BY MIN(id);
SELECT CONCAT('FAIL ', label, ' | 期待 ', IFNULL(expected, 'NULL'), ' | 結果 ', IFNULL(got, 'NULL')) FROM results WHERE ok = 0 ORDER BY id LIMIT 30;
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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--modules", default="dates,text,number,money,tax,law,medical,finance,nayose")
    ap.add_argument("--vectors", default=os.environ.get("HIKARIKIT_VECTORS") or os.path.join(ROOT, "tests", "vectors"))
    a = ap.parse_args()
    mods = a.modules.split(",")
    with open(os.path.join(ROOT, "catalog", "functions.json"), encoding="utf-8") as f:
        functions = [fn for fn in json.load(f)["functions"] if fn["module"] in mods]

    cases = []  # (module, label, expect, expr)
    for fn in functions:
        for v in fn["vectors"]:
            for c in vectorlib.expand(v, a.vectors, fn["id"]):
                cases.append((fn["module"], "%s %s" % (fn["id"], c["label"]), c["expect"], call_sql(fn, c["args"], v)))
        ex = fn.get("example")
        if ex:
            exp = ex["result"] if "result" in ex else ex["error"]
            if fn["returns"] == "string" and "result" in ex:
                exp = unescape(exp)
            if fn["returns"] == "bool" and "result" in ex:
                pass
            cases.append((fn["module"], "%s example" % fn["id"], exp, call_sql(fn, ex["args"], None)))
    for m, label, exp, expr in EXTRA:
        if m in mods:
            cases.append((m, label, exp, expr))

    out = [HEADER]
    for k in range(0, len(cases), CASES_PER_PROC):
        chunk = cases[k:k + CASES_PER_PROC]
        name = "chunk_%d" % (k // CASES_PER_PROC + 1)
        out.append("DELIMITER $$\nCREATE PROCEDURE %s()\nBEGIN\n" % name)
        for m, label, exp, expr in chunk:
            out.append(case_block(m, label, exp, expr))
        out.append("END$$\nDELIMITER ;\nCALL %s();\nDROP PROCEDURE %s;\n" % (name, name))
    if "dates" in mods:
        out.append(holidays_all_days(a.vectors))
    if "dates" in mods and "dates_calendar" in mods:
        out.append(HOLIDAY_TABLE_CHECK)
    out.append(FOOTER)
    os.makedirs(a.out, exist_ok=True)
    path = os.path.join(a.out, "tests.sql")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("".join(out))
    print("書き出し: %s（%d 件 + 祝日の全日）" % (path, len(cases)))


if __name__ == "__main__":
    main()
