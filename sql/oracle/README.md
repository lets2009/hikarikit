# JP Hikari Kit SQL 版（Oracle）

日本の業務計算の部品（和暦・祝日・営業日・全角半角・全銀カナ・番号の検査・消費税・漢数字ほか）を、
Oracle のストアド関数（PL/SQL）として使えるようにしたものです。手本は Java 版で、全言語共通の正解表（`tests/vectors/`）と全件照合しています。

- 対応版: **Oracle Database 19c 以上**（識別子が 128 文字までの 12.2 以降の機能だけを使い、19c で使えない構文は使っていません）。
  確認した版は下の「テスト」の表のとおりです。**19c そのものでの実機確認はまだです**（19c の軽い Docker イメージが無いため、19c 相当の構文だけで書き、23ai 系で確認しています）。
- 文字コード: データベースは **AL32UTF8**、文字列は **VARCHAR2**（NVARCHAR2 は使いません）。クライアントも `NLS_LANG=AMERICAN_AMERICA.AL32UTF8` にしてください。
- 名前の空間（スキーマ）は `HIKARIKIT`。**利用者が呼ぶ名前は、関数の一覧（`catalog/functions.json`）の id の `.` を `_` にしたもの**（例 `dates.wareki.format` → `hikarikit.dates_wareki_format`）。
  すべてスキーマ直下の独立した関数（スタンドアロン関数）です。パッケージ経由ではないので、`select hikarikit.dates_wareki_format(date '2026-12-10') from dual` のように呼べます。
- 収録: **日付（dates）・文字（text）・番号（number）・金額（money）・税金（tax）・法律（law）・医療（medical）・金融（finance）・名寄せ（nayose）**。
- ファイル形式（全銀ファイルの作成・読み込み）は SQL 版の対象外です（バイト列の組み立てはデータベースの外でするものです）。

## 入れ方

```sh
# 1. スキーマ（ユーザー）を作る（DBA で）。既に使うユーザーがあればそのスキーマに入れてもよいが、名前は HIKARIKIT にすること
sqlplus system@... <<'SQL'
create user hikarikit identified by "好きなパスワード" quota unlimited on users;
grant connect, resource to hikarikit;
SQL
# 2. HIKARIKIT で接続して流す（途中でエラーが出れば止まり、最後にコンパイルエラーの有無を確かめる）
export NLS_LANG=AMERICAN_AMERICA.AL32UTF8
sqlplus hikarikit@... @sql/oracle/hikarikit.sql
```

`hikarikit.sql` は `src/*.sql` を順につないだ 1 ファイルです（`python3 tools/sql/gen_oracle.py install` で作り直せます）。
入れ直すときは `drop user hikarikit cascade;` でユーザーごと消してから作り直します。最後に、関数と型を `PUBLIC` に実行許可します（使わせる人を絞るなら `src/99_finish.sql` の末尾を直してください）。

| ファイル | 中身 |
|---|---|
| `src/00_schema.sql` | 型（`date_list`・`money_line`・`money_line_list`・`money_invoice_row`・`money_invoice_list`）、エラーの決まり（パッケージ `UF_ERR`）、文字の補助（`UF_CHAR`） |
| `src/10_tables_number.sql` `10_tables_text.sql` | 埋め込みデータの表（市外局番／CP932・口座名義の略語）。モジュールごとに分けてあり、選んだモジュールの分だけ入ります |
| `src/12_tables_nayose.sql` | 名寄せの型（`nayose_parts_row`・`nayose_parts_list`）と表（`nayose_compat`・`nayose_kanji`・`nayose_kana`・`nayose_corp`・`nayose_corp_variant`） |
| `src/20_dates.sql` `30_text.sql` `40_number.sql` `50_money.sql` `70_nayose.sql` | 各モジュール（内部用パッケージ `UF_DATES`・`UF_TEXT`・`UF_NUMBER`・`UF_MONEY`・`UF_INT`（日付のファイルにある）・`UF_TAX`・`UF_LAW`・`UF_MEDICAL`・`UF_FINANCE`・`UF_NAYOSE` ＋ 公開の関数。`62_law.sql` は型 `law_share_row`・`law_share_list`、`66_finance.sql` は型 `finance_loan_row`・`finance_loan_list` も作る） |
| `src/90_data_number.sql` `91_data_text.sql` | 埋め込みデータの中身（市外局番／CP932・口座名義の略語。`tools/sql/gen_oracle.py data` の生成物。手で直さない） |
| `src/92_nayose_data.sql` | 名寄せの表の中身（`tools/sql/oracle_nayose.py` の生成物。手で直さない） |
| `src/99_finish.sql` | コンパイルエラーの確認と実行許可 |

