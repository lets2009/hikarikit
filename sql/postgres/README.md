# JP Hikari Kit SQL 版（PostgreSQL）

日本の業務計算の部品（和暦・祝日・営業日・全角半角・全銀カナ・番号の検査・消費税・漢数字・所得税・相続分・高額療養費・返済予定表ほか）を、
PostgreSQL の関数（PL/pgSQL）として使えるようにしたものです。手本は Java 版で、全言語共通の正解表（`tests/vectors/`）と全件照合しています。

- 対応版: **PostgreSQL 13 以上**（13.23 と 19.0 で確認）。拡張（extension）は使いません。
- データベースの文字コードは **UTF8** にしてください（`chr()`・`ascii()` をコードポイントとして使うため）。
- 名前の空間（スキーマ）は `hikarikit`。関数名は `hikarikit.` ＋ 関数の一覧（`catalog/functions.json`）の id の `.` を `_` にしたもの（例 `dates.wareki.format` → `hikarikit.dates_wareki_format`）。一覧に無い補助の関数は `<モジュール>_<クラス>_<名前>`。名前が `_` で始まる関数は内部用です。
- 収録: **日付（dates）・文字（text）・番号（number）・金額（money）・税金（tax）・法律（law）・医療（medical）・金融（finance）・名寄せ（nayose）**。
- ファイル形式（全銀ファイルの作成・読み込み）は SQL 版の対象外です（バイト列の組み立てはデータベースの外でするものです）。

## 入れ方

```sh
psql -v ON_ERROR_STOP=1 -d あなたのDB -f sql/postgres/hikarikit.sql
```

`hikarikit.sql` は `src/*.sql` を順につないだ 1 ファイルです（`python3 tools/sql/gen_postgres.py install` で作り直せます。組み立てツールで一部のモジュールだけ書き出したときは、選んだモジュールだけをつないだものが入ります）。
入れ直すときは先に `drop schema hikarikit cascade;`。

| ファイル | 中身 |
|---|---|
| `src/00_schema.sql` | スキーマ、型 `hikarikit.money_line`（法律モジュールは分数の型 `hikarikit.law_fraction` も作ります）、エラーの決まり |
| `src/10_tables_text.sql` `10_tables_number.sql` `10_tables_nayose.sql` | 埋め込みデータの表（CP932・口座名義の略語／市外局番／名寄せ）。モジュールごとに分けてあります |
| `src/20_dates.sql` `30_text.sql` `40_number.sql` `50_money.sql` `70_nayose.sql` | 各モジュールの関数 |
| `src/90_data_number.sql` `91_data_text.sql` | 埋め込みデータの中身（市外局番／CP932・口座名義の略語。`tools/sql/gen_postgres.py data` の生成物。手で直さない） |
| `src/92_nayose_data.sql` | 名寄せの表の中身（`tools/sql/pg_nayose.py` の生成物。手で直さない） |

## 使い方の例

```sql
select hikarikit.dates_wareki_format(date '2026-12-10');                     -- 令和8年12月10日
select hikarikit.dates_business_calendar_add_business_days(date '2026-12-25', 3, 15);          -- 2027-01-05（官公庁の年末年始つき）
select hikarikit.dates_business_calendar_is_business_day(date '2026-08-13', 7, array[date '2026-08-13']);  -- false（会社の休み）
select hikarikit.text_zengin_to_zengin('ヤマダ　タロウ');                              -- ﾔﾏﾀﾞ ﾀﾛｳ
select hikarikit.text_zengin_account_name('株式会社ユウチヨシヨウジ');                   -- ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
select hikarikit.number_phone_numbers_format_phone('０３－１２３４－５６７８');                  -- 03-1234-5678
select hikarikit.money_tax_tax_of_net(1234, 10, 1);                              -- 123
select * from hikarikit.money_tax_invoice(array[row(10, 1000), row(8, 500)]::hikarikit.money_line[], false, 0);
```

## エラー

`RAISE EXCEPTION` で、SQLSTATE とメッセージの頭で種類が分かります。

| 種類 | SQLSTATE | メッセージの頭 | 意味 |
|---|---|---|---|
| RANGE | `UF001` | `RANGE: ` | 対応範囲の外（1873 年より前の和暦、1955〜2099 年の外の祝日など） |
| INVALID | `UF002` | `INVALID: ` | 存在しない日付・不正な引数・使えない文字 |
| PARSE | `UF003` | `PARSE: ` | 文字列を読み取れない |

