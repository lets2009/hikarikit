# JP Hikari Kit TypeScript 版（日付・文字・番号・金額・ファイル形式・税金・法律・医療・金融・名寄せ・日付の拡充・旧暦）

日本の業務でよく使う定番処理のうち、**日付・文字・番号・金額・ファイル形式・税金・法律・医療・金融・名寄せ**の 10 モジュールを TypeScript（Node.js）で使えるようにしたものです。
実行時の外部ライブラリはありません（開発時に TypeScript だけ使います）。浮動小数点は使わず、すべて整数（金額は `bigint`）で計算します。春分・秋分の近似式も、係数を 10^6 倍した整数で計算します（Java 版と同じ結果）。

- 対応版: **Node.js 18 以上**（ES2021 の構文。ESM・CommonJS の両方に対応）
- 手本は Java 版。正解は `tests/vectors/` の共通の正解表で、全言語で同じ結果になります。

## 使い方

```ts
import {
  Wareki, Holidays, BusinessCalendar, Ages,   // 日付
  Kana, Zengin, Cp932,                        // 文字
  CheckDigits, PhoneNumbers, PublicCodes,     // 番号
  Tax, KanjiNumbers,                          // 金額
  ZenginTransferFile,                         // ファイル形式
  IncomeTax, StampTax,                        // 税金
  Period, Inheritance, CourtFee,              // 法律
  Copayment, HighCostMedical, MedicalCodes,   // 医療
  DailyInterest, DepositTax, Loan,            // 金融
  Nayose,                                     // 名寄せ
} from 'hikarikit';
// モジュールごとに読むこともできます: 'hikarikit/dates'・'hikarikit/text'・'hikarikit/number'・'hikarikit/money'・'hikarikit/file'・'hikarikit/tax'・'hikarikit/law'・'hikarikit/medical'・'hikarikit/finance'・'hikarikit/nayose'
// CommonJS: const { Wareki } = require('hikarikit');

Wareki.format('2019-05-01');                      // '令和元年5月1日'
Wareki.parse('R1.5.1');                           // '2019-05-01'
Holidays.nameOf('2026-01-01');                    // '元日'
BusinessCalendar.STANDARD.addBusinessDays('2026-12-25', 3);   // '2026-12-30'
Kana.toHankaku('ＡＢＣ　ガ');                      // 'ABC ｶﾞ'
Zengin.accountName('株式会社ユウチヨシヨウジ');     // 'ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ'
CheckDigits.isValidMyNumber('123456789018');      // true
PhoneNumbers.formatPhone('0312345678');           // '03-1234-5678'
Tax.taxOfNet(1000n, 10, 'DOWN');                  // 100n（金額は bigint）
KanjiNumbers.receiptAmount(12345n);               // '金壱万弐千参百四拾五円也'
IncomeTax.incomeTax(5_000_000n);                  // 572500n
Period.end('2026-12-09', 2, 'WEEK');              // '2026-12-23'（民法の期間計算）
Copayment.copay(10_000n, 30);                     // 3000n（窓口負担）
Loan.annuityPayment(30_000_000n, 150, 420);       // 91855n（元利均等の毎月の返済額）
const bytes = ZenginTransferFile.write(header, transfers);   // 全銀の総合振込ファイル（Uint8Array）
```

### 日付の渡し方（重要）

JavaScript の `Date` は時刻とタイムゾーンを持つため、「同じ日付なのに実行する場所で 1 日ずれる」事故が起きます。
そこで日付モジュールは **`Date` を受け取らず、年月日だけで計算します**。

| 渡し方 | 例 |
|---|---|
| `'YYYY-MM-DD'` の文字列 | `'2026-12-09'`（月日は 2 桁、年は 4 桁。それ以外は `INVALID`） |
| `{ year, month, day }` | `{ year: 2026, month: 12, day: 9 }`（月は 1〜12） |

- 返る日付は、すべて `'YYYY-MM-DD'` の文字列です（文字列の大小比較がそのまま日付の前後になります）。
- `Date` から変換するときは `fromJsDate(date)`（実行環境のローカルの年月日。`fromJsDate(date, true)` なら UTC の年月日）を使います。時刻は捨てられます。
- 内部では年月日を「1970-01-01 からの通算日数」の整数にして計算します。`Date` を使わないので、`TZ` をどう変えても結果は同じです（テストで `TZ=Pacific/Auckland` などでも確認済み）。
- 扱える年は 1〜9999（和暦は 1873-01-01 から、祝日は 1955〜2099 年）。

### 日付（`dates`）

| 名前 | 説明 |
|---|---|
| `Wareki.eraOf(date)` / `eraYear(date)` | 元号（`Era`）と和暦の年 |
| `Wareki.toDate(era, 年, 月, 日)` | 和暦 → `'YYYY-MM-DD'`（元号の期間外は `INVALID`） |
| `Wareki.format(date, style?)` | `style` は `'KANJI'`（既定）・`'KANJI_NUM'`・`'ALPHA'`・`'ALPHA_PAD'` |
| `Wareki.parse(text)` | `令和元年5月1日`・`R1.5.1`・全角・空白入りも読む |
| `MEIJI` `TAISHO` `SHOWA` `HEISEI` `REIWA` / `ERAS` | 元号（`kanji`・`letter`・`start`・`code`） |
| `Holidays.nameOf(date)` / `isHoliday(date)` | 祝日・休日（1955〜2099 年。範囲外は `RANGE`） |
| `BusinessCalendar` | `STANDARD`・`GOVERNMENT`・`BANK`・`of(flags)`・`withClosedDays([...])`、`isBusinessDay`・`addBusinessDays`・`adjust`・`countBusinessDays`・`paymentDate`・`nthBusinessDayOfMonth`・`firstBusinessDayOfMonth`・`lastBusinessDayOfMonth` |
| `Adjust` / `adjustOfCode(n)` | 寄せ方 `'NONE'`・`'FOLLOWING'`・`'PRECEDING'`・`'MODIFIED_FOLLOWING'`・`'MODIFIED_PRECEDING'`（`adjust`・`paymentDate` には 0〜4 の番号も渡せる） |
| `Ages.age(birth, on)` / `schoolEntryYear(birth)` | 満年齢（年齢計算ニ関スル法律）・小学校の入学年 |