内部用の部品（名前が `UF_` で始まるパッケージ）は直接呼ばないでください。Oracle は識別子が `_` で始まれないので、PostgreSQL 版の「`_` で始まる内部用の関数」はこのパッケージに入れています。

## 使い方の例

```sql
select hikarikit.dates_wareki_format(date '2026-12-10') from dual;                       -- 令和8年12月10日
select hikarikit.dates_business_calendar_add_business_days(date '2026-12-25', 3, 15) from dual;   -- 2027-01-05（官公庁の年末年始つき）
select hikarikit.dates_business_calendar_is_business_day(date '2026-08-13', 7,
           hikarikit.date_list(date '2026-08-13')) from dual;                            -- 0（会社の休み）
select hikarikit.text_zengin_to_zengin('ヤマダ　タロウ') from dual;                       -- ﾔﾏﾀﾞ ﾀﾛｳ
select hikarikit.text_zengin_account_name('株式会社ユウチヨシヨウジ') from dual;            -- ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
select hikarikit.number_phone_numbers_format_phone('０３－１２３４－５６７８') from dual;    -- 03-1234-5678
select hikarikit.money_tax_tax_of_net(1234, 10, 1) from dual;                            -- 123
select * from table(hikarikit.money_tax_invoice(
           hikarikit.money_line_list(hikarikit.money_line(10, 1000), hikarikit.money_line(8, 500)), 0, 0));
```

## 型の決まり（PostgreSQL 版との違い）

- **真偽は NUMBER の 1（真）・0（偽）**。引数も戻り値も同じです。Oracle 19c では SQL から BOOLEAN を渡せず、BOOLEAN を返す関数は SQL から呼べないためです。
  例: `dates_holidays_is_holiday` は 1/0、`text_zengin_to_zengin(input, ext)` の `ext` も 1/0、`number_check_digits_is_valid_gtin` も 1/0。NULL は NULL か 0（下の表）。
- 整数（int・bigint）は **NUMBER**。金額は円の整数で、絶対値 1,000 兆円未満。64 ビット整数を超える値は INVALID にします（Java 版・PostgreSQL 版と同じ）。
- 日付は **DATE**（時刻の部分は無視します）。1582 年より前は Oracle の暦（ユリウス暦）に従います。祝日・和暦は 1873 年以降なので影響しません。
- 全銀カナのバイト列は **RAW**。
- 日付の配列は型 `date_list`（`hikarikit.date_list(date '2026-08-13', date '2026-08-14')`）。インボイスの明細は `money_line_list(money_line(税率, 金額), …)`。
- 引数名: Oracle の予約語・構文と重なる `mode` は `p_mode`、`year`・`month`・`day` は `p_year`・`p_month`・`p_day` と書いています（位置で渡す分には関係ありません）。
- 表を返す関数 `money_tax_invoice` は**パイプライン表関数**（`table(...)` で使い、`money_invoice_row(rate, net, tax, gross)` を税率の大きい順に返す）。

## エラー

`RAISE_APPLICATION_ERROR` で、エラー番号とメッセージの頭で種類が分かります。

| 種類 | エラー番号 | メッセージの頭 | 意味 |
|---|---|---|---|
| RANGE | `ORA-20001` | `RANGE: ` | 対応範囲の外（1873 年より前の和暦、1955〜2099 年の外の祝日など） |
| INVALID | `ORA-20002` | `INVALID: ` | 存在しない日付・不正な引数・使えない文字 |
| PARSE | `ORA-20003` | `PARSE: ` | 文字列を読み取れない |

全銀カナの変換と口座名義（`text_zengin_to_zengin`・`text_zengin_to_zengin_bytes`・`text_zengin_account_name`）だけは、使えない文字の位置
（コードポイント単位・0 始まり）が付き、`INVALID@3: …` になります。金額モジュールのエラーはすべて INVALID です（Java 版・正解表と同じ）。

