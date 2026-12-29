# JP Hikari Kit Dart 版（日付・文字・番号・金額・ファイル形式・税金・法律・医療・金融）

JP Hikari Kit（日本の業務でよく使う定番ロジック集）の Dart 版です。手本は Java 版で、全言語共通の正解表（`tests/vectors/`）で全件照合しています。
この版が持つのは **日付・文字・番号・金額・ファイル形式（全銀の総合振込ファイル）・税金・法律・医療・金融** の 9 モジュールです。

- 実行時の依存パッケージなし（標準ライブラリだけ）。`dart:io` は本体では使わないので、Flutter（Android・iOS・**Web** を含む）でも Dart サーバーでも使えます。
- 対応版: Dart 3.0 以上（`abstract final class`・レコード・拡張 enum を使うため 3.0 未満は不可）。

## 使い方

`pubspec.yaml` に追加します（フォルダを渡す場合）。

```yaml
dependencies:
  hikarikit:
    path: ../hikarikit/dart
```

```dart
import 'package:hikarikit/hikarikit.dart';

void main() {
  // 日付は DateTime ではなく Ymd（年月日だけの値）で渡す
  final d = Ymd(2026, 12, 25);
  print(Wareki.format(d));                         // 令和8年12月25日
  print(Wareki.parse('R1.5.1'));                   // 2019-05-01
  print(Holidays.nameOf(Ymd(2027, 1, 1)));         // 元日
  print(BusinessCalendar.government.addBusinessDays(d, 3)); // 2027-01-05（12/29〜1/3 は休み）
  print(Ages.age(Ymd(2000, 2, 29), Ymd(2027, 3, 1)));        // 27

  print(Kana.toHankaku('ＡＢＣ　ガギグ'));          // ABC ｶﾞｷﾞｸﾞ
  print(Zengin.accountName('株式会社ユウチヨシヨウジ')); // ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
  print(Cp932.findNonCp932('あい〜'));              // 2（〜は CP932 で化ける）

  print(CheckDigits.isValidMyNumber('123456789018')); // true
  print(PhoneNumbers.formatPhone('0312345678'));      // 03-1234-5678
  print(PublicCodes.isValidLocalGovernmentCode('131016')); // true

  print(Tax.taxOfNet(1980, 10, Rounding.down));       // 198
  print(KanjiNumbers.receiptAmount(12345));           // 金壱万弐千参百四拾五円也
  print(IncomeTax.incomeTax(5000000));                // 572500
  print(LateTax.lateTax(1000000, Ymd(2026, 3, 16), Ymd(2026, 3, 16), Ymd(2026, 4, 15))); // 2300

  // 全銀の総合振込ファイル（120 バイト×行、既定は CRLF）
  final bytes = ZenginTransferFile.write(
    ZenginHeader(clientCode: '1234567890', clientName: 'カ）テスト', date: '1225',
        bankCode: '0288', branchCode: '220', accountNumber: '5000001'),
    [ZenginTransfer(bankCode: '0288', branchCode: '110', accountNumber: '8000001',
        receiverName: 'ヤマダ タロウ', amount: '100000')],
  );
  print(ZenginTransferFile.read(bytes).transfers.length); // 1

  // 法律・医療・金融
  print(Period.end(Ymd(2026, 1, 31), 1, PeriodUnit.month));            // 2026-02-28
  print(Interest.legalRate(Ymd(2026, 4, 1), false));                    // 300（年 3%）
  print(CourtFee.suitFee(1000000, CourtFeeKind.newPaper, 1));           // 訴え提起の手数料
  print(Copayment.ratio(Ymd(2000, 4, 1), Ymd(2026, 12, 9), CopayIncome.general)); // 30
  print(Loan.annuityPayment(10000000, 150, 120));                       // 毎月の返済額
  print(DepositTax.nationalTax(10000));                                 // 1531
}
```

## 日付の拡充（日付の計算・日付の読み書き・会社のカレンダー・旧暦）