### 文字（`text`）

| 名前 | 説明 |
|---|---|
| `Kana.toHankaku(s, flags?)` / `toZenkaku(s, flags?)` | 全角⇔半角。`flags` は `Kana.ALNUM`・`SYMBOL`・`SPACE`・`KANA` の足し合わせ（既定 `Kana.ALL`） |
| `Kana.hiraganaToKatakana(s)` / `katakanaToHiragana(s)` | ひらがな⇔カタカナ |
| `Zengin.toZengin(s, ext?)` / `toZenginBytes(s, ext?)` | 全銀フォーマット用の半角カナ（`Uint8Array` は JIS X 0201 のバイト列） |
| `Zengin.accountName(s, ext?)` | 口座名義（株式会社 → `ｶ)` など） |
| `Zengin.abbreviations()` / `findAbbreviation(name)` | 略語表（64 件） |
| `Cp932.isCp932(s)` / `isCp932Char(codePoint)` / `findNonCp932(s)` / `toCp932Safe(s)` | CP932 で表せない文字の検出・化けやすい 7 文字の置き換え |

### 番号（`number`）

| 名前 | 説明 |
|---|---|
| `CheckDigits.isValidMyNumber` `isValidCorporateNumber` `isValidInvoiceNumber` `isValidGtin` `isValidLuhn` | 形式の検査（不正・`null` は `false`） |
| `CheckDigits.myNumberCheckDigit` `corporateNumberCheckDigit` `gtinCheckDigit` `luhnCheckDigit` | 検査用数字の計算（不正な入力は `HikariKitNumberError`） |
| `CheckDigits.normalize(s)` | 全角英数を半角に、空白・ハイフン類を除く |
| `PhoneNumbers.formatPhone(s)` / `isValidPhone(s)` / `formatPostalCode(s)` | 電話番号・郵便番号の整形（市外局番は総務省の番号指定状況による） |
| `PublicCodes.prefectureName` `localGovernmentCodeCheckDigit` `isValidLocalGovernmentCode` `schoolCodeCheckDigit` `isValidSchoolCode(code, lenient?)` `insurerNumberCheckDigit` `isValidInsurerNumber` | 都道府県・地方公共団体・学校・保険者のコード |

### 金額の渡し方（重要）

JavaScript の `number` は 2^53（約 9,007 兆）を超える整数を正確に持てず、税率を掛けた途中の値は 2^53 を超えます。
そこで金額・税額は **`bigint` で受け渡し**、結果も `bigint` で返します（`number` を渡すと型エラー。JavaScript から渡してもエラー）。
内部の計算もすべて `bigint` で、浮動小数点は使いません。

- 金額は `1000n` のように `n` を付けるか、`BigInt('1000')` で作ります。結果は `String(x)` や `x.toString()` で文字列にできます（`JSON.stringify` は `bigint` を扱えないので、文字列にしてから）。
- 税率・年数・事業区分・端数処理の番号など、金額でない小さな整数は `number` です。
- 全銀ファイルの振込金額は、ファイルの項目をそのまま持つため数字だけの文字列です（`'100000'`）。

### 金額（`money`）

| 名前 | 説明 |
|---|---|
| `Tax.round(分子, 分母, mode)` | 端数処理して整数に（分母が 0 以下は `INVALID`）。`mode` は `'DOWN'`・`'HALF_UP'`・`'UP'`・`'HALF_EVEN'`（`roundingOfCode(0〜3)` で番号から） |
| `Tax.taxOfNet` / `grossOfNet` / `taxInGross` / `netOfGross` `(金額, 税率%, mode)` | 外税・内税。金額は絶対値 1,000 兆円未満（外は `RANGE`）、税率は 0〜100 |
| `Tax.invoice(lines, inclusive, mode)` | インボイス。税率ごとに合計して 1 回だけ端数処理。`lines` は `{ rate, amount }` の配列、結果は税率の大きい順の `{ rate, net, tax, gross }` |
| `KanjiNumbers.toKanji` / `toDaiji` / `receiptAmount` / `withCommas` | 漢数字・大字（壱弐参拾）・領収書の金額欄（金…円也）・3 桁区切り。0 以上 1 京未満（外は `RANGE`） |

### ファイル形式（`file`）

| 名前 | 説明 |
|---|---|
| `ZenginTransferFile.write(header, transfers, newline?)` | 全銀協規定形式の総合振込・給与振込・賞与振込ファイルを `Uint8Array` で作る。`header`・`transfers` の各項目は省略可（既定値あり）。`newline` は `'CRLF'`（既定）・`'LF'`・`'NONE'`。名前は全銀カナに自動変換し、桁を超えたら切り詰めずエラー |
| `ZenginTransferFile.read(bytes)` | ファイルを読む（改行は CRLF・LF・なし。末尾の EOF は無視）。結果は `{ header, transfers }`。トレーラーの件数・合計が合わなければエラー |
| `ZenginTransferFile.newHeader(init?)` / `newTransfer(init?)` | 既定値の入ったヘッダー・データを作る |

### 税金（`tax`）

