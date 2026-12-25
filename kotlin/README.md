# JP Hikari Kit Kotlin 版

日本の業務で毎回書き直す処理（日付・文字・番号 …）を、外部ライブラリなしで使えるようにした Kotlin/JVM 版です。
Java 版の呼び出しではなく、Kotlin で書き直してあり、ほかの言語と同じ正解表（`../tests/vectors/`）で全件照合しています。

- 対応版: Kotlin 1.9 以上・JVM 8 以上（動作確認は Kotlin 2.5.0・JDK 21 と、最低の組み合わせ Kotlin 1.9.25・Java 8（eclipse-temurin:8-jdk）。どちらも JVM 8 向けにコンパイルしています）
- パッケージ: `com.mileagetechno.hikarikit.<モジュール>`
- 実行時に必要なもの: `kotlin-stdlib` だけ
- 浮動小数点は使いません（春分・秋分も整数計算）。ロケールやタイムゾーンに左右されません。

## 今ある部品（1 回目）

| モジュール | パッケージ | 主なもの |
|---|---|---|
| 日付 | `…hikarikit.date` | `Wareki`・`Era`・`Holidays`・`BusinessCalendar`・`Adjust`・`Ages` |
| 文字 | `…hikarikit.text` | `Kana`・`Zengin`・`Cp932` |
| 番号 | `…hikarikit.number` | `CheckDigits`・`PhoneNumbers`・`PublicCodes` |

## 今ある部品（2 回目）

| モジュール | パッケージ | 主なもの |
|---|---|---|
| 金額 | `…hikarikit.money` | `Rounding`・`Tax`・`KanjiNumbers` |
| ファイル形式 | `…hikarikit.file` | `ZenginTransferFile`（全銀の振込ファイル） |
| 税金 | `…hikarikit.tax` | `IncomeTax`・`GiftTax`・`LateTax`・`RetirementIncome`・`StampTax`・`SimplifiedTax` |

## 今ある部品（3 回目）

| モジュール | パッケージ | 主なもの |
|---|---|---|
| 法律 | `…hikarikit.law` | `Period`（期間の満了日）・`Inheritance`・`Fraction`（法定相続分・遺留分）・`Interest`（法定利率・利息・利息制限）・`Deadlines`・`CourtFee` |
| 医療 | `…hikarikit.medical` | `Copayment`（自己負担割合・窓口負担）・`HighCostMedical`（高額療養費）・`MedicalCodes`（医療機関コードなど） |
| 金融 | `…hikarikit.finance` | `DepositTax`（預金利子の税）・`DailyInterest`（日割り利息）・`Loan`（返済予定表） |
| 名寄せ | `…hikarikit.nayose` | `Nayose`（テキスト・会社名・氏名・カナ・住所のそろえ）・`CompanyParts` |

エラーは例外です（`HikariKitLawException`・`HikariKitMedicalException`・`HikariKitFinanceException`・`HikariKitNayoseException`。
いずれも `IllegalArgumentException` の子）。名寄せは `java.text.Normalizer` を使わず、埋め込み表で全言語と同じ結果にします。

## 今ある部品（日付の拡充・旧暦）

| モジュール | パッケージ | 主なもの |
|---|---|---|
| 日付の計算 | `…hikarikit.datescalc` | `DateCalc`（曜日・足し引き・差・月と年・週・年度と四半期・期間・元号・元号の番号つきの和暦と切り替えのルール・干支・学年。53 関数）。共通の部品 `DateCore`（内部用） |
| 日付の読み書き | `…hikarikit.datestext` | `DateText`（いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。5 関数） |
| 会社のカレンダー | `…hikarikit.datescalendar` | `CompanyCalendar`（文字で書いた定義から営業日を数える・探す・動かす／営業時間で期限を求める）・`HolidayList`（祝日の一覧。18 関数） |
| 旧暦 | `…hikarikit.koyomi` | `Koyomi`（旧暦・六曜・二十四節気・雑節。6 関数。埋め込みの表を引くだけで、天文の計算も浮動小数点も使わない） |

