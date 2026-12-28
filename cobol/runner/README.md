# COBOL 版の実行役（ランナー）

テストの作成・実施ツール（`hikarikit-test`）と適合テスト（`tools/runner_conformance.py`）が、COBOL のサブプログラムを
他の言語と同じやり方で呼ぶための小さなプログラム。取り決めは `docs/runner-protocol.md`。
GnuCOBOL 3.2（固定形式）で作ってある。

```
cd cobol && make runner        # build/hikarikit-runner を作る
python3 ../tools/runner_conformance.py --lang cobol --build    # 全件照合（--strict は付けない）
```

## 作り

| ファイル | 役目 |
|---|---|
| `UFRUNNER.cob` | メインプログラム。標準入力から 1 行ずつ読み（`ASSIGN TO KEYBOARD` の行順ファイル）、1 行ずつ `DISPLAY` して `fflush` する（1 行ごとに相手に届く） |
| `RNCTX.cpy` | 全プログラムに渡す受け渡し領域（受け取った行・各引数の位置・戻り値の文字列・エラー） |
| `RNLIB.cob` | 部品: 引数の読み取り（`RNAINT` 整数・`RNADAT` 日付・`RNABOL` 真偽・`RNASTR` 文字列・`RNACAL` 営業日カレンダー・`RNTROW` 表の 1 行）と戻り値の書き出し（`RNOINT`・`RNODAT`・`RNOBOL`・`RNOSTR`・`RNOCEL`・`RNOHEX`・`RNONUL`）、rc → エラーの表記（`RNORC`）|
| `RNDATE.cob` `RNTEXT.cob` `RNNUM.cob` `RNMONEY.cob` `RNZFILE.cob` `RNTAX.cob` `RNLAW.cob` `RNMED.cob` `RNFIN.cob` `RNNAYO.cob` | モジュールごとの分配。自分の関数の id を持ち、引数を読んで `src/` のサブプログラムを呼ぶ |
| `RNDCAL.cob` `RNDTXT.cob` `RNDKCL.cob` `RNKYOM.cob` | 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi の 76 関数）の分配。関数の表（id・呼ぶプログラム・引数の並び・戻り値）だけを持つ |
| `RNDLIB.cob` | 日付の拡充の共通の部品: `RNADTX`（日付の引数。形が違えば `!PROTOCOL`、存在しない日は `!INVALID`）・`RNDARG`（引数を `UF-DCP` に読む）・`RNDOUT`（結果かエラーを書く。定義の誤りは `!INVALID@場所`） |
| `RNU8TBL.cpy` | UTF-8 と CP932 の対応表（日付モジュールだけが使う。`tools/gen_cobol_runner_tables.py` が作る。手で編集しない） |

`make runner` は、モジュールの印になる `src/` のプログラムがあるモジュールだけをビルドに入れ、`build/runner/RNDISP.cob`
（モジュールを順に呼ぶ分配の表）をその場で作る。組み立てツールで一部のモジュールだけ書き出したフォルダでも、そのまま動く
（持たないモジュールの関数は `!list` に出ず、呼ぶと `!PROTOCOL`）。

| 実行役 | 印にする `src/` |
|---|---|
| `RNDATE` | `UFWDAY.cob` |
| `RNTEXT` | `UFTOHAN.cob` |
| `RNNUM` | `UFNUMVAL.cob` |
| `RNMONEY` | `UFMNRND.cob` |
| `RNZFILE` | `UFZFHDR.cob` |
| `RNTAX` | `UFTAXINC.cob` |
| `RNLAW` | `UFLAWINH.cob` |
| `RNMED` | `UFMEDRAT.cob` |
| `RNFIN` | `UFFINEQP.cob` |
| `RNNAYO` | `UFNYTXT.cob` |
| `RNDCAL` | `UFDCALC.cob` |
| `RNDTXT` | `UFDTEXT.cob` |
| `RNDKCL` | `UFDKCAL.cob` |
| `RNKYOM` | `UFKYOMI.cob` |

## エラー番号

失敗した関数の返事は `ERR<TAB>!種別[@場所]<TAB>[HK-…] 文面` になり、3 列目の先頭の `[HK-…]` がエラー番号。
番号は部品が `UF-LAST-ERROR-CODE`（`copy/UFERRCD.cpy`、`PIC X(16) EXTERNAL`）に入れたものを、実行役が呼ぶ前に空にしてから読む。
失敗したのに空のときは番号なしで出す（実行役は番号を推測しない）。実行役自身が弾く入力（引数の形・列挙値）の番号は実行役が入れる。
引数の範囲の仕様文字 `C`（`RNPINT`）は、負の値や大きすぎる値を桁の最大値にして部品に渡し、部品の番号と検査の順で弾かせる。

## 文字コード

