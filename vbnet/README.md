# JP Hikari Kit VB.NET 版

日本の業務でよく使う定番の処理（日付・文字・番号・金額・全銀ファイル・税金・法律・医療・金融・日付の拡充・旧暦）を、VB.NET で使えるようにしたものです。
**C# 版（`../csharp/`）と同じ名前空間・アセンブリ名・公開 API** で、どちらか一方だけを使う前提です
（C# 版の DLL と置き換えても、呼び出し側のコードがそのまま通ります）。

## 収録モジュール

| モジュール | アセンブリ | 名前空間 | 主な内容 | 説明書 |
|---|---|---|---|---|
| 日付 | `HikariKit.Dates.dll` | `MileageTechno.HikariKit.Dates` | 和暦（`Wareki`・`Era`）、祝日（`Holidays`）、営業日（`BusinessCalendar`）、年齢・学年（`Ages`） | `../説明書_日付モジュール.md` |
| 文字 | `HikariKit.Text.dll` | `MileageTechno.HikariKit.Text` | 全角半角・かな変換（`Kana`）、全銀カナ・口座名義（`Zengin`）、CP932 判定（`Cp932`） | `../説明書_文字モジュール.md` |
| 番号 | `HikariKit.Number.dll` | `MileageTechno.HikariKit.Number` | 検査用数字（`CheckDigits`）、電話・郵便番号（`PhoneNumbers`）、公的コード（`PublicCodes`） | `../説明書_番号モジュール.md` |

| 金額 | `HikariKit.Money.dll` | `MileageTechno.HikariKit.Money` | 端数処理（`Rounding`）、消費税・インボイス（`Tax`）、漢数字・大字・領収書・3 桁区切り（`KanjiNumbers`） | `../説明書_金額モジュール.md` |
| ファイル形式 | `HikariKit.File.dll` | `MileageTechno.HikariKit.File` | 全銀協規定形式の振込ファイルの作成・読み込み（`ZenginTransferFile`）。`HikariKit.Text.dll` が必要 | `../PACKS.md`（追加パック・非公開） |
| 税金 | `HikariKit.Tax.dll` | `MileageTechno.HikariKit.Tax` | 所得税・源泉徴収（`IncomeTax`）、退職所得、贈与税、延滞税、印紙税、簡易課税 | `../PACKS.md`（追加パック・非公開） |
| 法律 | `HikariKit.Law.dll` | `MileageTechno.HikariKit.Law` | 期間（`Period`）、相続分・遺留分（`Inheritance`）、法定利率・利息（`Interest`）、クーリング・オフ・取適法の期日（`Deadlines`）、訴えの手数料（`CourtFee`）。`HikariKit.Dates.dll` が必要 | `../PACKS.md`（追加パック・非公開） |
| 医療 | `HikariKit.Medical.dll` | `MileageTechno.HikariKit.Medical` | 自己負担割合・窓口負担（`Copayment`）、高額療養費（`HighCostMedical`）、医療機関コード・公費の番号（`MedicalCodes`） | `../PACKS.md`（追加パック・非公開） |
| 金融 | `HikariKit.Finance.dll` | `MileageTechno.HikariKit.Finance` | 預金利息の税（`DepositTax`）、日割り利息（`DailyInterest`）、返済予定表（`Loan`） | `../PACKS.md`（追加パック・非公開） |
| 名寄せ | `HikariKit.Nayose.dll` | `MileageTechno.HikariKit.Nayose` | 会社名・氏名・カナ・住所のゆれをそろえる（`Nayose`）、法人格の分解（`CompanyParts`） | `../説明書_名寄せモジュール.md` |
| 日付の計算 | `HikariKit.DatesCalc.dll` | `MileageTechno.HikariKit.DatesCalc` | 曜日・足し引き・差・月と年・週・年度と四半期・期間・元号（元号の番号つきの和暦と、法律どおり／年度で切り替えるルールを選べる書式を含む）・干支・学年（`DateCalc`）。`HikariKit.Dates.dll` が必要 | `../説明書_日付の拡充モジュール.md` |
| 日付の読み書き | `HikariKit.DatesText.dll` | `MileageTechno.HikariKit.DatesText` | いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間を文字にする（`DateText`）。`HikariKit.DatesCalc.dll` が必要 | `../説明書_日付の拡充モジュール.md` |
| 会社のカレンダー | `HikariKit.DatesCalendar.dll` | `MileageTechno.HikariKit.DatesCalendar` | 文字で書いた定義から営業日を数える・探す・動かす／営業時間で期限を求める（`CompanyCalendar`）、祝日の一覧（`HolidayList`）。`HikariKit.DatesCalc.dll` が必要 | `../説明書_日付の拡充モジュール.md` |
| 旧暦 | `HikariKit.Koyomi.dll` | `MileageTechno.HikariKit.Koyomi` | 旧暦の年月日・六曜・二十四節気・雑節（`Koyomi`。埋め込みの表を引くだけ）。`HikariKit.DatesCalc.dll` が必要 | `../PACKS.md`（追加パック・非公開） |

