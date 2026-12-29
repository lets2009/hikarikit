# JP Hikari Kit Swift 版

日付（和暦・祝日・営業日・年齢）・文字（全角半角・かな・全銀カナ・CP932）・番号（チェックデジット・電話・郵便・公的コード）・
金額（端数処理・消費税・インボイス・漢数字）・ファイル形式（全銀の総合振込ファイル）・税金（所得税・退職所得・贈与税・延滞税・印紙税）・
法律（期間・法定相続分・利息・手数料）・医療（自己負担・高額療養費・医療機関コード）・金融（返済予定表・日割り利息・預金利息の税）の
定番処理をまとめた Swift パッケージです。Java 版と同じ仕様で、全言語共通の正解表（`../tests/vectors`）で全件照合しています。

- 実行時の外部ライブラリなし。ライブラリ本体（`Sources/HikariKit`）は Foundation も使いません（標準ライブラリだけ。テストだけ Foundation を使います）。
- 浮動小数点・Decimal を使わず、整数（Int＝64 ビット）で計算します。途中の積が 64 ビットを超えうる箇所（延滞税・贈与税の按分・日割り利息・返済の利息）は `multipliedFullWidth`／`dividingFullWidth` で正確に計算します。
- 日付は年月日だけの値型 `CalendarDate`（Comparable・Hashable）。標準の `Date` と違い、時刻やタイムゾーンに左右されません。
- 文字は Unicode スカラー単位で扱います（サロゲートペアの 𠮷 や結合文字付きの入力でも壊しません）。
- 対応版: Swift 5.9 以上、macOS・Linux。**64 ビット環境が前提**です（`Int` を 64 ビットとして計算します。32 ビットの環境では動かしません）。

## 使い方

`Package.swift` に追加します。

```swift
.package(path: "../hikarikit/swift")   // 取り込み先の Package.swift
// 依存: .product(name: "HikariKit", package: "swift")
```

```swift
import HikariKit

// 日付
let d = CalendarDate.of(2026, 12, 25)
try Wareki.format(d)                                  // "令和8年12月25日"
try Wareki.parse("R8.12.25")                          // 2026-12-25
try Holidays.nameOf(CalendarDate.of(2027, 1, 1))      // "元日"
try BusinessCalendar.government.addBusinessDays(d, 3) // 2027-01-05
try BusinessCalendar.standard.paymentDate(d, closingDay: 20, monthsAfter: 1, payDay: 10, mode: .following)
try Ages.age(birth: CalendarDate.of(2000, 2, 29), on: d)

// 文字
Kana.toHankaku("ＡＢＣ　ガギグ")                       // "ABC ｶﾞｷﾞｸﾞ"
Kana.toZenkaku("ｶﾞｷﾞｸﾞ")                             // "ガギグ"
try Zengin.toZengin("やまだ　たろう")                   // "ﾔﾏﾀﾞ ﾀﾛｳ"
try Zengin.accountName("株式会社ユウチヨシヨウジ")        // "ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ"
Cp932.findNonCp932("波ダッシュ〜")                     // 5（表せない最初の文字の位置）

// 番号
CheckDigits.isValidMyNumber("123456789018")            // true
try PhoneNumbers.formatPhone("０３－１２３４－５６７８")  // 固定電話は総務省の番号指定状況で区切る
try PhoneNumbers.formatPostalCode("〒1000001")         // "100-0001"
PublicCodes.isValidLocalGovernmentCode("131016")

// 金額（Int は円）
try ConsumptionTax.taxOfNet(1000, 10, .halfUp)          // 100
try ConsumptionTax.taxInGross(1100, 10, .down)          // 100（内税）
try KanjiNumbers.receiptAmount(12345)                   // "金壱万弐千参百四拾五円也"
try KanjiNumbers.withCommas(-1234567)                   // "-1,234,567"

// ファイル形式（全銀の総合振込ファイル。名前はひらがな・全角カナでも全銀カナに自動変換）
var h = ZenginTransferFile.Header()                     // 項目を埋めて write に渡す（Transfer も同様）
let bytes = try ZenginTransferFile.write(h, transfers, newline: .crlf)   // [UInt8]（Shift_JIS 1 バイト文字）
let contents = try ZenginTransferFile.read(bytes)       // 件数・合計金額も検査

// 税金
try IncomeTax.incomeTax(5_000_000)                      // 速算表
try IncomeTax.withholdingOnRemuneration(100_000)        // 10,210
try RetirementIncome.withholding(10_000_000, years: 20, kind: .normal, disability: false)
try GiftTax.giftTax(general: 3_000_000, special: 0)
try LateTax.lateTax(1_000_000, legalDue: CalendarDate.of(2026, 3, 16), due: CalendarDate.of(2026, 3, 16), paid: CalendarDate.of(2026, 4, 15))
try StampTax.stampTax(.no2, amount: 3_000_000, made: CalendarDate.of(2026, 12, 9))

// 法律
try Period.end(CalendarDate.of(2026, 1, 31), 1, .month)                  // 2026-02-28（民法の期間）
try Inheritance.legalShares(spouse: true, children: [.alive(), .alive()], ascendants: 0, siblings: [])  // spouse=1/2, c1=1/4, c2=1/4
try Interest.legalRate(CalendarDate.of(2026, 12, 9), commercial: false)  // 300（年 3%）
try CourtFee.suitFee(1_000_000, kind: .newPaper, defendants: 1)          // 訴え提起の手数料
Deadlines.coolingOffDeadline(CalendarDate.of(2026, 12, 8), kind: .doorToDoor)

// 医療
try Copayment.ratio(birth: CalendarDate.of(1950, 4, 1), date: CalendarDate.of(2026, 12, 9), income: .general)  // 10
try Copayment.copay(cost: 100_000, ratioPercent: 30)                     // 窓口負担
try HighCostMedical.limit(month: CalendarDate.of(2026, 9, 1), tier: .under70U, totalCost: 1_000_000, manyTimes: false)
MedicalCodes.isValidPublicExpenseNumber("01234567")

// 金融
let plan = try Loan.annuity(30_000_000, rateBp: 150, count: 420)         // 元利均等（[Loan.Row]）
try DailyInterest.interest(1_000_000, rateBp: 100, start: CalendarDate.of(2026, 1, 1), end: CalendarDate.of(2026, 12, 31), bothEnds: true, actualLeap: false)
try DepositTax.nationalTax(10_000)                                       // 利子の源泉所得税（15.315%）
```

