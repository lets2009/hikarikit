#!/usr/bin/env python3
"""実行役（ランナー）の適合テスト。どの言語の実行役でもこれで確かめる。

  python3 tools/runner_conformance.py --lang python                 目録（catalog.json）の runner の命令で起動して流す
  python3 tools/runner_conformance.py --lang python --root DIR      書き出したフォルダの実行役を流す
  python3 tools/runner_conformance.py -- python3 python/runner/runner.py     起動の命令を直接指定する
  オプション: --fn id,id（関数を絞る）・--skip-module m,m（モジュールを外す）・--max-fail N（失敗の表示件数。既定 5）・--strict（実行役が持たない関数があれば失敗）・
            --cwd DIR（命令を流す場所。--lang なしのとき）・--build（--lang のとき、先にビルドの命令を流す）・
            --csv FILE（関数ごとの結果を CSV に書く。検証報告書の元データ）・--encoding NAME（-- で命令を直接指定するときの文字コード。既定 utf-8。--lang では目録の runner の encoding）

実行役の文字コード: 既定は UTF-8。目録の runner に "encoding": "cp932" がある言語（COBOL）には、送る前に CP932 へ、
受けた後に UTF-8 へ直す。CP932 で表せない文字（Java の MS932 と違う 5 文字 U+0080・U+F8F0〜U+F8F3 を含む）を含む
呼び出しは送らずに「対応外」と数える（失敗にしない）。実行役が !UNSUPPORTED を返した呼び出しも「対応外」
（その言語の桁・表の大きさに入らない値。理由は種類ごとに数える）。

catalog/functions.json の vectors（正解表との対応）から、関数ごとの呼び出しと期待値を作って実行役に流し、
全件を照合する。functions.json の example（例）も流す。実行役が !list で答えない関数は「飛ばした」と数える
（組み立てで一部のモジュールだけ入れた場合）。終了コード: 全部合格なら 0、失敗があれば 1、実行役が動かなければ 2。
Python 3.9 以上・標準ライブラリだけ。取り決めは docs/runner-protocol.md。
"""
import argparse
import json
import os
import subprocess
import sys
import threading
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import vectorlib  # noqa: E402

BATCH = 300

# Java の MS932 と違う 5 文字（Python の cp932 には 1 バイトで割り当てがある）。CP932 では表せない扱いにする
CP932_EXCLUDED = {0x80, 0xF8F0, 0xF8F1, 0xF8F2, 0xF8F3}


def encode_text(text, encoding):
    """text を encoding のバイト列にする。表せない文字があれば (None, 理由)。
    CP932 は「往復しても変わらない文字」だけを表せるとする（tools/gen_cp932_table.py と同じ決まり）。"""
    if encoding == "utf-8":
        return text.encode("utf-8"), None
    out = bytearray()
    for ch in text:
        if ord(ch) in CP932_EXCLUDED:
            return None, "CP932 で表せない文字 U+%04X" % ord(ch)
        try:
            b = ch.encode("cp932")
            ok = b.decode("cp932") == ch
        except (UnicodeEncodeError, UnicodeDecodeError):
            ok = False
        if not ok:
            return None, "CP932 で表せない文字 U+%04X" % ord(ch)
        out += b
    return bytes(out), None


def escape(s):
    return s.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r")


def unescape(s):
    out, i = [], 0
    while i < len(s):
        if s[i] == "\\" and i + 1 < len(s) and s[i + 1] in "tnr\\":
            out.append({"t": "\t", "n": "\n", "r": "\r", "\\": "\\"}[s[i + 1]])
            i += 2
        else:
            out.append(s[i])
            i += 1
    return "".join(out)


def wire_arg(param, value):
    """正解表の値 → 実行役に送る書き方（型で決まる）。"""
    t = param["type"]
    if value == "!NULL":
        return value
    if t == "bool":
        return {"1": "true", "0": "false"}.get(value, value)
    if t == "string":
        return escape(value)
    return value