日付の拡充の 4 モジュール（82 関数）も持ちます。日付は `Ymd` で受け渡し、範囲は 0001-01-01〜9999-12-31（外は `DateErrorKind.range`）。
内部では 0001-01-01 を 1 とする通日の整数で計算し、浮動小数点も `DateTime` も使いません（Flutter・Web でも同じ結果）。
列挙の番号（曜日の番号・月末の扱いなど）は `int` で渡し、定数は `DateCalc.endClamp` のように持ちます。

```dart
DateCalc.addMonths(Ymd(2026, 1, 31), 1);                          // 2026-02-28
DateCalc.addMonths(Ymd(2026, 1, 31), 1, DateCalc.endOverflow);    // 2026-03-03
DateCalc.diffYmd(Ymd(2026, 1, 31), Ymd(2027, 3, 1));              // [1, 1, 1]
DateCalc.etoOfDay(Ymd(2000, 1, 1));                               // 戊午
DateCalc.yearFromCode('504');                                     // 2022（元号の番号つき。令和 4 年）
DateCalc.toCode(Ymd(2020, 1, 15), DateCalc.eraRuleFiscal);        // 4320115（年度で切り替え。fromCode・formatWithRule もある）
DateCalc.codeToYmd('5080401');                                   // 20260401（ymdToCode は逆）

DateText.parseDate('令和8年1月5日（月）');                          // 2026-01-05
DateText.formatDate(Ymd(2026, 12, 10), 'ggge年m月d日(aaa)');       // 令和8年12月10日(木)

CompanyCalendar.addBusinessDays(Ymd(2026, 12, 25), 3, 'base=std'); // 2026-12-30
CompanyCalendar.closedReason(Ymd(2026, 12, 12), 'base=std');       // 土曜（営業日なら null）
HolidayList.nextHoliday(Ymd(2026, 12, 9));                         // [2027-01-01, 元日]

Koyomi.lunarDate(Ymd(2026, 12, 10));                              // [2026, 11, 0, 2]
Koyomi.rokuyo(Ymd(2026, 12, 10));                                 // 赤口
```

- 一覧を返す関数は `List<Ymd>`・`List<int>`・`List<String>`、表は `List<List<String>>`。一覧・営業日を探す日数は 3,700 を超えると `range`。
- **Web（dart2js）の 53 ビット**: 通日・年は小さい値（最大でも 400 万前後）で、途中の掛け算も収まります。大きすぎる整数の引数（±2^52 超）は範囲外（`range`）として扱います。
- 旧暦の表は `lib/src/koyomi/koyomi_tables.dart`（`tools/embed_koyomi.py --lang dart` の生成物）。最初の呼び出しで 1 回だけ読みます。

## 日付の扱い（重要）

Dart の `DateTime` はタイムゾーン（ローカル/UTC）や夏時間が絡み、同じ年月日でも環境によって日数計算がずれることがあります。
そのため hikarikit の日付 API は **自前の値型 `Ymd`（年・月・日だけ。グレゴリオ暦の先発）** を使い、どのタイムゾーンでも同じ結果になります。

- `Ymd(2026, 12, 8)` … 作成（存在しない日付は `HikariKitDateException`（invalid））
- `Ymd.parse('2026-12-08')` … ISO 形式の文字列から
- `Ymd.fromDateTime(dt)` … `DateTime` の **年・月・日の数字をそのまま** 取る（UTC への変換はしない。`DateTime.now()` ならその端末のローカルの年月日）
- `ymd.toDateTime()` … UTC の 0 時の `DateTime`
- `plusDays` / `daysUntil` / `weekday`（月曜=1…日曜=7）/ 比較（`isBefore`・`isAfter`・`compareTo`）/ `==`・`hashCode`・`toString`（`2026-12-08`）

## 公開 API