### エラー番号

メッセージは `種類: [番号] 文面`（位置つきは `INVALID@3: [番号] 文面`、カレンダー定義の誤りは `INVALID@yearly:2: [番号] 文面`）です（`SQLERRM` では先頭に `ORA-20002: ` が付きます）。
番号（`HK-TAX-0001` など）は、理由ごとに付いていて、どの言語の版でも同じ誤りには同じ番号です。番号の意味・原因・直し方の一覧は `エラー番号の一覧.md`（リポジトリでは `docs/error-codes.md`）にあります。
`ORA-20001`〜`20003` の割り当て（RANGE・INVALID・PARSE）とメッセージの頭の種類は、番号が付く前と同じです。種類を頭で見分ける書き方は、そのまま使えます。

番号の取り出し方（`SQLERRM` から `[ ]` の中を取る）:

```sql
set serveroutput on
declare
    n number;
begin
    n := hikarikit.money_tax_tax_of_net(100, 101, 0);   -- 税率が範囲外
exception when others then
    dbms_output.put_line('種類 ' || regexp_substr(sqlerrm, 'ORA-2000[1-3]: ([A-Z]+)', 1, 1, null, 1)
                      || '  番号 ' || regexp_substr(sqlerrm, 'HK-[A-Z]+-[0-9]{4}'));
    -- 種類 INVALID  番号 HK-MONEY-0002
end;
/
```

- 番号は、この版が持つ関数の、起こりうるエラーすべてに付きます（番号が付く前と、止まる入力・種類・場所は同じです）。
- 次のものには番号が付きません: データベース自身のエラー（存在しない日付を `to_date` で作ったときの `ORA-018xx`・数値のあふれなど。関数に入る前、または関数の外で止まる）と、
  埋め込みデータの表が空のときの `cp932_bitmap が空です`（データを流し忘れたときの案内）。
- 空文字は Oracle では NULL なので、空文字を渡したときに手本（Python 版）と同じ番号になるとは限りません（次の節）。試験は、空文字を渡す件を種類だけで比べ、その件数を出力に出します。
- 試験（`test/`）は、手本が返す番号まで比べます（`!INVALID[HK-TAX-0001]` の形）。手本に同じ呼び出しが無い件（NULL を渡す件・日付型に入らない引数・入れ子の呼び出し）も種類だけで比べ、その件数を出力に出します。
  `HIKARIKIT_FUZZ=300 sql/oracle/build.sh` とすると、手本と同じ乱数の入力も関数ごとに最大 300 件流して、止まる・止まらない・種類・番号が同じかを比べます。

## 空文字と NULL（Oracle の決まり）

**Oracle は空文字 `''` を NULL として扱います。** そのため次のようになります。

- 結果が空文字になる関数（`text_kana_to_hankaku('')` など、空の入力・全部取り除かれる入力）は **NULL を返します**。
- 引数が NULL（＝空文字）のとき、多くの関数は NULL を返します。例外は次のとおりです。
  - `is_valid_*`・`number_phone_numbers_is_valid_phone` は 0（偽）。
  - `dates_wareki_parse`・`number_phone_numbers_format_phone`・`number_phone_numbers_format_postal_code` は、NULL・空文字を「読めない」として PARSE / INVALID にします。
  - `dates_wareki_year_from_code`・`dates_wareki_from_code` は、文字が NULL・空文字なら PARSE にします（けたの検査が先）。
  - `text_cp932_find_non_cp932` は **-1**、`text_cp932_is_cp932` は **1**（空の文字列は全部 CP932 で表せる、という意味に統一）。
  - `number_check_digits_normalize(NULL)` と `text_zengin_abbreviation(NULL)` は NULL。
  - `*_check_digit(NULL)` は INVALID（桁数の指定違い）。
- 名寄せ（`nayose_*`）は、入力が NULL（空文字）なら NULL を返します。ただし **`flags`・`corp_mode` の範囲の検査は先に行う**ので、空文字でも `flags` が 0〜255 の外なら INVALID です（`flags`・`corp_mode` が NULL なら NULL）。
  `nayose_nayose_company_parts` は NULL（空）の入力でも 1 行（種類 0・位置 0・本体 NULL）を返し、`nayose_nayose_company_parts_text` は `0|0|` になります。本体が空になる場合（法人格だけの入力）も本体は NULL です。