| 名前 | 説明 |
|---|---|
| `IncomeTax.incomeTax` / `reconstructionTax` / `withholdingOnRemuneration` | 所得税（速算表）・復興特別所得税・報酬の源泉徴収（0 以上 1,000 兆円未満の金額。外は `RANGE`） |
| `RetirementIncome.serviceYears(入社日, 退職日)` / `deduction` / `taxableIncome` / `withholding` / `withholdingWithoutDeclaration` | 退職所得。区分は `'NORMAL'`・`'SPECIFIED_OFFICER'`・`'SHORT_TERM'`（`retirementKindOfCode(0〜2)`） |
| `GiftTax.giftTax(一般, 特例)` | 贈与税（暦年課税・100 円未満切り捨て） |
| `LateTax.lateTax(本税, 法定納期限, 納期限, 完納日)` / `rate(年, second)` | 延滞税。割合のデータは 2027 年分まで（それより後の日が含まれると `RANGE`）。日付は日付モジュールと同じ渡し方 |
| `StampTax.stampTax(種類, 金額 または null, 作成日)` | 印紙税（第 1・2・17 号）。種類は `'NO1'`・`'NO1_REAL_ESTATE_TRANSFER'`・`'NO2'`・`'NO2_CONSTRUCTION'`・`'NO17_SALES'`・`'NO17_OTHER'` |
| `SimplifiedTax.deemedPurchaseRate(区分)` | 簡易課税のみなし仕入率（%） |

### 法律（`law`）

金額は `bigint`、利率は 0.01% 単位の整数（300 = 年 3%）、日付は日付モジュールと同じ渡し方です。

| 名前 | 説明 |
|---|---|
| `Period.end(起算日, n, unit, includeFirst?, rule?)` | 期間の満了日（民法 138〜143 条）。`unit` は `'DAY'`・`'WEEK'`・`'MONTH'`・`'YEAR'`、`rule` は `'NONE'`（既定）・`'CIVIL'`・`'ADMINISTRATIVE'`（末日が休日なら翌日） |
| `Period.deadlineBefore(日, n)` | 「n 日前までに」の最終日 |
| `Interest.legalRate(日, 商行為か)` | 法定利率（令和 11 年 4 月 1 日以後は `RANGE`）。`Interest.interest(元本, 利率, 開始, 終了, うるう年を実日数で)` 日割り利息・`maxInterestRate` / `maxDelayRate` 利息制限法の上限 |
| `Inheritance.legalShares` / `reservedShares(配偶者, 子, 直系尊属の人数, 兄弟姉妹)` | 法定相続分・遺留分（`Fraction` の分数）。子・兄弟姉妹は `descendantAlive()`・`descendantPredeceased(...)`・`siblingAlive(全血か)`・`siblingPredeceased(全血か, 甥姪の数)` で作る |
| `Deadlines.coolingOffDeadline(日, 種類)` / `subcontractPaymentDeadline(日)` | クーリング・オフの最終日・取適法の支払期日（60 日） |
| `CourtFee.baseFee` / `suitFee(訴額, 'OLD'・'NEW_PAPER'・'NEW_ELECTRONIC', 被告数)` / `paymentOrderFee(訴額, 電子か)` | 訴え提起・支払督促の手数料 |
| `Fraction` | 既約分数（`bigint`）。`add`・`multiply`・`divide`・`toString()`（`'1/4'`） |

### 医療（`medical`）

| 名前 | 説明 |
|---|---|
| `Copayment.ratio(生年月日, 日, income)` | 自己負担割合（%）。`income` は `'GENERAL'`・`'CERTAIN'`・`'ACTIVE'`（`incomeOfCode(0〜2)`） |
| `Copayment.copay(医療費, 割合)` | 窓口負担（5 円未満切り捨て・以上は 10 円に切り上げ） |
| `HighCostMedical.limit(診療月, tier, 総医療費, 多数回)` / `outpatientLimit` / `annualLimit` | 高額療養費の限度額（令和 9 年 8 月以後は `RANGE`）。`tier` は `'UNDER70_A'`〜`'OVER70_LOW1'`（`tierOfCode(番号)`）。「無し」は `-1n` |
| `MedicalCodes.facilityCheckDigit` / `isValidFacilityCode` / `isValidFacilityCode10` / `isValidPublicExpenseNumber` / `isValidRecipientNumber` | 医療機関コード・公費負担者番号・受給者番号の検証 |

### 金融（`finance`）

| 名前 | 説明 |
|---|---|
| `DailyInterest.interest(元本, 利率, 開始, 終了, 両端入れか, うるう年を実日数で)` | 日割り利息（1 円未満切り捨て） |
| `DepositTax.nationalTax` / `localTax` / `net` | 預貯金利子の所得税等 15.315%・住民税 5%・手取り |
| `Loan.equalPrincipal(借入額, 利率, 回数, 端数を初回に)` / `Loan.annuity(借入額, 利率, 回数, 返済額?)` / `Loan.annuityPayment` | 返済予定表（`{ number, payment, principal, interest, balance }` の配列）・元利均等の毎月の返済額 |

### 名寄せ（`nayose`）

ゆれをそろえる正規化です（名寄せ・突合・入金消込の土台）。`String.prototype.normalize` は使わず、埋め込みの表で処理します。文字はコードポイント単位（𠮷 も 1 文字）。手順は `docs/nayose.md`。