| モジュール | 主なクラス | 内容 |
|---|---|---|
| 日付 | `Ymd` `Wareki` `WarekiStyle` `Era` | 和暦の変換（元年・英字・全角入力・期間外のエラー）。1873-01-01 から |
| | `Holidays` | 祝日・休日（1955〜2099。振替休日・国民の休日を含む） |
| | `BusinessCalendar` `Adjust` | 営業日判定・n 営業日後・営業日数・寄せ（翌営業日など）・締め日と支払日・月の n 番目の営業日 |
| | `Ages` | 満年齢・小学校入学年 |
| 文字 | `Kana` | 全角⇔半角（`Kana.alnum` `symbol` `space` `kana` `all`）・ひらがな⇔カタカナ |
| | `Zengin` | 全銀フォーマット用の半角カナ・バイト列・口座名義の略語 |
| | `Cp932` | CP932（Windows の Shift_JIS）で表せない文字の検出・化けやすい 7 文字の置き換え |
| 番号 | `CheckDigits` | 個人番号・法人番号・適格請求書番号・GTIN・Luhn・正規化 |
| | `PhoneNumbers` | 電話番号（総務省の番号指定状況による市外局番）・郵便番号の整形 |
| | `PublicCodes` | 地方公共団体コード・学校コード・保険者番号・都道府県コード |
| 金額 | `Tax` `Rounding` `InvoiceLine` `InvoiceTotal` | 端数処理（切り捨て・四捨五入・切り上げ・銀行型）・消費税（外税・内税）・インボイスの税率ごとの端数処理 |
| | `KanjiNumbers` | 漢数字・大字（壱弐参拾）・領収書の金額欄の書き方・3 桁区切り |
| ファイル形式 | `ZenginTransferFile` `ZenginHeader` `ZenginTransfer` `Newline` | 全銀協規定形式の振込ファイル（総合・給与・賞与）の作成と読み込み。名前は文字モジュール（`Zengin`）で全銀カナに自動変換 |
| 税金 | `IncomeTax` | 所得税（速算表）・復興特別所得税・報酬の源泉徴収 |
| | `RetirementIncome` `RetirementKind` | 勤続年数・退職所得控除・課税退職所得金額・源泉徴収税額 |
| | `GiftTax` | 贈与税（暦年課税。一般・特例） |
| | `LateTax` | 延滞税（割合は 2027 年分まで） |
| | `StampTax` `StampKind` | 印紙税（第 1・2・17 号。軽減措置あり） |
| | `SimplifiedTax` | 簡易課税のみなし仕入率 |
| 法律 | `Period` `PeriodUnit` `HolidayRule` | 期間の満了日（民法 138〜143 条。初日不算入・月末・休日の翌日）・「n 日前までに」の最終日 |
| | `Interest` | 法定利率・利息と遅延損害金の日割り・利息制限法の上限 |
| | `Inheritance` `Descendant` `Sibling` `InheritanceShare` `Fraction` | 法定相続分・遺留分（代襲・半血を含む。分数は誤差なし） |
| | `CourtFee` `CourtFeeKind` | 訴え提起・支払督促の手数料（新旧） |
| | `Deadlines` `CoolingOffKind` | クーリング・オフの最終日・製造委託等代金の支払期日（取適法） |
| 医療 | `Copayment` `CopayIncome` | 自己負担割合・窓口負担 |
| | `HighCostMedical` `MedicalTier` | 高額療養費の自己負担限度額・外来限度額・年間上限 |
| | `MedicalCodes` | 医療機関コード・公費負担者番号・受給者番号の検証 |
| 金融 | `Loan` `LoanRow` | 返済予定表（元金均等・元利均等） |
| | `DailyInterest` | 日割り利息（両端入れ／片落とし・うるう年） |
| | `DepositTax` | 預貯金の利子の税（15.315%・5%） |
| 名寄せ | `Nayose` `CompanyParts` | 表記ゆれをそろえる正規化（テキスト・会社名の法人格・氏名・読みのカナ・住所・旧字体）。仕様は `docs/nayose.md` |
| 日付の計算 | `DateCalc` | 曜日・足し引き・差・月と年・週・年度と四半期・期間・元号・元号の番号つきの和暦・干支・学年（53 関数。`docs/dates-ext.md`） |
| 日付の読み書き | `DateText` | いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間を文字にする（5 関数） |
| 会社のカレンダー | `CompanyCalendar` `HolidayList` `HikariKitCalendarException` | 文字で書いた定義から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧（18 関数） |
| 旧暦・六曜 | `Koyomi` | 旧暦の年月日・六曜・二十四節気・雑節（6 関数。表は 1873〜2099 年を埋め込み。`docs/koyomi.md`） |