- 正解表で期待値が空文字の行は、**結果が NULL なら一致とみなして**照合しています（テストの `t.chk`）。期待値が空文字でないのに NULL が返れば不一致です。
  空文字と NULL を区別したい用途には使えません（Oracle の仕様のため）。

## 関数の一覧

引数は PostgreSQL 版と同じ順です。`flags` などの意味は次の表です。

- 営業日の休み `flags`（足し算）: 1=土 2=日 4=祝日 8=年末年始（12/29〜1/3） 16=銀行（12/31〜1/3）。標準（土日祝休み）=**7**、官公庁=**15**、銀行=**23**。
  `closed_days`（会社独自の休み）は `date_list`。どちらも省略でき、既定は 7 と空。
- 寄せ方 `p_mode`: 0=寄せない 1=翌営業日 2=前営業日 3=翌営業日（月をまたぐなら前） 4=前営業日（月をまたぐなら翌）
- 和暦の書式 `style`: 0=`令和元年5月1日` 1=`令和1年5月1日` 2=`R1.5.1` 3=`R01.05.01`
- 全角半角の `flags`: 1=英数字 2=記号 4=空白 8=カナ（15=全部）
- 端数処理 `p_mode`: 0=切り捨て 1=四捨五入 2=切り上げ 3=銀行型（0.5 は偶数へ）。税率 0〜100。
- 元号の番号: 1=明治 2=大正 3=昭和 4=平成 5=令和

### 日付（`dates_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `dates_wareki_format` | `(d, style = 0)` | VARCHAR2 | 和暦の文字列にする |
| `dates_wareki_parse` | `(input)` | DATE | 和暦の文字列を読む（全角・空白・`R1.5.1`・`令1.5.1` など） |
| `dates_wareki_to_date` | `(era, era_year, p_month, p_day)` | DATE | 元号・和暦年・月・日 → 日付 |
| `dates_wareki_era_code` / `dates_wareki_era_kanji` / `dates_wareki_era_year` | `(d)` / `(era)` / `(d)` | NUMBER / VARCHAR2 / NUMBER | 元号の番号・名前・和暦の年（1873-01-01 より前は RANGE） |
| `dates_holidays_name_of` | `(d)` | VARCHAR2 | 祝日・休日の名称。祝日でなければ NULL。1955〜2099 年 |
| `dates_holidays_is_holiday` | `(d)` | NUMBER | 祝日・休日なら 1 |
| `dates_business_calendar_is_business_day` | `(d, flags = 7, closed_days = date_list())` | NUMBER | 営業日なら 1 |
| `dates_business_calendar_add_business_days` | `(d, n, flags, closed_days)` | DATE | n 営業日後（負なら前。n=0 は起点のまま） |
| `dates_business_calendar_adjust` | `(d, p_mode, flags, closed_days)` | DATE | 休みの日を営業日に寄せる |
| `dates_business_calendar_count_business_days` | `(from_date, to_date, flags, closed_days)` | NUMBER | 両端を含む営業日数（from が後なら負） |
| `dates_business_calendar_payment_date` | `(d, closing_day, months_after, pay_day, p_mode, flags, closed_days)` | DATE | 締め日・支払日（0 は月末） |
| `dates_business_calendar_nth_business_day_of_month` | `(p_year, p_month, n, flags, closed_days)` | DATE | その月の n 番目（負は月末から）の営業日 |
| `dates_business_calendar_first_business_day` / `..._last_business_day` | `(p_year, p_month, flags, closed_days)` | DATE | 月初・月末の営業日 |
| `dates_ages_age` | `(birth, on_date)` | NUMBER | 満年齢（2/29 生まれは平年なら 3/1 に加算） |
| `dates_ages_school_entry_year` | `(birth)` | NUMBER | 小学校に入学する年 |