| 名前 | 説明 |
|---|---|
| `Nayose.normalizeText(s, flags)` | 汎用のそろえ。`flags` は `Nayose.WIDTH`(1)・`COMPAT`(2)・`KANJI`(4)・`SPACE`(8)・`CASE`(16)・`HYPHEN`(32)・`SYMBOL`(64)・`KANA_LOOSE`(128) の足し合わせ（`STANDARD`=63・`LOOSE`=255） |
| `Nayose.normalizeCompany(s, flags, corpMode)` | 会社・法人名。`corpMode` は `CORP_KEEP`(0)・`CORP_REMOVE`(1)・`CORP_UNIFY`(2) |
| `Nayose.companyParts(s)` | 法人格の `{ type, position, body }`（`position` は 0 なし・1 前・2 後） |
| `Nayose.normalizePerson(s, flags)` / `normalizeKana(s, flags)` / `normalizeAddress(s, flags)` | 氏名・読みのカナ・住所 |
| `Nayose.standardKanji(s)` | 旧字体・異体字を標準の字に置き換えるだけ |
| `HikariKitNayoseError` | `flags`（0〜255）・`corpMode`（0〜2）が範囲外のとき |

```ts
import { Nayose } from 'hikarikit/nayose';
Nayose.normalizeCompany('ｶ)ｻﾝﾌﾟﾙ', Nayose.STANDARD, Nayose.CORP_UNIFY);   // '株式会社サンプル'
Nayose.normalizeAddress('東京都千代田区丸の内一丁目二番三号', 0);          // '東京都千代田区丸ノ内1-2-3'
```

### エラー

Java の例外の種類が分かるようにしてあります。

| 例外 | 分かること |
|---|---|
| `HikariKitDateError` | `kind` が `'RANGE'`（対応範囲外）・`'INVALID'`（存在しない日付・期間外・不正な引数）・`'PARSE'`（読めない文字列） |
| `HikariKitTextError` | `index` に、変換できなかった文字の位置（コードポイント単位・0 始まり） |
| `HikariKitNumberError` | 桁数違い・数字以外・整形できない番号 |
| `HikariKitMoneyError` | `kind` が `'RANGE'`（金額・桁数が範囲外）・`'INVALID'`（税率・端数処理・割る数・`bigint` でない金額） |
| `HikariKitFileError` | `record`（何レコード目か。1 始まり）と `field`（`'receiver_name'` など）で不正な場所が分かる |
| `HikariKitLawError` / `HikariKitMedicalError` / `HikariKitFinanceError` | `kind` が `'RANGE'`（法定利率・高額療養費の表がない時期）・`'INVALID'`（引数・日付の不正） |
| `HikariKitNayoseError` | `flags`（0〜255）・`corpMode`（0〜2）が範囲外 |
| `HikariKitTaxError` | `kind` が `'RANGE'`（金額・年数・割合のデータがない年）・`'INVALID'`（日付の前後・事業区分・種類） |

```ts
try { Wareki.parse('平成31年5月1日'); } catch (e) {
  if (e instanceof HikariKitDateError && e.kind === 'INVALID') { /* 元号の期間外 */ }
}
```

## ビルドとテスト

```sh
cd ts
./build.sh
```

`build.sh` は、`typescript`（開発依存）を `npm install` で取得 → `tsc` で `dist/esm`（ESM）・`dist/cjs`（CommonJS）・各 `.d.ts`（型定義）を出力 → テストをコンパイルして Node 標準の `node:test` で実行、の順に進みます。

- 正解表は `tests/vectors/` から全件照合します（場所は環境変数 `HIKARIKIT_VECTORS`。無ければ `../tests/vectors`）。
- テストは `hikarikit/dates` などの名前で読み込むので、ビルドした `dist/esm` を実際に使って確かめます。
- 最後に `test/smoke.mjs`（ESM の `import`）と `test/smoke.cjs`（CommonJS の `require`）で、両方の形式で読み込めることを確かめます。
- `tsconfig.json` が ESM と型定義、`tsconfig.cjs.json` が CommonJS、`tsconfig.test.json` がテストの設定です。

`node_modules/`・`dist/` は生成物なのでコミットしません。

### 入金消込（`shokomi`）

銀行の入金データ（全銀協規定形式の振込入金通知・入出金取引明細）を読み、請求に消し込みます。手順・列・spec は `docs/shokomi.md`。

```ts
import { BankFile, Match, Payer } from 'hikarikit/shokomi';

const deposits = BankFile.readDepositNotice(bytes).filter((r) => r[BankFile.COL_KIND] === 'IN');
const key = Payer.normalize('ｶ)ｻﾝﾌﾟﾙｼﾖｳｼﾞ', Payer.ALL);            // 依頼人名 → キー
const result = Match.apply(deposits, invoices, 'fee=110,550');    // 請求は [請求番号, 取引先のキー, 請求額, 期日]
```

ルートの `hikarikit` からは、突合の `Match` とぶつからないよう `ShokomiMatch` の名前で公開します（`BankFile`・`Payer`・`HikariKitShokomiError` はそのまま）。
銀行ファイルの不正は `HikariKitFileError`（`record`・`field`）、spec・flags・profile の不正は `HikariKitShokomiError`。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `src/tsugo/`・`src/shokomi/`・`src/doitsu/` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `Score.pair(a, b, spec)`・`Cluster.group(rows, spec)`・`Cluster.pairs(rows, spec)`（`src/doitsu/`。例外 `HikariKitDoitsuError`）。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。

## 日付の拡充・旧暦（`dates_calc`・`dates_text`・`dates_calendar`・`koyomi`）

