# JP Hikari Kit（Perl 版）

日本の業務でよく使う定番の処理を、**コアモジュールだけ**でまとめた部品集の Perl 版です。
Java 版を手本に、全言語共通の正解表（`../tests/vectors`）で全件照合しています。

この版に入っているモジュール（ほかのモジュールは順次追加）:

| モジュール | 内容 | 説明書 |
|---|---|---|
| `HikariKit::Dates`・`HikariKit::Dates::BusinessCalendar` | 和暦・祝日・営業日・締め日と支払日・年齢と入学年 | `../docs/date.md` |
| `HikariKit::Text` | 全角半角・ひらがなカタカナ・全銀カナ・口座名義の略語・CP932 の検査 | `../docs/text.md` |
| `HikariKit::Number` | 検査用数字・電話番号・郵便番号・公的コード（地方公共団体・学校・保険者・都道府県） | `../docs/number.md` |
| `HikariKit::Money` | 消費税・端数処理・インボイス・漢数字・大字・3 桁区切り | `../docs/money.md` |
| `HikariKit::ZenginFile` | 全銀協規定形式の振込ファイル（総合振込・給与振込・賞与振込）の作成と読み込み | `../docs/file.md` |
| `HikariKit::Tax` | 所得税・源泉徴収・退職所得・贈与税・延滞税・印紙税・簡易課税 | `../docs/tax.md` |
| `HikariKit::Law` | 期間の満了日・法定相続分と遺留分・法定利率と利息・利息制限法・クーリング・オフ・取適法の支払期日・訴訟手数料 | `../docs/law.md` |
| `HikariKit::Medical` | 自己負担割合・窓口負担・高額療養費の限度額・医療機関コードと公費の番号 | `../docs/medical.md` |
| `HikariKit::Finance` | 預金利息の税・日割り利息・返済予定表（元金均等・元利均等） | `../docs/finance.md` |
| `HikariKit::Error` | 例外（`kind` が RANGE / INVALID / PARSE） | |

`use HikariKit;` で全部を読み込めます。

## 対応版

Perl 5.16 以上。実行時に使うコアモジュールは `MIME::Base64`（CP932 の表の展開）・`Math::BigInt`（税金の按分・延滞税・利息の日割りの途中の積）・`Config` だけ。**金額・税金は 64 ビット整数の Perl が前提**（`$Config{ivsize} == 8`。32 ビット Perl では読み込み時にエラー）。取得する依存はありません。
開発機では Perl 5.34 で確かめています。5.16 は実機では確かめておらず、5.16 に無い構文（`say`・`//` 以外の新しい演算子・サブルーチンシグネチャ・postfix dereference など）を使わないことで担保しています。

## 使い方

```perl
use utf8;
use lib 'perl/lib';      # CPAN 形式で入れた場合は不要
use HikariKit;

# 日付（年月日だけで計算。時刻・タイムゾーンは関係しない）
print HikariKit::Dates::wareki_format('2026-12-09');                  # 令和8年12月9日
print HikariKit::Dates::wareki_format([2019, 5, 1], HikariKit::Dates::STYLE_ALPHA_PAD);  # R01.05.01
print HikariKit::Dates::wareki_parse('令和元年5月1日');                # 2019-05-01
print HikariKit::Dates::holiday_name('2027-01-01');                   # 元日
my $cal = HikariKit::Dates::BusinessCalendar->government->with_closed_days(['2026-08-13']);
print $cal->add_business_days('2026-12-25', 3);                    # 2027-01-06
print $cal->payment_date('2026-12-08', 20, 1, 10, HikariKit::Dates::ADJUST_FOLLOWING);
print HikariKit::Dates::age('2000-12-08', '2026-12-08');              # 26

# 文字（Perl の内部文字列で渡す）
print HikariKit::Text::to_hankaku('ＡＢＣ　０１２');                   # ABC 012
print HikariKit::Text::to_zengin('ヤマダ タロウ');                     # ﾔﾏﾀﾞ ﾀﾛｳ
print HikariKit::Text::account_name('株式会社ユウチヨシヨウジ');        # ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
print HikariKit::Text::find_non_cp932('髙〜');                         # 1（〜 が表せない）

# 番号
print HikariKit::Number::is_valid_my_number('123456789018');          # 1
print HikariKit::Number::format_phone('0312345678');                  # 03-1234-5678
print HikariKit::Number::format_postal_code('〒1000001');             # 100-0001
print HikariKit::Number::is_valid_local_government_code('131016');
```