```kotlin
import com.mileagetechno.hikarikit.datescalc.DateCalc
import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar
import com.mileagetechno.hikarikit.datescalendar.HolidayList
import com.mileagetechno.hikarikit.datestext.DateText
import com.mileagetechno.hikarikit.koyomi.Koyomi
import java.time.LocalDate

DateCalc.addMonths(LocalDate.of(2026, 1, 31), 1)                  // 2026-02-28（月末は丸める。END_OVERFLOW で 2026-03-03）
DateCalc.diffYmd(LocalDate.of(2026, 1, 31), LocalDate.of(2027, 3, 1))  // [1, 1, 1]
DateCalc.fiscalYear(LocalDate.of(2027, 3, 31))                    // 2026（4 月始まり）
DateCalc.eraOf(LocalDate.of(2026, 12, 10))                        // 令和

DateText.parseDate("令和8年12月10日(木)")                          // 2026-12-10（全角・漢数字・曜日つきも読める）
DateText.formatDate(LocalDate.of(2026, 12, 10), "ggge年m月d日")     // 令和8年12月10日
DateText.formatRange(LocalDate.of(2026, 4, 1), LocalDate.of(2027, 3, 31), DateText.RANGE_WAREKI)

CompanyCalendar.addBusinessDays(LocalDate.of(2026, 12, 25), 3, "base=std")   // 2026-12-30
CompanyCalendar.closedReason(LocalDate.of(2026, 12, 12), "base=std")         // 土曜（営業日なら null）
CompanyCalendar.addBusinessMinutes("2026-12-10 17:00", 120, "09:00-12:00,13:00-18:00", "base=std")  // 2026-12-11 10:00
HolidayList.nextHoliday(LocalDate.of(2026, 12, 9))                           // [2027-01-01, 元日]

Koyomi.lunarDate(LocalDate.of(2026, 12, 10))                      // [2026, 11, 0, 2]（年・月・閏・日）
Koyomi.rokuyo(LocalDate.of(2026, 12, 10))                         // 赤口
```

- 日付は `LocalDate` で受け渡し、中では 0001-01-01 を 1 とする通日の整数で計算します（0001〜9999 年。外は `RANGE`）。
- エラーは `HikariKitDateException`（日付モジュールと同じ。`kind` が `RANGE`・`INVALID`・`PARSE`）の子の `HikariKitCalcException`。
  カレンダーの定義の誤りは `HikariKitCalendarException`（`where` に場所。無ければ null）です。
- 一覧（`listDays` など）は 3,700 個まで（超えると `RANGE`）。営業時間・日時は `YYYY-MM-DD HH:MM` の文字列で受け渡します。
- 旧暦の表は `koyomi/KoyomiTables.kt`（`python3 tools/embed_koyomi.py --lang kotlin` が生成。手で直さない。`--check` で最新か確かめる）。

## 使い方

```kotlin
import com.mileagetechno.hikarikit.date.*
import com.mileagetechno.hikarikit.number.*
import com.mileagetechno.hikarikit.text.*
import java.time.LocalDate

Wareki.format(LocalDate.of(2026, 12, 10))             // 令和8年12月10日
Wareki.parse("R8.12.10")                              // 2026-12-10
Holidays.nameOf(LocalDate.of(2027, 1, 1))             // 元日（祝日でなければ null）
BusinessCalendar.GOVERNMENT.addBusinessDays(LocalDate.of(2026, 12, 25), 3)

Zengin.toZengin("ヤマダ　タロウ")                      // ﾔﾏﾀﾞ ﾀﾛｳ
Zengin.accountName("株式会社ユウチヨシヨウジ")          // ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
Cp932.findNonCp932("あい𠮷う")                         // 2（表せない最初の文字の位置。無ければ -1）

CheckDigits.isValidMyNumber("123456789018")
PhoneNumbers.formatPhone("0312345678")                // 03-1234-5678
PublicCodes.isValidLocalGovernmentCode("131016")
```

### 金額・ファイル形式・税金