日付の計算・読み書き・会社のカレンダー・旧暦の 4 モジュール（82 関数）は `src/dates_calc/`・`src/dates_text/`・`src/dates_calendar/`・`src/koyomi/` にあります（仕様は `docs/dates-ext.md`・`docs/koyomi.md`、Python 版と同じ仕様・同じ正解表）。
日付は `'YYYY-MM-DD'` か `{ year, month, day }` で渡し、結果は `'YYYY-MM-DD'`（`Date` は使わない）。内部では 0001-01-01 を 1 とする通日の整数で計算します（範囲 0001-01-01〜9999-12-31。外は `RANGE`）。
`dates_calendar` と `koyomi` は `dates_calc` だけに依存します。エラーはすべて `HikariKitDateError`（`kind` が `RANGE`・`INVALID`・`PARSE`）で、カレンダーの定義の誤りは場所つきの `HikariKitCalendarError`（`where`）です。

```ts
import { DateCalc } from 'hikarikit/dates_calc';
import { DateText } from 'hikarikit/dates_text';
import { CompanyCalendar, HolidayList } from 'hikarikit/dates_calendar';
import { Koyomi } from 'hikarikit/koyomi';

DateCalc.addMonths('2026-01-31', 1);                                  // '2026-02-28'（END_OVERFLOW なら '2026-03-03'）
DateCalc.fiscalYear('2027-03-31');                                    // 2026（4 月始まり）
DateText.parseDate('令和8年1月5日（月）');                              // '2026-01-05'
DateText.formatDate('2026-12-10', 'ggge年m月d日(aaa)');                  // '令和8年12月10日(木)'
CompanyCalendar.addBusinessDays('2026-12-25', 3, 'base=std');         // '2026-12-30'
CompanyCalendar.closedReason('2026-12-12', 'base=std');               // '土曜'（営業日なら null）
HolidayList.nextHoliday('2026-12-09');                                // ['2027-01-01', '元日']
Koyomi.lunarDate('2026-12-10');                                       // [2026, 11, 0, 2]（年・月・閏・日）
Koyomi.rokuyo('2026-12-10');                                          // '赤口'
```

| モジュール | 公開する名前 |
|---|---|
| `dates_calc`（53 関数） | `DateCalc.weekday`・`weekdayName`・`isWeekend`・`nextWeekday`・`prevWeekday`・`nthWeekday`・`addDays`・`addWeeks`・`addMonths`・`addYears`・`addYmd`・`diffDays`・`diffWeeks`・`diffMonths`・`diffYears`・`diffYmd`・`firstOfMonth`・`endOfMonth`・`daysInMonth`・`isLeapYear`・`dayOfYear`・`addYearMonth`・`diffYearMonth`・`listYearMonths`・`weekStart`・`weekEnd`・`isoWeek`・`isoWeekYear`・`weekOfMonth`・`fiscalYear`・`fiscalYearStart`・`fiscalYearEnd`・`fiscalQuarter`・`quarterStart`・`quarterEnd`・`fiscalHalf`・`overlaps`・`overlapDays`・`listDays`・`isValidDate`・`eraOf`・`eraYear`・`eras`・`toSeireki`・`yearFromCode`・`fromCode`・`toCode`・`codeToYmd`・`ymdToCode`・`formatWithRule`・`etoOfYear`・`etoOfDay`・`schoolGrade` |
| `dates_text`（5 関数） | `DateText.parseDate`・`formatDate`・`formatRange`・`parseYearMonth`・`formatYearMonth` |
| `dates_calendar`（18 関数） | `CompanyCalendar.normalize`・`isBusinessDay`・`closedReason`・`nextBusinessDay`・`prevBusinessDay`・`addBusinessDays`・`adjust`・`countBusinessDays`・`listBusinessDays`・`listClosedDays`・`businessDaysInMonth`・`nthBusinessDay`・`lastBusinessDay`・`addBusinessMinutes`・`businessMinutesBetween`、`HolidayList.listYear`・`listRange`・`nextHoliday`、例外 `HikariKitCalendarError` |
| `koyomi`（6 関数） | `Koyomi.lunarDate`・`rokuyo`・`lunarMonthName`・`solarTerm`・`solarTermsOfYear`・`zassetsuOfYear` |

- 一覧を返す関数（`listDays`・`listYearMonths`・`listBusinessDays`・表の `listClosedDays` など）は 3,700 個を超えると `RANGE`。
- 旧暦の表（`src/koyomi/tables.ts`）は `python3 tools/embed_koyomi.py --lang ts` が `tests/vectors/koyomi_table_*.tsv` から作ります（手で直さない。`--check` で最新か確かめられます）。実行時は表を引くだけで、天文の計算はしません。
- 実行役（`runner/`）は新しい 76 関数も呼べます（存在しない日付 `2100-02-29` などは `!INVALID`）。

## 業務ロジックの拡充（グループ B: 統計・集計・階層・帳票・公務員の給与と手当・社会保険・在庫・決済・通販・予約）

```ts
import { Stats } from 'hikarikit/stats';          // サブパスでクラスを直接読む（'hikarikit' の本体からは stats.Stats のように名前空間で読む）
Stats.mean(['2', '4', '4', '4', '5', '5', '7', '9'], 2, 1);   // '5.00'
import { Salary } from 'hikarikit/koumuin_kyuyo';
Salary.nanawari(427000n);                          // 298900n（金額は bigint）
```

- 整数の計算はすべて `bigint`（途中の値が 64 ビットを超えても、答えが入れば返す）。引数は `int`・`enum` が `number`、`long`（金額）が `bigint`、日付は `'YYYY-MM-DD'` の文字列、表は `string[][]`。
- エラーは `HikariKitError`（`kind` が `RANGE`・`INVALID`・`PARSE`・`PROTOCOL`、`where` が場所。`code` が `!INVALID@spec` の書き方）。日付の部品のエラー（`HikariKitDateError`）は種類を変えずに通します。
- 共通の部品は `hikarikit/bizcore`（内部用。端数処理・`muldiv`・小数・spec・表）。俸給表・共済の等級表（`koumuin_kyuyo`・`kyousai`）・社会保険の料率表（`shaho`）は `tools/embed_koumuin_tables.py`・`tools/embed_shaho_tables.py --lang ts` が作ります（手で直さない。`--check` で最新か確かめられます）。