## 対応版

- ライブラリ本体は **netstandard2.0**（.NET Framework 4.6.1 以上・.NET Core・.NET 5〜8 以降）。
- 構文は **VB 15.5 の範囲**（Visual Studio 2017 で通る）。`Option Strict On`・`Option Explicit On`・`Option Infer On`・`Option Compare Binary`。
- 外部ライブラリは使いません（VB の標準ランタイム `Microsoft.VisualBasic` は VB のコンパイラが参照します）。
- テストは xUnit（.NET 8 で実行）。

## 使い方

DLL（`build/HikariKit.*.dll`）を参照に加えるか、`src/HikariKit.<モジュール>/*.vb` をプロジェクトに取り込みます。

```vb
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.Number

Dim d As New DateTime(2026, 12, 8)
Console.WriteLine(Wareki.Format(d))                       ' 令和8年12月8日
Console.WriteLine(Holidays.[NameOf](New DateTime(2026, 11, 23)))   ' 勤労感謝の日
Dim cal As BusinessCalendar = BusinessCalendar.[Of](OffDays.Standard)
Console.WriteLine(cal.AddBusinessDays(d, 3))
Console.WriteLine(PhoneNumbers.FormatPhone("０９０１２３４５６７８"))  ' 090-1234-5678
```

### 日付の拡充（`DatesCalc`・`DatesText`・`DatesCalendar`・`Koyomi`）

日付は `DateTime`（時刻は無視）で受け渡し、範囲は 0001-01-01〜9999-12-31 です。エラーは `HikariKitDateException`（`Kind` が `Range`・`Invalid`・`Parse`）で、
カレンダーの定義の誤りだけは `HikariKitCalendarException`（`Where` に `yearly:2` のような場所）です。

```vb
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesText
Imports MileageTechno.HikariKit.DatesCalendar
Imports MileageTechno.HikariKit.Koyomi

Console.WriteLine(DateCalc.AddMonths(New DateTime(2026, 1, 31), 1))                    ' 2026/02/28
Console.WriteLine(DateText.ParseDate("令和8年1月5日（月）"))                              ' 2026/01/05
Console.WriteLine(CompanyCalendar.AddBusinessDays(New DateTime(2026, 12, 25), 3, "base=std"))   ' 2026/12/30
Console.WriteLine(Koyomi.Rokuyo(New DateTime(2026, 12, 10)))                           ' 赤口
```

`DateCalc.Weekday(..., style)` のように、引数が `Integer` の「番号」（`style`・`endMode` など）は定数（`DateCalc.EndOverflow` など）で書けます。
引数名 `date` は `[date]` と宣言しています（名前付き引数では C# 版と同じ `date:=…`）。旧暦の表（`HikariKit.Koyomi/KoyomiTables.vb`）は
`python3 ../tools/embed_koyomi.py --lang vbnet` が作ります（生成物は手で直しません）。

