#!/usr/bin/env python3
"""COBOL 版「文字」テスト用に、共通の正解表（UTF-8 の TSV）を CP932 に直す。

  python3 tools/gen_cobol_text_testdata.py tests/vectors cobol/build

出力（cobol/build/）:
  text_zengin.sjis.tsv       入力 / ext / 期待値(16 進) ※全銀は expected_bytes_hex 列を使う
  text_zengin_name.sjis.tsv  入力 / ext / 期待値
  text_hankaku.sjis.tsv      入力 / flags / 期待値
  text_zenkaku.sjis.tsv      入力 / flags / 期待値
  text_kana.sjis.tsv         入力 / ひらがな→カタカナ / カタカナ→ひらがな
  text_skipped.tsv           CP932 に直せず「対応外」にした行（ファイル・行・理由）
各ファイルはコメントと見出しを除いた、タブ区切りのデータ行だけ。
text_cp932.tsv は入力が最初から Shift_JIS のため COBOL 版の対象外。
"""
import pathlib
import sys

FILES = [
    # (正解表, 変換する列の番号, 出力に使う列の番号)
    ("text_zengin.tsv", [0, 2, 3], [0, 1, 3]),   # 入力 ext expected_bytes_hex
    ("text_zengin_name.tsv", [0, 2], [0, 1, 2]),
    ("text_hankaku.tsv", [0, 2], [0, 1, 2]),
    ("text_zenkaku.tsv", [0, 2], [0, 1, 2]),
    ("text_kana.tsv", [0, 1, 2], [0, 1, 2]),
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
    for name, conv_cols, use_cols in FILES:
        lines = vec.joinpath(name).read_text(encoding="utf-8").split("\n")
        rows, header, lineno = [], False, 0
        for raw in lines:
            lineno += 1
            if raw.startswith("#") or raw == "":
                continue
            if not header:
                header = True
                continue
            f = raw.split("\t")
            conv = {}
            reason = None
            for c in conv_cols:
                b, why = to_cp932(f[c])
                if b is None:
                    reason = why
                    break
                conv[c] = b
            if reason:
                skipped.append((name, lineno, reason))
                continue
            cols = []
            for c in use_cols:
                v = conv[c] if c in conv else f[c].encode("ascii")
                if v.endswith(b" "):
                    raise SystemExit("%s:%d 末尾が半角空白の列は扱えない" % (name, lineno))
                cols.append(v)
            rows.append(b"\t".join(cols))
        (out / name.replace(".tsv", ".sjis.tsv")).write_bytes(b"\n".join(rows) + b"\n")
        print("%s: %d 行 / 対応外 %d 行" % (name, len(rows), sum(1 for s in skipped if s[0] == name)))
    with open(out / "text_skipped.tsv", "w", encoding="utf-8") as fp:
        for n, ln, why in skipped:
            fp.write("%s:%d\t%s\n" % (n, ln, why))


if __name__ == "__main__":
    main()