| モジュール | 公開する名前 |
|---|---|
| `stats`（17 関数） | `Stats.count`・`sum`・`min`・`max`・`range`・`mean`・`median`・`mode`・`modes`・`quantile`・`iqr`・`variance`・`stddev`・`covariance`・`weightedMean`・`sqrt`・`round` |
| `ranking`（8 関数） | `Rank.rank`・`rankTable`・`topN`・`percentRank`・`deviationScore`、`Abc.classify`・`summary`・`paretoCount` |
| `aggregate`（9 関数） | `Period.periodOf`・`listPeriods`・`byPeriod`、`Age.ageBand`・`byAgeBand`、`Histogram.bins`・`classOf`、`Cross.crosstab`、`Group.groupBy` |
| `ratio`（11 関数） | `Rate.percent`・`share`・`shareFit`・`growth`・`achievement`・`contribution`・`seriesChange`、`Series.movingAverage`・`cumulative`・`cumulativeShare`・`index` |
| `tree`（18 関数） | `Tree.check`・`hasCycle`・`cycleMembers`・`roots`・`orphans`・`children`・`descendants`・`ancestors`・`path`・`depth`・`isLeaf`・`leaves`・`subtreeSize`・`isDescendant`・`lowestCommonAncestor`・`wouldCycle`・`dfsOrder`・`rollup` |
| `bom`（9 関数） | `Bom.explode`・`explodeTree`・`whereUsed`・`hasCycle`・`cycleMembers`・`roots`・`leaves`・`lowLevelCodes`・`costRollup` |
| `hiercode`（11 関数） | `HierCode.validate`・`level`・`segments`・`join`・`parent`・`ancestors`・`isAncestor`・`sort`・`toTable`・`fromTable`・`nextSibling` |
| `report`（10 関数） | `Break.insertTotals`・`breakLevels`・`runningTotal`、`Page.breaks`・`numbers`・`carry`、`Format.blankRepeats`・`displayWidth`・`fit`・`amount` |
| `koumuin_kyuyo`（21 関数） | `Salary.lookup`・`stepRange`・`gridLookup`・`reininBase`・`reininMonthly`・`raiseSteps`・`raiseApply`・`raiseProrated`・`absenceGrade`・`initialStep`・`initialSalary`・`promoteStep`・`nanawari`・`nanawariStart`・`teinenAge`・`hourlyRate`・`overtimePay`・`specialPay`・`absenceDeduction`・`leavePay`・`retroDiff` |
| `koumuin_teate`（22 関数） | `Fuyo.amount`・`childClass`、`Juukyo.amount`、`Tsukin.car`・`transit`、`Chiiki.rate`・`amount`、`Kouiki.amount`、`Tanshin.amount`、`Kanrei.amount`、`Kyoshoku.rate`・`amount`、`Tokushu.amount`・`total`・`continuousAdd`、`Hekichi.grade`・`amount`、`Jieikan.kouku`・`norikumi`・`rateAllowance`・`eigai`・`cap` |
| `kimatsu_kinben`（12 関数） | `Date.kijunbi`・`shikyubi`、`Period.eligible`・`days`、`Ratio.kimatsu`・`kinbenPeriod`・`shokumuPct`・`kanriPct`、`Base.amount`、`Amount.kimatsu`・`kinben`、`Rate.lookup` |
| `kyousai`（11 関数） | `Grade.short`・`pension`、`Bonus.standard`、`Premium.amount`・`monthly`・`bonus`、`Rate.preset`、`Deduct.sequence`・`net`、`Teiji.decide`、`Kaigo.applicable` |
| `taishoku_teate`（20 関数） | `Service.months`・`years`、`Rate.lookup`、`Basic.amount`・`minGuarantee`、`Chosei.groupGyosei1`・`groupShitei`・`monthAmount`・`amount`、`Early.salary`、`Jakunen.coef`・`rate`・`amount`・`limits`、`Ninki.days`・`amount`、`Shoubou.serviceMonths`・`hoshokin`、`Choshu.months`・`amount` |
| `tokubetsushoku`（11 関数） | `Kimatsu.amount`、`Expense.benshou`、`Reduction.apply`、`Term.endDate`、`Election.noticeLatest`・`deadline`、`Kaikei.hourly`・`eligible`、`Senkyo.kijun`、`Dan.kijun`・`pay` |
| `shaho`（37 関数） | `Grade.of`・`standard`・`amount`・`bounds`・`diff`・`toNenkin`、`Rate.kenpo`・`kaigo`・`shien`・`nenkin`・`kyoshutsu`・`koyo`、`Premium.split`・`kenpo`・`nenkin`・`kyoshutsu`・`koyo`・`kenpoBonus`・`nenkinBonus`、`Bonus.standard`、`Tax.monthly`・`monthlyOtsu`・`daily`・`dailyOtsu`・`dailyHei`・`bonus`・`denshi`・`dependents`、`Jumin.schedule`、`Wage.hourly`・`hoursRound`・`premiumRate`・`premiumPay`、`AvgWage.period`・`calc`、`Leave.annualDays`・`mustTake` |
| `zaiko`（26 関数） | `Cost.endingQty`・`endingValue`・`cogs`・`issueCosts`・`unitPrice`、`Allocate.lotOrder`・`available`・`allocate`・`shortage`、`Shelf.limitDate`・`withinLimit`・`stage`・`displayYm`・`ymEndDate`、`Unit.toBara`・`fromBara`・`orderCases`、`Reorder.stddev`・`safetyStock`・`reorderPoint`・`eoq`・`replenish`、`Flow.daily`・`turnoverRate`・`turnoverDays`・`countVariance` |
| `kessai`（27 関数） | `Card.brand`・`ranges`・`checkNumber`・`expiryCheck`・`expiryLastDay`・`isExpired`・`cvcLength`・`cvcValid`・`mask`、`Fee.fee`・`net`・`grossForNet`・`byTable`、`Install.annualRate`・`equalPayments`・`annualRateEqual`・`feeFromRate`・`roundRate`・`feePer100`・`revolvingRate`・`revolvingTable`、`Refund.allocate`・`partial`、`Settle.closeDate`・`payDate`・`payDateBd`・`cutoffDate` |
| `tsuhan`（27 関数） | `Ship.regionOf`・`fee`・`leadDays`・`freeFee`・`codFee`・`deliveryDate`・`slotsAvailable`、`Point.earn`・`earnLines`・`expiry`・`useOrder`・`balance`、`Coupon.discount`・`applyAll`・`targetAmount`、`Discount.bulk`・`setDiscount`・`allocate`、`Return.deadline`・`isAllowed`、`Subscribe.nextDate`・`amount`・`total`・`missingItems`、`Order.number`・`parseSeq`・`nextSeq` |
| `yoyaku`（23 関数） | `Slot.list`・`remaining`・`availability`・`conflicts`・`findRun`・`recurrence`・`waitlistPromote`、`Cancel.deadline`・`isOpen`・`tierRate`・`fee`、`Fee.blocks`・`extension`・`timed`・`byAge`、`Stay.nights`・`isEve`・`nightPrices`、`Tax.base`・`checkRules`・`lodging`・`lodgingStay`・`bath` |
| `compound`（8 関数。複利・積立。利率は 0.001% 単位の整数。金額は bigint） | `Interest.total`・`effectiveRate`・`presentValue`、`Deposit.summary`・`table`、`Saving.futureValue`・`requiredPayment`・`table`（理論の計算は bigint で正確に求め、浮動小数点は使わない） |