全銀カナの変換と口座名義（`text_zengin_to_zengin`・`text_zengin_to_zengin_bytes`・`text_zengin_account_name`）だけは、使えない文字の位置
（コードポイント単位・0 始まり）が付き、`INVALID@3: …` になります。金額・税金・法律・医療・金融モジュールのエラーはすべて INVALID です（法律の期間で休日を延ばすときは、祝日の表の範囲外が RANGE）
（Java 版・正解表と同じ）。NULL を渡すと、`is_valid_*` は false、それ以外の多くの関数は NULL を返します

### エラー番号

メッセージは `種類: [番号] 文面`（位置つきは `INVALID@3: [番号] 文面`、カレンダー定義の誤りは `INVALID@yearly:2: [番号] 文面`）です。
番号（`HK-TAX-0001` など）は、理由ごとに付いていて、どの言語の版でも同じ誤りには同じ番号です。番号の意味・原因・直し方の一覧は `エラー番号の一覧.md`（リポジトリでは `docs/error-codes.md`）にあります。
種類は頭にそのまま残っているので、`split_part(message, ': ', 1)` で種類を取り出す書き方は、番号が付く前と同じに使えます。

番号の取り出し方（`GET STACKED DIAGNOSTICS` でメッセージを受けて、`[ ]` の中を取る）:

```sql
do $$
declare
    msg text;
begin
    perform hikarikit.money_tax_tax_of_net(100, 101);   -- 税率が範囲外
exception when sqlstate 'UF002' then
    get stacked diagnostics msg = message_text;
    raise notice '種類 %  番号 %', split_part(msg, ': ', 1), substring(msg from '\[(HK-[A-Z]+-[0-9]{4})\]');
    -- 種類 INVALID  番号 HK-MONEY-0002
end
$$;
```

- 番号は、この版が持つ関数の、起こりうるエラーすべてに付きます（番号が付く前と、止まる入力・種類・場所は同じです）。
- 次のものには番号が付きません: データベース自身のエラー（存在しない日付の日付リテラル `date '2026-02-30'` を渡したときの `22008`・数値のあふれの `22003` など。関数に入る前、または関数の外で止まる）と、
  埋め込みデータの表が空のときの `cp932_bitmap が空です`（データを流し忘れたときの案内）。
- 試験（`test/`）は、手本（Python 版）が返す番号まで比べます（`!INVALID[HK-TAX-0001]` の形）。手本に同じ呼び出しが無い件（SQL だけの書き方・NULL を渡す件・日付型に入らない引数）は種類だけで比べ、その件数を試験の出力に出します。

## 共通の引数の決まり

- 営業日の休み `flags`（足し算）: 1=土 2=日 4=祝日 8=年末年始（12/29〜1/3） 16=銀行（12/31〜1/3）。標準（土日祝休み）=**7**、官公庁=**15**、銀行=**23**。
  `closed_days` は会社独自の休みの `date[]`。どちらも省略でき、既定は 7 と空。
- 寄せ方 `mode`: 0=寄せない 1=翌営業日 2=前営業日 3=翌営業日（月をまたぐなら前） 4=前営業日（月をまたぐなら翌）
- 和暦の書式 `style`: 0=`令和元年5月1日` 1=`令和1年5月1日` 2=`R1.5.1` 3=`R01.05.01`
- 全角半角の `flags`: 1=英数字 2=記号 4=空白 8=カナ（15=全部）
- 端数処理 `mode`: 0=切り捨て 1=四捨五入 2=切り上げ 3=銀行型（0.5 は偶数へ）。金額は円の整数（bigint）、絶対値 1,000 兆円未満、税率 0〜100。
- 元号の番号: 1=明治 2=大正 3=昭和 4=平成 5=令和

## 関数の一覧