# 金額・税金（整数か数字だけの文字列で渡す。結果は Perl の整数）
print HikariKit::Money::tax_of_net(1000, 10, HikariKit::Money::ROUND_DOWN);        # 100
print HikariKit::Money::tax_in_gross(1650, 10, HikariKit::Money::ROUND_HALF_UP);   # 150
print HikariKit::Money::receipt_amount(12345);                         # 金壱万弐千参百四拾五円也
print HikariKit::Tax::income_tax(5_000_000);                           # 572500
print HikariKit::Tax::late_tax(1_000_000, '2026-03-16', '2026-03-16', '2026-04-15');   # 2300

# 全銀ファイル（ハッシュリファレンスで渡す。作成するとバイト列）
my $bytes = HikariKit::ZenginFile::write(
    { client_code => '1234567890', client_name => 'カ）テスト', date => '1225', bank_code => '0288',
      branch_code => '220', account_number => '5000001' },
    [ { bank_code => '0288', branch_code => '110', account_number => '8000001',
        receiver_name => 'マルマルシンブン（カ', amount => '100000' } ]);
my $c = HikariKit::ZenginFile::read($bytes);                           # { header => {…}, transfers => [{…}] }

# 法律・医療・金融
print HikariKit::Law::period_end('2026-01-30', 1, 'M');                                  # 2026-02-28
print HikariKit::Law::period_end('2026-04-28', 7, 'D', 0, HikariKit::Law::HOLIDAY_CIVIL);  # 2026-05-07
my $sh = HikariKit::Law::legal_shares(1, [1, [1, 1]], 0, []);     # 子 1 は存命・子 2 は先に亡くなり孫 2 人
print join ';', map { "$_->{label}=$_->{fraction}" } @$sh;      # spouse=1/2;c1=1/4;c2.1=1/8;c2.2=1/8
print HikariKit::Law::legal_rate('2026-12-09', 0);                                       # 300（年 3%）
print HikariKit::Medical::ratio('1956-12-01', '2026-12-01', HikariKit::Medical::INCOME_GENERAL);   # 20
print HikariKit::Medical::copay(160, 30);                                                # 50
print HikariKit::Medical::high_cost_limit('2026-09-15', HikariKit::Medical::TIER_UNDER70_U, 1_000_000, 0);   # 92940
print HikariKit::Finance::national_tax(10_000);                                          # 1531
my $plan = HikariKit::Finance::annuity(30_000_000, 150, 420);     # 月額 91855。{number, payment, principal, interest, balance} の配列
print $plan->[0]{payment};

出力するときは `binmode(STDOUT, ':encoding(UTF-8)')` を忘れずに。

### 日付の渡し方（この版の決まり）

- 引数の日付は **`'YYYY-MM-DD'` 文字列**か、**`[年, 月, 日]` の配列リファレンス**。
- 年・月・日の整数から文字列を作るには `HikariKit::Dates::date_string($y, $m, $d)`。
- 戻り値の日付は `'YYYY-MM-DD'` 文字列。年は 1〜9999。
- 日付の計算は整数だけ（1970-01-01 からの通算日数。`Time::Local` や `localtime` は使わない）なので、実行環境のタイムゾーンに左右されない。
- 存在しない日付（`2026-02-30` など）は INVALID、年が 1〜9999 の外は RANGE。
- 元号は番号で扱う（`ERA_MEIJI`=1 … `ERA_REIWA`=5。`era_kanji`・`era_letter`・`era_start` で名前・英字・開始日）。
- 和暦の書式は `STYLE_KANJI`（令和元年5月1日）・`STYLE_KANJI_NUM`（令和1年5月1日）・`STYLE_ALPHA`（R1.5.1）・`STYLE_ALPHA_PAD`（R01.05.01）。
- 寄せ方は `ADJUST_NONE`(0)・`ADJUST_FOLLOWING`(1)・`ADJUST_PRECEDING`(2)・`ADJUST_MODIFIED_FOLLOWING`(3)・`ADJUST_MODIFIED_PRECEDING`(4)。