```kotlin
import com.mileagetechno.hikarikit.file.ZenginTransferFile
import com.mileagetechno.hikarikit.money.*
import com.mileagetechno.hikarikit.tax.*
import java.time.LocalDate

// 金額（すべて Long の円。浮動小数点は使わない）
Tax.taxOfNet(1980, 10, Rounding.DOWN)                 // 198（外税）
Tax.taxInGross(1100, 10, Rounding.HALF_UP)            // 100（内税）
Tax.invoice(listOf(Tax.Line(10, 1980), Tax.Line(8, 540)), false, Rounding.DOWN)  // 税率ごとに 1 回だけ端数処理
KanjiNumbers.toDaiji(12345)                           // 壱万弐千参百四拾五
KanjiNumbers.receiptAmount(12345)                     // 金壱万弐千参百四拾五円也
KanjiNumbers.withCommas(-1234567)                     // -1,234,567

// 全銀の振込ファイル（名前は全銀カナに自動変換。トレーラー・エンドは自動）
val h = ZenginTransferFile.Header().apply {
    clientCode = "1234567890"; clientName = "カ）テストシヨウジ"; date = "1225"
    bankCode = "0288"; branchCode = "220"; accountNumber = "5000001"
}
val t = ZenginTransferFile.Transfer().apply {
    bankCode = "0288"; branchCode = "110"; accountNumber = "8000001"
    receiverName = "マルマルシンブン（カ"; amount = "100000"
}
val bytes: ByteArray = ZenginTransferFile.write(h, listOf(t))   // 改行は既定 CRLF（Newline.LF・NONE も可）
val back = ZenginTransferFile.read(bytes)                       // back.header / back.transfers

// 税金
IncomeTax.incomeTax(5_000_000)                        // 速算表
IncomeTax.withholdingOnRemuneration(100_000)          // 報酬の源泉徴収（10.21%）
GiftTax.giftTax(5_000_000, 0)                         // 贈与税（一般・特例の按分）
LateTax.lateTax(1_000_000, LocalDate.of(2026, 3, 16), LocalDate.of(2026, 3, 16), LocalDate.of(2026, 4, 15))
RetirementIncome.serviceYears(LocalDate.of(2016, 4, 1), LocalDate.of(2026, 3, 31))
RetirementIncome.withholding(5_000_000, 10, RetirementIncome.Kind.NORMAL, false)
StampTax.stampTax(StampTax.Kind.NO2, 3_000_000, LocalDate.of(2026, 12, 8))
SimplifiedTax.deemedPurchaseRate(5)                   // 50
```

エラーは例外です（`IllegalArgumentException` の子）。
日付は `HikariKitDateException.kind`（`RANGE`／`INVALID`／`PARSE`）、文字は `HikariKitTextException.index`
（変換できなかった文字のコードポイント位置）、番号は `HikariKitNumberException` で原因が分かります。
`isValid*` は例外にせず true／false を返します。
金額は `HikariKitMoneyException`、税金は `HikariKitTaxException`（範囲外の金額・延滞税の割合データが無い年など）、
全銀ファイルは `HikariKitFileException`（`record`＝何レコード目か、`field`＝どの項目か）です。
全銀ファイルの `Header`・`Transfer` は Java 版と同じく文字列項目の可変クラスで、数字項目も文字列で渡します。

```kotlin
import com.mileagetechno.hikarikit.finance.*
import com.mileagetechno.hikarikit.law.*
import com.mileagetechno.hikarikit.medical.*
import com.mileagetechno.hikarikit.nayose.Nayose
import java.time.LocalDate

// 法律
Period.end(LocalDate.of(2026, 12, 10), 3, Period.Unit.MONTH, false, Period.HolidayRule.CIVIL)
Inheritance.legalShares(true, listOf(Inheritance.Descendant.alive()), 0, emptyList())   // spouse=1/2・c1=1/2
Interest.legalRate(LocalDate.of(2026, 12, 10), false)                                   // 300（年 3%）
CourtFee.suitFee(5_000_000, CourtFee.Kind.NEW_PAPER, 1)

// 医療
Copayment.ratio(LocalDate.of(1950, 4, 1), LocalDate.of(2026, 12, 10), Copayment.Income.GENERAL)  // 10
HighCostMedical.limit(LocalDate.of(2026, 9, 1), HighCostMedical.Tier.UNDER70_U, 1_000_000, false)
MedicalCodes.isValidPublicExpenseNumber("12345678")

// 金融
DepositTax.net(100_000)
DailyInterest.interest(1_000_000, 150, LocalDate.of(2026, 1, 1), LocalDate.of(2026, 12, 31), true, false)
Loan.annuity(30_000_000, 150, 420).last().balance                                       // 0

// 名寄せ
Nayose.normalizeCompany("（株）ｻﾝﾌﾟﾙ　商事", Nayose.STANDARD, Nayose.CORP_UNIFY)
Nayose.normalizeAddress("東京都千代田区丸の内一丁目九番一号", Nayose.STANDARD)
```

## ビルドとテスト（Gradle・Maven は使いません）

```sh
./build.sh
```