Java 版と名前・意味は 1 対 1 です（Dart の流儀で camelCase、定数は `Kana.alnum` のように小文字始まり）。

### エラー

- 日付: `HikariKitDateException`（`kind` が `DateErrorKind.range` / `invalid` / `parse`。正解表の `RANGE` などは `kindName`）
- 会社のカレンダー: `HikariKitCalendarException`（`HikariKitDateException` の一種。`kind` は常に `invalid`、`where` に定義の誤りの場所（`yearly:2` など。無ければ `null`）。正解表の `!INVALID@場所` に対応）
- 文字: `HikariKitTextException`（`index` に変換できなかった文字の位置。コードポイント単位・0 始まり）
- 番号: `HikariKitNumberException`
- 金額: `HikariKitMoneyException`
- 税金: `HikariKitTaxException`
- 法律: `HikariKitLawException`
- 医療: `HikariKitMedicalException`
- 金融: `HikariKitFinanceException`
- 名寄せ: `HikariKitNayoseException`（flags・corpMode が範囲外のとき。正解表では `!INVALID`）
- ファイル形式: `HikariKitFileException`（`record` が何レコード目か（1 始まり）、`field` がどの項目か。正解表の `!INVALID@2:receiver_name` の形）

`isValid*` 系は例外を投げず true/false を返します。

エラーの文（`message`）の末尾には、確かめる引数の名前と値の形が付きます（例 `[HK-LAW-0012] 訴額が不正です（引数 amount: 負の数）`）。金額・日付・文字列は個人情報になり得るので値は書かず、負の数・12 文字・日付などの形だけを書きます。区分の番号・日数・桁数・年などは値を書きます。

## Java 版との違い

- 日付は `java.time.LocalDate` の代わりに `Ymd`。`Era.start` や `Holidays` の引数もすべて `Ymd`。
- 引数のオーバーロードは省略可能な引数で代替（`Wareki.format(d, [style])`、`Zengin.toZengin(s, ext: true)`、`PublicCodes.isValidSchoolCode(code, lenient: true)`）。
- 春分・秋分の近似式は、小数の係数を 10^6 倍した整数で計算（浮動小数点を使わない）。元の式（浮動小数点）と 1955〜2099 年の全年で同じ結果になることをテストで確認済み。
- 例外は Java の `IllegalArgumentException` 系ではなく `Exception` を実装（`on HikariKitDateException catch (e)` で捕まえる）。
- 金額・税金の `long` は Dart の `int`。日付の引数は `Ymd`。`LocalDate` の代わりに `Ymd`、Java の入れ子クラス `Tax.Line`・`Tax.RateTotal`・`StampTax.Kind`・`RetirementIncome.Kind` は `InvoiceLine`・`InvoiceTotal`・`StampKind`・`RetirementKind`、`ZenginTransferFile.Header`・`Transfer`・`Contents`・`Newline` は `ZenginHeader`・`ZenginTransfer`・`ZenginContents`・`Newline`（Dart には入れ子クラスが無いため）。`Tax.round` の Java 版にある `Long.MIN_VALUE` の特別扱いは無い。
- 法律・医療・金融の Java の入れ子クラス・列挙は、トップレベルに出して名前を変えた: `Period.Unit`→`PeriodUnit`、`Period.HolidayRule`→`HolidayRule`、`CourtFee.Kind`→`CourtFeeKind`、`Deadlines.CoolingOffKind`→`CoolingOffKind`、`Inheritance.Descendant`・`Sibling`・`Share`→`Descendant`・`Sibling`・`InheritanceShare`、`Copayment.Income`→`CopayIncome`、`HighCostMedical.Tier`→`MedicalTier`、`Loan.Row`→`LoanRow`。
- オーバーロードは省略可能な引数で代替: `Period.end(start, n, unit, [includeFirst, rule])`、`Loan.annuity(p, bp, n, [payment])`。`Fraction.divide(Fraction)` は `divideBy`。`Descendant.alive` は定数（Java は `alive()`）。`Fraction.zero`・`Fraction.one`。
- 利息（`Interest.interest`・`DailyInterest.interest`）の答えは、ネイティブでは **2^63−1 まで正しく返す**（途中は BigInt）。**Web では 2^53 を超える整数の答えはエラーになる**（丸めずに `HikariKitLawException`・`HikariKitFinanceException`＝`!INVALID`）。ネイティブで 2^63−1 を超える答えもエラー。通常の入力では起きない。
- `StampTax.stampTax` の金額の記載なしは `null`（`int?`）。
- 名寄せ: `Nayose.CASE` は Dart の予約語 `case` と重なるため `Nayose.letterCase`、定数は `Nayose.width`・`compat`・`kanji`・`space`・`hyphen`・`symbol`・`kanaLoose`・`standard`・`loose`・`corpKeep`・`corpRemove`・`corpUnify`。`CompanyParts` の定数は `positionNone`・`positionFront`・`positionBack`、取得は `getType()` ではなくフィールド `type`・`position`・`body`。表は `tools/embed_nayose_dart.py` の生成物（`lib/src/nayose/nayose_tables.dart`）。
- 文字列は Dart の UTF-16 文字列。サロゲートペア（𠮷 など）は壊さず、位置はコードポイントで数える（Java 版と同じ）。