### VB の予約語と同じ名前の公開名（角かっこで書く）

C# 版と名前を揃えているため、次の 2 つは VB では角かっこが必要です（IL 上の名前は C# 版と同じ）。

- `Holidays.[NameOf](日付)`
- `BusinessCalendar.[Of](OffDays.Standard)`
- `Period.[End](…)`（法律）
- `Nayose.[Case]`（名寄せの英字の大文字そろえの flags）
- `ZenginHeader.[Date]`（全銀ファイルのヘッダーの振込指定日。例 `New ZenginHeader With {.[Date] = "1209"}`）
- `DateCore.[Dim](年, 月)`（日付の拡充の内部用の部品。利用者は `DateCalc.DaysInMonth` を使う）

引数名 `date`・`from`・`to`・`on` も、VB では `[date]` のように宣言していますが、名前付き引数で呼ぶときは C# 版と同じ名前（`date:=…`）で通ります。

## ビルドとテスト

```sh
cd vbnet
./build.sh
```

各モジュールのテスト（`tests/HikariKit.<モジュール>.Tests`）が、共通の正解表 `../tests/vectors/` を全件照合し、
合格すると DLL を `build/` に出力します。正解表の場所は環境変数 `HIKARIKIT_VECTORS` でも指定できます。
.NET SDK が PATH に無いときは `DOTNET=/path/to/dotnet ./build.sh`（`DOTNET_ROOT` も同じ場所に）。

## 埋め込みデータ

CP932 の文字表（`HikariKit.Text/Cp932Table.vb`）と市外局番の規則（`HikariKit.Number/PhoneAreaTable.vb`）は、
`python3 ../tools/embed_vbnet.py` が C# 版のソースから生成します。生成物は手で直しません。

## C# 版との違い

- 上記の予約語の角かっこ。
- `TryParse` の `out` は `<Out> ByRef`（IL 上は C# の `out` と同じ）。
- `Era` の拡張メソッドは `Module EraExtensions`、静的クラスは `NotInheritable Class`＋`Private Sub New()`。
- 整数計算は VB の既定であふれを検査する（C# 版はあふれを前提にした箇所が無いので結果は同じ。C# 版の `checked`・`Math.*Exact` に当たる分数の計算も同じ `OverflowException`）。
- 春分・秋分の近似式は浮動小数点を使わず整数で計算する（結果は C# 版と同じ。1955〜2099 年で確認）。
- 金額の記載が無い印紙税の文書は、金額に `Nothing`（`Long?`）を渡す。
- 列挙型を文字列にするときは `.ToString()` を使う（VB の `&` でつなぐと数値になる）。
- `Fraction.GetHashCode` の値は C# 版と違う（同じ分数なら同じ値になる点は同じ）。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `src/HikariKit.Tsugo/`・`HikariKit.Shokomi/`・`HikariKit.Doitsu/` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `Score.Pair`・`Cluster.Group`・`Cluster.Pairs`（点数は `PairScore.Total`。例外 `HikariKitDoitsuException`）。仕様と使用例は `説明書_突合モジュール.md`・`PACKS.md`（追加パック・非公開）・`説明書_同一判定モジュール.md`。

## 業務ロジックの拡充（グループ A: bizcore・jichitai と time〜shuunou の 24 モジュール・286 関数）