### 文字の渡し方

文字列は Perl の内部文字列（`use utf8` のソースか `Encode::decode('UTF-8', ...)` 済み）。位置はコードポイント単位の 0 始まりで、サロゲートペア相当の文字（𠮷 など）も 1 文字。
`to_zengin_bytes` だけは JIS X 0201 のバイト列（Perl のバイト文字列）を返す。

### 金額・税金の扱える範囲

- Perl の数値は倍精度（2^53 超で精度が落ち、`/` は小数になる）ですが、64 ビット整数の Perl では整数どうしの `+ - *` は 2^63 まで整数のまま計算されます。この版は割り算を `use integer`（0 方向への切り捨て＝Java の `long` と同じ丸め）で行い、**浮動小数点を使いません**。
- 金額は**整数か、数字だけの文字列**（`'1234'`・`'-5'`）で渡します。小数・指数表記（`1e3`）・空文字は INVALID です。`1e15` のような書き方は浮動小数点になるので使わないでください。
- 金額の絶対値は 1,000 兆円未満（10^15 未満）。途中の積は最大でも 10^17 程度（金額 × 税率）なので、2^53 を超えても整数のまま正確です。`HikariKit::Money::round` の分子だけは 64 ビット符号つき整数の範囲（-2^63 を除く）まで扱えます。
- 2^63 を超えうる積（贈与税の按分・延滞税の「本税 × 割合 × 日数」）だけ `Math::BigInt` で計算し、整数に戻します。
- 結果はすべて Perl の整数です。文字列として受け渡したいときは、そのまま `"$x"` で十進の文字列になります。
- 全銀ファイルの金額・コードは文字列で渡し、読み込んだ結果も 0 埋めのままの文字列です。

### 法律・医療・金融の渡し方

- 利率は **0.01% 単位の整数**（300 = 年 3%）。法律・金融の金額は整数か数字だけの文字列（1,000 兆円未満）。
- 相続人は、子を**配列リファレンス**（`1` = 存命の子、`[…]` = 先に亡くなった子で中はその子）、兄弟姉妹を `HikariKit::Law::sibling_alive($全血か)` / `sibling_predeceased($全血か, $甥姪の人数)` の配列リファレンスで渡す。結果は `{label, numerator, denominator, fraction}` の配列リファレンス（`fraction` は `"1/4"`）。分数のまま既約で返す。
- 医療機関コード・公費の番号は先頭の 0 を失わないよう**文字列で渡す**。`HikariKit::Medical::is_valid_*` は 1 / 0。
- 返済予定表は `{number, payment, principal, interest, balance}` のハッシュリファレンスの配列リファレンス。
- 利息の日割りの途中の積だけ `Math::BigInt`。そのほかは `use integer` の整数計算で、浮動小数点は使わない。
- 不正な引数・表の無い診療月・未定の法定利率は INVALID。祝日の判定が日付モジュールの範囲（1955〜2099 年）の外なら RANGE。

### エラー

`HikariKit::Error` オブジェクトを `die` します（文字列化するとメッセージ）。

```perl
my $d = eval { HikariKit::Dates::wareki_parse('平成31年5月1日') };
if (my $e = $@) {
    print $e->kind;      # INVALID（RANGE / INVALID / PARSE）
    print $e->message;
    print $e->index;     # 文字モジュールだけ。変換できなかった文字の位置
}
```

エラー番号の付いたメッセージの末尾には、確かめる引数の名前と値の形が付きます（金額・日付・文字列は値を書かず形だけ）。