class Runner:
    def __init__(self, argv, cwd, encoding="utf-8"):
        self.encoding = encoding
        self.p = subprocess.Popen(argv, cwd=cwd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.PIPE)
        self.err = []
        threading.Thread(target=lambda: self.err.extend(self.p.stderr.readlines()), daemon=True).start()

    def send(self, lines, timeout=180):
        """lines を送って、同じ数の応答を読む。"""
        data = ("\n".join(lines) + "\n").encode(self.encoding)
        timer = threading.Timer(timeout, self.p.kill)
        timer.start()
        try:
            w = threading.Thread(target=self._write, args=(data,), daemon=True)
            w.start()
            out = []
            for _ in lines:
                raw = self.p.stdout.readline()
                if not raw:
                    raise RuntimeError("実行役が応答の途中で終わりました（%d/%d 行）。標準エラー: %s"
                                       % (len(out), len(lines), b"".join(self.err[-5:]).decode("utf-8", "replace")))
                out.append(raw.rstrip(b"\n").decode(self.encoding, errors="replace"))
            return out
        finally:
            timer.cancel()

    def _write(self, data):
        try:
            self.p.stdin.write(data)
            self.p.stdin.flush()
        except (BrokenPipeError, OSError):
            pass

    def close(self):
        try:
            self.p.stdin.write(b"!quit\n")
            self.p.stdin.flush()
            self.p.stdin.close()
        except (BrokenPipeError, OSError):
            pass
        try:
            self.p.wait(timeout=10)
        except subprocess.TimeoutExpired:
            self.p.kill()


def decode_reply(reply, ret, wire=False):
    """応答の 1 行 → (種類, 値)。種類は ok / err / bad。wire（正解表が実行役の書き方のまま）なら string も戻さない。"""
    parts = reply.split("\t")
    if parts[0] == "OK":
        v = parts[1] if len(parts) > 1 else ""
        return "ok", unescape(v) if ret == "string" and not wire else v
    if parts[0] == "ERR" and len(parts) >= 2:
        return "err", parts[1]
    return "bad", reply


def build_cases(functions, vectors_dir, only, supported, encoding="utf-8", unrep=None, unrep_fn=None):
    """unrep: 文字コードに直せず送らなかった呼び出しの理由を数える辞書（理由 → 件数）。unrep_fn: 関数の id → 件数（CSV 用）。"""
    cases, skipped = [], []
    for f in functions:
        if only and f["id"] not in only:
            continue
        if supported is not None and f["id"] not in supported:
            skipped.append(f["id"])
            continue
        params = f["params"]
        for v in f["vectors"]:
            for c in vectorlib.expand(v, vectors_dir, f["id"]):
                # wire: 正解表の値が実行役の書き方のまま（拡充の新しいモジュール。docs/runner-protocol.md）
                args = list(c["args"]) if v.get("wire") else [wire_arg(p, a) for p, a in zip(params, c["args"])]
                line = "\t".join([f["id"]] + args)
                if encoding != "utf-8":
                    _, why = encode_text(line, encoding)
                    if not why:
                        _, why = encode_text(c["expect"], encoding)
                        why = why and "期待値が " + why
                    if why:
                        if unrep is not None:
                            unrep[why] = unrep.get(why, 0) + 1
                        if unrep_fn is not None:
                            unrep_fn[f["id"]] = unrep_fn.get(f["id"], 0) + 1
                        continue
                cases.append({"fn": f, "kind": "vectors", "label": c["label"], "entry": v, "expect": c["expect"],
                              "line": line})
        ex = f.get("example")
        if ex:
            exp = ex["result"] if "result" in ex else ex["error"]
            if f["returns"] == "string" and "result" in ex:
                exp = unescape(exp)
            line = "\t".join([f["id"]] + ex["args"])
            if encoding != "utf-8" and (encode_text(line, encoding)[1] or encode_text(exp, encoding)[1]):
                continue
            cases.append({"fn": f, "kind": "example", "label": "example", "entry": {}, "expect": exp,
                          "line": line})
    return cases, skipped


