# JP Hikari Kit WebAssembly 版

日付・文字・番号・金額・ファイル形式（全銀）・税金・法律・医療・金融・名寄せ・突合・入金消込・同一判定の 111 関数を、ブラウザと Node から呼べる WebAssembly 版です。
計算の本体は Rust 版（`../rust/`）を `wasm32-unknown-unknown` 向けにビルドしたもので、動作は他の言語と同じです（全言語共通の正解表で全件照合）。

- npm パッケージ名 `hikarikit-wasm`。実行時の依存なし（外部クレート・wasm-bindgen・npm の依存はどれも使いません）
- `dist/hikarikit.wasm`（約 290 KB・gzip で約 110 KB）と、JavaScript の API（ESM `index.mjs`・CommonJS `index.cjs`・型定義 `index.d.ts` / `index.d.cts`）
- 対応: Node 18 以上、最近のブラウザ（WebAssembly と `fetch` が使えるもの）。確かめたのは Node 26 まで。WebKit（Safari）・Firefox での `examples/index.html` の動作は未確認（`docs/compat-matrix.md` 参照）

## 使い方

**先に一度だけ `await init()` を呼びます**（.wasm の読み込み）。そのあとは普通の関数です。

```js
import { init, dates, money, text, HikariKitError } from 'hikarikit-wasm';

await init();                                          // Node は fs、ブラウザは fetch で hikarikit.wasm を読む
dates.wareki.format('2026-12-09', 0);                  // "令和8年12月9日"
money.tax.taxOfNet(1000n, 10, 0);                      // 100n（金額は bigint）
money.kanjiNumbers.toDaiji(12345n);                    // "壱万弐千参百四拾五"
text.zengin.toZengin('ヤマダ タロウ', false);          // "ﾔﾏﾀﾞ ﾀﾛｳ"
dates.holidays.nameOf('2026-12-09');                   // null（祝日でなければ null）
```

CommonJS は `const { init, dates } = require('hikarikit-wasm');`（`init` は同じく非同期）。

### API の形

`hikarikit.<モジュール>.<クラス>.<関数>(…)`。名前は `catalog/functions.json` の id を camelCase にしたものです
（`money.tax.tax_of_net` → `money.tax.taxOfNet`、`dates.business_calendar.add_business_days` → `dates.businessCalendar.addBusinessDays`）。
モジュールは `dates`・`text`・`number`・`money`・`file`・`tax`・`law`・`medical`・`finance`・`nayose`・`tsugo`・`shokomi`・`doitsu` と、日付の拡充の `dates_calc`・`dates_text`・`dates_calendar`・`koyomi` ほか拡充の全モジュールの 62 個（817 関数）。引数の並びは目録（`functions.json`）の `params` どおりで、
型定義（`dist/index.d.ts`）に日本語の説明・列挙の番号・フラグのビットを書いてあります。TypeScript 版（`ts/`）と違い、営業日カレンダーなどはオブジェクトではなく
「フラグ（足し合わせの整数）と休業日の配列を毎回渡す」関数です。

| 型（目録） | 渡す値 | 戻り値 |
|---|---|---|
| `int`・`enum` | `number`（整数） | `number` |
| `long`（金額） | `bigint`（`number` の安全な整数・数字の文字列も可） | `bigint` |
| `string` | `string` | `string`（値が無いときは `null`。祝日名・都道府県名など） |
| `bool` | `boolean` | `boolean` |
| `date` | `'YYYY-MM-DD'` か `{ year, month, day }`（`Date` は不可。`fromJsDate(d)` で直す） | `'YYYY-MM-DD'` |
| `bytes` | `Uint8Array` | `Uint8Array` |
| `table` | 行の配列（`string[][]`。数値・bigint も可） | `string[][]`（返済予定表の各列は文字列） |
| `list` | 配列（要素は date など） | 配列（要素は `number`・`string`。日付は `'YYYY-MM-DD'`。例: `dates_calc.calc.diffYmd` → `[1, 1, 1]`） |
| 省略できる引数 | `null` / `undefined` / 末尾なら書かない | — |

