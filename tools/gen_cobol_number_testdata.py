#!/usr/bin/env python3
"""COBOL 版「番号」テスト用に、共通の正解表（UTF-8 の TSV）を CP932 に直す。

  python3 tools/gen_cobol_number_testdata.py tests/vectors cobol/build

入力の列は、CP932 のバイト列を 16 進にして書く（先頭や末尾の空白、
空の入力を確実に渡すため）。期待値の列は ASCII のまま。
出力（cobol/build/）:
  number_valid.sjis.tsv      kind / 入力(16 進) / 期待値
  number_check.sjis.tsv      kind / 本体(16 進) / 期待値
  number_normalize.sjis.tsv  入力(16 進) / 期待値
  number_phone.sjis.tsv      入力(16 進) / 期待値
  number_postal.sjis.tsv     入力(16 進) / 期待値
  number_skipped.tsv         CP932 に直せず「対応外」にした行（ファイル・行・理由）
各ファイルはコメントと見出しを除いた、タブ区切りのデータ行だけ。
"""
import pathlib
import sys

FILES = [
    # (正解表, 16 進にする列)
    ("number_valid.tsv", 1),
    ("number_check.tsv", 1),
    ("number_normalize.tsv", 0),
    ("number_phone.tsv", 0),
    ("number_postal.tsv", 0),
]


def to_cp932(text):
    """往復しても変わらないときだけ CP932 のバイト列にする。だめなら (None, 理由)"""
    out = bytearray()
    for ch in text:
        try:
            b = ch.encode("cp932")
        except UnicodeEncodeError:
            return None, "CP932 に無い文字 %s (U+%04X)" % (ch, ord(ch))
        if b.decode("cp932") != ch:
            return None, "CP932 で往復すると変わる文字 %s (U+%04X)" % (ch, ord(ch))
        out += b
    return bytes(out), None


def main():
    vec, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    skipped = []
    for name, col in FILES:
        rows, header, lineno, nskip = [], False, 0, 0
        for raw in vec.joinpath(name).read_text(encoding="utf-8").split("\n"):
            lineno += 1
            if raw.startswith("#") or raw == "":
                continue
            if not header:
                header = True
                continue
            f = raw.split("\t")
            b, why = to_cp932(f[col])
            if b is None:
                skipped.append((name, lineno, why))
                nskip += 1
                continue
            f[col] = b.hex().upper()
            for i, v in enumerate(f):
                if i != col and not v.isascii():
                    raise SystemExit("%s:%d 期待値が ASCII でない" % (name, lineno))
            rows.append("\t".join(f))
        (out / name.replace(".tsv", ".sjis.tsv")).write_bytes(
            ("\n".join(rows) + "\n").encode("ascii"))
        print("%s: %d 行 / 対応外 %d 行" % (name, len(rows), nskip))
    with open(out / "number_skipped.tsv", "w", encoding="utf-8") as fp:
        for n, ln, why in skipped:
            fp.write("%s:%d\t%s\n" % (n, ln, why))


if __name__ == "__main__":
    main()