```
[HK-KESSAI-0015] 締め日は 1〜31 です（引数 close_day: 32）
[HK-LAW-0013] 被告の数が不正です（引数 defendants: 0）
[HK-TAX-0001] 金額が範囲外です（0 以上 1,000 兆円未満）（引数 taxable_income: 負の数）
```

全銀ファイル（`HikariKit::ZenginFile`）の例外は `$e->record`（何レコード目か。1 始まり）と `$e->field`（項目名。`receiver_name` など）が付きます。

`is_valid_*` 系の関数は例外にせず 1 / 0 を返します（`undef` も 0）。検査用数字の計算（`*_check_digit`）は不正な入力で INVALID。

### 公開 API（Java との対応）

Java の名前を snake_case にしたものです。

| Java | Perl |
|---|---|
| `Wareki.format / parse / toDate / eraOf / eraYear` | `HikariKit::Dates::wareki_format / wareki_parse / wareki_to_date / era_of / era_year` |
| `Era`（`kanji`・`letter`・`start`・`code`） | `era_kanji / era_letter / era_start`、番号は `ERA_*` |
| `Holidays.nameOf / isHoliday` | `holiday_name / is_holiday`（範囲 1955〜2099、外は RANGE） |
| `BusinessCalendar.of / STANDARD / GOVERNMENT / BANK / withClosedDays` | `BusinessCalendar->of($flags) / standard / government / bank / new(flags => …, closed_days => […]) / with_closed_days`（`OFF_SAT OFF_SUN OFF_HOLIDAY OFF_YEAREND OFF_BANK`） |
| `isBusinessDay / addBusinessDays / adjust / countBusinessDays / paymentDate / nthBusinessDayOfMonth / first… / last…` | `is_business_day / add_business_days / adjust / count_business_days / payment_date / nth_business_day_of_month / first_business_day_of_month / last_business_day_of_month` |
| `Adjust.ofCode` | `HikariKit::Dates::adjust_of_code` |
| `Ages.age / schoolEntryYear` | `HikariKit::Dates::age / school_entry_year` |
| `Kana.toHankaku / toZenkaku / hiraganaToKatakana / katakanaToHiragana` | `HikariKit::Text::to_hankaku / to_zenkaku / hiragana_to_katakana / katakana_to_hiragana`（`KANA_ALNUM KANA_SYMBOL KANA_SPACE KANA_KANA KANA_ALL`） |
| `Zengin.toZengin / toZenginBytes / accountName / abbreviations / findAbbreviation` | `to_zengin / to_zengin_bytes / account_name / abbreviations / find_abbreviation`（略語はハッシュ `category`・`name`・`kana`） |
| `Cp932.isCp932 / isCp932Char / findNonCp932 / toCp932Safe` | `is_cp932 / is_cp932_char / find_non_cp932 / to_cp932_safe` |
| `Rounding`（`DOWN HALF_UP UP HALF_EVEN`） | `ROUND_DOWN(0) ROUND_HALF_UP(1) ROUND_UP(2) ROUND_HALF_EVEN(3)`・`HikariKit::Money::rounding_of_code` |
| `Tax.round / taxOfNet / grossOfNet / taxInGross / netOfGross / invoice` | `HikariKit::Money::round / tax_of_net / gross_of_net / tax_in_gross / net_of_gross / invoice(\@lines, $inclusive, $mode)`（明細は `[税率, 金額]`、結果は `{rate, net, tax, gross}` の配列リファレンス） |
| `KanjiNumbers.toKanji / toDaiji / receiptAmount / withCommas` | `HikariKit::Money::to_kanji / to_daiji / receipt_amount / with_commas` |
| `ZenginTransferFile.write / read`・`Header`・`Transfer` | `HikariKit::ZenginFile::write($header, \@transfers, $newline) / read($bytes)`（ハッシュのキーは snake_case。`NEWLINE_CRLF / NEWLINE_LF / NEWLINE_NONE`、`KIND_GENERAL / KIND_SALARY / KIND_BONUS`） |
| `IncomeTax.incomeTax / reconstructionTax / withholdingOnRemuneration` | `HikariKit::Tax::income_tax / reconstruction_tax / withholding_on_remuneration` |
| `RetirementIncome.serviceYears / deduction / taxableIncome / withholding / withholdingWithoutDeclaration` | `HikariKit::Tax::service_years / retirement_deduction / retirement_taxable_income / retirement_withholding / retirement_withholding_without_declaration`（区分は `RETIREMENT_NORMAL(0) / RETIREMENT_SPECIFIED_OFFICER(1) / RETIREMENT_SHORT_TERM(2)`） |
| `GiftTax.giftTax / LateTax.rate / lateTax / StampTax.stampTax / SimplifiedTax.deemedPurchaseRate` | `HikariKit::Tax::gift_tax / late_tax_rate / late_tax / stamp_tax / deemed_purchase_rate`（印紙税の種類は `STAMP_NO1(1) NO1_REAL_ESTATE(11) NO2(2) NO2_CONSTRUCTION(21) NO17_SALES(17) NO17_OTHER(172)`。金額なしは `undef`） |
| `CheckDigits.*` | `HikariKit::Number::is_valid_my_number / my_number_check_digit / is_valid_corporate_number / corporate_number_check_digit / is_valid_invoice_number / is_valid_gtin / gtin_check_digit / is_valid_luhn / luhn_check_digit / normalize` |
| `PhoneNumbers.formatPhone / isValidPhone / formatPostalCode` | `format_phone / is_valid_phone / format_postal_code` |
| `PublicCodes.*` | `prefecture_name`（不正は `undef`）`/ local_government_code_check_digit / is_valid_local_government_code / school_code_check_digit / is_valid_school_code($code, $lenient) / insurer_number_check_digit / is_valid_insurer_number` |
| `Period.end / deadlineBefore` | `HikariKit::Law::period_end($起算点, $n, 'D'\|'W'\|'M'\|'Y', $初日算入, $休日の扱い) / deadline_before`（休日の扱いは `HOLIDAY_NONE(0) HOLIDAY_CIVIL(1) HOLIDAY_ADMINISTRATIVE(2)`） |
| `Inheritance.legalShares / reservedShares`・`Descendant`・`Sibling`・`Fraction` | `legal_shares($配偶者, \@子, $直系尊属の人数, \@兄弟姉妹) / reserved_shares`・`sibling_alive / sibling_predeceased`（分数は `numerator`・`denominator`・`fraction`） |
| `Interest.legalRate / interest / maxInterestRate / maxDelayRate` | `HikariKit::Law::legal_rate / interest($元本, $利率, $開始, $終了, $うるう年) / max_interest_rate / max_delay_rate` |
| `Deadlines.coolingOffDeadline / subcontractPaymentDeadline` | `cooling_off_deadline($受領日, $種類)`（`COOLING_DOOR_TO_DOOR(1)` … `COOLING_BUSINESS_OPPORTUNITY(6)`）`/ subcontract_payment_deadline` |
| `CourtFee.baseFee / suitFee / paymentOrderFee` | `court_base_fee / suit_fee($訴額, $区分, $被告の数) / payment_order_fee($訴額, $電子)`（区分は `COURT_OLD(0) COURT_NEW_PAPER(1) COURT_NEW_ELECTRONIC(2)`） |
| `Copayment.ratio / copay` | `HikariKit::Medical::ratio($生年月日, $受診日, $所得)`（`INCOME_GENERAL(0) INCOME_CERTAIN(1) INCOME_ACTIVE(2)`）`/ copay` |
| `HighCostMedical.limit / outpatientLimit / annualLimit`・`Tier` | `high_cost_limit($診療月, $区分, $総医療費, $多数回) / outpatient_limit / annual_limit($診療月, $区分, $外来か)`（区分は `TIER_UNDER70_A(0)` … `TIER_OVER70_LOW1(15)`） |
| `MedicalCodes.*` | `score_table_number / facility_check_digit / is_valid_facility_code($都道府県, $7桁) / is_valid_facility_code10 / is_valid_public_expense_number / is_valid_recipient_number` |
| `DepositTax.nationalTax / localTax / net` | `HikariKit::Finance::national_tax / local_tax / net_interest` |
| `DailyInterest.interest` | `daily_interest($元本, $利率, $開始, $終了, $両端入れ, $うるう年)` |
| `Loan.equalPrincipal / annuityPayment / annuity` | `equal_principal($借入額, $利率, $回数, $端数を初回に) / annuity_payment / annuity($借入額, $利率, $回数 [, $返済額])` |