## エラー

Java の例外の種類に対応します。いずれも `Error` に適合した型で、`try` で受けます。

番号のあるエラーの文（`message`）は `[番号] 理由（引数 名前: 値の形）` の形で、末尾に確かめる引数が付きます。金額・日付・文字列は値を書かず形だけ（`負の数`・`16 桁の数`・`12 文字` など）、区分の番号・桁数などは値を書きます。例: `[HK-LAW-0012] 訴額が不正です（引数 amount: 負の数）`。書き方は `docs/error-detail.md`。

| 型 | 内容 |
|---|---|
| `HikariKitDateError` | `kind` が `.range`（対応範囲外）・`.invalid`（存在しない日付・不正な引数）・`.parse`（読めない文字列）。正解表の `RANGE`・`INVALID`・`PARSE` に対応 |
| `HikariKitTextError` | 変換できない文字。`index` が入力のコードポイント位置（0 始まり）。正解表の `!INVALID@位置` に対応 |
| `HikariKitNumberError` | 検査用数字を計算できない入力・整形できない番号。正解表の `!INVALID` に対応 |
| `HikariKitMoneyError` | 範囲外の金額・不正な税率や端数処理の番号。正解表の `!INVALID` に対応 |
| `HikariKitTaxError` | 範囲外の金額・日付、割合のデータが無い年（延滞税）など。正解表の `!INVALID` に対応 |
| `HikariKitLawError` | 不正な期間・元本・訴額・人数、法定利率が未定の時期（令和 11 年 4 月以後）、分数のあふれ。正解表の `!INVALID` に対応。祝日の判定が対応年の外なら `HikariKitDateError` |
| `HikariKitMedicalError` | 不正な医療費・割合・所得区分の番号・医療機関番号、表の無い診療月。正解表の `!INVALID` に対応 |
| `HikariKitFinanceError` | 不正な元本・利率・期間・回数、返済額が利息以下で元金が減らない場合。正解表の `!INVALID` に対応 |
| `HikariKitNayoseError` | 名寄せの flags が 0〜255 の外、corpMode が 0〜2 の外。正解表の `!INVALID` に対応 |
| `HikariKitFileError` | 全銀ファイルの作成・読み込みの誤り。`record`（何レコード目か・1 始まり）と `field`（項目名）で分かる。正解表の `!INVALID@レコード:項目` に対応 |

`isValid*` 系は例外を投げず false を返します。

## 日付の拡充（日付の計算・日付の読み書き・会社のカレンダー・旧暦）

日付の拡充の 4 モジュール（82 関数。仕様は `docs/dates-ext.md`・`docs/koyomi.md`）も持ちます。日付は `CalendarDate`（`DatesDate` はその別名）で受け渡し、
範囲は 0001-01-01〜9999-12-31（外は `.range`）。内部では 0001-01-01 を 1 とする通日の整数で計算し、浮動小数点も Foundation も使いません。
列挙の番号（曜日の番号・月末の扱いなど）は `Int` で渡し、定数は `DateCalc.endClamp` のように持ちます。誤りは `HikariKitDateError`（会社のカレンダーの定義の誤りだけ、場所つきの `HikariKitCalendarError`）。