### 日付（`dates_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `dates_wareki_format` | `(d date, style int = 0)` | text | 和暦の文字列にする |
| `dates_wareki_parse` | `(input text)` | date | 和暦の文字列を読む（全角・空白・`R1.5.1`・`令1.5.1` など） |
| `dates_wareki_to_date` | `(era int, era_year int, month int, day int)` | date | 元号・和暦年・月・日 → 日付 |
| `dates_wareki_era_code` | `(d date)` | int | 元号の番号（1873-01-01 より前は RANGE） |
| `dates_wareki_era_kanji` | `(era int)` | text | 元号の名前 |
| `dates_wareki_era_year` | `(d date)` | int | 和暦の年（元年は 1） |
| `dates_holidays_name_of` | `(d date)` | text | 祝日・休日の名称。祝日でなければ NULL。1955〜2099 年 |
| `dates_holidays_is_holiday` | `(d date)` | boolean | 祝日・休日か |
| `dates_business_calendar_is_business_day` | `(d date, flags int = 7, closed_days date[] = '{}')` | boolean | 営業日か |
| `dates_business_calendar_add_business_days` | `(d date, n int, flags = 7, closed_days = '{}')` | date | n 営業日後（負なら前。n=0 は起点のまま） |
| `dates_business_calendar_adjust` | `(d date, mode int, flags = 7, closed_days = '{}')` | date | 休みの日を営業日に寄せる |
| `dates_business_calendar_count_business_days` | `(from_date date, to_date date, flags = 7, closed_days = '{}')` | bigint | 両端を含む営業日数（from が後なら負） |
| `dates_business_calendar_payment_date` | `(d date, closing_day int, months_after int, pay_day int, mode int, flags = 7, closed_days = '{}')` | date | 締め日・支払日（0 は月末） |
| `dates_business_calendar_nth_business_day_of_month` | `(year int, month int, n int, flags = 7, closed_days = '{}')` | date | その月の n 番目（負は月末から）の営業日 |
| `dates_business_calendar_first_business_day` / `dates_business_calendar_last_business_day` | `(year int, month int, flags = 7, closed_days = '{}')` | date | 月初・月末の営業日 |
| `dates_ages_age` | `(birth date, on_date date)` | int | 満年齢（2/29 生まれは平年なら 3/1 に加算） |
| `dates_ages_school_entry_year` | `(birth date)` | int | 小学校に入学する年 |

### 日付の拡充（`dates_calc_`・`dates_text_`・`dates_calendar_`・`dates_koyomi_` ほか 82 関数）

日付の計算（曜日・足し引き・差・週・年度・期間・干支・学年）、読み書き（和暦・漢数字・曜日つきの日付を読む／Excel の表示形式で書く）、
会社のカレンダー（`base=std;weekly=wed;dates=…` の文字列の定義で営業日・営業時間を扱う）、旧暦・六曜・二十四節気・雑節。
関数名は `catalog/functions.json` の id の `.` を `_` にしたもの（例 `dates.calc.add_months` → `hikarikit.dates_calc_add_months`）。日付は 0001-01-01〜9999-12-31。

- カレンダー定義の誤りは場所つき: `INVALID@yearly:2: …`（場所の無い誤りは `INVALID: …`）。種類は `split_part(message, ': ', 1)` で取り出す。
- 祝日は表 `hikarikit.calendar_holiday`（1955〜2099 年）、旧暦は表 `hikarikit.koyomi_*` を引く（データは `93_data_dates_calendar.sql`・`94_data_koyomi.sql`。`tools/sql/gen_dates_ext.py` が作る）。
  営業日の祝日は、既存の `dates_holidays_name_of` と全日同じであることをテスト（`calendar_holiday_table`）で確かめている。
- 元号の番号（1 明治〜5 令和）で書く和暦は `dates_wareki_year_from_code(text, rule = 0)`・`from_code(text, rule = 0)`・`to_code(d, rule = 0)`・`code_to_ymd(text, rule = 0)`・`ymd_to_code(text, rule = 0)`・`format_with_rule(d, style, rule)`。
  rule は 0 法律どおり・1 年度で切り替え（2020-01-15 は `平成32年1月15日`）。仕様は `説明書_日付の拡充モジュール.md`。
- すべての関数に対応（外した関数なし）。

### 文字（`text_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `text_kana_to_hankaku` | `(input text, flags int = 15)` | text | 全角 → 半角（濁点つきカナは 2 文字） |
| `text_kana_to_zenkaku` | `(input text, flags int = 15)` | text | 半角 → 全角（ｶﾞ は 1 文字にまとめる） |
| `text_kana_hiragana_to_katakana` / `text_kana_katakana_to_hiragana` | `(input text)` | text | かな変換 |
| `text_zengin_to_zengin` | `(input text, ext boolean = false)` | text | 全銀フォーマット用の半角カナ。使えない文字は `INVALID@位置` |
| `text_zengin_to_zengin_bytes` | `(input text, ext boolean = false)` | bytea | 同じものを JIS X 0201 のバイト列で |
| `text_zengin_account_name` | `(input text, ext boolean = false)` | text | 口座名義（法人略語つき。例 `ｶ)ﾕｳﾁﾖ`） |
| `text_zengin_abbreviation` | `(name text)` | text | 略語表から探す（無ければ NULL）。表そのものは `hikarikit.zengin_abbreviation` |
| `text_cp932_find_non_cp932` | `(input text)` | int | CP932 で表せない最初の文字の位置（無ければ -1） |
| `text_cp932_is_cp932` | `(input text)` | boolean | 全部 CP932 で表せるか |
| `text_cp932_to_cp932_safe` | `(input text)` | text | 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を表せる字に置き換える |