## テスト

```sh
cd perl
./build.sh        # prove -l t（取得する依存はありません）
```

- 正解表は `HIKARIKIT_VECTORS`（環境変数）か、無ければ `../tests/vectors` から読みます。
- `t/dates.t`（和暦・祝日の全日照合・営業日・締め日・年齢）、`t/text.t`、`t/number.t`（検査用数字・電話・郵便・公的コード）、`t/money.t`（端数処理・外税・内税・インボイス・漢数字・3 桁区切り）、`t/zengin_file.t`（全銀ファイルの書き出し・読み込み）、`t/tax.t`（所得税・退職所得・贈与税・延滞税・印紙税・簡易課税）、`t/law.t`（期間・相続分・利率と利息・期限・訴訟手数料）、`t/medical.t`（自己負担・高額療養費・医療機関コード）、`t/finance.t`（預金利息の税・日割り利息・返済予定表）。
- 埋め込みデータ（`lib/HikariKit/Text/Cp932Table.pm`・`lib/HikariKit/Number/PhoneAreaTable.pm`）は `python3 tools/embed_more.py perl` で生成したもので、手で直しません。

CPAN 形式でも置けます（`perl Makefile.PL && make test`）。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `lib/HikariKit/Tsugo.pm`・`Shokomi.pm`・`Doitsu.pm` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `HikariKit::Doitsu::score_pair`・`cluster_group`・`cluster_pairs`（結果はハッシュ参照・配列参照）。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。