`kotlinc` で本体とテストをコンパイルし、`../java/lib/` の JUnit（console standalone）で流して、
`build/hikarikit-kotlin.jar` を作ります。正解表の場所は環境変数 `HIKARIKIT_VECTORS`
（既定は `../tests/vectors`）。JDK が PATH に無ければ Homebrew の OpenJDK を探します。

コンパイラのメモリ: 全モジュールをまとめてコンパイルすると、kotlinc の既定のヒープでは足りないことがあります
（特に kotlinc 1.9 系）。`build.sh`・`runner/build.sh` は、環境変数 `JAVA_OPTS` に `-Xmx` が無ければ `-Xmx3g` を付けます。
メモリの少ない機械では `JAVA_OPTS=-Xmx2g ./build.sh` のように自分で指定するか、組み立てツールで必要なモジュールだけを
取り出してコンパイルしてください（取り出した分が少なければ、必要なメモリも減ります）。

### kotlinc の用意

JetBrains の公式リリースの zip を、好きな場所に展開します。

```sh
mkdir -p "$HOME/tools" && cd "$HOME/tools"
curl -L -O https://github.com/JetBrains/kotlin/releases/download/v2.5.0/kotlin-compiler-2.5.0.zip
unzip -q kotlin-compiler-2.5.0.zip
mv kotlinc $HOME/tools/kotlinc
$HOME/tools/kotlinc/bin/kotlinc -version
```

別の場所に置いたときは `KOTLIN_HOME`（`bin/kotlinc` と `lib/kotlin-stdlib.jar` のある場所）か
`KOTLINC` で指定します。PATH 上の `kotlinc` も使えます。

## 構成と、モジュールの足し方

```
kotlin/
  build.sh
  src/main/kotlin/com/mileagetechno/hikarikit/<モジュール>/*.kt
  src/test/kotlin/com/mileagetechno/hikarikit/<モジュール>/*.kt   正解表を全件照合するテスト
  src/test/kotlin/com/mileagetechno/hikarikit/Vectors.kt           正解表の読み込み（共通）
```

`build.sh` は `src/main/kotlin`・`src/test/kotlin` 以下の `.kt` を全部拾います。
モジュールを足すときは、そのフォルダに `.kt` を置くだけで、`build.sh` は編集不要です。

## 実行役（runner）

`runner/` は、標準入力から 1 行ずつ読んで 1 行ずつ返す小さなプログラムです（取り決めは `../docs/runner-protocol.md`）。
他言語との適合テストや `hikarikit-test` から使います。

```sh
sh runner/build.sh      # runner/build/classes と runner/build/kotlin-stdlib.jar を作る
python3 ../tools/runner_conformance.py --strict -- \
  java -cp runner/build/classes:runner/build/kotlin-stdlib.jar com.mileagetechno.hikarikit.runner.Runner
```

`runner/build.sh` は `src/main/kotlin/…/<モジュール>/` があるモジュールの `XxxFns.kt` だけをビルドに入れます
（組み立てで一部のモジュールだけ書き出したフォルダでも動く）。起動時も、ビルドに入ったモジュールの関数だけを表に載せます。
`Runner` のモジュールの探し方は Java 版と同じ（クラス名で探す）。

## 埋め込みデータ（手で直さない）

`text/Cp932Table.kt`（CP932 の文字表）と `number/PhoneAreaTable.kt`（市外局番の規則）は、
`python3 tools/embed_kotlin.py` が `data/` から生成します。
`koyomi/KoyomiTables.kt`（旧暦・二十四節気・雑節の表）は `python3 tools/embed_koyomi.py --lang kotlin` が `tests/vectors/koyomi_table_*.tsv` から生成します。
`nayose/NayoseTables.kt`（名寄せの表）は `python3 tools/embed_nayose_kotlin.py` が `tests/vectors/nayose_table_*.tsv` から生成します
（`tools/embed_nayose.py` の `blobs()` を使う）。

## ほかの言語（Java 版）との違い

- トップレベルの関数ではなく `object`（`Wareki`・`Kana` など）。Java から呼ぶ場合は `@JvmStatic` で静的メソッドになります。
- 日付型は `java.time.LocalDate`（JVM 8 でも使える標準のもの）。
- `Kana.toHankaku`・`toZenkaku`、`Zengin.toZengin`・`accountName`・`toZenginBytes` は引数に既定値があります
  （flags は `Kana.ALL`、`ext` は `false`）。`Wareki.format` の書式は既定が `Style.KANJI`。