## 業務ロジックの拡充（グループ A: 時刻・勤怠・締め支払い・文字コード・文字の検査・固定長・CSV・数の書き方・按分・金種・10 進形式・単位・データ移行・コード変換・照合・差分・入力の検査・地方税・国保・福祉・行政手続・収納）

```ts
import { Clock } from 'hikarikit/time';
import { Terms } from 'hikarikit/dates_terms';
import { Split } from 'hikarikit/allocate';
Clock.parse('午後3時30分');                                 // '15:30'
Terms.paymentDate('2026-12-11', '20日締め翌月10日払い', 'weekly=sat,sun', 1);   // 休みなら翌営業日へ
Split.byRatio(1000n, [1n, 1n, 1n], 0);                       // [334n, 333n, 333n]
// 'hikarikit' の本体からは名前空間で読む: import { time, allocate } from 'hikarikit'; time.Clock.parse(…)
```

- 引数は `int`・`enum` が `number`、`long`（金額・位置）が `bigint`、日付は `'YYYY-MM-DD'` の文字列（`Date` は使いません）、バイト列は `Uint8Array`、表は `string[][]`、一覧は配列。戻り値も同じ形です。
- エラーは bizcore の `HikariKitError`（`kind` が `RANGE`・`INVALID`・`PARSE`・`PROTOCOL`、`where` が場所）。日付の部品のエラー（`HikariKitDateError`）は種類を変えずに通します。
- 文字の数え方・位置は Unicode のコードポイント（サロゲートの組は 1 文字）。文字コードの変換（UTF-8・UTF-16・CP932・EBCDIC・利用者の表）は埋め込んだ表だけで行い、`TextEncoder` や OS の機能は使いません。CP932・EBCDIC の表（`src/encoding/tables.ts`）は `python3 tools/embed_encoding.py` が作ります（手で直さない。`--check` で最新か確かめられます。EBCDIC の表は ICU のデータ・Unicode License v3 で、権利表示は表のファイルの先頭と `LICENSE-THIRD-PARTY.md` にあります）。
- SHA-256（`reconcile_totals`）も自前の実装です（`node:crypto` に頼りません）。