### 文字（`text_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `text_kana_to_hankaku` / `text_kana_to_zenkaku` | `(input, flags = 15)` | VARCHAR2 | 全角 → 半角 / 半角 → 全角（ｶﾞ は 1 文字にまとめる） |
| `text_kana_hiragana_to_katakana` / `text_kana_katakana_to_hiragana` | `(input)` | VARCHAR2 | かな変換 |
| `text_zengin_to_zengin` | `(input, ext = 0)` | VARCHAR2 | 全銀フォーマット用の半角カナ。使えない文字は `INVALID@位置` |
| `text_zengin_to_zengin_bytes` | `(input, ext = 0)` | RAW | 同じものを JIS X 0201 のバイト列で |
| `text_zengin_account_name` | `(input, ext = 0)` | VARCHAR2 | 口座名義（法人略語つき。例 `ｶ)ﾕｳﾁﾖ`） |
| `text_zengin_abbreviation` | `(name)` | VARCHAR2 | 略語表から探す（無ければ NULL）。表そのものは `hikarikit.zengin_abbreviation` |
| `text_cp932_find_non_cp932` | `(input)` | NUMBER | CP932 で表せない最初の文字の位置（無ければ -1） |
| `text_cp932_is_cp932` | `(input)` | NUMBER | 全部 CP932 で表せるなら 1 |
| `text_cp932_to_cp932_safe` | `(input)` | VARCHAR2 | 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を表せる字に置き換える |

### 番号（`number_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `number_check_digits_is_valid_my_number` `_corporate_number` `_invoice_number` `_gtin` `_luhn` | `(input)` | NUMBER | 検査用数字が合えば 1（`number_check_digits_is_valid_my_number` のように `_is_valid_` の後ろに付く） |
| `number_check_digits_my_number_check_digit` `..._corporate_number_check_digit` `..._gtin_check_digit` `..._luhn_check_digit` | `(body)` | NUMBER | 検査用数字の計算（不正な入力は INVALID） |
| `number_check_digits_normalize` | `(input)` | VARCHAR2 | 全角英数を半角に、空白とハイフン類を除く |
| `number_phone_numbers_format_phone` / `..._is_valid_phone` | `(input)` | VARCHAR2 / NUMBER | 電話番号のハイフン区切り（固定電話の市外局番は総務省の番号指定状況による） |
| `number_phone_numbers_format_postal_code` | `(input)` | VARCHAR2 | 郵便番号を `123-4567` に |
| `number_public_codes_prefecture_name` | `(code)` | VARCHAR2 | 都道府県コード → 名前（不正は NULL） |
| `number_public_codes_is_valid_local_government_code` / `..._local_government_code_check_digit` | `(code)` / `(body)` | NUMBER | 全国地方公共団体コード |
| `number_public_codes_is_valid_school_code` / `..._school_code_check_digit` | `(code, lenient = 0)` / `(body)` | NUMBER | 学校コード（lenient=1 は積の桁を足さない計算も許す） |
| `number_public_codes_is_valid_insurer_number` / `..._insurer_number_check_digit` | `(code)` / `(body)` | NUMBER | 保険者番号 |

### 金額（`money_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `money_tax_round` | `(numerator, denominator, p_mode)` | NUMBER | 端数処理して整数にする |
| `money_tax_tax_of_net` / `money_tax_gross_of_net` | `(net, rate, p_mode = 0)` | NUMBER | 外税の消費税 / 税込 |
| `money_tax_tax_in_gross` / `money_tax_net_of_gross` | `(gross, rate, p_mode = 0)` | NUMBER | 内税の消費税 / 税抜 |
| `money_tax_invoice` | `(lines money_line_list, inclusive = 0, p_mode = 0)` | `money_invoice_row`（rate, net, tax, gross）のパイプライン表 | インボイス（税率ごとに合計して 1 回だけ端数処理。税率の大きい順） |
| `money_kanji_numbers_to_kanji` / `..._to_daiji` | `(n)` | VARCHAR2 | 漢数字・大字（0 以上 1 京未満） |
| `money_kanji_numbers_receipt_amount` | `(n)` | VARCHAR2 | 領収書の書き方（金壱万円也） |
| `money_kanji_numbers_with_commas` | `(n)` | VARCHAR2 | 3 桁区切り |

### 名寄せ（`nayose_`）

