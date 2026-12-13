#!/usr/bin/env python3
"""COBOL 版「公的なコード」テスト用に、共通の正解表（UTF-8 の TSV）を CP932 に直す。

  python3 tools/gen_cobol_code_testdata.py tests/vectors cobol/build

入力の列（1 列目）は、CP932 のバイト列を 16 進にして書く（空の入力や
全角文字を確実に渡すため）。都道府県の表は名前の列も 16 進にする。
その他の列は ASCII のまま。
出力（cobol/build/）: code_lg / code_lg_check / code_school /
  code_school_check / code_insurer / code_prefecture の各 .sjis.tsv
各ファイルはコメントと見出しを除いた、タブ区切りのデータ行だけ。
"""
import pathlib
import sys

FILES = [
    # (正解表, 16 進にする列)
    ("code_lg.tsv", (0,)),
    ("code_lg_check.tsv", (0,)),
    ("code_school.tsv", (0,)),
    ("code_school_check.tsv", (0,)),
    ("code_insurer.tsv", (0,)),
    ("code_prefecture.tsv", (0, 1)),
]


def hexcp932(text):
    try:
        b = text.encode("cp932")
    except UnicodeEncodeError:
        raise SystemExit("CP932 に直せない文字: " + text)
    if b.decode("cp932") != text:
        raise SystemExit("CP932 で往復すると変わる: " + text)
    return b.hex().upper()


def main():
    vec, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    for name, cols in FILES:
        rows, header = [], False
        for raw in vec.joinpath(name).read_text(encoding="utf-8").split("\n"):
            if raw.startswith("#") or raw == "":
                continue
            if not header:
                header = True
                continue
            f = raw.split("\t")
            for c in cols:
                # 都道府県の不正行は名前の列が "!INVALID"（ASCII）のまま
                if c == 1 and f[1] == "!INVALID":
                    continue
                f[c] = hexcp932(f[c])
            for i, v in enumerate(f):
                if i not in cols and not v.isascii():
                    raise SystemExit("%s: 期待値が ASCII でない: %s" % (name, v))
            rows.append("\t".join(f))
        (out / name.replace(".tsv", ".sjis.tsv")).write_bytes(
            ("\n".join(rows) + "\n").encode("ascii"))
        print("%s: %d 行" % (name, len(rows)))


if __name__ == "__main__":
    main()