`time`（時刻）・`kintai`（勤怠）・`dates_terms`（締め・支払い・契約の期間）・`text_check`（文字の検査）・`fixed`（固定長）・`csv`（CSV・TSV）・`encoding`（文字コード）・
`numtext`（数の書き方）・`allocate`（按分・単価）・`kinshu`（金種）・`decimal_format`（パック・ゾーン）・`units`（単位）・
`migrate`・`codemap`・`reconcile_totals`・`delta`・`validate`（データ移行・照合・入力の検査）・
`chihouzei`（地方税）・`kokuho`（国民健康保険）・`fukushi`（福祉）・`gyousei`（行政手続）・`shuunou`（収納）。
モジュールは `src/HikariKit.<名前>/`（名前は CamelCase。`DatesTerms`・`TextCheck`・`DecimalFormat`・`ReconcileTotals` など）、名前空間は `MileageTechno.HikariKit.<名前>`。
**C# 版（`../csharp/`）と同じ公開 API**（型・メンバー・引数名・既定値）で、機械で照合しています（`../tools/dotnet-api-compare`）。違いは `Kintai.Leave.Days` の引数名 `days` だけ
（VB は関数と同じ名前の引数を書けないので `daysArg`。呼び出しが位置引数なら影響しません）。

共通部品は `HikariKit.Bizcore`（エラー `HikariKitException`・端数処理 `Num.RoundDiv`・`Num.MulDiv`・整数と小数の ASCII の読み取り・`Spec`・表・小数の一覧 `Scaled`）と、
自治体の 4 モジュールが使う `HikariKit.Jichitai`（内部）。途中が 64 ビットを超える計算は `System.Numerics.BigInteger` で行い、**答えが 64 ビットに入れば正しい答えを返します**（入らなければ `!RANGE`）。浮動小数点は使いません。
整数の計算は C# 版と同じく、あふれの検査をしません（`RemoveIntegerChecks`）。

```vb
Imports MileageTechno.HikariKit.Time
Imports MileageTechno.HikariKit.Kinshu

Console.WriteLine(Clock.Parse("午後3時30分"))                        ' 15:30
Dim counts As List(Of Long) = Count.Calc(123456, Denoms.Standard(False))
```

- エラーは `HikariKitException`（`Kind` が `Range`・`Invalid`・`Parse`・`Protocol`、`Where` が場所、`Code` が `!INVALID@場所` の書き方）。日付の部品のエラー（`HikariKitDateException`）は種類を変えずに通します。
- エラーの文の末尾には、確かめる引数の名前と値の形が付きます（例: `[HK-LAW-0012] 訴額が不正です（引数 amount: 負の数）`）。金額・日付・文字列は値を書かず形（負の数・12 文字 など）だけです。公開の関数の出入口の例外フィルター（`Catch … When`）で付けるので、エラーの起きない呼び出しは遅くなりません。決まりは `docs/error-detail.md`。
- 表の埋め込み（生成物。手で直さない）: 文字コードの表 `HikariKit.Encoding/EncodingTables.vb`（`../tools/embed_encoding.py`。EBCDIC は ICU のデータ。`../LICENSE-THIRD-PARTY.md`）。
- 実行役 `runner/Runner<名前>.vb` は Python の実行役と同じ関数・型・戻り値の表です。単体テストは `tests/HikariKit.<名前>.Tests/`（実行役の 1 行の処理 `runner/Dispatch.vb` を通して、正解表を全件照合）。

## 業務ロジックの拡充（グループ B: stats〜yoyaku の 19 モジュール・330 関数）

