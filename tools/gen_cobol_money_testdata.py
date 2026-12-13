#!/usr/bin/env python3
"""COBOL 版「金額」テスト用に、共通の正解表（UTF-8 の TSV）を CP932 に直す。

  python3 tools/gen_cobol_money_testdata.py tests/vectors cobol/build

漢数字・大字・領収書の期待値（money_kanji.tsv の 2~4 列目）は、CP932 の
バイト列を 16 進にして書く（"!INVALID" はそのまま）。それ以外は ASCII の
まま。出力（cobol/build/）は、コメントと見出しを除いたタブ区切りのデータ行:
  money_round.sjis.tsv / money_tax.sjis.tsv / money_tax_included.sjis.tsv
  money_invoice.sjis.tsv / money_kanji.sjis.tsv / money_commas.sjis.tsv
  money_skipped.tsv   CP932 に直せず「対応外」にした行（ファイル・行・理由）
"""
import pathlib
import sys

FILES = [
    # (正解表, 16 進にする列)
    ("money_round.tsv", ()),
    ("money_tax.tsv", ()),
    ("money_tax_included.tsv", ()),
    ("money_invoice.tsv", ()),
    ("money_kanji.tsv", (1, 2, 3)),
    ("money_commas.tsv", ()),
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
    for name, cols in FILES:
        rows, header, lineno, nskip = [], False, 0, 0
        for raw in vec.joinpath(name).read_text(encoding="utf-8").split("\n"):
            lineno += 1
            if raw.startswith("#") or raw == "":
                continue
            if not header:
                header = True
                continue
            f = raw.split("\t")
            bad = None
            for c in cols:
                if f[c] == "!INVALID":
                    continue
                b, why = to_cp932(f[c])
                if b is None:
                    bad = why
                    break
                f[c] = b.hex().upper()
            if bad:
                skipped.append((name, lineno, bad))
                nskip += 1
                continue
            if not all(v.isascii() for v in f):
                raise SystemExit("%s:%d ASCII でない列が残っている" % (name, lineno))
            rows.append("\t".join(f))
        (out / name.replace(".tsv", ".sjis.tsv")).write_bytes(
            ("\n".join(rows) + "\n").encode("ascii"))
        print("%s: %d 行 / 対応外 %d 行" % (name, len(rows), nskip))
    with open(out / "money_skipped.tsv", "w", encoding="utf-8") as fp:
        for n, ln, why in skipped:
            fp.write("%s:%d\t%s\n" % (n, ln, why))


if __name__ == "__main__":
    main()