def judge(case, reply):
    f, entry = case["fn"], case["entry"]
    kind, value = decode_reply(reply, f["returns"], bool(entry.get("wire")))
    if kind == "bad":
        return False, "応答の形が不正: " + reply
    if kind == "ok":
        if value == "!NULL" and entry.get("null_as"):
            value = entry["null_as"]
        elif entry.get("summary") == "schedule":
            value = vectorlib.summarize_schedule(value)
    return value == case["expect"], value


def write_csv(path, meta, functions, only, results, unsup, unrep_fn, skipped):
    """関数ごとの結果を CSV に書く（build/verify/conformance_<言語>.csv。docs/verification-report-format.md）。"""
    import csv
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["lang", "language_version", "runner_version", "module", "function", "pass", "fail", "unsupported", "skipped"])
        for f in functions:
            if only and f["id"] not in only:
                continue
            fid = f["id"]
            r = results.get(fid, [0, 0])
            w.writerow([meta.get("lang", ""), meta.get("language_version", ""), meta.get("runner_version", ""),
                        f["module"], fid, r[0], r[1], unsup.get(fid, 0) + unrep_fn.get(fid, 0),
                        1 if fid in skipped else 0])


# 境目の取り決め（docs/boundary-rules.md）。正解表の形では書きにくい、実行役の読み取りと判定の順の確かめ。
# (説明, 送る行, 期待)。期待が "!X" なら ERR の種類だけ、"=値" なら OK の値（送る書き方のまま）と完全一致。
# 実行役が持たない関数の行は飛ばす。--no-boundary で全部飛ばす。
BOUNDARY = [
    ("日付の全角数字は形の誤り", "dates.ages.age\t2000-01-0１\t2020-01-01", "!PROTOCOL"),
    ("list:date の要素の全角数字は形の誤り", "dates.business_calendar.is_business_day\t2026-12-01\t7\t2026-08-1３", "!PROTOCOL"),
    ("list:long の要素の全角数字は形の誤り", "tsugo.combination.find\t５|5\t5\t", "!PROTOCOL"),
    ("long の全角数字は形の誤り", "money.tax.round\t１0\t3\t0", "!PROTOCOL"),
    ("整数の + は形の誤り", "money.tax.round\t+10\t3\t0", "!PROTOCOL"),
    ("int は 32 ビットまで", "dates.calc.add_days\t2026-01-01\t2147483648", "!PROTOCOL"),
    ("long は 64 ビットまで", "money.tax.round\t9223372036854775808\t3\t0", "!PROTOCOL"),
    ("long の最小値 −2^63 は範囲外", "money.tax.round\t-9223372036854775808\t3\t0", "!INVALID"),
    ("long の最小値 −2^63 は範囲外（3 桁区切り）", "money.kanji_numbers.with_commas\t-9223372036854775808", "!INVALID"),
    ("インボイスの行の列の数の誤りは形の誤り", "money.tax.invoice\t10|1000;10\tfalse\t0", "!PROTOCOL"),
    ("インボイスの欄の全角数字は不正", "money.tax.invoice\t10|１000\tfalse\t0", "!INVALID"),
    ("インボイスの欄の + は不正", "money.tax.invoice\t10|+10\tfalse\t0", "!INVALID"),
    ("インボイスの空の欄は不正", "money.tax.invoice\t10|\tfalse\t0", "!INVALID"),
    ("インボイスの欄は 64 ビットまで", "money.tax.invoice\t10|9223372036854775808\tfalse\t0", "!INVALID"),
    ("インボイスは行の順に 列の数 → 欄", "money.tax.invoice\t1０|1000;10\tfalse\t0", "!INVALID"),
    ("インボイスは列挙の番号が表より先", "money.tax.invoice\t10\tfalse\t9", "!INVALID"),
    ("祝日の名前: 範囲外の年は RANGE（!NULL ではない）", "dates.holidays.name_of\t1954-12-31", "!RANGE"),
    ("列挙の番号の検査は範囲の検査より先", "dates.wareki.format\t1872-12-31\t-1", "!INVALID"),
    ("列挙の番号の検査は範囲の検査より先（年月日の足し算）", "dates.calc.add_ymd\t1919-02-28\t37\t99999999\t17\t1000", "!INVALID"),
    ("flags の負の数は 32 ビットの並びとして受ける", "text.kana.to_hankaku\tア\t-1", "=ｱ"),
    ("都道府県コードが不正なら値なし", "number.public_codes.prefecture_name\tﾗｶﾛ", "=!NULL"),
]


