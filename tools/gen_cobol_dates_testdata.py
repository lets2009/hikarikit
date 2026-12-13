#!/usr/bin/env python3
"""COBOL 版「日付の拡充」（dates_calc・dates_text・dates_calendar・koyomi）のテスト用に、
共通の正解表（UTF-8 の TSV）を CP932 に直す。

  python3 tools/gen_cobol_dates_testdata.py tests/vectors cobol/build

出力（cobol/build/）は、コメントと見出しを除いた 1 行 1 件のデータ（CP932 のバイトのまま）:
  dates_calc.sjis.tsv / dates_text.sjis.tsv / dates_calendar.sjis.tsv / koyomi.sjis.tsv
      関数の id<TAB>引数…<TAB>期待値  （引数は実行役と同じ書き方。docs/runner-protocol.md。
      string 型の引数・戻り値は \\ タブ 改行 を書き換える。期待値は答えの書き方のまま）
  dates_ext_skipped.tsv   CP932 に直せず「対応外」にした行（ファイル・行・理由）
「〜」（U+301C）は CP932 では全角チルダ（0x8160）に対応するので、0x8160 にする。
実行役が受け付けない形（引数の数が違う）の行は無い（関数の引数の数は catalog/functions.json から取る）。
"""
import json
import pathlib
import sys

MODULES = {
    "dates_calc": ["dates_ext_calc_%s.tsv" % n for n in ("weekday", "add", "diff", "month", "week", "fiscal", "period", "era")],
    "dates_text": ["dates_ext_text_parse.tsv", "dates_ext_text_format.tsv"],
    "dates_calendar": ["dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv", "dates_ext_calendar_count.tsv",
                       "dates_ext_holidays.tsv", "dates_ext_hours.tsv"],
    "koyomi": ["koyomi_lunar_date.tsv", "koyomi_month_name.tsv", "koyomi_rokuyo.tsv", "koyomi_solar_term.tsv",
               "koyomi_terms_of_year.tsv", "koyomi_zassetsu.tsv"],
}


def to_cp932(text):
    out = bytearray()
    for ch in text:
        c = "\uff5e" if ch == "\u301c" else ch
        try:
            b = c.encode("cp932")
        except UnicodeEncodeError:
            return None, "CP932 に無い文字 %s (U+%04X)" % (ch, ord(ch))
        if b.decode("cp932") != c:
            return None, "CP932 で往復すると変わる文字 %s (U+%04X)" % (ch, ord(ch))
        out += b
    return bytes(out), None


def esc(s):
    return s.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n")


def main():
    vec, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    funcs = {f["id"]: f for f in json.loads((vec.parent.parent / "catalog" / "functions.json").read_text(encoding="utf-8"))["functions"]}
    skipped = []
    for mod, files in MODULES.items():
        if not vec.joinpath(files[0]).exists():   # 組み立てでそのモジュールの正解表が無いときは飛ばす
            continue
        rows = []
        for name in files:
            header, lineno = False, 0
            for raw in vec.joinpath(name).read_text(encoding="utf-8").split("\n"):
                lineno += 1
                if raw.startswith("#") or raw == "":
                    continue
                if not header:
                    header = True
                    continue
                c = raw.split("\t")
                c += [""] * (7 - len(c))
                f = funcs[c[0]]
                n = len(f["params"])
                args = []
                for i, p in enumerate(f["params"]):
                    v = c[1 + i]
                    args.append(esc(v) if p["type"] == "string" else v)
                exp = esc(c[6]) if f["returns"] == "string" and not c[6].startswith("!") else c[6]
                b, why = to_cp932("\t".join([c[0]] + args + [exp]))
                if b is None:
                    skipped.append((name, lineno, why))
                    continue
                rows.append(b)
        out.joinpath(mod + ".sjis.tsv").write_bytes(b"\n".join(rows) + b"\n")
    out.joinpath("dates_ext_skipped.tsv").write_text("".join("%s\t%d\t%s\n" % s for s in skipped), encoding="utf-8")
    print("dates_ext: %d 行を対応外（CP932 に直せない）にした" % len(skipped))


if __name__ == "__main__":
    main()