```swift
// 日付の計算（DateCalc）
try DateCalc.addMonths(CalendarDate.of(2026, 1, 31), 1)                          // 2026-02-28
try DateCalc.addMonths(CalendarDate.of(2026, 1, 31), 1, endMode: DateCalc.endOverflow)   // 2026-03-03
try DateCalc.diffYmd(CalendarDate.of(2026, 1, 31), CalendarDate.of(2027, 3, 1))  // [1, 1, 1]
try DateCalc.fiscalYear(CalendarDate.of(2027, 3, 31))                            // 2026（4 月始まり）
try DateCalc.etoOfDay(CalendarDate.of(2000, 1, 1))                               // "戊午"
try DateCalc.yearFromCode("504")                                                 // 2022（元号の番号つき。令和 4 年）
try DateCalc.toCode(CalendarDate.of(2020, 1, 15), rule: DateCalc.eraRuleFiscal)  // "4320115"（年度で切り替え。fromCode・formatWithRule もある）
try DateCalc.codeToYmd("5080401")                               // "20260401"（ymdToCode は逆）

// 日付の読み書き（DateText）
try DateText.parseDate("令和8年1月5日（月）")                                     // 2026-01-05
try DateText.formatDate(CalendarDate.of(2026, 12, 10), "ggge年m月d日(aaa)")       // "令和8年12月10日(木)"
try DateText.parseYearMonth("令和8年12月分")                                      // "2026-12"

// 会社のカレンダー（CompanyCalendar）と祝日の一覧（HolidayList）
try CompanyCalendar.addBusinessDays(CalendarDate.of(2026, 12, 25), 3, "base=std")  // 2026-12-30
try CompanyCalendar.closedReason(CalendarDate.of(2026, 12, 12), "base=std")        // "土曜"（営業日なら nil）
try CompanyCalendar.addBusinessMinutes("2026-12-10 16:30", 120, "09:00-12:00,13:00-18:00", "base=std")
try HolidayList.nextHoliday(CalendarDate.of(2026, 12, 9))                          // ["2027-01-01", "元日"]

// 旧暦（Koyomi）
try Koyomi.lunarDate(CalendarDate.of(2026, 12, 10))                              // [2026, 11, 0, 2]
try Koyomi.rokuyo(CalendarDate.of(2026, 12, 10))                                 // "赤口"
```

- 一覧を返す関数は `[CalendarDate]`・`[Int]`・`[String]`、表は `[[String]]`。一覧・営業日を探す日数は 3,700 を超えると `.range`。
- 会社のカレンダーの定義の誤りは `HikariKitCalendarError`（`kind` は `.invalid`、`location` に `yearly:2` のような場所。無ければ `nil`）。標準の `Calendar` と紛れないよう、クラス名は `CompanyCalendar`。
- 旧暦の表（1873〜2099 年）は `KoyomiTables.swift` に埋め込み、最初の呼び出しで 1 回だけ読みます（`static let` の遅延初期化なのでスレッドから呼んでも安全）。

## 構成

```
swift/
  Package.swift                 ライブラリ JP Hikari Kit（swift-tools-version 5.9）
  Sources/HikariKit/Dates/         CalendarDate・Era・Wareki・Holidays・BusinessCalendar・Adjust・Ages
  Sources/HikariKit/Text/          Kana・Zengin・Cp932（Cp932Table は生成物）
  Sources/HikariKit/Number/        CheckDigits・PhoneNumbers・PublicCodes（PhoneAreaTable は生成物）
  Sources/HikariKit/Money/         Rounding・ConsumptionTax（Java 版の money.Tax）・KanjiNumbers
  Sources/HikariKit/ZenginFile/    ZenginTransferFile（総合振込・給与振込・賞与振込の作成と読み込み）
  Sources/HikariKit/Tax/           IncomeTax・RetirementIncome・GiftTax・LateTax・StampTax・SimplifiedTax
  Sources/HikariKit/Law/           Period・Inheritance・Fraction・Interest・Deadlines・CourtFee（LawSupport に 128 ビット計算）
  Sources/HikariKit/Medical/       Copayment・HighCostMedical・MedicalCodes
  Sources/HikariKit/Finance/       Loan・DailyInterest・DepositTax
  Sources/HikariKit/Nayose/        Nayose・CompanyParts（NayoseTables は生成物。Unicode スカラー単位・Foundation なし）
  Sources/HikariKit/DatesCalc/     DateCalc（日付の計算 53 関数）・DatesCore（内部の部品）
  Sources/HikariKit/DatesText/     DateText（日付・年月の読み書き 5 関数）
  Sources/HikariKit/DatesCalendar/ CompanyCalendar・HolidayList・HikariKitCalendarError（会社のカレンダーと祝日の一覧 18 関数）
  Sources/HikariKit/Koyomi/        Koyomi（旧暦・六曜・二十四節気・雑節 6 関数。KoyomiTables は生成物）
  Tests/HikariKitTests/            正解表を全件照合するテスト（XCTest）
```