## 日付の拡充・旧暦（`DatesCalc`・`DatesText`・`DatesCalendar`・`Koyomi`）

日付の計算・読み書き・会社のカレンダー・旧暦の 4 モジュール（76 関数）。仕様は `docs/dates-ext.md`・`docs/koyomi.md`（配布物では `説明書_日付の拡充モジュール.md`・`説明書_旧暦モジュール.md`）。
日付は 0001-01-01 を 1 とする通日の整数で計算します（先発グレゴリオ暦・浮動小数点なし。64 ビット整数の Perl が前提）。範囲は 0001-01-01〜9999-12-31（外は RANGE）。
引数の日付は `'YYYY-MM-DD'` か `[年, 月, 日]`、戻り値の日付は `'YYYY-MM-DD'`。エラーは `HikariKit::Error`（`kind` が RANGE / INVALID / PARSE）。
一覧は配列参照（要素は日付の文字列・整数・文字列）、表は配列参照の配列参照。値が無いときは `undef`。真偽は 1 / 0。

| モジュール | 使い方の例 |
|---|---|
| `HikariKit::DatesCalc`（日付の計算。依存: `Dates`） | `HikariKit::DatesCalc::add_months('2026-01-31', 1)`（→ 2026-02-28）・`fiscal_year($date, 4)`・`diff_ymd($a, $b)`（→ `[年, 月, 日]`）・`list_days($a, $b, 31)`・`era_of($date)`・`year_from_code('504', 0)`（→ 2022）・`from_code('5040401', 0)`・`to_code($date, 1)`・`code_to_ymd('5080401')`（→ '20260401'。逆は `ymd_to_code`）・`format_with_rule($date, 0, 1)`（元号の番号つきの和暦。切り替えは 0 法律どおり・1 年度）・`eto_of_year(2026)`・`school_grade($birth, $on)` |
| `HikariKit::DatesText`（日付の読み書き。依存: `DatesCalc`） | `parse_date('令和8年1月5日（月）')`・`format_date($date, 'ggge年m月d日(aaa)')`・`format_range($a, $b, 1)`・`parse_year_month`・`format_year_month` |
| `HikariKit::DatesCalendar`（会社のカレンダー。依存: `DatesCalc`） | `add_business_days($date, 3, 'base=std;weekly=wed')`・`is_business_day`・`closed_reason`・`count_business_days`・`add_business_minutes('2026-12-10 16:30', 90, '09:00-12:00,13:00-18:00', 'base=std')`・`holiday_list_year(2026)`・`holiday_list_range`・`next_holiday`。定義の誤りは INVALID で、例外の `where` に場所 |
| `HikariKit::Koyomi`（旧暦・六曜・二十四節気・雑節。依存: `DatesCalc`） | `lunar_date($date)`（→ `[年, 月, 閏, 日]`）・`rokuyo`・`solar_term`・`solar_terms_of_year(2026)`・`zassetsu_of_year(2026)`。範囲は 1873-01-01〜2099-12-31 |

