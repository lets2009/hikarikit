# JP Hikari Kit（ジェイピー ヒカリ キット）

日本の業務ロジック（和暦・祝日・営業日、全角半角、番号の検査、端数処理と税額、名寄せ、データ移行、集計など）を、
**16 言語で、同じ仕様・同じテストで同じ答え**になるようにそろえた部品集です。
このリポジトリには**中核（core）426 関数**のソースコードとテストが入っています。

[English summary](#english-summary) / 問い合わせ・追加パック: https://hikarikit.mileage-techno.com/

## 特長

- 対応言語（16）: C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi。ほかに WebAssembly と、SQL のストアド関数（PostgreSQL・MySQL・SQL Server・Oracle）。
- COBOL 版と SQL 版には、言語の性質上、対象外のモジュールがあります（突合・同一判定・拡充の新しいモジュールなど。各フォルダの `README.md` を見てください）。
- どの言語も、関数の名前・引数・答えが同じです（例: `dates.wareki.format`）。答えは全言語共通の正解表（`tests/vectors/`）で全件照合しています。
- 実行時の外部ライブラリなし。お金の計算は整数だけで行い、浮動小数点を使いません。
- 中核の内容: 日付・暦・時刻、文字・文字コード、番号（マイナンバー・法人番号・インボイス登録番号など）、金額・按分、固定長・CSV、データ移行・入力の検査、名寄せ・突合・同一判定、集計・分析・帳票。モジュールごとの説明は `説明書_*.md` にあります。

## 利用条件（要点）

正式な文面は [`LICENSE.md`](LICENSE.md) です。ここは要点だけです。

- **個人利用は無料**です（学習・研究・趣味・本人や家族の生活のための利用。仕事・事業・受託・収益を得る成果物は個人利用に当たりません）。
- **商用利用は有料**です。会社・団体の業務、個人事業主・フリーランスの事業や受託案件、製品への組み込みなどには有償のライセンスが必要です。価格・ライセンスの種類はお問い合わせください。
- **追加パックは非公開・有料**です（このリポジトリにはソースを置いていません。どんな関数があるかは [`PACKS.md`](PACKS.md) にあります）。
- ソースコードそのものの再配布・再販売は、個人利用でも認めていません（GitHub の機能によるフォークは可）。
- 第三者の資料の使用条件は [`第三者ライセンス.md`](第三者ライセンス.md) にあります。

問い合わせ先: https://hikarikit.mileage-techno.com/

## エラー番号を調べる

[エラー番号の一覧](https://lets2009.github.io/hikarikit/errors/)で、エラーの文に付く `[HK-DATE-0001]` のような番号から、原因と直し方を調べられます。言葉や関数名でも探せます。
同じ内容は [`docs/error-codes.md`](docs/error-codes.md) にもあります。
番号は、次の公開版からエラーの文に付きます。いま公開している版のエラーには、まだ番号が出ません。

## 改修の提案・不具合の報告

新しい関数の提案、改善の要望、不具合の報告は、[GitHub の Issue](https://github.com/lets2009/hikarikit/issues/new/choose) で受け付けています。
だれでも読める場所なので、個人情報や会社の内部の情報は書かないでください。プルリクエストはそのままでは取り込めないため、まず Issue でご提案ください。詳しくは [`CONTRIBUTING.md`](CONTRIBUTING.md) にあります。

## 事例紹介のお願い

JP Hikari Kit を使っているプロジェクトを、ぜひ紹介させてください。個人の作品、学習用、作りかけのものも歓迎します。
[Issue の「事例紹介」](https://github.com/lets2009/hikarikit/issues/new?template=3-showcase.yml)から、プロジェクトの名前と、使っている所を教えてください。

## ビルドとテスト

各言語のフォルダの中で、次のコマンドを実行すると、ビルドと、正解表の全件照合を含むテストが走ります。
正解表の場所は環境変数 `HIKARIKIT_VECTORS`（無ければ `tests/vectors/`）です。必要な道具は `PATH` に通しておいてください。

| 言語 | コマンド（リポジトリの直下から） | 必要なもの |
|---|---|---|
| C | `make -C c test` | C99 のコンパイラ（cc）と make |
| Java | `cd java && ./build.sh` | JDK 8 以上 |
| C# | `cd csharp && ./build.sh` | .NET SDK 8 以上 |
| PHP | `cd php && ./build.sh` | PHP 7.4 以上と Composer |
| COBOL | `make -C cobol test` | GnuCOBOL（cobc）と make |
| Python | `cd python && ./build.sh` | Python 3.9 以上 |
| TypeScript | `cd ts && ./build.sh` | Node.js 18 以上と npm |
| Go | `cd go && ./build.sh` | Go 1.21 以上 |
| Rust | `cd rust && ./build.sh` | Rust（cargo） |
| Ruby | `cd ruby && ./build.sh` | Ruby 3.0 以上 |
| Perl | `cd perl && ./build.sh` | Perl 5.16 以上と prove |
| Swift | `cd swift && ./build.sh` | Swift 5.9 以上 |
| Dart | `cd dart && ./build.sh` | Dart 3.0 以上 |
| VB.NET | `cd vbnet && ./build.sh` | .NET SDK 8 以上 |
| Kotlin | `cd kotlin && ./build.sh` | JDK 8 以上と kotlinc |
| Delphi | `cd delphi && ./build.sh` | Free Pascal 3.2 以上（無ければ Docker） |
| WebAssembly | `cd wasm && ./build.sh` | Rust（wasm32-unknown-unknown）・Python 3・Node.js 18 以上 |

SQL 版（PostgreSQL・MySQL・SQL Server・Oracle）は `cd sql/<postgres|mysql|sqlserver|oracle> && ./build.sh` です。Docker で本物のデータベースを立てて照合します。
言語ごとの詳しい使い方・対応版は、各フォルダの `README.md` にあります。

### 実行役の適合テスト

どの言語にも、標準入力で関数を呼べる実行役（`<言語>/runner/`）があります。取り決めどおりに答えるかを、次のコマンドで全件確かめられます
（`<言語>/runner/` のビルドのしかたは各 `runner/build.sh` など。例は Python）。

```sh
python3 tools/runner_conformance.py --strict --cwd python -- python3 runner/runner.py
```

## フォルダ

| フォルダ | 内容 |
|---|---|
| `c/` `java/` `csharp/` `php/` `cobol/` `python/` `ts/` `go/` `rust/` `ruby/` `perl/` `swift/` `dart/` `vbnet/` `kotlin/` `delphi/` `wasm/` | 各言語の版（ソース・テスト・`build.sh`・`README.md`・`runner/`） |
| `sql/` | SQL 版（PostgreSQL・MySQL・SQL Server・Oracle） |
| `tests/vectors/` | 全言語共通の正解表（CSV・TSV） |
| `catalog/functions.json` | 中核の関数の一覧（日本語名・引数・戻り値・例） |
| `tools/` | 実行役の適合テスト（`runner_conformance.py`）など |
| `説明書_*.md` | モジュールごとの説明書 |
| `PACKS.md` | 追加パックの紹介（関数の一覧だけ。ソースは含みません） |

## English summary

**JP Hikari Kit** is a collection of Japanese business-logic functions (Japanese-era dates and holidays, business days,
full-width/half-width text conversion, ID and check-digit validation, rounding and tax, name matching, data migration, aggregation, and more),
implemented in 16 languages (plus WebAssembly and SQL stored functions) so that every language gives the **same answer** for the same input.
This repository contains the source code and tests of the **core (426 functions)**.

- **License:** free for personal, non-commercial use (learning, research, hobby). Commercial use requires a paid license. See [`LICENSE.md`](LICENSE.md) (Japanese).
- **Add-on packs** (391 more functions: banking, public sector, commerce, payroll, tax/legal/medical/finance, extras) are not published and are paid. See [`PACKS.md`](PACKS.md) for the list of functions only.
- COBOL and SQL do not implement every core module (see each folder's README).
- **Build and test:** run `./build.sh` in a language folder (`make -C c test` for C, `make -C cobol test` for COBOL). Each language is verified against the shared test vectors in `tests/vectors/`.
- **Error codes:** look up `[HK-DATE-0001]`-style codes in the [searchable list](https://lets2009.github.io/hikarikit/errors/) (Japanese). Codes appear in error messages from the next release.
- **Feature requests and bug reports:** open a [GitHub issue](https://github.com/lets2009/hikarikit/issues/new/choose). See [`CONTRIBUTING.md`](CONTRIBUTING.md).
- **Using JP Hikari Kit?** Tell us about your project with a [Showcase issue](https://github.com/lets2009/hikarikit/issues/new?template=3-showcase.yml) so we can feature it.
- **Contact / licensing:** https://hikarikit.mileage-techno.com/