名寄せ・突合の土台になる「ゆれをそろえる」処理（手順は `説明書_名寄せモジュール.md`）。Oracle の `COMPOSE`・`NORMALIZE`・`UNISTR` などの正規化の機能は使わず、表（下の「埋め込みデータ」）で全言語と同じ結果にします。
位置・長さは文字（コードポイント）で数え、𠮷 のような 4 バイトの文字も 1 文字です（AL32UTF8 の VARCHAR2 では `SUBSTR`・`LENGTH` が文字単位）。
`flags` は足し算: 1=WIDTH 2=COMPAT 4=KANJI 8=SPACE 16=CASE 32=HYPHEN 64=SYMBOL 128=KANA_LOOSE（STANDARD=**63**・LOOSE=**255**）。`corp_mode`: 0=そのまま 1=法人格を取り除く 2=統一表記。範囲の外は INVALID。

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `nayose_nayose_normalize_text` | `(input, flags)` | VARCHAR2 | 汎用のそろえ |
| `nayose_nayose_normalize_company` | `(input, flags, corp_mode)` | VARCHAR2 | 会社・法人名 |
| `nayose_nayose_company_parts` | `(input)` | `nayose_parts_row`（corp_type, corp_position, body）のパイプライン表（1 行） | 法人格の種類（0=なし）・位置（0=なし 1=前 2=後）・本体 |
| `nayose_nayose_company_parts_text` | `(input)` | VARCHAR2 | 同じものを `種類\|位置\|本体` の文字列で（正解表・実行役の取り決めの形） |
| `nayose_nayose_normalize_person` | `(input, flags)` | VARCHAR2 | 個人の氏名 |
| `nayose_nayose_normalize_kana` | `(input, flags)` | VARCHAR2 | 読みのカナ（ひらがな → カタカナ・WIDTH は必ず） |
| `nayose_nayose_normalize_address` | `(input, flags)` | VARCHAR2 | 住所（漢数字・丁目番地号・ヶ・ノ・ハイフン） |
| `nayose_nayose_standard_kanji` | `(input)` | VARCHAR2 | 旧字体・異体字を標準の字にするだけ |

`company_parts` の列名は、予約語を避けて 4 種類の SQL 版（PostgreSQL・MySQL・SQL Server・Oracle）とも `corp_type`・`corp_position`・`body` にそろえてあります（MySQL は JSON のキーが同じ名前）。

```sql
select hikarikit.nayose_nayose_normalize_text('（株）ｻﾝﾌﾟﾙ　ＡＢＣ', 63) from dual;                -- (株)サンプルABC
select hikarikit.nayose_nayose_normalize_company('㈱ｻﾝﾌﾟﾙ商事', 63, 2) from dual;                   -- 株式会社サンプル商事
select * from table(hikarikit.nayose_nayose_company_parts('サンプル商事株式会社'));                 -- 1 | 2 | サンプル商事
select hikarikit.nayose_nayose_normalize_address('東京都千代田区一丁目二番三号', 63) from dual;      -- 東京都千代田区1-2-3
```

- 結果が 4000 バイトを超えると、SQL から呼んだときに `ORA-06502` になります（SQL の VARCHAR2 の上限。互換文字の分解で長くなることがあります）。名寄せの対象は氏名・社名・住所なので通常は問題になりません。
- 表はセッションの最初の呼び出しでパッケージの配列に読み込みます（約 10 ミリ秒以下）。その後は表を引きません。表を入れ替えたら、既存のセッションでは `dbms_session.reset_package;` するか接続し直してください。

## 埋め込みデータ

| 表 | 中身 | 元データ |
|---|---|---|
| `phone_area_rule` | 市外局番の長さの規則 | `data/phone_area_rules.tsv`（総務省「電気通信番号指定状況」） |
| `cp932_bitmap` | CP932 で表せる文字のビット表（U+0000〜U+FFFF。1000 バイトずつ 9 行） | `data/cp932_bmp.b64` |
| `zengin_abbreviation` | 口座名義の略語表（64 行） | Java 版の略語表と同じ |
| `nayose_compat` | 幅・互換の分解（2,100 行） | `tests/vectors/nayose_table_compat.tsv`（Unicode 18.0.0） |
| `nayose_kanji` | 旧字体・異体字（378 行） | `nayose_table_kanji.tsv` |
| `nayose_corp` / `nayose_corp_variant` | 法人格 43 種と、その検出用の形（インストール時に `uf_nayose.normalize` で計算） | `nayose_table_corp.tsv` |
| `nayose_kana` | カナのゆれ（49 行） | `nayose_table_kana.tsv` |

