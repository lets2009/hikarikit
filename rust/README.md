# JP Hikari Kit Rust 版

日付・文字・番号・金額・ファイル形式（全銀）・税金・法律・医療・金融の定番処理を、外部クレートなし（標準ライブラリだけ）で提供します。
動作は Java 版と同じで、全言語共通の正解表（`../tests/vectors/`）で全件照合しています。
各モジュールの仕様は `../docs/date.md`・`../docs/text.md`・`../docs/number.md`・`../docs/money.md`・`../docs/file.md`・`../docs/tax.md`・`../docs/law.md`・`../docs/medical.md`・`../docs/finance.md` を見てください。

- クレート名 `hikarikit`、edition 2021、依存なし
- 対応する Rust: **1.70 以上**（`OnceLock` を使うため。実機の確認は cargo 1.100）
- 浮動小数点は使わず、整数だけで計算します（金額は `i64`、途中の積は `i128`）

## 使い方

`Cargo.toml` に次のように書くか、`src/` を自分のプロジェクトに入れます。

```toml
[dependencies]
hikarikit = { path = "hikarikit/rust" }
```

### 日付（`hikarikit::dates`）

日付は年月日だけを持つ `Date`（`Copy`）です。時刻やタイムゾーンには左右されません。
失敗は `DateError`（`kind()` が `Range`・`Invalid`・`Parse`）で返ります。

```rust
use hikarikit::dates::{self, Adjust, BusinessCalendar, Date, Style};

let d = Date::new(2026, 12, 9)?;
dates::format(d)?;                          // "令和8年12月9日"
dates::format_style(d, Style::AlphaPad)?;   // "R08.12.09"
dates::parse("R1.5.1")?;                    // 2019-05-01
dates::name_of(Date::new(2027, 1, 1)?)?;    // Some("元日")

let cal = BusinessCalendar::government()    // 土日祝＋12/29〜1/3 休み
    .with_closed_days([Date::new(2026, 8, 13)?]);
cal.add_business_days(d, 3)?;               // 3 営業日後
cal.payment_date(d, 20, 1, 10, Adjust::Following)?;   // 20 日締め翌月 10 日払い
dates::age(Date::new(2000, 2, 29)?, d)?;    // 満年齢
```

公開する主なもの: `Date`・`Weekday`・`Era`・`Style`・`Adjust`・`BusinessCalendar`（`OFF_*` 定数つき）、
関数 `era_of`・`era_year`・`to_date`・`format`・`format_style`・`parse`・`name_of`・`is_holiday`・`age`・`school_entry_year`。

### 文字（`hikarikit::text`）

```rust
use hikarikit::text::{cp932, kana, zengin};

kana::to_hankaku("ＡＢＣ　ガ", kana::ALL);            // "ABC ｶﾞ"
kana::to_zenkaku("ｶﾞｷﾞ", kana::KANA);                 // "ガギ"
zengin::to_zengin("ヤマダ タロウ", false)?;           // "ﾔﾏﾀﾞ ﾀﾛｳ"
zengin::account_name("株式会社ユウチヨシヨウジ", false)?;   // "ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ"
cp932::find_non_cp932("あい𠮷う");                    // Some(2)
cp932::to_cp932_safe("〜");                           // "～"
```

失敗は `TextError`（`index()` が変換できなかった文字の位置。コードポイント単位・0 始まり）。

### 番号（`hikarikit::number`）

```rust
use hikarikit::number::{check_digits, phone, public_codes};

check_digits::is_valid_my_number("123456789018");     // true
check_digits::gtin_check_digit("490123456789")?;      // JAN の検査用数字
phone::format_phone("０３－１２３４－５６７８")?;     // 固定電話は総務省の番号指定状況で区切る
phone::format_postal_code("〒1000001")?;              // "100-0001"
public_codes::is_valid_local_government_code("010006");
public_codes::prefecture_name("13");                  // Some("東京都")
```

失敗は `NumberError`。`is_valid_*` は形式の検査だけで、不正な入力は false です。

### 金額（`hikarikit::money`）

金額は円の整数（`i64`、絶対値 1,000 兆円未満）。失敗は `MoneyError`。

