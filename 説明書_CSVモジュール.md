# CSV・TSV・Excel のセル番地 説明書（`csv`）

> 所属: **中核**（基本料金に含む。個人利用は無料）

CSV は言語ごとのライブラリで挙動（改行・引用符・BOM）が違い、Excel に渡すと文字化けや先頭ゼロ落ちが起きます。この製品は、**Excel の書き出しと同じ引用の規則**で、どの言語でも同じ読み書きをします。設計は `docs/csv-design.md`。同じ正解表（`tests/vectors/csv_*.tsv`）でテストします。

- 区切り `delim`: 0 カンマ・1 タブ・2 セミコロン・3 縦線（`|`）。
- 文字列で受け渡します（バイト列との変換は `encoding`）。
- 表は 行×列。各言語の呼び出し名は移植のあとで追記します。ここでは関数の id（`csv.sheet.parse` など）で説明します。

## 1. 読む

`csv.sheet.parse(text, delim, bom)` が全体を表にします。

- 引用符の中の区切り・改行・`""`（引用符 1 つ）を扱います。引用符の外の CRLF・LF・CR で行が終わり、最後の改行のあとに空の行は作りません。空の行は「空の項目が 1 つ」の行、`a,` の最後の空の項目も作ります。
- 引用符なしの項目の中の `"` はただの文字です。
- **閉じていない引用符・閉じ引用符のあとに続く文字は `!PARSE`**（Excel は続きを読み取りますが、全言語で同じにするため誤りにしています）。
- bom を true にすると先頭の BOM を取り除いてから読みます。

`csv.line.parse_record` は 1 件だけ、`record_count` は件数、`column_counts` は各件の項目数、`check_columns(text, delim, expected)` は項目数が合わない最初の件の番号（合えば 0）、`get_cell(text, delim, row, col)` はセルの値（範囲外は `!NULL`）、`detect_delimiter` は区切りの推定（最初の件の区切りの数）です。

## 2. 書く

`csv.sheet.format(table, delim, newline, mode, flags)`。

| 引数 | 内容 |
|---|---|
| mode 0 | **Excel と同じ**: 区切り・`"`・CR・LF を含む項目だけを `"` で囲む（先頭ゼロ・前後の空白は囲まない） |
| mode 1 | 常に囲む |
| mode 2 | 数字だけの項目と空の項目以外を囲む |
| newline | 0 CRLF・1 LF・2 CR |
| flags | 1 先頭に BOM、2 最後の行にも改行（Excel と同じ。3 で両方） |

例: `[["a","b,c"],["1","","x\ny"]]` を カンマ・CRLF・mode 0・flags 3 で書くと、`<BOM>a,"b,c"<CRLF>1,,"x<LF>y"<CRLF>`。

1 項目だけは `csv.line.quote_field(s, delim, mode)`、1 件は `csv.line.format_record`。

## 3. CSV インジェクション対策

`csv.line.neutralize_formula(s, allow_numbers)` は、`=` `+` `-` `@` タブ CR で始まる項目の前に `'` を付けて、Excel で式として実行されないようにします。`allow_numbers` が true なら `-5` のような数値はそのまま。**書き出す前に、利用者の入力を通してください。**

## 4. Excel の列名・セル番地

| 関数 | できること |
|---|---|
| `column_to_number("AA")` / `number_to_column(27)` | 列名⇔番号。A=1・Z=26・AA=27・XFD=16384。範囲外は `!RANGE` |
| `parse_ref("$B$12")` | → `2|12`（列|行）。行は 1〜1048576 |
| `format_ref(2, 12, absolute)` | absolute 0 `B12`・1 `$B$12`・2 `$B12`・3 `B$12` |
| `parse_range("C3:A1")` | → `1|1|3|3`（左の列・上の行・右の列・下の行。逆向きは直す） |

## 5. 注意

- 空の表（0 行）と「空の項目が 1 つの 1 行」は、実行役の書き方では同じ空の文字列になります。`record_count` で見分けてください。
- 表のセルの中の改行は `\n`、CR は `\r`、タブは `\t` と書きます（`docs/runner-protocol.md` への足し）。
- R1C1 形式・シート名つきの番地・列全体や行全体の範囲は扱いません。