関数 id と関数名は 1 対 1（祝日の一覧だけ `dates.holidays.list_year` → `holiday_list_year`・`list_range` → `holiday_list_range`）。内部の部品は `HikariKit::DatesCalc::Core`（共通の通日の計算・エラー）。
旧暦の表（`lib/HikariKit/Koyomi/Tables.pm`）は `python3 ../tools/embed_koyomi.py --lang perl` の生成物で、手で直しません（`--check` で最新か確かめられます）。表を引くだけで、天文の計算はしません。
テストは `t/dates_calc.t`・`t/dates_text.t`・`t/dates_calendar.t`・`t/koyomi.t`（正解表 `dates_ext_*.tsv`・`koyomi_*.tsv` を、見出しの `fn` 列で関数を選んで全件照合）。

## 業務ロジックの拡充 グループ A（時刻・勤怠・文字コード・移行・自治体ほか 23 モジュール・286 関数）

`time`・`dates_terms`・`kintai`・`encoding`・`text_check`・`fixed`・`csv`・`numtext`・`allocate`・`kinshu`・`decimal_format`・`units`・`migrate`・`codemap`・`reconcile_totals`・`delta`・`validate`・`chihouzei`・`kokuho`・`fukushi`・`gyousei`・`shuunou` と、内部の `bizcore`（共通部品）・`jichitai`（自治体・公務の共通部品）。
各モジュールは `lib/HikariKit/` に 1 ファイル（`Time.pm`・`DatesTerms.pm`・`Kintai.pm`・`Encoding.pm`・`TextCheck.pm`・`Fixed.pm`・`Csv.pm`・`Numtext.pm`・`Allocate.pm`・`Kinshu.pm`・`DecimalFormat.pm`・`Units.pm`・`Migrate.pm`・`Codemap.pm`・`ReconcileTotals.pm`・`Delta.pm`・`Validate.pm`・`Chihouzei.pm`・`Kokuho.pm`・`Fukushi.pm`・`Gyousei.pm`・`Shuunou.pm`）。
`use HikariKit;` では読み込まれません。使うモジュールを `use HikariKit::Time;` のように個別に読み込みます（取り出したモジュールだけで動きます）。

- 関数は `モジュール::クラス_関数`（関数 id `time.clock.parse` → `HikariKit::Time::clock_parse`、`allocate.split.by_ratio` → `HikariKit::Allocate::split_by_ratio`）。
  一覧は配列参照、表は配列参照の配列参照、日付は `'YYYY-MM-DD'`、時刻は `'HH:MM'`、真偽は 1 / 0、値が無いときは `undef`。バイト列は 0〜255 の文字だけの文字列。