```rust
use hikarikit::money::{kanji, tax, Rounding};
use hikarikit::money::tax::Line;

tax::round(25, 10, Rounding::HalfEven)?;               // 2（銀行型）
tax::tax_of_net(1000, 10, Rounding::Down)?;            // 100（外税）
tax::tax_in_gross(1100, 10, Rounding::Down)?;          // 100（内税）
tax::invoice(&[Line::new(10, 1000), Line::new(8, 500)], false, Rounding::Down)?;  // 税率ごとに 1 回だけ端数処理
kanji::to_daiji(12345)?;                               // "壱万弐千参百四拾五"
kanji::receipt_amount(12345)?;                         // "金壱万弐千参百四拾五円也"
kanji::with_commas(-1234567)?;                         // "-1,234,567"
```

端数処理は `Rounding::{Down, HalfUp, Up, HalfEven}`（`code()`・`of_code()` で C 版などの番号と行き来できます）。

### ファイル形式（`hikarikit::zengin`）

全銀協規定形式の振込ファイル（総合振込・給与振込・賞与振込。120 桁・JIS X 0201）の作成と読み込み。
名前は既存の `text::zengin` で全銀カナに自動変換し、桁数を超えるとエラー（切り詰めません）。
失敗は `FileError`（`record()` が何レコード目か、`field()` がどの項目か）。

```rust
use hikarikit::zengin::{self, Header, Newline, Transfer};

let h = Header { client_code: "1234567890".into(), client_name: "カ）テスト".into(), date: "1225".into(),
    bank_code: "0288".into(), branch_code: "220".into(), account_number: "5000001".into(), ..Header::default() };
let t = Transfer { bank_code: "0288".into(), branch_code: "110".into(), account_number: "8000001".into(),
    receiver_name: "マルマル（カ".into(), amount: "100000".into(), ..Transfer::default() };
let bytes = zengin::write(&h, &[t])?;                  // 改行 CRLF。zengin::write_with で LF・なしも選べる
let c = zengin::read(&bytes)?;                         // c.header・c.transfers
```

### 税金（`hikarikit::tax`）

金額は `i64`（0 以上 1,000 兆円未満）、日付は `hikarikit::dates::Date`。失敗は `TaxError`。

```rust
use hikarikit::dates::Date;
use hikarikit::tax::{gift_tax, income_tax, late_tax, retirement, simplified, stamp_tax};
use hikarikit::tax::stamp_tax::StampKind;

income_tax::income_tax(5_000_000)?;                    // 所得税（速算表）
income_tax::withholding_on_remuneration(100_000)?;     // 報酬の源泉徴収（10.21%）
retirement::service_years(Date::new(2016, 4, 1)?, Date::new(2026, 3, 31)?)?;  // 勤続年数
gift_tax::gift_tax(5_000_000, 0)?;                     // 贈与税（一般・特例）
late_tax::late_tax(1_000_000, d1, d1, d2)?;            // 延滞税（割合は 2027 年分まで）
stamp_tax::stamp_tax(StampKind::No2, Some(3_000_000), made)?;   // 印紙税
simplified::deemed_purchase_rate(5)?;                  // みなし仕入率 50
```

退職所得は `retirement::{deduction, taxable_income, withholding, withholding_without_declaration}`（区分は `RetirementKind`）。

### 法律（`hikarikit::law`）

金額は `i64`（円）、日付は `hikarikit::dates::Date`、利率は 0.01% 単位（300 = 年 3%）。失敗は `LawError`。

```rust
use hikarikit::dates::Date;
use hikarikit::law::court_fee::{self, Kind};
use hikarikit::law::deadlines::{self, CoolingOffKind};
use hikarikit::law::inheritance::{self, Descendant};
use hikarikit::law::period::{self, HolidayRule, Unit};
use hikarikit::law::{interest, Fraction};

let d = Date::new(2026, 12, 8)?;
period::end(d, 1, Unit::Month, false, HolidayRule::Civil)?;   // 期間の満了日（民法 138〜143 条）
period::deadline_before(d, 14)?;                               // 「14 日前までに」の最終日
interest::legal_rate(d, false)?;                               // 300（年 3%）
interest::interest(1_000_000, 300, d, Date::new(2027, 12, 7)?, false)?;   // 日割り利息
interest::max_interest_rate(500_000)?;                         // 1800（利息制限法）
deadlines::cooling_off_deadline(d, CoolingOffKind::DoorToDoor)?;   // クーリング・オフの最終日
court_fee::suit_fee(1_000_000, Kind::NewPaper, 1)?;            // 訴え提起の手数料
let shares = inheritance::legal_shares(true, &[Descendant::alive(), Descendant::alive()], 0, &[])?;
shares[0].fraction.to_string();                                // "1/2"（spouse）。分数は Fraction
```