## 注意: Web（dart2js）では int が 53 ビット

Dart の `int` は、ネイティブ（VM・AOT）では 64 ビットですが、**Web（JavaScript）では 53 ビットの精度**（±9,007,199,254,740,991 まで正確）になります。
ビット演算（`&` `|` `<<`）も Web では 32 ビットで動くため、フラグ（`BusinessCalendar.offSat` など）は小さい値だけで使っています。

### 金額・税金で扱える範囲

- **金額（`Tax`・税金の各クラス）は、絶対値が 1,000 兆円（10^15）未満**。これは 2^53（約 9,007 兆）より小さいので、Web でも金額そのものは正確です。範囲外は `HikariKitMoneyException`／`HikariKitTaxException`（`!INVALID`）。
- 金額 × 税率の**途中の積は最大 10^17 になり、Web ではあふれます**。そこで、積があふれうる箇所は次のようにして、ネイティブでも Web でも同じ結果になるようにしています（浮動小数点は使いません）。
  - `Tax` の端数処理・外税・内税・インボイス、`GiftTax` の按分、`LateTax` の「本税 × 割合 × 日数」は **BigInt** で計算。
  - `IncomeTax` の復興特別所得税・源泉徴収、`RetirementIncome` の源泉徴収は、金額を「商と余り」に分けて計算（積を作らない）。
  - インボイスの明細の合計は BigInt で足します。税率ごとの合計が 1,000 兆円以上なら例外です（明細の行数に制限はありません）。
- 漢数字・大字・3 桁区切りは 0 以上 1 京（10^16）未満（`withCommas` は 64 ビット整数の全範囲）。ただし **Web の `int` では 9,007,199,254,740,991 を超える値を表せない**ので、それより大きい金額は BigInt 版（`toKanjiBig`・`toDaijiBig`・`receiptAmountBig`・`withCommasBig`）に渡してください。
- `Tax.round(numerator, denominator, mode)` の引数は、Web では ±9,007,199,254,740,991 まで。
- 法律・金融の利息（`Interest.interest`・`DailyInterest.interest`）は、元本 × 利率 × 日数を **BigInt** で計算します（結果が 2^53 を超えるときは例外）。返済予定表の「残高 × 利率 ÷ 12」は `safe_math.dart` の商と余りの分割計算（積を作らない）。`Fraction` は BigInt で積・和を求め、約分した結果がネイティブで ±(2^63−1)・Web で ±(2^53−1) を超えたら例外（`!INVALID`）。`DepositTax` は商と余りに分けて計算。
- 全銀の振込ファイルは、1 件 10 桁・合計 12 桁（約 1 兆円）までなので、Web でもあふれません。

## テスト・ビルド

```sh
cd dart
./build.sh     # dart pub get → dart analyze → dart test
```