`Cp932Table.swift`・`PhoneAreaTable.swift` は `tools/embed_more.py swift`、`NayoseTables.swift` は `tools/embed_nayose_swift.py` が生成します。`KoyomiTables.swift` は `tools/embed_koyomi.py --lang swift` が生成します。手で直さないでください。

## 業務ロジックの拡充（第 4 期。集計・階層・帳票・公務・社会保険・在庫・決済・通販・予約）

Python 版の拡充に合わせたモジュールです（浮動小数点なし・Foundation なし・正解表の全件と実行役の境目の決まりに合格）。エラーは `BizError`（種類 `range`・`invalid`・`parse`・`shape`、場所 `location`）。
小数は文字列で受け渡し、途中の計算は自前の多倍長 `Big`（`Sources/HikariKit/Bizcore/Big.swift`）で行います。日付は `CalendarDate`、表は `[[String]]`、一覧は `[String]`・`[Int]` です。

| フォルダ | モジュール | 呼び方の例 |
|---|---|---|
| `Stats/` | stats | `Stats.mean(["1.5", "2.5"], 2, 1)` |
| `Ranking/` | ranking | `Rank.rank(values, order, ties)`・`Abc.classify(table, spec)` |
| `Aggregate/` | aggregate | `AggPeriod.periodOf(date, unit, spec)`・`AggCross.crosstab(table, spec)` |
| `Ratio/` | ratio | `Rate.percent(...)`・`Series.movingAverage(...)` |
| `Tree/`・`Bom/`・`HierCode/` | tree・bom・hiercode | `Tree.rollup(table, agg)`・`Bom.explode(...)`・`HierCode.nextSibling(...)` |
| `Report/` | report | `ReportBreak.insertTotals(table, spec)`・`ReportFormat.amount(...)` |
| `KoumuinKyuyo/`・`KoumuinTeate/`・`KimatsuKinben/`・`Kyousai/`・`TaishokuTeate/`・`Tokubetsushoku/` | 公務員の給与・手当・期末勤勉・共済・退職手当・特別職 | `KoumuinKyuyo.Salary.lookup(...)`・`Kyousai.Premium.monthly(...)` |
| `Shaho/` | shaho | `Shaho.Premium.kenpo(...)`・`Shaho.Tax.monthly(...)` |
| `Zaiko/`・`Kessai/`・`Tsuhan/`・`Yoyaku/` | 在庫・決済・通販・予約 | `Zaiko.Cost.cogs(...)`・`Kessai.Fee.fee(...)`・`Tsuhan.Order.number(...)`・`Yoyaku.Slot.recurrence(...)` |
| `Compound/` | compound（複利・積立。利率は 0.001% 単位） | `Compound.Interest.total(1_000_000, 1000, 120, 1, 1, 1)`・`Compound.Saving.futureValue(...)` |

名前の付け方: 同じ綴りの型が重なるもの（`Period`・`Rate`・`Format` など）は、`AggPeriod`・`ReportFormat` のように頭に付けるか、モジュールの名前の中に入れ子にします（`Kyousai.Rate`）。
値が無いときは `nil` を返します（実行役では `!NULL`）。

`KoumuinKyuyo/KoumuinTables.swift`・`Kyousai/KyousaiTables.swift` は `tools/embed_koumuin_tables.py`、`Shaho/ShahoTables.swift` は `tools/embed_shaho_tables.py` が生成します。手で直さないでください。
単体テストは `Tests/HikariKitTests/<モジュール>Tests.swift`（実行役と同じ関数の表で正解表を全件照合。`WireSupportA/B.swift` が共通の部品）です。

## テスト

```sh
./build.sh                       # ビルドして swift test
swift test                       # テストだけ
HIKARIKIT_VECTORS=/path/to/vectors swift test   # 正解表の場所を変える
```

正解表は環境変数 `HIKARIKIT_VECTORS`、無ければ `../tests/vectors`（`swift/` から見て）から、テスト実行時にファイルで読みます。
`.build/` はコミットしません。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `Sources/HikariKit/Tsugo/`・`Shokomi/`・`Doitsu/` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `Score.pair(a, b, spec)`・`Cluster.group(rows, spec)`・`Cluster.pairs(rows, spec)`（`throws`。例外 `HikariKitDoitsuError`）。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。