### 医療（`hikarikit::medical`）

```rust
use hikarikit::dates::Date;
use hikarikit::medical::codes;
use hikarikit::medical::copayment::{self, Income};
use hikarikit::medical::high_cost::{self, Tier};

let birth = Date::new(1950, 4, 1)?;
copayment::ratio(birth, Date::new(2026, 12, 9)?, Income::General)?;   // 10（%）
copayment::copay(12_345, 30)?;                                 // 窓口負担 3,700
high_cost::limit(Date::new(2026, 9, 1)?, Tier::Under70U, 1_000_000, false)?;   // 高額療養費の限度額
codes::facility_check_digit("34", "071236")?;                  // 医療機関コードの検証番号
codes::is_valid_public_expense_number("01234567");             // 公費負担者番号の検査
```

高額療養費の表は平成 30 年 8 月〜令和 9 年 7 月の診療月だけ（外は `MedicalError`）。失敗は `MedicalError`。

### 金融（`hikarikit::finance`）

```rust
use hikarikit::dates::Date;
use hikarikit::finance::{daily_interest, deposit_tax, loan};

deposit_tax::national_tax(10_000)?;                            // 所得税・復興特別所得税 15.315%
deposit_tax::net(10_000)?;                                     // 手取り
daily_interest::interest(1_000_000, 100, Date::new(2026, 1, 1)?, Date::new(2026, 12, 31)?, true, false)?;
let rows = loan::annuity(30_000_000, 150, 420)?;               // 元利均等（毎月 91,855 円）
loan::equal_principal(30_000_000, 150, 420, true)?;            // 元金均等（端数は初回）
```

返済予定表は `Vec<loan::Row>`（`number`・`payment`・`principal`・`interest`・`balance`）。失敗は `FinanceError`。

### 名寄せ（`hikarikit::nayose`）

名寄せ・突合・入金消込の土台になる、ゆれをそろえる処理。仕様は `../docs/nayose.md`。
flags は `i32`（足し合わせ。`WIDTH`・`COMPAT`・`KANJI`・`SPACE`・`CASE`・`HYPHEN`・`SYMBOL`・`KANA_LOOSE`、`STANDARD`=63・`LOOSE`=255）。
flags が 0〜255 の外、corp_mode が 0〜2 の外のときは `NayoseError`（正解表の `!INVALID`）。

```rust
use hikarikit::nayose::{self, CORP_REMOVE, CORP_UNIFY, STANDARD};

nayose::normalize_text("ＡＢＣ　ｶﾞ", STANDARD)?;               // "ABCガ"
nayose::normalize_company("(株)サンプル", STANDARD, CORP_UNIFY)?;   // "株式会社サンプル"
nayose::normalize_company("サンプル商事㈱", STANDARD, CORP_REMOVE)?; // "サンプル商事"
let p = nayose::company_parts("株式会社サンプル");              // p.kind=1・p.position=1（前）・p.body="サンプル"
nayose::normalize_person("山　田　太　郎", STANDARD)?;
nayose::normalize_kana("やまだ", nayose::KANA_LOOSE)?;
nayose::normalize_address("東京都千代田区一丁目二番三号", 0)?;
nayose::standard_kanji("髙橋");                                 // "高橋"
```

## テスト

```sh
./build.sh
```

`cargo clippy`（あれば）→ `cargo test` を、警告をエラー扱い（`-D warnings`）で流します。
`tests/` の 14 本（`dates_calc_vectors.rs`・`dates_text_vectors.rs`・`dates_calendar_vectors.rs`・`koyomi_vectors.rs` を含む。`dates_vectors.rs`・`text_vectors.rs`・`number_vectors.rs`・`money_vectors.rs`・`zengin_vectors.rs`・`tax_vectors.rs`・`law_vectors.rs`・`medical_vectors.rs`・`finance_vectors.rs`・`nayose_vectors.rs`）が正解表を全件照合します。

- 正解表の場所: 環境変数 `HIKARIKIT_VECTORS`、無ければ `../tests/vectors`
- Rust は `cargo` を `PATH` に通すか、`RUSTUP_HOME`・`CARGO_HOME` を環境変数で指定します
- ビルド生成物は `rust/target/`（コミットしません）

