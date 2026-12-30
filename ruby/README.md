# JP Hikari Kit（Ruby 版）

日本の業務でよく使う定番の処理を、**標準ライブラリだけ**でまとめた部品集の Ruby 版です。
Java 版を手本に、全言語共通の正解表（`../tests/vectors`）で全件照合しています。

この版に入っているモジュール（ほかのモジュールは順次追加）:

| モジュール | 内容 | 説明書 |
|---|---|---|
| `HikariKit::Dates` | 和暦・祝日・営業日・締め日と支払日・年齢と入学年 | `../説明書_日付モジュール.md` |
| `HikariKit::Text` | 全角半角・ひらがなカタカナ・全銀カナ・口座名義の略語・CP932 の検査 | `../説明書_文字モジュール.md` |
| `HikariKit::Number` | 検査用数字・電話番号・郵便番号・公的コード（地方公共団体・学校・保険者・都道府県） | `../説明書_番号モジュール.md` |
| `HikariKit::Money` | 端数処理・消費税（外税・内税）・インボイスの税率ごとの合計・漢数字と大字・3 桁区切り | `../説明書_金額モジュール.md` |
| `HikariKit::ZenginFile` | 全銀協規定形式の振込ファイル（総合振込・給与振込・賞与振込）の作成と読み込み | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Tax` | 所得税・源泉徴収・退職所得・贈与税・延滞税・印紙税・簡易課税 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Law` | 期間の計算・法定利率と利息・利息制限法・クーリング・オフ・裁判手数料・法定相続分と遺留分 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Medical` | 自己負担割合と窓口負担・高額療養費の限度額・医療機関コードと公費の番号 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Finance` | 日割り利息・預金利息の税・返済予定表（元金均等・元利均等） | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Nayose` | 名寄せの正規化（文字幅・互換文字・旧字体・法人格・カナ・住所） | `../説明書_名寄せモジュール.md` |
| `HikariKit::TimeCalc` | 時刻（00:00〜47:59）・時間・日時の足し引き（::Time と紛れないモジュール名。関数 id は time.*） | `../説明書_時刻モジュール.md` |
| `HikariKit::DatesTerms` | 締め・支払日・手形のサイト・契約の満了と更新・通知の期限・日割り・繰り返しの予定 | `../説明書_締めと期間モジュール.md` |
| `HikariKit::Kintai` | 勤務の分解・深夜・休憩・36 協定・賃金と割増・年次有給休暇 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::CharEncoding` | UTF-8・UTF-16・BOM・CP932・EBCDIC・利用者の変換表（::Encoding と紛れないモジュール名。関数 id は encoding.*） | `../説明書_文字コードモジュール.md` |
| `HikariKit::TextCheck` | 文字の種類の検査（カナ・JIS 水準・機種依存・郵便番号・メール）と文字の整え | `../説明書_文字の検査モジュール.md` |
| `HikariKit::Fixed` | 固定長（CP932 のバイトで数える幅・埋め・レコードの切り出しと組み立て） | `../説明書_固定長モジュール.md` |
| `HikariKit::Csv` | CSV・TSV の読み書き・Excel のセル番地 | `../説明書_CSVモジュール.md` |
| `HikariKit::Numtext` | 数字のゆれを読む・漢数字・固定小数・千円単位・負の金額の書き方 | `../説明書_数の書き方モジュール.md` |
| `HikariKit::Allocate` | 按分・均等割り・値引きの配分・単価・掛け率・加重平均・移動平均 | `../説明書_按分モジュール.md` |
| `HikariKit::Kinshu` | 金種計算・釣り銭・給与の金種表 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::DecimalFormat` | パック 10 進・ゾーン 10 進・バイナリ（COBOL・汎用機のデータ） | `../説明書_10進形式モジュール.md` |
| `HikariKit::Units` | 坪・畳・尺・貫・升の換算（参考値） | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Migrate` | データ移行の値の変換と定義の表による一括変換 | `../説明書_データ移行モジュール.md` |
| `HikariKit::Codemap` | コード変換表の適用・検査・ひっくり返す・つなぐ | `../説明書_データ移行モジュール.md` |
| `HikariKit::ReconcileTotals` | 移行の照合（ハッシュ・合計・コントロールトータル） | `../説明書_データ移行モジュール.md` |
| `HikariKit::Delta` | 前後の表の差分の抽出 | `../説明書_データ移行モジュール.md` |
| `HikariKit::Validate` | 入力の検査（値の形・検査の定義による表の検査・重複・参照・列の間・合計） | `../説明書_入力の検査モジュール.md` |
| `HikariKit::Chihouzei` | 地方税（端数処理・個人住民税・固定資産税・軽自動車税・延滞金・納期限） | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Kokuho` | 国民健康保険税・後期高齢者医療・介護保険料 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Fukushi` | 児童手当・児童扶養手当・保育料・介護の区分支給限度基準額 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Gyousei` | 情報公開の期限・不服申立ての期間・選挙権・文書番号 | `../PACKS.md`（追加パック・非公開） |
| `HikariKit::Shuunou` | コンビニ収納・ペイジー・eL-QR・口座振替 | `../PACKS.md`（追加パック・非公開） |

### 拡充のモジュール（業務ロジック）の書き方

- メソッド名は手本の Python 版と同じ snake_case のまま（`Kind.is_alnum`・`Clock.parse` など。`?` は付けません）。引数・戻り値は全言語で同じ答えになる文字列・整数・配列です。
- 日付は `Date`、バイト列は ASCII-8BIT の `String`、表は「行 × 文字列」の配列で受け渡します。
- エラーは `HikariKit::Bizcore::Error`（`kind` は `:range`・`:invalid`・`:parse`・`:protocol`、`where` は場所。日付の部品の `Dates::DateError` も同じ `kind` を持ちます）。
- 内部の共通部品: `Bizcore`（端数処理・小数・spec・表）、`Jichitai`（自治体・公務の日付と金額）、`Migrate::Core`（移行系の読み取り）。Ruby の整数は任意の長さなので多倍長の部品は持ちません。
- CP932・EBCDIC の表は `lib/hikarikit/encoding/*_data.rb`（`tools/embed_encoding.py` の生成物。ICU のデータ・Unicode License v3）です。手で直さないでください。
- 実行役（`runner/runner.rb`）の表は `runner/tables_a.rb`（Python 版の実行役の表と同じ id・型）などにあります。
- 正解表の単体テスト（`test/test_<モジュール>.rb`）は、実行役の入口を通して全件照合します（`test_helper.rb` の `Wire`）。

## 対応版

Ruby 3.0 以上。実行時の外部ライブラリはありません（`date`・`set` は標準添付）。
開発機では Ruby 4.0 で確かめています。
文字列の入力は **UTF-8 のエンコーディング**で渡してください（`String#encode('UTF-8')` で直してから。Shift_JIS などのまま渡すと、文字の比較が合わずエラーまたは誤判定になります）。
日付は 1582-10-15 より前も先発グレゴリオ暦（他の言語と同じ）で数えます。内部では `Date::GREGORIAN` で作っています。呼び出し側で 1582 年より前の日付を作るときも `Date.new(y, m, d, Date::GREGORIAN)` を使ってください（既定の `Date.new` はユリウス暦になります）。
3.0 の構文の範囲（`it`・パターンマッチなどは使わない）で書いています。

## 使い方

```ruby
$LOAD_PATH.unshift 'ruby/lib'   # gem として入れた場合は不要
require 'hikarikit'

D = HikariKit::Dates
T = HikariKit::Text
N = HikariKit::Number
M = HikariKit::Money

# 日付（標準の Date を受ける。時刻・タイムゾーンは関係しない）
D::Wareki.format(Date.new(2026, 12, 9))            # => "令和8年12月9日"
D::Wareki.format(Date.new(2019, 5, 1), :alpha_pad) # => "R01.05.01"
D::Wareki.parse('令和元年5月1日')                   # => #<Date: 2019-05-01>
D::Holidays.name_of(Date.new(2027, 1, 1))          # => "元日"
cal = D::BusinessCalendar::GOVERNMENT.with_closed_days([Date.new(2026, 8, 13)])
cal.add_business_days(Date.new(2026, 12, 25), 3)   # => #<Date: 2027-01-06>
cal.payment_date(Date.new(2026, 12, 8), 20, 1, 10, D::Adjust::FOLLOWING)
D::Ages.age(Date.new(2000, 12, 8), Date.new(2026, 12, 8))   # => 26

# 文字
T::Kana.to_hankaku('ＡＢＣ　０１２', T::Kana::ALL)  # => "ABC 012"
T::Zengin.to_zengin('ヤマダ タロウ')                # => "ﾔﾏﾀﾞ ﾀﾛｳ"
T::Zengin.account_name('株式会社ユウチヨシヨウジ')   # => "ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ"
T::Cp932.find_non_cp932('髙〜')                     # => 1（〜 が表せない）

# 番号
N::CheckDigits.valid_my_number?('123456789018')     # => true
N::PhoneNumbers.format_phone('0312345678')          # => "03-1234-5678"
N::PhoneNumbers.format_postal_code('〒1000001')     # => "100-0001"
N::PublicCodes.valid_local_government_code?('131016')

# 金額（整数だけで計算。端数処理は :down :half_up :up :half_even）
M::Tax.tax_of_net(1999, 10, :half_up)               # => 200
M::Tax.tax_in_gross(1100, 10, :down)                # => 100
M::Tax.invoice([M::Tax::Line.new(10, 1000), M::Tax::Line.new(8, 500)], false, :down)
M::KanjiNumbers.receipt_amount(12_345)              # => "金壱万弐千参百四拾五円也"
M::KanjiNumbers.with_commas(-1_234_567)             # => "-1,234,567"

# 全銀の総合振込ファイル（名前は全銀カナに自動変換。戻り値はバイト列）
Z = HikariKit::ZenginFile
h = Z::Header.new(client_code: '1234567890', client_name: 'テスト商事', date: '1225',
                  bank_code: '0288', branch_code: '220', account_number: '5000001')
t = Z::Transfer.new(bank_code: '0288', branch_code: '110', account_number: '8000001',
                    receiver_name: 'ヤマダ タロウ', amount: '100000')
bytes = Z.write(h, [t])                             # 改行は :crlf（既定）・:lf・:none
Z.read(bytes).transfers[0].receiver_name            # => "ﾔﾏﾀﾞ ﾀﾛｳ"

# 税金（金額は円。日付は標準の Date）
X = HikariKit::Tax
X::IncomeTax.income_tax(5_000_000)                  # => 572500
X::RetirementIncome.withholding(20_000_000, 30, :normal, false)
X::LateTax.late_tax(1_000_000, Date.new(2026, 3, 16), Date.new(2026, 3, 16), Date.new(2026, 6, 30))
X::StampTax.stamp_tax(:no2, 3_000_000, Date.new(2026, 12, 9))   # => 1000
```

```ruby
# 法律・医療・金融（利率は 0.01% 単位の整数。300 = 年 3%）
L = HikariKit::Law
L::Period.end_date(Date.new(2026, 1, 31), 1, :month)            # => 2026-02-28
L::Interest.legal_rate(Date.new(2026, 12, 9), false)            # => 300
L::Inheritance.legal_shares(true, [L::Inheritance::Descendant.alive], 0, [])
HikariKit::Medical::Copayment.copay(10_000, 30)                    # => 3000
HikariKit::Finance::Loan.annuity_payment(30_000_000, 150, 420)     # => 91855
```

### 公開 API（Java との対応）

Java の名前を snake_case にしたものです。`isXxx` は `xxx?`、例外の種類は `kind`（シンボル）で返ります。

| Java | Ruby |
|---|---|
| `Wareki.format / parse / toDate / eraOf / eraYear` | `Wareki.format / parse / to_date / era_of / era_year`（書式は `:kanji :kanji_num :alpha :alpha_pad`） |
| `Era.MEIJI … REIWA` | `Era::MEIJI … Era::REIWA`（`kanji`・`letter`・`start`・`code`） |
| `Holidays.nameOf / isHoliday` | `Holidays.name_of / holiday?` |
| `BusinessCalendar.of / withClosedDays / isBusinessDay …` | `BusinessCalendar.of / with_closed_days / business_day? / add_business_days / adjust / count_business_days / payment_date / nth_business_day_of_month / first_… / last_…` |
| `Adjust.NONE … MODIFIED_PRECEDING`・`ofCode` | `Adjust::NONE … MODIFIED_PRECEDING`（シンボル）・`Adjust.of_code` |
| `Ages.age / schoolEntryYear` | `Ages.age / school_entry_year` |
| `Kana.toHankaku / toZenkaku / hiraganaToKatakana / katakanaToHiragana` | `Kana.to_hankaku / to_zenkaku / hiragana_to_katakana / katakana_to_hiragana` |
| `Zengin.toZengin / toZenginBytes / accountName / abbreviations / findAbbreviation` | `Zengin.to_zengin / to_zengin_bytes / account_name / abbreviations / find_abbreviation` |
| `Cp932.isCp932 / isCp932Char / findNonCp932 / toCp932Safe` | `Cp932.cp932? / cp932_char? / find_non_cp932 / to_cp932_safe` |
| `CheckDigits.*` | `CheckDigits.valid_my_number? / my_number_check_digit / valid_corporate_number? / corporate_number_check_digit / valid_invoice_number? / valid_gtin? / gtin_check_digit / valid_luhn? / luhn_check_digit / normalize` |
| `PhoneNumbers.formatPhone / isValidPhone / formatPostalCode` | `PhoneNumbers.format_phone / valid_phone? / format_postal_code` |
| `Rounding.DOWN … HALF_EVEN`・`code / ofCode` | `Rounding::DOWN … HALF_EVEN`（シンボル `:down :half_up :up :half_even`）・`Rounding.code / of_code` |
| `Tax.round / taxOfNet / grossOfNet / taxInGross / netOfGross / invoice`（Money） | `Money::Tax.round / tax_of_net / gross_of_net / tax_in_gross / net_of_gross / invoice`（`Line`・`RateTotal` は Struct） |
| `KanjiNumbers.toKanji / toDaiji / receiptAmount / withCommas` | `Money::KanjiNumbers.to_kanji / to_daiji / receipt_amount / with_commas` |
| `ZenginTransferFile.write / read`・`Header / Transfer / Contents`・`Newline` | `ZenginFile.write(header, transfers, newline = :crlf) / read(bytes)`・`Header / Transfer / Contents`・改行は `:crlf :lf :none` |
| `IncomeTax.incomeTax / reconstructionTax / withholdingOnRemuneration` | `Tax::IncomeTax.income_tax / reconstruction_tax / withholding_on_remuneration` |
| `RetirementIncome.serviceYears / deduction / taxableIncome / withholding / withholdingWithoutDeclaration`・`Kind` | `Tax::RetirementIncome.service_years / deduction / taxable_income / withholding / withholding_without_declaration / kind_of_code`（区分は `:normal :specified_officer :short_term`） |
| `GiftTax.giftTax` | `Tax::GiftTax.gift_tax` |
| `LateTax.lateTax / rate`・`RATE_MAX_YEAR` | `Tax::LateTax.late_tax / rate`・`RATE_MAX_YEAR` |
| `StampTax.stampTax`・`Kind`（`amount` は null 可） | `Tax::StampTax.stamp_tax(kind, amount, made)`（区分は `:no1 :no1_real_estate_transfer :no2 :no2_construction :no17_sales :no17_other`・金額なしは `nil`） |
| `SimplifiedTax.deemedPurchaseRate` | `Tax::SimplifiedTax.deemed_purchase_rate` |
| `PublicCodes.*` | `PublicCodes.prefecture_name / local_government_code_check_digit / valid_local_government_code? / school_code_check_digit / valid_school_code?(code, lenient = false) / insurer_number_check_digit / valid_insurer_number?` |
| `Period.end / deadlineBefore`・`Unit`・`HolidayRule` | `Law::Period.end_date(start, n, unit, include_first = false, rule = :none) / end_plain / deadline_before`（単位は `:day :week :month :year`・休日は `:none :civil :administrative`。`end` は予約語のため `end_date`） |
| `Interest.legalRate / interest / maxInterestRate / maxDelayRate` | `Law::Interest.legal_rate / interest / max_interest_rate / max_delay_rate` |
| `Deadlines.coolingOffDeadline / subcontractPaymentDeadline` | `Law::Deadlines.cooling_off_deadline(received, kind) / subcontract_payment_deadline`（区分は `:door_to_door :telemarketing :continuous_service :home_purchase :multi_level :business_opportunity`） |
| `CourtFee.baseFee / suitFee / paymentOrderFee`・`Kind` | `Law::CourtFee.base_fee / suit_fee / payment_order_fee`（区分は `:old :new_paper :new_electronic`） |
| `Inheritance.legalShares / reservedShares`・`Descendant`・`Sibling`・`Share`・`Fraction` | `Law::Inheritance.legal_shares / reserved_shares`・`Descendant.alive / predeceased`・`Sibling.alive / predeceased`・`Share`（Struct）・`Law::Fraction` |
| `Copayment.ratio / copay`・`Income` | `Medical::Copayment.ratio / copay`（所得は `:general :certain :active`） |
| `HighCostMedical.limit / outpatientLimit / annualLimit`・`Tier` | `Medical::HighCostMedical.limit / outpatient_limit / annual_limit / tier_of_code / code_of`（区分は `:under70_a … :over70_low1`） |
| `MedicalCodes.*` | `Medical::MedicalCodes.score_table_number / facility_check_digit / valid_facility_code? / valid_facility_code10? / valid_public_expense_number? / valid_recipient_number?` |
| `DailyInterest.interest` | `Finance::DailyInterest.interest(principal, rate_bp, start, finish, both_ends, actual_leap)` |
| `DepositTax.nationalTax / localTax / net` | `Finance::DepositTax.national_tax / local_tax / net` |
| `Loan.equalPrincipal / annuityPayment / annuity`・`Row` | `Finance::Loan.equal_principal / annuity_payment / annuity(principal, rate_bp, count, payment = nil)`・`Row`（Struct） |

### エラー

番号つきのエラーの文は、`[HK-LAW-0012] 訴額が不正です（引数 amount: 負の数）` のように、先頭に番号、末尾に確かめる引数の名前と値の形が付きます（金額・日付・文字列は値を書かず、負の数・12 文字などの形だけ。区分の番号・真偽・日数などは値を書きます）。例外の型・`error_code`・スタックは変わりません。

| モジュール | 例外 | 種類 |
|---|---|---|
| 日付 | `HikariKit::Dates::DateError` | `e.kind` が `:range`（範囲外）・`:invalid`（存在しない日付など）・`:parse`（読めない） |
| 文字 | `HikariKit::Text::TextError` | `e.index`（変換できなかった文字の位置。コードポイント単位・0 始まり） |
| 番号 | `HikariKit::Number::NumberError` | 検査用数字を計算できない入力など |
| 金額 | `HikariKit::Money::MoneyError` | 範囲外の金額・不正な税率や端数処理の指定 |
| ファイル形式 | `HikariKit::ZenginFile::FileError` | `e.record`（何レコード目か・1 始まり）と `e.field`（項目名。`receiver_name` など） |
| 税金 | `HikariKit::Tax::TaxError` | 範囲外の金額・日付、割合のデータが無い年（延滞税） |
| 法律 | `HikariKit::Law::LawError` | 不正な引数、法定利率が未定の時期（令和 11 年 4 月 1 日以後） |
| 医療 | `HikariKit::Medical::MedicalError` | 不正な引数、制度の表が無い診療月（高額療養費は令和 9 年 8 月以後） |
| 金融 | `HikariKit::Finance::FinanceError` | 元本・利率・回数の範囲外、利息以下の返済額 |
| 名寄せ | `HikariKit::Nayose::NayoseError` | flags が 0〜255 の外、corp_mode が 0〜2 の外 |

いずれも `ArgumentError` の子クラスです。`valid_…?` 系は例外を出さず `false` を返します。

## テストの流し方

```sh
cd ruby
./build.sh        # 依存の取得は不要。gemspec の確認 → 全テスト
```

標準の `minitest` で、`../tests/vectors` の正解表を全件照合します。
正解表の場所を変えるときは環境変数 `HIKARIKIT_VECTORS` を指定します。

```sh
HIKARIKIT_VECTORS=/path/to/vectors ./build.sh
```

## 構成

```
ruby/
  lib/hikarikit.rb               入口（全モジュールを読み込む）
  lib/hikarikit/dates/ …         日付
  lib/hikarikit/text/ …          文字（cp932_table.rb は生成物。手で直さない）
  lib/hikarikit/number/ …        番号（phone_area_table.rb は生成物。手で直さない）
  lib/hikarikit/money/ …         金額
  lib/hikarikit/zengin_file/ …   全銀の振込ファイル
  lib/hikarikit/tax/ …           税金
  lib/hikarikit/law/ …           法律
  lib/hikarikit/medical/ …       医療
  lib/hikarikit/finance/ …       金融
  lib/hikarikit/nayose/ …        名寄せ（tables.rb は tools/embed_nayose_ruby.py の生成物）
  lib/hikarikit/dates_calc/ …    日付の計算（core.rb は日付の拡充の共通部品）
  lib/hikarikit/dates_text/ …    日付の読み書き
  lib/hikarikit/dates_calendar/ … 会社のカレンダー・祝日の一覧
  lib/hikarikit/koyomi/ …        旧暦（tables.rb は tools/embed_koyomi.py の生成物）
  test/                       minitest
  hikarikit.gemspec
  build.sh
```

埋め込みデータ（CP932 の文字表・市外局番の規則）は `python3 ../tools/embed_more.py ruby` が生成します。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `lib/hikarikit/tsugo.rb`・`shokomi.rb`・`doitsu.rb`（と各フォルダ） にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `HikariKit::Doitsu::Score.pair(a, b, spec)`・`Cluster.group(rows, spec)`・`Cluster.pairs(rows, spec)`。仕様と使用例は `説明書_突合モジュール.md`・`PACKS.md`（追加パック・非公開）・`説明書_同一判定モジュール.md`。

## 日付の拡充・旧暦（`dates_calc`・`dates_text`・`dates_calendar`・`koyomi`）

日付の計算・読み書き・会社のカレンダー・旧暦の 4 モジュール（76 関数）。仕様は `説明書_日付の拡充モジュール.md`・`PACKS.md`（追加パック・非公開）。
日付は 0001-01-01 を 1 とする通日の整数で計算します（先発グレゴリオ暦・浮動小数点なし・`Date` の暦の設定には左右されません）。範囲は 0001-01-01〜9999-12-31（外は `:range`）。
引数・戻り値の日付は `Date`（`Date::GREGORIAN`）。エラーは日付モジュールと同じ `HikariKit::Dates::DateError`（`kind` が `:range`・`:invalid`・`:parse`）。
一覧は `Array`（要素は `Date`・整数・文字列）、表は行 × 文字列の `Array`。値が無いときは `nil`。

| モジュール | 入口 | 使い方の例 |
|---|---|---|
| `HikariKit::DatesCalc`（日付の計算。依存: `Dates`） | `DateCalc` | `C = HikariKit::DatesCalc::DateCalc`・`C.add_months(Date.new(2026, 1, 31), 1)`（→ 2026-02-28）・`C.fiscal_year(date, 4)`・`C.diff_ymd(a, b)`（→ `[年, 月, 日]`）・`C.list_days(a, b, 31)`・`C.era_of(date)`・`C.year_from_code('504', 0)`（→ 2022）・`C.from_code('5040401', 0)`・`C.to_code(date, 1)`・`C.code_to_ymd('5080401')`（→ '20260401'。逆は `C.ymd_to_code`）・`C.format_with_rule(date, 0, 1)`（元号の番号つきの和暦。切り替えは 0 法律どおり・1 年度）・`C.eto_of_year(2026)`・`C.school_grade(birth, on)` |
| `HikariKit::DatesText`（日付の読み書き。依存: `DatesCalc`） | `DateText` | `T.parse_date('令和8年1月5日（月）')`・`T.format_date(date, 'ggge年m月d日(aaa)')`・`T.format_range(a, b, T::RANGE_SEIREKI_SHORT)`・`T.parse_year_month`・`T.format_year_month` |
| `HikariKit::DatesCalendar`（会社のカレンダー。依存: `DatesCalc`） | `Calendar`・`HolidayList` | `K.add_business_days(date, 3, 'base=std;weekly=wed')`・`K.business_day?`・`K.closed_reason`・`K.count_business_days`・`K.add_business_minutes('2026-12-10 16:30', 90, '09:00-12:00,13:00-18:00', 'base=std')`・`HolidayList.list_year(2026)`。定義の誤りは `CalendarError`（`where` に場所） |
| `HikariKit::Koyomi`（旧暦・六曜・二十四節気・雑節。依存: `DatesCalc`） | `Koyomi` | `K.lunar_date(date)`（→ `[年, 月, 閏, 日]`）・`K.rokuyo(date)`・`K.solar_term(date)`・`K.solar_terms_of_year(2026)`・`K.zassetsu_of_year(2026)`。範囲は 1873-01-01〜2099-12-31 |

関数 id とメソッド名は 1 対 1（真偽を返すものだけ Ruby の流儀で `?` 付き: `is_weekend` → `weekend?`・`is_leap_year` → `leap_year?`・`is_valid_date` → `valid_date?`・`overlaps` → `overlaps?`・`is_business_day` → `business_day?`）。
旧暦の表（`lib/hikarikit/koyomi/tables.rb`）は `python3 ../tools/embed_koyomi.py --lang ruby` の生成物で、手で直しません（`--check` で最新か確かめられます）。表を引くだけで、天文の計算はしません。
テストは `test/test_dates_calc.rb`・`test_dates_text.rb`・`test_dates_calendar.rb`・`test_koyomi.rb`（正解表 `dates_ext_*.tsv`・`koyomi_*.tsv` を、見出しの `fn` 列で関数を選んで全件照合）。

## 業務ロジックの拡充・グループ B（20 モジュール・338 関数）

統計・順位・集計・比率・階層・部品表・階層コード・帳票（`stats`〜`report`）、公務員の給与・手当・期末勤勉手当・共済・退職手当・特別職（`koumuin_kyuyo`〜`tokubetsushoku`）、
社会保険・給与（`shaho`）、在庫（`zaiko`）、決済（`kessai`）、通販（`tsuhan`）、予約（`yoyaku`）、複利・積立（`compound`）。仕様は `docs/<モジュール>.md`（`説明書_集計分析モジュール.md`・`説明書_階層モジュール.md` など）。
共通の部品は `HikariKit::Bizcore`（エラー `Bizcore::Error`・端数処理・`Scaled`）で、浮動小数点は使いません。金額・小数は整数か文字列、値が無いときは `nil`、表は行 × 文字列の `Array`。
エラーは `HikariKit::Bizcore::Error`（`kind` が `:range`・`:invalid`・`:parse`・`:protocol`、`where` が場所）。日付は `Date`（日付モジュールのエラーは `HikariKit::Dates::DateError`）。

| モジュール | 入口（`HikariKit::<モジュール>::<入口>`） |
|---|---|
| `HikariKit::Stats` | `Stats` |
| `HikariKit::Ranking` | `Abc`・`Rank` |
| `HikariKit::Aggregate` | `Age`・`Cross`・`Group`・`Histogram`・`Period` |
| `HikariKit::Ratio` | `Rate`・`Series` |
| `HikariKit::Tree` | `Tree` |
| `HikariKit::Bom` | `Bom` |
| `HikariKit::Hiercode` | `HierCode` |
| `HikariKit::Report` | `Break`・`Format`・`Page` |
| `HikariKit::KoumuinKyuyo` | `Salary` |
| `HikariKit::KoumuinTeate` | `Hekichi`・`Kyoshoku`・`Tokushu`・`Chiiki`・`Fuyo`・`Juukyo`・`Kanrei`・`Kouiki`・`Tanshin`・`Tsukin`・`Jieikan` |
| `HikariKit::KimatsuKinben` | `Amount`・`Base`・`Date`・`Period`・`Rate`・`Ratio` |
| `HikariKit::Kyousai` | `Bonus`・`Deduct`・`Grade`・`Kaigo`・`Premium`・`Rate`・`Teiji` |
| `HikariKit::TaishokuTeate` | `Jakunen`・`Ninki`・`Basic`・`Chosei`・`Early`・`Rate`・`Service`・`Choshu`・`Shoubou` |
| `HikariKit::Tokubetsushoku` | `Election`・`Expense`・`Kimatsu`・`Reduction`・`Term`・`Dan`・`Kaikei`・`Senkyo` |
| `HikariKit::Shaho` | `Grade`・`Jumin`・`Bonus`・`Premium`・`Rate`・`Tax`・`AvgWage`・`Leave`・`Wage` |
| `HikariKit::Zaiko` | `Allocate`・`Cost`・`Flow`・`Reorder`・`Shelf`・`Unit` |
| `HikariKit::Kessai` | `Card`・`Fee`・`Install`・`Refund`・`Settle` |
| `HikariKit::Tsuhan` | `Coupon`・`Discount`・`Order`・`Point`・`Return`・`Ship`・`Subscribe` |
| `HikariKit::Yoyaku` | `Cancel`・`Fee`・`Slot`・`Stay`・`Tax` |
| `HikariKit::Compound` | `Interest`・`Deposit`・`Saving`（利率は 0.001% 単位。理論の計算は Integer の多倍長で正確に求める） |

関数 id とメソッド名は 1 対 1（`stats.basic.mean` → `HikariKit::Stats::Stats.mean(values, digits, mode)`）。例: `HikariKit::Stats::Stats.mean(%w[1 2 4], 2, 1)`（→ `"2.33"`）。
`koumuin_kyuyo`・`kyousai`・`shaho` の表（`tables.rb`）は `python3 ../tools/embed_koumuin_tables.py`・`embed_shaho_tables.py` の生成物で、手で直しません（`--check` で最新か確かめられます）。
ソースは手本の Python 版（`python/hikarikit/`）と同じ構成・同じ名前で、Ruby 版は手本から機械的に変換し、正解表（`<モジュール>_*.tsv`）で全件照合しています。変換後の補助は `lib/hikarikit/bizcore/py.rb`（真偽・添字の範囲・安定ソートなど、手本と同じ答えにするための小さな関数）。
テストは `test/test_<モジュール>.rb`（実行役の表 `runner/tables_b.rb` を通して正解表を全件照合）。
