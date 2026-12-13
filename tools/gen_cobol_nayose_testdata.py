#!/usr/bin/env python3
"""COBOL 版「名寄せ」テスト用に、共通の正解表（UTF-8 の TSV）を CP932 に直す。

  python3 tools/gen_cobol_nayose_testdata.py tests/vectors cobol/build

出力（cobol/build/）:
  nayose_text.sjis.tsv / nayose_text_table.sjis.tsv   入力 / flags / 期待値
  nayose_kanji.sjis.tsv                               入力 / 期待値
  nayose_company.sjis.tsv                             入力 / flags / corp_mode / 期待値
  nayose_company_parts.sjis.tsv                       入力 / 種類 / 位置 / 本体
  nayose_person.sjis.tsv / nayose_kana.sjis.tsv / nayose_address.sjis.tsv   入力 / flags / 期待値
  nayose_skipped.tsv                                  CP932 に直せず「対応外」にした行（ファイル・行・理由）
各ファイルはコメントと見出しを除いた、タブ区切りのデータ行だけ。
文字の列は、末尾の空白を見失わないよう、最後に目印の「|」を 1 字付ける（テスト側で外す）。数の列には付けない。
期待値の「!INVALID」はそのまま（目印は付く）。
CP932 に無い字・CP932 で往復すると変わる字を、入力か期待値に含む行は「対応外」にして nayose_skipped.tsv に理由を残す。
"""
import pathlib
import sys

# (正解表, 文字の列の番号, 数の列の番号)
FILES = [
    ("nayose_text.tsv", [0, 2], [1]),
    ("nayose_text_table.tsv", [0, 2], [1]),
    ("nayose_kanji.tsv", [0, 1], []),
    ("nayose_company.tsv", [0, 3], [1, 2]),
    ("nayose_company_parts.tsv", [0, 3], [1, 2]),
    ("nayose_person.tsv", [0, 2], [1]),
    ("nayose_kana.tsv", [0, 2], [1]),
    ("nayose_address.tsv", [0, 2], [1]),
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
    total_rows = total_skip = 0
    for name, text_cols, num_cols in FILES:
        rows, header, lineno, n_skip = [], False, 0, 0
        for raw in vec.joinpath(name).read_text(encoding="utf-8").split("\n"):
            lineno += 1
            if raw.startswith("#") or raw == "":
                continue
            if not header:
                header = True
                continue
            f = raw.split("\t")
            conv, reason = {}, None
            for c in text_cols:
                b, why = to_cp932(f[c])
                if b is None:
                    reason = why
                    break
                conv[c] = b + b"|"
            if reason:
                skipped.append((name, lineno, reason))
                n_skip += 1
                continue
            cols = []
            for c in range(len(f)):
                if c in conv:
                    cols.append(conv[c])
                elif c in num_cols:
                    cols.append(f[c].encode("ascii"))
                else:
                    raise SystemExit("%s:%d 想定外の列 %d" % (name, lineno, c))
            rows.append(b"\t".join(cols))
        (out / name.replace(".tsv", ".sjis.tsv")).write_bytes(b"\n".join(rows) + b"\n")
        print("%s: %d 行 / 対応外 %d 行" % (name, len(rows), n_skip))
        total_rows += len(rows)
        total_skip += n_skip
    with open(out / "nayose_skipped.tsv", "w", encoding="utf-8") as fp:
        for n, ln, why in skipped:
            fp.write("%s:%d\t%s\n" % (n, ln, why))
    print("合計: %d 行 / 対応外 %d 行" % (total_rows, total_skip))


if __name__ == "__main__":
    main()