### エラー

関数の失敗は `HikariKitError`（`Error` の子）を投げます。`errorCode` は理由ごとの番号（`HK-CSV-0001` など。一覧は [docs/error-codes.md](../docs/error-codes.md)）です。`code` は正解表と同じ書き方（`!RANGE`・`!INVALID`・`!PARSE`・`!INVALID@3`・`!INVALID@2:account_number`）、
`kind` は `RANGE` / `INVALID` / `PARSE` など、`position`（文字の位置）・`record`・`field`（全銀ファイル）も取れます。
引数の型の誤りは呼ぶ前に `TypeError`、取り決めの違反は `kind === 'PROTOCOL'` です。

### 読み込みの方法（`init(source?)`）

| 渡すもの | 動き |
|---|---|
| 省略 | `index.mjs` / `index.cjs` と同じ場所の `hikarikit.wasm`。Node は `fs`、ブラウザは `fetch` |
| URL・パスの文字列、`URL` | Node はファイルなら `fs`、`http(s)` なら `fetch`。ブラウザは `fetch` |
| `Response`・`Promise<Response>` | `application/wasm` なら `compileStreaming` |
| `ArrayBuffer`・`Uint8Array`・`WebAssembly.Module` | そのまま |

`initSync(bytes か Module)` の同期版もあります（Node では引数なしで fs から読めます）。`init` は 2 回目以降は何もしません。
バンドラを使うときは `hikarikit.wasm` を静的ファイルとして配り、`init(new URL('hikarikit.wasm', location))` のように場所を渡してください。
ブラウザでの例は `examples/index.html`（`python3 -m http.server -d wasm` で配って `/examples/` を開く）。

そのほか: `functions`（111 関数の id・日本語名・引数・戻り値の一覧）、`call(id, …args)`（id で呼ぶ）、`info()`、`isReady()`。

## 作りと違い

- `src/lib.rs` が窓口です。`../rust/runner/` の「実行役」（関数の表と値の読み書き。`docs/runner-protocol.md`）を `#[path]` でそのまま取り込み、
  `uf_alloc` / `uf_free` / `uf_call` / `uf_result_len` の 4 つだけを `extern "C"` で出します（メモリの `memory` と合わせて 5 つ）。1 行の呼び出しを渡して 1 行の応答を受け取る作りで、
  JavaScript 側（`js/core.js`）が値の変換と型つきの関数を受け持ちます。`rust/` 本体は変えていません。
- `tools/gen_js.py` が `catalog/functions.json` と `js/core.js` から `dist/index.mjs`・`index.cjs`・型定義を書き出します（関数の表は目録から作るので、111 関数は目録と常に一致）。
- wasm には panic を捕まえる仕組みがないため、想定外の panic は `!INTERNAL` の `HikariKitError` になり、インスタンスを作り直します（正解表の範囲では起きません）。
- 浮動小数点・時刻・タイムゾーンは使いません（日付は年月日の文字列）。

## ビルドとテスト

```sh
wasm/build.sh            # .wasm のビルド → JavaScript の書き出し → テスト → 実行役の適合テスト
wasm/build.sh --no-test  # ビルドだけ
```

必要: Rust（`rustup target add wasm32-unknown-unknown`）、Python 3、Node 18 以上。

- `test/vectors.test.mjs` … 正解表（`tests/vectors/`、環境変数 `HIKARIKIT_VECTORS` で場所を変えられる）の全件を、(1) 取り決めの文字列のまま .wasm に、(2) JavaScript の値にして型つき API に流して照合（約 17,000 件 × 2）
- `test/api.test.mjs` … 型・エラー・読み込みの方法（バイト列・Module・URL・Response・fetch・initSync）・CommonJS の確認
- `runner/runner.mjs` … 実行役。`python3 tools/runner_conformance.py --strict -- node wasm/runner/runner.mjs` で 111 関数・全件合格

サイズを小さくする設定（`opt-level = "z"`・`lto`・`codegen-units = 1`・`panic = "abort"`・`strip`）は `Cargo.toml` に入れてあります。