## 埋め込みデータ

`src/nayose/tables.rs`（名寄せの表）は `tools/embed_nayose_rust.py` が `tests/vectors/nayose_table_*.tsv` から生成します。
`src/koyomi/tables.rs`（旧暦・二十四節気・雑節の表）は `tools/embed_koyomi.py --lang rust` が `tests/vectors/koyomi_table_*.tsv` から生成します。
`src/text/cp932_table.rs`（CP932 の文字表）と `src/number/phone_area_table.rs`（市外局番の規則）は
`tools/embed_more.py rust` が生成します。手で編集しないでください。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `src/tsugo/`・`src/shokomi/`・`src/doitsu/` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `hikarikit::doitsu::{score_pair, cluster_group, cluster_pairs}`（エラーは `DoitsuError`）。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。

## 日付の拡充・旧暦（`dates_calc`・`dates_text`・`dates_calendar`・`koyomi`）

82 関数（日付の計算 53・読み書き 5・会社のカレンダー 18・旧暦 6）。日付は `Date`（年月日だけ）で受け渡し、範囲は 0001-01-01〜9999-12-31 です。
計算は 0001-01-01 を 1 とする通日の整数（`i64`）で行い、浮動小数点は使いません。エラーは日付モジュールと同じ `DateError`
（`kind()` が RANGE・INVALID・PARSE）。カレンダーの定義の誤りだけ `CalendarError`（`location()` に場所。実行役では `!INVALID@yearly:2`）です。
`dates_calc::base` は、ほかの 3 つのモジュールが使う部品（通日の計算・元号・祝日の引き口）です。

```rust
use hikarikit::dates_calc::{self, Date};
use hikarikit::{dates_calendar, dates_text, koyomi};

let d = Date::new(2026, 1, 31)?;
dates_calc::add_months(d, 1, dates_calc::END_CLAMP)?;             // 2026-02-28
dates_calc::diff_ymd(d, Date::new(2027, 3, 1)?)?;                 // vec![1, 1, 1]
dates_text::parse_date("令和8年12月10日（木）")?;                  // 2026-12-10
dates_text::format_date(Date::new(2026, 12, 10)?, "ggge年m月d日(aaa)")?; // 令和8年12月10日(木)
dates_calendar::add_business_days(Date::new(2026, 12, 25)?, 3, "base=std")?; // 2026-12-30
dates_calendar::closed_reason(Date::new(2026, 12, 12)?, "base=std")?;       // Some("土曜")
koyomi::rokuyo(Date::new(2026, 12, 10)?)?;                         // "赤口"
dates_calc::year_from_code("504", 0)?;                            // 2022（元号の番号 5 令和 + 年 04）
dates_calc::to_code(Date::new(2022, 4, 1)?, 0)?;                  // "5040401"（from_code は逆。rule 1 は年度で切り替え）
dates_calc::code_to_ymd("5080401", 0)?;                          // "20260401"（ymd_to_code は逆）
dates_calc::format_with_rule(Date::new(2020, 1, 15)?, 0, 1)?;     // "平成32年1月15日"
```

- 一覧は `Vec<Date>`・`Vec<i64>`・`Vec<String>`、表は `Vec<Vec<String>>`。3,700 個を超える一覧は RANGE。値が無い戻り値（休みの理由・節気）は `Option`。
- 祝日の一覧は `dates_calendar::holidays_list_year`・`holidays_list_range`・`next_holiday`。
- 旧暦の表は `src/koyomi/tables.rs`（生成物）。初回の呼び出しで 1 回だけ読みます（`OnceLock`）。

## 拡充 A（共通部品・時刻・勤怠・文字コード・数・単位・データ移行・自治体・収納）

`bizcore`（共通部品。内部）・`jichitai`（自治体・公務の共通部品。内部）と、次の 22 モジュール 286 関数（`docs/porting-guide-4.md` の第 4 期）:
`time`・`dates_terms`・`kintai`・`encoding`・`text_check`・`fixed`・`csv`・`numtext`・`allocate`・`kinshu`・`decimal_format`・`units`・
`migrate`・`codemap`・`reconcile_totals`・`delta`・`validate`・`chihouzei`・`kokuho`・`fukushi`・`gyousei`・`shuunou`。
関数 id の 2 つ目の語がサブモジュール、3 つ目が関数（`stats.basic.mean` → `hikarikit::stats::basic::mean`）。戻り値は `Result<_, hikarikit::bizcore::Error>`
（`kind()` が RANGE・INVALID・PARSE・PROTOCOL、`location()` が場所。実行役では `!INVALID@場所`）。日付は `Date`。浮動小数点・外部クレートは使いません。