- `dart` は PATH に通すか、環境変数 `DART` で指定します。
- 正解表は環境変数 `HIKARIKIT_VECTORS`（無ければ `../tests/vectors`）から読みます。テストだけが `dart:io` を使います。
- テストは Java 版と同じ内容: 祝日は内閣府の表と 1955 年からの全日を照合、電話番号は約 500 件、地方公共団体コードは約 2,000 件、学校コードは約 1,900 件など。
- 金額・ファイル形式・税金・法律・医療・金融のテストも Java 版と同じ内容（正解表 `money_*.tsv`・`zengin_*.tsv` と `zengin/*.dat`・`tax_*.tsv`・`law_*.tsv`・`medical_*.tsv`・`finance_*.tsv` を全件照合）。
- Java 版にある「CP932 の表を Java の MS932 と全文字比較する」テストは、Dart に CP932 の変換が無いため入れていません（表は Java 版と同じ生成物で、見本の文字だけ確認）。

## 埋め込みデータ

`lib/src/text/cp932_table.dart`（CP932 の文字表）と `lib/src/number/phone_area_table.dart`（市外局番の長さ。総務省「電気通信番号指定状況」）は `tools/embed_more.py dart` の生成物です。手で編集しないでください。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `lib/src/tsugo/`・`lib/src/shokomi/`・`lib/src/doitsu/` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `Score.pair(a, b, spec)`・`Cluster.group(rows, spec)`・`Cluster.pairs(rows, spec)`（例外 `HikariKitDoitsuException`）。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。

## 業務ロジックの拡充（集計・階層・公務・社会保険・在庫・決済・通販・予約）

拡充の次の 19 モジュール（330 関数）を `lib/src/<モジュール>/` に持ちます（仕様・正解表は他の言語と同じ。説明書は `docs/<モジュール>.md`）。
`stats`・`ranking`・`aggregate`・`ratio`（`docs/analytics.md`）、`tree`・`bom`・`hiercode`（`docs/hierarchy.md`）、`report`、
`koumuin_kyuyo`・`koumuin_teate`・`kimatsu_kinben`・`kyousai`・`taishoku_teate`・`tokubetsushoku`（公務員の給与・手当・共済・退職手当・特別職）、
`shaho`・`zaiko`・`kessai`・`tsuhan`・`yoyaku`。

複利・積立（`compound`。説明書は `docs/compound.md`）は `lib/src/compound/` にあります。利率は 0.001% 単位の整数（1500 = 年 1.5%）で、`CompoundInterest.total(1000000, 1000, 120, 1, 1, 1)`・`CompoundDeposit.summary(...)`・`CompoundSaving.futureValue(...)`・`CompoundSaving.requiredPayment(...)` のように呼びます。
理論の計算（`(b+a)^n` は最大で約 24,300 ビット）は BigInt、実務の計算は `muldiv` だけで書いてあり、答えは 10^15 未満なので Web（`int` が 2^53−1 まで）でもそのまま返ります。

- 呼び方は `Stats.mean(values, 2, 1)` のように、クラスの静的メソッド（クラス名が他のモジュールと重なるものはモジュール名を頭に付けています: `AggregatePeriod`・`RatioRate`・`KimatsuKinbenPeriod`・`KyousaiRate`・`ShahoTax`・`ZaikoCost`・`KessaiFee`・`TsuhanOrder`・`YoyakuSlot` など）。
  日付は `Ymd`、小数は文字列、表は `List<List<String>>`。答えが無いときは `null`。
- エラーは共通部品 `bizcore` の `HikariKitError`（`kind` が RANGE・INVALID・PARSE・PROTOCOL、`where` が場所）。日付の部品のエラーは `HikariKitDateException` のまま通ります。
- 途中の積・合計は BigInt で計算し、**答えが 64 ビットに入るなら正しく返します**（Web の `int` では 2^53−1 を超える答えは範囲外のエラー）。浮動小数点は使いません。
- 俸給表・標準報酬の等級・社会保険の料率・源泉徴収税額表は `lib/src/koumuin_kyuyo/tables.dart`・`lib/src/kyousai/tables.dart`・`lib/src/shaho/tables.dart` の生成物です（`tools/embed_koumuin_tables.py`・`tools/embed_shaho_tables.py`。手で編集しないでください）。
- テストは `test/<モジュール>_test.dart`（`test/wire_vectors.dart` の共通部品で正解表 `tests/vectors/<モジュール>_*.tsv` を全件照合）。