- エラーは `HikariKit::Error`（`kind` が RANGE / INVALID / PARSE / PROTOCOL、場所つきの INVALID は `where`）。
- 途中の値が 64 ビットを超える計算（按分・利息・桁の多い小数・合計）は `HikariKit::Bizcore` の `imul`・`iadd`・`isub`・`divmod`・`round_div`・`muldiv`（必要なときだけコアの `Math::BigInt` に切り替え、答えが 64 ビットに入れば普通の整数で返す）を通します。浮動小数点は使いません。
- 文字コードの表（`lib/HikariKit/Encoding/Cp932Data.pm`・`EbcdicData.pm`）は `python3 ../tools/embed_encoding.py` の生成物で、手で直しません（`--check` で最新か確かめられます）。EBCDIC の表は ICU のデータ（Unicode License v3）で、権利表示を添えてあります（`LICENSE-THIRD-PARTY.md` の 5）。変換は埋め込んだ表だけで行い、`Encode`・`iconv` は使いません。SHA-256（`reconcile_totals`）はコアの `Digest::SHA` を使います。
- 実行役の関数の表は `runner/mods/<モジュール>.pl`（`runner/runner.pl` が自動で読み込み、読み込めないモジュールの関数は `!PROTOCOL` で断ります）。
- テストは `t/<モジュール>.t`（`t/lib/Wire.pm` が、正解表 `<モジュール>_*.tsv` の値を実行役と同じ読み方で読み、全件照合）。

## 業務ロジックの拡充 グループ B（集計・階層・帳票・公務員の給与・社会保険・在庫・決済・通販・予約ほか 20 モジュール・338 関数）

`stats`・`ranking`・`aggregate`・`ratio`・`tree`・`bom`・`hiercode`・`report`・`koumuin_kyuyo`・`koumuin_teate`・`kimatsu_kinben`・`kyousai`・`taishoku_teate`・`tokubetsushoku`・`shaho`・`zaiko`・`kessai`・`tsuhan`・`yoyaku`・`compound`。
各モジュールは `lib/HikariKit/` に 1 ファイル（`Stats.pm`・`Ranking.pm`・`Aggregate.pm`・`Ratio.pm`・`Tree.pm`・`Bom.pm`・`Hiercode.pm`・`Report.pm`・`KoumuinKyuyo.pm`・`KoumuinTeate.pm`・`KimatsuKinben.pm`・`Kyousai.pm`・`TaishokuTeate.pm`・`Tokubetsushoku.pm`・`Shaho.pm`・`Zaiko.pm`・`Kessai.pm`・`Tsuhan.pm`・`Yoyaku.pm`・`Compound.pm`）。
`use HikariKit;` では読み込まれません。使うモジュールを `use HikariKit::Stats;` のように個別に読み込みます。依存は `HikariKit::Bizcore`（と `Bizcore::Scaled`）、日付を使うものは `DatesCalc`・`DatesCalendar`・`DatesTerms`、`tsuhan` は `Allocate`、公務員の 6 モジュールは `KoumuinKyuyo::Base`（共有の部品）。

- 関数は、関数 id の最後の語（`stats.basic.mean` → `HikariKit::Stats::mean`）。
  1 つのモジュールの中で名前が重なる 6 モジュール（`koumuin_teate`・`kimatsu_kinben`・`taishoku_teate`・`tokubetsushoku`・`shaho`・`compound`）は、区分ごとのパッケージ（`HikariKit::KoumuinTeate::Fuyo::amount`）。
  Perl の組み込み関数と名前が重なるものは末尾に `_` を付けます（`Hiercode::join_`・`sort_`、`Ratio::index_`）。
  一覧は配列参照、表は配列参照の配列参照、日付は `'YYYY-MM-DD'`、真偽は 1 / 0、値が無いときは `undef`。
- `compound`（複利・積立）の理論の計算は `(b+a)^n`（最大で約 24,300 ビット）をコアの Math::BigInt で正確に求めます（利率は 0.001% 単位の整数）。
- 小数の一覧・固定小数の計算は Math::BigInt（途中の値が 64 ビットを超えても、答えが入れば普通の整数で返す）。浮動小数点は使いません。
- 俸給表（`KoumuinKyuyo/Tables.pm`）・共済の等級（`Kyousai/Tables.pm`）・社会保険の料率と源泉徴収税額表（`Shaho/Tables.pm`）は `python3 ../tools/embed_koumuin_tables.py`・`embed_shaho_tables.py` の生成物で、手で直しません（`--check` で最新か確かめられます）。
- 実行役の関数の表は `runner/mods/<モジュール>.pl`、テストは `t/<モジュール>.t`（`t/lib/Wire.pm` が正解表 `<モジュール>_*.tsv` を全件照合）。