- `Wareki.format` などの引数は null を受けません（Kotlin の型で防ぎます）。`isValid*`・`formatPhone`・`formatPostalCode`・
  `Wareki.parse`・`CheckDigits.normalize` は Java 版と同じく null も受けます。
- `Zengin.Abbreviation` は `data class`、`Era` の `kanji`・`letter`・`start`・`code` はプロパティ。
- 春分・秋分の近似式は、100 万分の 1 を単位にした整数で計算します（1900〜2099 年で元の浮動小数点の式と同じ結果になることをテストで確認）。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `com.mileagetechno.hikarikit.tsugo`・`shokomi`・`doitsu` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `Score.pair(a, b, spec)`・`Cluster.group(rows, spec)`・`Cluster.pairs(rows, spec)`（`PairScore(score, columns, points)`。例外 `HikariKitDoitsuException`）。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。

## 業務ロジックの拡充（集計・公務員・社会保険・在庫など）

共通の部品 `…hikarikit.bizcore`（エラー `HikariKitError`・端数処理 `Num`・小数 `Decimal`・`Scaled`・`Spec`・`Table`。内部用）の上に、次のモジュールがあります
（Java 版の書き方をそのまま Kotlin に直したもの。浮動小数点なし、多倍長は `java.math.BigInteger`）。エラーは `HikariKitError`（`kind` が `RANGE`・`INVALID`・`PARSE`・`PROTOCOL`、`where` が場所）。

| モジュール | パッケージ | 関数 |
|---|---|---|
| 統計・順位・集計・比率 | `stats`・`ranking`・`aggregate`・`ratio` | 17・8・9・11 |
| 階層・部品表・階層コード・帳票 | `tree`・`bom`・`hiercode`・`report` | 18・9・11・10 |
| 公務員の給与・手当・期末勤勉・共済・退職手当・特別職 | `koumuinkyuyo`・`koumuinteate`・`kimatsukinben`・`kyousai`・`taishokuteate`・`tokubetsushoku` | 21・22・12・11・20・11 |
| 社会保険・在庫・決済・通販・予約 | `shaho`・`zaiko`・`kessai`・`tsuhan`・`yoyaku` | 37・26・27・27・23 |

| 複利・積立 | `compound` | 8 |

- 複利・積立（`compound`）は `Interest`（元利合計・実質年利・現在価値）・`Deposit`（預金の複利。税つきの満期額と明細）・`Saving`（積立の満期額・必要な積立額の逆算・明細）。利率は 0.001% 単位（1500 = 年 1.5%）。実務の計算は `Num.muldiv`、理論の計算は `java.math.BigInteger`（浮動小数点なし）。
- 俸給表・社会保険の料率は `koumuinkyuyo/KoumuinTables.kt`・`kyousai/KyousaiTables.kt`・`shaho/ShahoTables.kt`（`tools/embed_koumuin_tables.py`・`tools/embed_shaho_tables.py` が生成。手で直さない。`--check` で最新か確かめる）。
- 正解表は実行役の入口から全件照合します（`src/test/.../runner/ExpansionVectorsTest.kt`）。

### 業務ロジックの拡充（時刻・勤怠・文字・按分・移行・自治体・収納など）

| モジュール | パッケージ | 関数 |
|---|---|---|
| 時刻・勤怠・締め支払い | `time`・`kintai`・`datesterms` | 16・14・18 |
| 文字コード・文字の検査・固定長・CSV | `encoding`・`textcheck`・`fixed`・`csv` | 18・22・11・16 |
| 数の書き方・按分・金種・10 進形式・単位 | `numtext`・`allocate`・`kinshu`・`decimalformat`・`units` | 10・13・6・9・11 |
| データ移行・コード変換・照合・差分・入力の検査 | `migrate`・`codemap`・`reconciletotals`・`delta`・`validate` | 18・12・12・7・19 |
| 地方税・国民健康保険・福祉・行政手続・収納 | `chihouzei`・`kokuho`・`fukushi`・`gyousei`・`shuunou`（共通部品 `jichitai`） | 16・8・9・8・13 |

- CP932・EBCDIC の表は `encoding/Cp932Data.kt`・`EbcdicData.kt`（`tools/embed_encoding.py --lang kotlin` が生成。手で直さない。`--check` で最新か確かめる。EBCDIC の表は ICU のデータ・Unicode License v3）。
- 大きな数の計算は `java.math.BigInteger`。端数処理・`muldiv` は `bizcore.Num`。