祝日の規則・元号・都道府県名は関数の中の定数です。生成は `python3 tools/sql/gen_oracle.py data`（名寄せの表は `tools/embed_nayose.py` を使う `tools/sql/oracle_nayose.py`）。

## テスト

```sh
sql/oracle/build.sh                              # gvenzl/oracle-free:slim（Oracle Database 23ai 系 Free）
sql/oracle/build.sh gvenzl/oracle-xe:21-slim     # Oracle 21c XE（amd64 のみ。Apple Silicon では エミュレーションで遅い）
```

`build.sh` は次を行います: 生成（`tools/sql/gen_oracle.py all`）→ Docker でコンテナを起動（メモリ 2GB に制限）→ `hikarikit.sql` を `HIKARIKIT` で流して作成 →
別ユーザー `UF_TEST` でテストの SQL（`test/*.sql`。正解表から生成。期待値と比べて合否を数える）を流す → 最後に `成功 n / 失敗 n` を出す →
コンテナと作業用ファイルを片付ける。失敗があれば異常終了します。

- 作業用ファイルは `/tmp`（環境変数 `HIKARIKIT_TMP` で変更可）に作り、終わったら消します。メモリ上限は `HIKARIKIT_MEMORY`（既定 2g）。
- 正解表の場所は環境変数 `HIKARIKIT_VECTORS`（既定 `tests/vectors`）。
確認した版（どちらも 42,087 件 成功 / 失敗 0。全体で 1 版あたり約 2〜4 分）:

| イメージ | 版 | 結果 |
|---|---|---|
| `gvenzl/oracle-free:slim` | Oracle AI Database 26ai Free（23.26。23ai 系） | 成功 42087 / 失敗 0 |
| `gvenzl/oracle-xe:21-slim` | Oracle Database 21c Express Edition | 成功 42087 / 失敗 0 |

19c は軽い Docker イメージが無いため未確認です（19c で使えない構文・機能は使わずに書いています。たとえば SQL の中の BOOLEAN は使わず、真偽を NUMBER にしているのもそのためです）。

- 名寄せは正解表（`nayose_*.tsv`。表の全件の 1 字ずつを含む）を全件照合します（5,520 件）。
- 祝日は 1955-01-01 から内閣府の表の最後の年（2027）まで全日（26,663 日）を表と照合します。

## Java 版・PostgreSQL 版との違い

- 真偽が NUMBER（1/0）、空文字が NULL、引数名の一部（上の「型の決まり」「空文字と NULL」）。
- 日付の曜日は「2000-01-03 が月曜」からの日数で数えます（Oracle の日付の引き算に従う）。1582 年より前の暦は Oracle の仕様（ユリウス暦）になります。
- 浮動小数点は使いません。春分・秋分の近似式は NUMBER（10 進）で計算します。
- インボイスの明細の合計は NUMBER で、1,000 兆円未満の検査を明細ごとにしています（合計があふれて黙って回ることはありません）。

## 性能（名寄せ）

Oracle Database 23ai Free（`gvenzl/oracle-free:slim`、Mac 上の Docker・メモリ 2GB）で、数十文字の入力を 2 万件、PL/SQL のループから 1 件ずつ呼んだ平均です。

| 関数 | 1 件あたり |
|---|---|
| `nayose_nayose_normalize_text`（flags 63、約 20 文字） | 約 0.04 ミリ秒 |
| `nayose_nayose_normalize_text`（flags 255、約 40 文字） | 約 0.08 ミリ秒 |
| `nayose_nayose_normalize_company`（flags 63、統一表記） | 約 0.06 ミリ秒 |
| `nayose_nayose_normalize_address`（flags 63） | 約 0.07 ミリ秒 |
| `nayose_nayose_normalize_kana`（flags 63） | 約 0.02 ミリ秒 |

SQL の 1 文の中（`select count(hikarikit.nayose_nayose_normalize_text(...)) from dual connect by level <= 100000`）では 10 万件が約 3.4 秒（0.034 ミリ秒/件）、
統一表記の会社名では約 6 秒でした。表はパッケージの配列に読み込んであるので、PostgreSQL 版のように文字ごとに表を結合することはありません。