## 業務ロジックの拡充 その 2（時刻・勤怠・締め・文字・CSV・固定長・移行・検査・地方税・国保・福祉・行政・収納）

拡充の次の 22 モジュール（286 関数）を `lib/src/<モジュール>/` に持ちます（仕様・正解表は他の言語と同じ。説明書は `docs/<モジュール>.md`）。
`time`・`kintai`・`dates_terms`（時刻・勤怠・締めと支払い・契約の期間）、`encoding`・`text_check`・`fixed`・`csv`（文字コード・文字の検査・固定長・CSV）、
`numtext`・`allocate`・`kinshu`・`decimal_format`・`units`（数の書き方・按分・金種・パック 10 進・単位）、
`migrate`・`codemap`・`reconcile_totals`・`delta`・`validate`（データ移行・変換表・照合・差分・入力の検査）、
`chihouzei`・`kokuho`・`fukushi`・`gyousei`・`shuunou`（地方税・国保・福祉・行政手続・収納）。内部の部品は `bizcore`（端数処理・muldiv・小数・spec・表・エラー）と `jichitai`（公務の共通部品）です。

```dart
TimeClock.parse('午後3時30分');                                 // 15:30
Terms.paymentDate(Ymd(2026, 12, 9), '20日締め翌月10日払い', 'base=std', 1);
KintaiPay.hourlyWage(250000, 9600, 1);
AllocateSplit.byRatio(1000, [1, 2, 3], 0);                      // [167, 333, 500]
NumtextParse.amount('3億5千万円', 1);                           // 350000000
EncodingCp932.encode('髙①', 0);                                 // [0xFB, 0xFC, 0x87, 0x40]
ReconcileTotals.sha256Hex('abc');
ChihouzeiRound.tax(12345);                                      // 12300
```

- クラス名は「モジュール名＋Python 版のクラス名」（`TimeClock`・`KintaiWork`・`EncodingCp932`・`FixedRecord`・`CsvSheet`・`ChihouzeiResident` など。`dart:core` の `DateTime`・`Duration` と重ならないため）。
  日付は `Ymd`、小数は文字列、表は `List<List<String>>`、バイト列は `List<int>`（答えは `Uint8List`）。答えが無いときは `null`。
- エラーは共通部品の `HikariKitError`（`kind` が RANGE・INVALID・PARSE・PROTOCOL、`where` が場所。実行役では `!INVALID@場所`）。日付の部品のエラーは `HikariKitDateException` のまま通ります。
- 途中の積・合計が 64 ビットを超える計算は BigInt を通し、**答えが 64 ビットに入るなら正しく返します**（Web の `int` では 2^53−1 を超える答えは範囲外のエラー）。浮動小数点は使いません。SHA-256 は自前（外部パッケージなし）。
- CP932・EBCDIC の表は `lib/src/encoding/tables.dart`（`tools/embed_encoding.py` の生成物。手で編集しない。EBCDIC の表は ICU のデータ（Unicode License v3）で、ファイルの先頭に権利表示があります）。
- テストは `test/<モジュール>_test.dart`（`test/wire_vectors.dart` の共通部品が実行役の読み書きで正解表 `tests/vectors/<モジュール>_*.tsv` を全件照合）。

### 実行役の速さ

実行役（`runner/runner.dart`）は、標準入力を塊で読んで自前で行に分けます（`stdin.readLineSync` は 1 バイトずつシステムコールを呼ぶので、数十 MB の 1 行で極端に遅かった）。
全銀ファイルの読み込み（30 万件。1 回の呼び出しの 16 進 73 MB）は 約 43 秒・2.0 GB から 約 1.2 秒・0.58 GB に、書き出しは 約 25 秒から 約 4 秒になりました（答えは同じ）。

## ライセンス

リポジトリ直下の `LICENSE.md` を参照してください。