def check_boundary(argv, cwd, supported, encoding="utf-8"):
    """境目の取り決めを新しく起動した実行役に流し、失敗の一覧 [(説明, 行, 期待, 結果)] を返す。
    実行役が落ちた・止まった行は失敗に数えて、起動し直して続ける。"""
    bad = []
    r = Runner(argv, cwd, encoding)
    try:
        r.send(["!hello"], 60)
    except RuntimeError as e:
        r.close()
        return [("起動", "!hello", "OK", str(e)[:120])]
    for label, line, want in BOUNDARY:
        if line.split("\t")[0] not in supported:
            continue
        if encoding != "utf-8" and (encode_text(line, encoding)[1] is not None or encode_text(want, encoding)[1] is not None):
            continue
        try:
            rep = r.send([line], 20)[0]
        except RuntimeError as e:
            bad.append((label, line, want, "応答なし・異常終了: " + str(e)[:80]))
            try:
                r.p.kill()
            except Exception:
                pass
            r = Runner(argv, cwd, encoding)
            continue
        if rep.startswith("ERR\t!UNSUPPORTED"):
            continue
        p = rep.split("\t")
        if want.startswith("="):
            ok = p[0] == "OK" and len(p) > 1 and p[1] == want[1:]
        else:
            ok = p[0] == "ERR" and len(p) > 1 and p[1].split("@")[0] == want
        if not ok:
            bad.append((label, line, want, rep))
    r.close()
    return bad