### 番号（`number_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `number_check_digits_is_valid_my_number` `_corporate_number` `_invoice_number` `_gtin` `_luhn` | `(input text)` | boolean | 検査用数字が合うか（`number_check_digits_is_valid_my_number` のように `_is_valid_` の後ろに付く） |
| `number_check_digits_my_number_check_digit` `number_check_digits_corporate_number_check_digit` `number_check_digits_gtin_check_digit` `number_check_digits_luhn_check_digit` | `(body text)` | int | 検査用数字の計算（不正な入力は INVALID） |
| `number_check_digits_normalize` | `(input text)` | text | 全角英数を半角に、空白とハイフン類を除く |
| `number_phone_numbers_format_phone` / `number_phone_numbers_is_valid_phone` | `(input text)` | text / boolean | 電話番号のハイフン区切り（固定電話の市外局番は総務省の番号指定状況による） |
| `number_phone_numbers_format_postal_code` | `(input text)` | text | 郵便番号を `123-4567` に |
| `number_public_codes_prefecture_name` | `(code text)` | text | 都道府県コード → 名前（不正は NULL） |
| `number_public_codes_is_valid_local_government_code` / `number_public_codes_local_government_code_check_digit` | `(code text)` / `(body text)` | boolean / int | 全国地方公共団体コード |
| `number_public_codes_is_valid_school_code` / `number_public_codes_school_code_check_digit` | `(code text, lenient boolean = false)` / `(body text)` | boolean / int | 学校コード（lenient は積の桁を足さない計算も許す） |
| `number_public_codes_is_valid_insurer_number` / `number_public_codes_insurer_number_check_digit` | `(code text)` / `(body text)` | boolean / int | 保険者番号 |

### 金額（`money_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `money_tax_round` | `(numerator bigint, denominator bigint, mode int)` | bigint | 端数処理して整数にする |
| `money_tax_tax_of_net` / `money_tax_gross_of_net` | `(net bigint, rate int, mode int = 0)` | bigint | 外税の消費税 / 税込 |
| `money_tax_tax_in_gross` / `money_tax_net_of_gross` | `(gross bigint, rate int, mode int = 0)` | bigint | 内税の消費税 / 税抜 |
| `money_tax_invoice` | `(lines hikarikit.money_line[], inclusive boolean = false, mode int = 0)` | table(rate int, net bigint, tax bigint, gross bigint) | インボイス（税率ごとに合計して 1 回だけ端数処理。税率の大きい順） |
| `money_kanji_numbers_to_kanji` / `money_kanji_numbers_to_daiji` | `(n bigint)` | text | 漢数字・大字（0 以上 1 京未満） |
| `money_kanji_numbers_receipt_amount` | `(n bigint)` | text | 領収書の書き方（金壱万円也） |
| `money_kanji_numbers_with_commas` | `(n bigint)` | text | 3 桁区切り |

`hikarikit.money_line` は `(rate int, amount bigint)` の型です（`row(10, 1000)::hikarikit.money_line`）。

### 名寄せ（`nayose_`）

名寄せ・突合の土台になる「ゆれをそろえる」処理（手順は `説明書_名寄せモジュール.md`）。PostgreSQL の `normalize()` は使わず、表（下の「埋め込みデータ」）で全言語と同じ結果にします。
文字はコードポイント単位で、𠮷 のような 4 バイトの文字も 1 文字です。`flags`: 1=幅 2=互換 4=旧字体 8=空白 16=大文字 32=ハイフン 64=区切り記号 128=カナのゆれ（標準=63、全部=255）。
`corp_mode`: 0=そのまま 1=法人格を取り除く 2=正式名にそろえる。`flags` が 0〜255 の外、`corp_mode` が 0〜2 の外は INVALID。NULL を渡すと NULL（`company_parts` は 0 行）。

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `nayose_nayose_normalize_text` | `(input text, flags int)` | text | 汎用のそろえ |
| `nayose_nayose_normalize_company` | `(input text, flags int, corp_mode int)` | text | 会社・法人名 |
| `nayose_nayose_company_parts` | `(input text)` | table(corp_type int, corp_position int, body text) | 法人格の種類（0=なし）・位置（0=なし 1=前 2=後）・本体（1 行） |
| `nayose_nayose_company_parts_text` | `(input text)` | text | 同じものを `種類\|位置\|本体` の文字列で（正解表・実行役の取り決めの形） |
| `nayose_nayose_normalize_person` | `(input text, flags int)` | text | 個人の氏名 |
| `nayose_nayose_normalize_kana` | `(input text, flags int)` | text | 読みのカナ（ひらがな → カタカナ・WIDTH は必ず） |
| `nayose_nayose_normalize_address` | `(input text, flags int)` | text | 住所（漢数字・丁目番地号・ヶ・ノ・ハイフン） |
| `nayose_nayose_standard_kanji` | `(input text)` | text | 旧字体・異体字を標準の字にするだけ |