| モジュール | 公開する名前 |
|---|---|
| `time`（16 関数） | `Clock.parse`・`format`・`toMinutes`・`fromMinutes`・`diffMinutes`・`addMinutes`・`overlapMinutes`、`Duration.parse`・`format`・`toDecimal`・`fromDecimal`・`hmsToSeconds`・`secondsToHms`・`roundMinutes`、`DateTime.addMinutes`・`diffMinutes` |
| `dates_terms`（18 関数） | `Terms.parse`・`format`・`closingDate`・`closingPeriod`・`closingDates`・`fiscalMonth`・`fiscalMonthRange`・`paymentDate`・`paymentDates`・`billDueDate`、`Contract.contractEnd`・`warrantyEnd`・`renewalEnd`・`currentTerm`・`noticeDeadline`、`Prorate.prorate`・`prorateBusiness`、`Recur.recurNext` |
| `kintai`（14 関数） | `Work.netMinutes`・`nightMinutes`・`splitDay`・`roundClock`・`breakRequired`・`breakCheck`、`Limit.check36`・`variableFrame`、`Pay.hourlyWage`・`premiumRate`・`premiumPay`、`Leave.days`・`grantDate`・`eligible` |
| `encoding`（18 関数） | `Convert.applyReplaceTable`、`Utf8.encode`・`decode`・`isValid`、`Utf16.encode`・`decode`、`Bom.detect`・`strip`、`Cp932.encode`・`findUnconvertible`・`decode`、`Ebcdic.encode`・`decode`・`findUnconvertible`・`isValid`、`Custom.checkTable`・`encode`・`decode` |
| `text_check`（22 関数） | `Kind.isZenkakuKana`・`isHankakuKana`・`isHiragana`・`isAlnum`・`isDigits`・`findPlatformDependent`・`jisLevel`・`isJisX0208`・`findNonbmp`・`countNonbmp`・`findControl`・`isPostalCode`・`formatPostalCode`・`isEmail`・`isKanaName`、`Clean.trim`・`squeezeSpaces`・`normalizeNewline`・`hasBom`・`stripBom`・`addBom`・`removeControl` |
| `fixed`（11 関数） | `Width.byteLength`・`fits`・`truncate`、`Pad.ljust`・`rjust`・`zeroPad`、`FixedRecord.recordLength`・`split`・`splitHex`・`joinHex`・`join`（`Record` は TypeScript の組み込みの型と紛れるので `FixedRecord`） |
| `csv`（16 関数） | `Line.quoteField`・`neutralizeFormula`・`parseRecord`・`formatRecord`、`Sheet.parse`・`format`・`detectDelimiter`・`recordCount`・`columnCounts`・`checkColumns`・`getCell`、`Cell.columnToNumber`・`numberToColumn`・`parseRef`・`formatRef`・`parseRange` |
| `numtext`（10 関数） | `Parse.amount`・`fixed`、`Kanji.parse`・`toPositional`、`Format.fixed`・`negative`・`manOku`・`toUnit`・`fromUnit`、`Fixed.rescale` |
| `allocate`（13 関数） | `Split.byRatio`・`equal`・`discount`・`taxToLines`（内部用に `discountShares`）、`Price.lineTotal`・`applyRate`・`discount`・`marginToMarkup`・`markupToMargin`・`priceFromCost`、`Average.weighted`・`moving`・`total` |
| `kinshu`（6 関数） | `Count.calc`・`calcLimited`・`total`・`change`・`payroll`、`Denoms.standard` |
| `decimal_format`（9 関数） | `Packed.encode`・`decode`・`isValid`、`Zoned.encode`・`decode`・`isValid`、`Binary.size`・`encode`・`decode` |
| `units`（11 関数） | `Area.tsuboToSqm`・`sqmToTsubo`・`joToSqm`・`sqmToJo`・`listingJo`、`Length.shakuToCm`・`cmToShaku`、`Mass.kanToKg`・`kgToKan`、`Volume.shoToLiter`・`literToSho` |
| `migrate`（18 関数） | `MigrateValue.isBlank`・`parseBool`・`parseNumber`・`setScale`・`fitDecimal`・`fitInt`・`lengthOf`・`fitText`・`pad`・`substr`・`splitPart`、`MigrateConvert.value`・`kinds`・`apply`・`checkDefs`・`errors`・`applyColumn`・`findOverflow`（`length` は関数の `Function.length` と衝突するので `lengthOf`） |
| `codemap`（12 関数） | `CodeMap.normalizeKey`・`apply`・`applyAll`・`applyColumn`・`check`・`findCycles`・`manyToOne`・`oneToMany`・`invert`・`unmapped`・`unused`・`compose` |
| `reconcile_totals`（12 関数） | `Totals.sha256Hex`・`columnHash`・`columnHashOrdered`・`rowHash`・`tableHash`・`tableHashOrdered`・`columnSum`・`groupTotals`・`controlTotals`・`compareTotals`・`unmatchedRows`・`blockHashes` |
| `delta`（7 関数） | `Diff.diff`・`added`・`deleted`・`changedRows`・`summary`・`changedColumns`・`isSame` |
| `validate`（19 関数） | `ValueCheck.isInteger`・`isDecimal`・`isDate`・`isTime`・`isYearMonth`・`isPostal`・`isEmail`・`isCharset`・`matchesMask`・`compareDecimal`、`RuleCheck.reasons`・`checkValue`・`checkRules`、`TableCheck.check`・`summary`・`findDuplicates`・`checkRef`・`checkRows`・`checkSum` |
| `chihouzei`（16 関数） | `Round.base`・`tax`・`combined`、`Installments.split`、`Resident.forestTax`・`adjustment`・`donationBasic`・`furusatoSpecial`・`levy`、`Kotei.residentialBase`・`newHouse`・`exempt`、`Kei.vehicleTax`、`Delay.rate`・`amount`、`Due.effective` |
| `kokuho`（8 関数） | `Limit.amount`・`apply`、`Reduction.level`、`Child.eligible`、`Assess.category`、`Kouki.limit`、`Kaigo.stage`・`premium` |
| `fukushi`（9 関数） | `Jidou.ageClass`・`amount`・`paymentMonth`、`Fuyou.amount`・`deemedSupport`、`Hoiku.tier`・`fee`・`ageClass`、`Kaigo.limitStatus` |
| `gyousei`（8 関数） | `Disclosure.deadline`、`Appeal.deadline`、`Suffrage.reachDate`・`ageMet`・`residencyDate`・`localRight`、`Docno.next`・`format` |
| `shuunou`（13 関数） | `Cvs.checkDigit`・`build`・`verify`・`parse`、`Payeasy.normalize`、`Elqr.crc`・`info83Split`・`build`・`parse`、`Koufuri.resultName`・`resultCode`・`write`・`read` |

`bizcore`（端数処理・`muldiv`・小数・spec・表・エラー。`hikarikit/bizcore`）と `jichitai`（自治体の 4 モジュールが使う日付・期間・祝日の部品）は内部用で、利用者が直接呼ぶ関数は持ちません。