`stats`（統計）・`ranking`（順位・ABC 分析）・`aggregate`（期間・分類の集計）・`ratio`（比率・伸び率）・`tree`（階層）・`bom`（部品表）・`hiercode`（階層コード）・`report`（帳票の組み立て）・
`koumuin_kyuyo`（公務員の給与）・`koumuin_teate`（手当）・`kimatsu_kinben`（期末・勤勉手当）・`kyousai`（共済の掛金）・`taishoku_teate`（退職手当）・`tokubetsushoku`（特別職）・
`shaho`（社会保険・給与計算）・`zaiko`（在庫）・`kessai`（決済）・`tsuhan`（通販）・`yoyaku`（予約）。
モジュールは `src/HikariKit.<名前>/`（CamelCase。`KoumuinKyuyo`・`KimatsuKinben`・`TaishokuTeate` など）、名前空間は `MileageTechno.HikariKit.<名前>`。
**C# 版（`../csharp/`）と同じ公開 API**（型・メンバー・引数名・既定値。`StatsCalc`・`TreeCalc`・`BomCalc`・`Slot.ListSlots`・`Fee.Timed_`・`Allocate.Allocate_` などの名前も同じ）で、機械で照合しています（`../tools/dotnet-api-compare`）。
違いは、VB が「関数と同じ名前の引数」を書けないために末尾へ `Arg` を付けた引数名だけです（`Jieikan.Cap` の `cap`→`capArg`、`Premium.Bonus`（kyousai）の `bonus`→`bonusArg`、`Early.Salary` の `salary`→`salaryArg`、`Tax.Bonus`（shaho）の `bonus`→`bonusArg`。
呼び出しが位置引数なら影響しません）。

```vb
Imports MileageTechno.HikariKit.Stats
Imports MileageTechno.HikariKit.Zaiko

Console.WriteLine(StatsCalc.Mean(New String() {"2", "4", "4", "4", "5", "5", "7", "9"}, 2, 1))   ' 5.00
```

- 共通部品は `HikariKit.Bizcore`（グループ A が用意。端数処理・小数の一覧 `Scaled`・`Spec`・エラー `HikariKitException`）を使います。途中が 64 ビットを超える計算は `System.Numerics.BigInteger` で行い、答えが 64 ビットに入れば正しい答えを返します。浮動小数点は使いません。
- 公務員 5 モジュール（`KoumuinTeate`・`KimatsuKinben`・`Kyousai`・`TaishokuTeate`・`Tokubetsushoku`）は `HikariKit.KoumuinKyuyo` の内部（俸給表・小数・百分率・範囲の検査）を、階層コード（`Hiercode`）は `HikariKit.Tree` の親子の表の読み込みを、`Friend` と `InternalsVisibleTo` で共有します（C# 版と同じ作り）。
- 表の埋め込み（生成物。手で直さない）: 俸給表など `HikariKit.KoumuinKyuyo/KoumuinTables.vb`・共済の標準報酬の等級 `HikariKit.Kyousai/KyousaiTables.vb`（`../tools/embed_koumuin_tables.py`）、社会保険の料率・源泉徴収税額表 `HikariKit.Shaho/ShahoTables.vb`（`../tools/embed_shaho_tables.py`）。
- 通販は按分（`HikariKit.Allocate`）、集計は締め・支払いの期間（`HikariKit.DatesTerms`）に依存します（グループ A のモジュール）。

## 複利・積立（compound。8 関数）

`src/HikariKit.Compound/`（C# 版と同じ公開 API。名前空間 `MileageTechno.HikariKit.Compound`）。`Interest`（複利の元利合計 `Total`・実質年利 `EffectiveRate`・現在価値 `PresentValue`）・`Deposit`（預金の複利。税つきの満期額 `Summary` と期ごとの明細 `Table`）・
`Saving`（積立の満期額 `FutureValue`・目標額から積立額の逆算 `RequiredPayment`・明細 `Table`）。利率は **0.001% 単位**（1500 = 年 1.5%。`finance` の 0.01% 単位とは別）、期間は月数。
実務の計算（期ごとに端数処理）も理論の計算（`(b+a)^n` は最大約 24,300 ビット）も `System.Numerics.BigInteger` で、浮動小数点は使いません。依存は `HikariKit.Bizcore` だけです（預金の税 15.315%・5% は `Finance.DepositTax` と同じ値を持ち、単体テストで一致を確かめています）。
仕様は `PACKS.md`（追加パック・非公開）・非公開の設計メモ。実行役は `runner/RunnerCompound.vb`、単体テストは `tests/HikariKit.Compound.Tests/`（正解表 `compound_*.tsv` の全 5,508 行）。
