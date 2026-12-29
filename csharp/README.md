# JP Hikari Kit C# 版

netstandard2.0（C# 7.3 の範囲）。外部のライブラリは使いません（多倍長だけ標準の `System.Numerics.BigInteger`）。ビルドとテストは `./build.sh`（.NET SDK 8 以上。`DOTNET` でパスを指定できます）。

## 業務ロジックの拡充（stats〜yoyaku の 19 モジュール・330 関数。グループ B）

`stats`（統計）・`ranking`（順位・ABC 分析）・`aggregate`（期間・分類の集計）・`ratio`（比率・伸び率）・`tree`（階層）・`bom`（部品表）・`hiercode`（階層コード）・`report`（帳票の組み立て）・
`koumuin_kyuyo`（公務員の給与）・`koumuin_teate`・`kimatsu_kinben`・`kyousai`・`taishoku_teate`・`tokubetsushoku`・
`shaho`（社会保険・給与計算）・`zaiko`（在庫）・`kessai`（決済）・`tsuhan`（通販）・`yoyaku`（予約）。
モジュールは `src/HikariKit.<名前>/`（名前は CamelCase。`KoumuinKyuyo`・`KimatsuKinben` など）、名前空間は `MileageTechno.HikariKit.<名前>`。Python 版と同じ仕様・同じ正解表（`tests/vectors/<モジュール>_*.tsv`）で、
仕様は `docs/<モジュール>.md`・`docs/<モジュール>-design.md` にあります。

共通部品は `HikariKit.Bizcore`（エラー `HikariKitException`・端数処理 `Num.RoundDiv`・`Num.MulDiv`・整数と小数の ASCII の読み取り・`Spec`・表・小数の一覧 `Scaled`）。
途中が 64 ビットを超える計算は `BigInteger` で行い、**答えが 64 ビットに入れば正しい答えを返します**（入らなければ `!RANGE`）。浮動小数点は使いません。

```csharp
using MileageTechno.HikariKit.Stats;
using MileageTechno.HikariKit.Shaho;

string mean = StatsCalc.Mean(new[] { "2", "4", "4", "9" }, 2, 1);          // "4.75"（件数が 0 なら null）
IList<long> p = Premium.Kenpo("13", "2026-04", 300000, false, 0, 0);       // [30240, 15120]（全額・被保険者負担）
```

- 公開の関数は Python 版の関数と 1 対 1（`snake_case` → `PascalCase`）。クラス名が名前空間の最後の語と同じになるものは `Calc` を付けます（`StatsCalc`・`TreeCalc`・`BomCalc`）。
  Python の予約語・標準と紛れる名前は `Timed_` など。日付は `DateTime`（時刻は捨てる）、小数・金額は文字列か整数、一覧は `IList<string>`、表は `IList<string[]>`。値が無い戻り値は `null`。
- エラーは `HikariKitException`（`Kind` が `Range`・`Invalid`・`Parse`・`Protocol`、`Where` が場所、`Code` が `!INVALID@場所` の書き方）。日付の部品のエラー（`HikariKitDateException`）は種類を変えずに通します。
- エラーの文の末尾には、確かめる引数の名前と値の形が付きます（例: `[HK-LAW-0012] 訴額が不正です（引数 amount: 負の数）`）。金額・日付・文字列は値を書かず形（負の数・12 文字 など）だけです。公開の関数の出入口の例外フィルターで付けるので、エラーの起きない呼び出しは遅くなりません。決まりは `docs/error-detail.md`。
- 表の埋め込み（生成物。手で直さない）: 公務員の俸給表 `HikariKit.KoumuinKyuyo/KoumuinTables.cs`・共済の等級 `HikariKit.Kyousai/KyousaiTables.cs`（`tools/embed_koumuin_tables.py`）、
  社会保険の料率・等級・源泉徴収税額表 `HikariKit.Shaho/ShahoTables.cs`（`tools/embed_shaho_tables.py`）。
- 実行役 `runner/Modules/<名前>Funcs.cs` は Python の実行役と同じ関数・型・戻り値の表です。単体テストは `tests/HikariKit.<名前>.Tests/`（実行役の 1 行の処理 `runner/Dispatch.cs` を通して、正解表を全件照合）。

## 複利・積立（compound。8 関数）

`src/HikariKit.Compound/`（名前空間 `MileageTechno.HikariKit.Compound`）。`Interest`（複利の元利合計 `Total`・実質年利 `EffectiveRate`・現在価値 `PresentValue`）・`Deposit`（預金の複利。税つきの満期額 `Summary` と期ごとの明細 `Table`）・
`Saving`（積立の満期額 `FutureValue`・目標額から積立額の逆算 `RequiredPayment`・明細 `Table`）。利率は **0.001% 単位**（1500 = 年 1.5%。`finance` の 0.01% 単位とは別）、期間は月数。
実務の計算（期ごとに端数処理）も理論の計算（`(b+a)^n` は最大約 24,300 ビット）も `System.Numerics.BigInteger` で、浮動小数点は使いません。依存は `HikariKit.Bizcore` だけです（預金の税 15.315%・5% は `Finance.DepositTax` と同じ値を持ち、単体テストで一致を確かめています）。
仕様は `docs/compound.md`・`docs/compound-design.md`。実行役は `runner/Modules/CompoundFuncs.cs`、単体テストは `tests/HikariKit.Compound.Tests/`（正解表 `compound_*.tsv` の全 5,508 行）。