- 端数処理（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型・4 五捨六入。負の数は 0 を中心に対称）は `bizcore::round_div`・`muldiv`（128 ビットの積）。
  128 ビットに収まらない計算（桁の多い小数の合計・2 乗の和など）は `bizcore::Big`（自前の小さな多倍長）。SHA-256（`reconcile_totals`）も自前です。
- 文字コード（`encoding`）の CP932・EBCDIC の表は `src/encoding/tables.rs`（`tools/embed_encoding.py` の生成物。ICU の表を含むので権利表示つき）。変換は埋め込んだ表だけで行います。

```rust
use hikarikit::{kinshu, numtext, time, chihouzei};

kinshu::count::calc(12345, &[10000, 5000, 1000, 500, 100, 50, 10, 5, 1])?;   // [1, 0, 2, 0, 3, 0, 4, 1, 0]
numtext::parse::amount("3億5,000万円", 0)?;                                   // 350000000
time::clock::parse("午後3時30分")?;                                           // "15:30"
chihouzei::round::tax(123_456)?;                                             // 123400
```

正解表（`tests/vectors/<モジュール>_*.tsv`）の照合は `tests/<モジュール>_vectors.rs`。実行役（`runner/m_<モジュール>.rs`）の関数の表をそのまま通すので、
実行役の読み書き（`proto.rs`）も同時に確かめます（部品は `tests/wire_common/`）。

## 拡充 B（統計・順位・集計・比率・階層・部品表・帳票・公務員の給与の系統・社会保険・在庫・決済・通販・予約）

`stats`・`ranking`・`aggregate`・`ratio`・`tree`・`bom`・`hiercode`・`report`（小数の一覧の部品は `bizcore::scaled`）、
`koumuin_kyuyo`・`koumuin_teate`・`kimatsu_kinben`・`kyousai`・`taishoku_teate`・`tokubetsushoku`（共通部品は `koumuin_kyuyo::base`。俸給表・標準報酬の表は `tables.rs`＝生成物）、
`shaho`（料率・税額表は `tables.rs`＝生成物）・`zaiko`・`kessai`・`tsuhan`・`yoyaku`。関数の id `module.group.fn` が `hikarikit::module::group::fn` に対応します。
日付は通日（0001-01-01 = 1）の `i64`、金額・件数は `i64`、小数は文字列（浮動小数点は使いません）。128 ビットを超える途中の値は `bizcore::Big` で計算し、答えが 64 ビットに入れば返します。

```rust
use hikarikit::{shaho, stats};

let v: Vec<String> = ["1", "2", "4"].iter().map(|s| s.to_string()).collect();
stats::basic::mean(&v, 2, 1)?;        // Some("2.33")（小数点以下 2 桁・四捨五入）
shaho::grade::of(0, 62_999)?;         // 1（健康保険の標準報酬月額の等級）
```

正解表の照合は `tests/<モジュール>_vectors.rs`（実行役の関数の表 `runner/m_<モジュール>.rs` を通します）。

## 複利・積立（`compound`）

`compound`（8 関数）: 複利の元利合計・実質年利・現在価値（`compound::interest::{total, effective_rate, present_value}`）、預金の複利＝税引後（`compound::deposit::{summary, table}`）、
積立の満期額・目標額に届く積立額の逆算・明細（`compound::saving::{future_value, required_payment, table}`）。仕様は `docs/compound.md`・`docs/compound-design.md`、依存は `bizcore` だけ。
利率は 0.001% 単位の整数（1500 = 年 1.5%。`finance` の 0.01% 単位とは別）。実務の計算（期ごとの端数処理）は `muldiv`、理論の計算（`(b+a)^n` が最大約 24,300 ビット）は `bizcore::Big` で、浮動小数点は使いません。
正解表の照合は `tests/compound_vectors.rs`。

```rust
use hikarikit::compound::interest;

interest::total(1_000_000, 1000, 120, 1, 1, 1)?; // 100 万円・年 1%・10 年・年複利・理論・四捨五入 → 1104622
```