```sql
select hikarikit.nayose_nayose_normalize_text('（株）ｻﾝﾌﾟﾙ　ＡＢＣ', 63);                    -- (株)サンプルABC
select hikarikit.nayose_nayose_normalize_company('㈱ｻﾝﾌﾟﾙ商事', 63, 2);                       -- 株式会社サンプル商事
select * from hikarikit.nayose_nayose_company_parts('サンプル商事株式会社');                  -- 1 | 2 | サンプル商事
select hikarikit.nayose_nayose_normalize_address('東京都千代田区一丁目二番三号', 63);           -- 東京都千代田区1-2-3
```

## 埋め込みデータ

| 表 | 中身 | 元データ |
|---|---|---|
| `hikarikit.phone_area_rule` | 市外局番の長さの規則 | `data/phone_area_rules.tsv`（総務省「電気通信番号指定状況」） |
| `hikarikit.cp932_bitmap` | CP932 で表せる文字のビット表（U+0000〜U+FFFF） | `data/cp932_bmp.b64` |
| `hikarikit.zengin_abbreviation` | 口座名義の略語表（64 行） | Java 版の略語表と同じ |
| `hikarikit.nayose_compat` | 幅・互換の分解（2,100 行） | `tests/vectors/nayose_table_compat.tsv`（Unicode 18.0.0） |
| `hikarikit.nayose_kanji` | 旧字体・異体字（378 行） | `nayose_table_kanji.tsv` |
| `hikarikit.nayose_corp` / `nayose_corp_variant` | 法人格 43 種と、その検出用の形（インストール時に `_nayose_normalize` で計算） | `nayose_table_corp.tsv` |
| `hikarikit.nayose_kana` | カナのゆれ（49 行） | `nayose_table_kana.tsv` |

祝日の規則・元号・都道府県名は関数の中の定数です。生成は `python3 tools/sql/gen_postgres.py data`（名寄せの表は `tools/embed_nayose.py` を使う `tools/sql/pg_nayose.py`）。

## テスト

```sh
sql/postgres/build.sh            # postgres:13 と 最新の postgres を順に
sql/postgres/build.sh 13 16      # イメージのタグを指定
```

`build.sh` は次を行います: 生成（`tools/sql/gen_postgres.py all`）→ Docker でコンテナを起動 → `hikarikit.sql` を流して作成 →
テストの SQL（`test/*.sql`。正解表から生成。期待値と比べて合否を数える）を流す → 最後に `成功 n / 失敗 n` を出す →
コンテナと作業用ファイルを片付ける。失敗があれば異常終了します。

- 作業用ファイルは `/tmp`（環境変数 `HIKARIKIT_TMP` で変更可）に作り、終わったら消します。
- 正解表の場所は環境変数 `HIKARIKIT_VECTORS`（既定 `tests/vectors`）。
- 祝日は 1955-01-01 から内閣府の表の最後の年（2027）まで全日（26,663 日）を表と照合します。

## Java 版との違い

- 日付は `date` 型で、時刻・タイムゾーンに左右されません。営業日の計算の上限・下限は 0001〜9999 年です。
- 浮動小数点は使いません。春分・秋分の近似式だけは numeric で計算します（Java 版は double ですが、1955〜2099 年で結果は同じです）。
- インボイスの明細の合計は bigint（numeric の合計を bigint に戻す）で、あふれると PostgreSQL の数値のエラー（22003）になります（Java 版は黙ってあふれます）。
- 祝日の関数などは `IMMUTABLE` です。表を引く関数（電話・CP932・口座名義・名寄せ）は `STABLE` です。
- 名寄せは 1 件あたり 0.2〜0.35 ミリ秒ほどです（PostgreSQL 19・Mac 上の Docker で、数十文字の入力を 1 万件。表の引き方は文字ごとの結合なので、数百万件を一度にそろえるときは先に列を作っておくなどしてください）。