COBOL 版は文字を CP932 で扱うので、**実行役とは CP932 でやり取りする**。区切りのタブ・改行・`!`・`;`・`|`・`\` は ASCII のまま、
日本語の値だけが CP932。UTF-8 との変換は実行役の外（`runner_conformance.py`・`hikarikit-test`。目録 `catalog.json` の runner の
`"encoding": "cp932"`）で行う。CP932 の 2 バイト目には `\`（0x5C）や `|`（0x7C）が来ることがあるので、
実行役の `\t \n \\ \; \|` の読み書きは 2 バイト文字を 1 文字として扱う（`表\\` → 0x95 0x5C 0x5C）。

日付モジュールのサブプログラム（`UFWARFMT`・`UFHOLNAM`・`UFWARPRS`）だけは元号や祝日名を UTF-8 のソースの文字で扱う。
`RNDATE` が境界で CP932 と変換する（表に無い文字は `?` にして、和暦として読めない扱いにする）。

エラーのメッセージは、文字コードの混在を避けるため ASCII（英語）だけにしてある。

## 上限

- 1 行は 65,536 バイトまで（超えた行は `!PROTOCOL`）。戻り値は 131,072 バイトまで（超えたら `!UNSUPPORTED`）。
- 文字列の引数は 4,096 バイトまで（医療・番号の欄は 32 バイト）。表のセルは 256 バイトまで。
- 営業日の独自の休み（`closed_days`）は 366 日、インボイスの明細は 500 行、振込ファイルの読み込みは 270 レコード
  （約 32 KB。書き出しも約 64 KB）、相続人の表は子の系統 50 行・深さ 6 世代・直系尊属 20 人・兄弟姉妹 10 人まで。
  超えると `!UNSUPPORTED`。

## 対応しない関数・値（`!list` に出さない / `!UNSUPPORTED`）

- `text.cp932.find_non_cp932`・`text.cp932.is_cp932`・`text.cp932.to_cp932_safe` は COBOL 版にない
  （文字は最初から CP932 で、UTF-8 の文字を CP932 に直す関数なので。COBOL 版のテストも対象外にしている）。呼ぶと `!PROTOCOL`。
- COBOL の桁に入らない値（金額 `S9(15)` に入らない ±10^15 以上など）、表の上限を超える相続人の構成は `!UNSUPPORTED`
  （失敗ではなく「対応外」。適合テストは数だけ報告する）。

## 関数を足すとき

1. 該当モジュールの `RN*.cob` の `WS-IDS-V`（関数の id の表）と `OCCURS` の数、`MAIN-PARA` の `EVALUATE` に足す。
2. 引数は `RNARGC`（数）→ `RNAINT`/`RNADAT`/… で読み、`src/` のサブプログラムを呼び、`RNORC` で rc をエラーにして、`RNO*` で値を書く。
   整数の第 3 引数は `S`（符号つき・桁に入らなければ対応外）/`U`（符号なし・外れたら `!INVALID`）/`V`（符号なし・外れたら対応外）と桁数。
3. `python3 tools/runner_conformance.py --lang cobol --build` で確かめる。

## 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）

76 関数は、モジュールごとに **1 つのサブプログラムが関数の番号で分岐する**作り（`UFDCALC`・`UFDTEXT`・`UFDKCAL`・`UFDKHOL`・`UFKYOMI`）。
引数・結果は共通の受け渡し領域 `copy/UFDCPRM.cpy`（`UF-DCP`。日付 `DCP-D`・整数 `DCP-I`・文字 `DCP-S1` など、結果は
`DCP-RI`・`DCP-RD`・`DCP-RS`・一覧 `DCP-LD`・表 `DCP-ROW`）で受け渡す。各プログラムの先頭のコメントに、番号・引数・結果の一覧がある。
日付は 0001-01-01〜9999-12-31 を 1〜3652059 の通日で計算する（`UFDCORD`・`UFDCDAT`。標準の `INTEGER-OF-DATE` は 1601 年からなので使わない）。
`dates_calendar` と `koyomi` は、通日・日数・祝日の引き口を `dates_calc`（`UFDCORD`・`UFDCDAT`・`UFDCDIM`・`UFDCHOL`）経由で使う。

- 文字は CP932。日本語の文字は、ソース（UTF-8）には直接書かず、符号（2 バイト文字 = 上位 * 256 + 下位）と 16 進の定数にした表
  `copy/UFDCKJ.cpy`（`python3 tools/gen_cobol_dates_tables.py` が作る。手で編集しない）から引く。旧暦・二十四節気・雑節の表は
  `copy/UFKYTBL.cpy`（`python3 tools/embed_koyomi.py --lang cobol`。`--check` で古さを確かめる）。
- 祝日は既存の `UFHOLNAM`（名前は UTF-8）を `UFDCHOL` が CP932 に直し、日ごとに 1 度だけ呼んで覚える（最後に引いた 1 年分）。
- `dates.text.format_range` の「〜」は CP932 の 0x8160（全角チルダ）で返す。適合テストは、期待値の U+301C が CP932 に往復しないため、
  この関数の「〜」を含む呼び出しを「対応外」と数える（単体テストは 0x8160 に直して照合している）。
- 上限: 日付の一覧・営業日・表は 3,700 行（超えると `!RANGE`）、営業日を探すのも 3,700 日まで。カレンダーの定義は 4,096 バイト、
  `yearly`・`dates`・`work` は各 400 個まで（超えると `!UNSUPPORTED`）、営業時間は 30 個まで・256 バイト、日付・日時の文字は 1,024 バイト。
  誤りの場所（`!INVALID@場所`）は先頭の約 30 バイトまで。整数の引数は 18 桁まで（超えると `!UNSUPPORTED`）。
- 単体テスト（`make test`）は `tests/UFDCTST.cob`・`UFDTTST.cob`・`UFDKTST.cob`・`UFKYTST.cob`。正解表を CP932 に直したデータ
  （`tools/gen_cobol_dates_testdata.py`）の全行を、この実行役の関数の表（`RNDCAL` など）を通して照合する。