def run(argv, cwd, functions, vectors_dir, only, strict, max_fail, encoding="utf-8", csv_path=None, meta=None,
        boundary=True):
    t0 = time.time()
    r = Runner(argv, cwd, encoding)
    try:
        hello = r.send(["!hello"], 60)[0].split("\t")
        if hello[:2] != ["OK", "hikarikit-runner"] or len(hello) < 5:
            print("エラー: !hello の応答が取り決めと違います: %r" % hello, file=sys.stderr)
            return 2
        listed = r.send(["!list"], 60)[0].split("\t")
        if listed[0] != "OK":
            print("エラー: !list の応答が取り決めと違います", file=sys.stderr)
            return 2
        supported = set(listed[1].split("|")) if len(listed) > 1 and listed[1] else set()
        known = {f["id"] for f in functions}
        extra = sorted(supported - known)
        print("実行役: %s %s 版（関数 %s 個）" % (hello[2], hello[3], hello[4]))
        if hello[4] != str(len(supported)):
            print("エラー: !hello の関数の数 %s と !list の数 %d が違います" % (hello[4], len(supported)),
                  file=sys.stderr)
            return 1
        unrep = {}
        unrep_fn = {}
        cases, skipped = build_cases(functions, vectors_dir, only, supported, encoding, unrep, unrep_fn)
        # !PROTOCOL の確かめ（一覧に無い関数・引数の数の誤り・型の誤り）
        proto = [("知らない関数", "no.such.function\t1", True),
                 ("引数が少ない", functions[0]["id"] if functions[0]["id"] in supported else sorted(supported)[0], True)]
        for label, line, _ in proto:
            rep = r.send([line], 60)[0]
            if not rep.startswith("ERR\t!PROTOCOL"):
                print("失敗: 取り決め（%s）: %r に !PROTOCOL を返すはずが %r" % (label, line, rep))
                return 1
        results = {}   # fn id -> [pass, fail, 対応外]
        fails = {}
        unsup = {}     # 実行役が !UNSUPPORTED を返した呼び出し（関数 id → 件数）
        for i in range(0, len(cases), BATCH):
            chunk = cases[i:i + BATCH]
            replies = r.send([c["line"] for c in chunk])
            for c, rep in zip(chunk, replies):
                if rep.startswith("ERR\t!UNSUPPORTED"):
                    unsup[c["fn"]["id"]] = unsup.get(c["fn"]["id"], 0) + 1
                    results.setdefault(c["fn"]["id"], [0, 0])
                    continue
                ok, got = judge(c, rep)
                st = results.setdefault(c["fn"]["id"], [0, 0])
                st[0 if ok else 1] += 1
                if not ok:
                    fails.setdefault(c["fn"]["id"], []).append((c, got))
    except RuntimeError as e:
        print("エラー: " + str(e), file=sys.stderr)
        return 2
    finally:
        r.close()
    bbad = check_boundary(argv, cwd, supported if only is None else {x for x in supported if x in only}, encoding) if boundary else []

    if csv_path:
        write_csv(csv_path, dict(meta or {}, runner_version=hello[3]), functions, only, results, unsup, unrep_fn, set(skipped))
    npass = sum(v[0] for v in results.values())
    nfail = sum(v[1] for v in results.values())
    by_mod = {}
    for f in functions:
        if f["id"] in results:
            m = by_mod.setdefault(f["module"], [0, 0, 0, 0])
            m[0] += 1
            m[1] += results[f["id"]][0]
            m[2] += results[f["id"]][1]
            m[3] += unsup.get(f["id"], 0)
    nunrep = sum(unrep.values())
    nunsup = sum(unsup.values())
    print("\nモジュール別:")
    show_na = bool(nunrep or nunsup)
    for m, (nf, p, x, u) in by_mod.items():
        print("  %-8s 関数 %3d  合格 %6d  失敗 %d%s" % (m, nf, p, x, ("  対応外 %d" % u) if show_na else ""))
    for fid, items in fails.items():
        print("\n失敗: %s（%d 件）" % (fid, len(items)))
        for c, got in items[:max_fail]:
            line = c["line"].replace("\t", " | ")
            print("  [%s] 引数=%s\n    期待=%s\n    結果=%s" % (c["label"], line[len(fid) + 3:][:200], c["expect"][:200],
                                                           str(got)[:200]))
        if len(items) > max_fail:
            print("  …ほか %d 件" % (len(items) - max_fail))
    for label, line, want, got in bbad:
        print("\n失敗: 境目の取り決め（%s。docs/boundary-rules.md）\n  行=%s\n  期待=%s\n  結果=%s"
              % (label, line.replace("\t", " | "), want.lstrip("="), got.replace("\t", " | ")[:200]))
    if skipped:
        print("\n飛ばした関数（この実行役が持たない）: %d 個" % len(skipped))
        print("  " + ", ".join(skipped[:12]) + (" …" if len(skipped) > 12 else ""))
    if extra:
        print("\n注意: functions.json に無い関数を持っています: " + ", ".join(extra))
    if nunrep:
        print("\n文字コード（%s）に直せず送らなかった呼び出し（対応外）: %d 件" % (encoding, nunrep))
        for why, n in sorted(unrep.items(), key=lambda x: -x[1])[:8]:
            print("  %s: %d 件" % (why, n))
    if nunsup:
        print("\n実行役が !UNSUPPORTED を返した呼び出し（対応外。桁・表の大きさに入らない値）: %d 件" % nunsup)
        for fid, n in sorted(unsup.items(), key=lambda x: -x[1])[:12]:
            print("  %s: %d 件" % (fid, n))
    print("\n関数 %d 個・照合 %d 件: 合格 %d・失敗 %d・対応外 %d・飛ばした関数 %d（%.1f 秒）"
          % (len(results), npass + nfail, npass, nfail, nunrep + nunsup, len(skipped), time.time() - t0))
    if bbad:
        print("境目の取り決め: %d 件のうち %d 件が違います" % (len(BOUNDARY), len(bbad)))
    if nfail or bbad or (strict and skipped):
        print("不合格")
        return 1
    print("全件合格")
    return 0


def main():
    argv = sys.argv[1:]
    cmd = None
    if "--" in argv:
        i = argv.index("--")
        argv, cmd = argv[:i], argv[i + 1:]
    ap = argparse.ArgumentParser(description="実行役の適合テスト")
    ap.add_argument("--lang", help="目録 catalog.json の runner の命令を使う言語")
    ap.add_argument("--root", default=ROOT, help="実行役のあるフォルダ（元のリポジトリか書き出したフォルダ）")
    ap.add_argument("--catalog", default=os.path.join(ROOT, "catalog", "catalog.json"))
    ap.add_argument("--functions", default=os.path.join(ROOT, "catalog", "functions.json"))
    ap.add_argument("--vectors", default=os.path.join(ROOT, "tests", "vectors"))
    ap.add_argument("--cwd", help="命令を流す場所（--lang なしのとき。既定は現在地）")
    ap.add_argument("--fn", help="関数の id（カンマ区切り）")
    ap.add_argument("--max-fail", type=int, default=5)
    ap.add_argument("--skip-module", help="対象から外すモジュール（カンマ区切り。実行役がまだ持たないモジュール用）")
    ap.add_argument("--strict", action="store_true")
    ap.add_argument("--build", action="store_true", help="先にビルドの命令を流す")
    ap.add_argument("--csv", help="関数ごとの結果を CSV に書く（検証報告書の元データ。docs/verification-report-format.md）")
    ap.add_argument("--encoding", default="utf-8", help="実行役の文字コード（-- で命令を直接指定するとき）")
    ap.add_argument("--no-boundary", action="store_true", help="境目の取り決め（docs/boundary-rules.md）の確かめを飛ばす")
    a = ap.parse_args(argv)
    encoding = a.encoding
    with open(a.functions, encoding="utf-8") as f:
        functions = json.load(f)["functions"]
    cwd = a.cwd
    meta = {"lang": a.lang or "custom"}
    if a.lang:
        with open(a.catalog, encoding="utf-8") as f:
            lang = json.load(f)["languages"].get(a.lang)
        if not lang or "runner" not in lang:
            print("エラー: 目録に %s の runner がありません" % a.lang, file=sys.stderr)
            return 2
        rn = lang["runner"]
        cwd = os.path.join(a.root, rn.get("dir", lang["dir"]))
        if a.build and rn.get("build"):
            print("ビルド: %s（%s）" % (" ".join(rn["build"]), cwd))
            if subprocess.call(rn["build"], cwd=cwd) != 0:
                print("エラー: ビルドに失敗しました", file=sys.stderr)
                return 2
        cmd = rn["run"]
        encoding = rn.get("encoding", "utf-8")
        if a.csv and rn.get("version"):
            try:
                out = subprocess.run(rn["version"], capture_output=True, text=True, timeout=60).stdout.strip().splitlines()
                meta["language_version"] = out[0] if out else ""
            except Exception:
                pass
    if not cmd:
        ap.error("--lang か、-- のあとに起動の命令が要ります")
    only = set(a.fn.split(",")) if a.fn else None
    if a.skip_module:   # 実行役がまだ持たないモジュールを対象から外す（--strict の「持たない関数」にも数えない）
        skip = set(a.skip_module.split(","))
        keep = {f["id"] for f in functions if f["module"] not in skip}
        only = keep if only is None else (only & keep)
    return run(cmd, cwd, functions, a.vectors, only, a.strict, a.max_fail, encoding, a.csv, meta, boundary=not a.no_boundary)


if __name__ == "__main__":
    sys.exit(main())
