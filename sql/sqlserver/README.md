# JP Hikari Kit SQL 版（SQL Server）

日本の業務計算の部品（和暦・祝日・営業日・全角半角・全銀カナ・番号の検査・消費税・漢数字ほか）を、
SQL Server の関数（T-SQL のスカラー関数・表値関数）として使えるようにしたものです。手本は Java 版で、全言語共通の正解表（`tests/vectors/`）と全件照合しています。

- 対応版: **SQL Server 2019 以上**（2019・2022 で確認）。Azure SQL・Linux 版も同じ作りです。CLR・拡張は使いません。
- 文字列は `nvarchar`（UTF-16）。BMP の外の文字（𠮷 などのサロゲートペア）は 1 文字と数えます。
  比較はバイナリ照合（`Latin1_General_100_BIN2`）を使うので、データベースの照合順序（大文字小文字・全角半角の区別、`_SC` の有無）に左右されません。
- 名前の空間（スキーマ）は `hikarikit`。関数名は `hikarikit.` ＋ 関数の一覧（`catalog/functions.json`）の id の `.` を `_` にしたもの（例 `dates.wareki.format` → `hikarikit.dates_wareki_format`）。名前が `_` で始まる関数は内部用です。
- 収録: **日付（dates）・文字（text）・番号（number）・金額（money）・税金（tax）・法律（law）・医療（medical）・金融（finance）・名寄せ（nayose）**。
- ファイル形式（全銀ファイルの作成・読み込み）は SQL 版の対象外です（バイト列の組み立てはデータベースの外でするものです）。

## 入れ方

```sh
sqlcmd -S サーバー -d あなたのDB -f 65001 -b -i sql/sqlserver/hikarikit.sql
```

- **`-f 65001` が必要です**（ファイルは UTF-8。付けないと日本語が化けます）。SSMS・Azure Data Studio で開くときも UTF-8 で読み込んでください。
- `hikarikit.sql` は `src/*.sql` を順につないだ 1 ファイルです（`python3 tools/sql/gen_sqlserver.py install` で作り直せます）。流し直しても大丈夫です（`CREATE OR ALTER`・データは入れ直し）。
- 取り除くときは `sqlcmd -d あなたのDB -f 65001 -b -i sql/sqlserver/drop.sql`（スキーマ `hikarikit` を丸ごと消します）。

| ファイル | 中身 |
|---|---|
| `src/00_schema.sql` | スキーマ、エラーの仕組み（`_raise`・`error_kind`・`error_code`）、サロゲートペアの扱い、整数の割り算（`_floordiv`） |
| `src/10_tables_number.sql` `10_tables_text.sql` | 埋め込みデータの表（市外局番／CP932・口座名義の略語）。モジュールごとに分けてあり、選んだモジュールの分だけ入ります |
| `src/12_tables_nayose.sql` | 名寄せの表（連番・幅互換・カナ・法人格） |
| `src/20_dates.sql` `30_text.sql` `40_number.sql` `50_money.sql` `70_nayose.sql` | 各モジュールの関数 |
| `src/90_data_number.sql` `91_data_text.sql` `92_nayose_data.sql` | 埋め込みデータの中身（`tools/sql/gen_sqlserver.py data` と `tools/sql/sqlserver_nayose.py` の生成物。手で直さない） |

## 使い方の例

```sql
SELECT hikarikit.dates_wareki_format('2026-12-10', DEFAULT);                         -- 令和8年12月10日
SELECT hikarikit.dates_business_calendar_add_business_days('2026-12-25', 3, 15, DEFAULT);   -- 2027-01-05（官公庁の年末年始つき）
SELECT hikarikit.dates_business_calendar_is_business_day('2026-08-13', 7, N'2026-08-13');  -- 0（会社の休み）
SELECT hikarikit.text_zengin_to_zengin(N'ヤマダ　タロウ', DEFAULT);                   -- ﾔﾏﾀﾞ ﾀﾛｳ
SELECT hikarikit.text_zengin_account_name(N'株式会社ユウチヨシヨウジ', DEFAULT);       -- ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
SELECT hikarikit.number_phone_numbers_format_phone(N'０３－１２３４－５６７８');         -- 03-1234-5678
SELECT hikarikit.money_tax_tax_of_net(1234, 10, 1);                                 -- 123
SELECT * FROM hikarikit.money_tax_invoice(N'10:1000,8:500', 0, 0) ORDER BY ord;
SELECT * FROM hikarikit.law_inheritance_legal_share_rows(1, N'1,1', 0, N'') ORDER BY ord;
```

## T-SQL ならではの決まり

- **引数の省略は `DEFAULT`**。T-SQL のスカラー関数は、省略する引数にも `DEFAULT` と書きます（上の例）。表値関数も同じです。
- **真偽は `bit`**（1=真・0=偽）。`is_valid_*` は NULL や形の違う入力に 0 を返します。
- **配列は文字列で渡します。**
  - 会社独自の休み `closed_days`: `'YYYY-MM-DD'` をコンマなどでつないだ `nvarchar`（例 `N'2026-08-13,2026-08-14'`）。省略（`DEFAULT`）か空文字で「なし」。
  - インボイスの明細 `lines`: `税率:金額` をコンマ（か `;`）でつないだ `nvarchar`（例 `N'10:1000,8:500'`）。表から作るなら `STRING_AGG(CONCAT(rate, ':', amount), ',')`。
- 表を返す関数の戻りには、並び順の列（`money_tax_invoice` と相続分は `ord`、返済予定表は `seq`。どちらも 1 から）が付きます。`ORDER BY` を付けてください。
- 相続分の `children`・`siblings` も文字列です（`1`＝存命の子、`[…]`＝先に亡くなった子、`F`＝全血・`H`＝半血の兄弟姉妹。例 `N'1,[1,1]'`・`N'F[1,1],H'`）。書き方の誤りは INVALID です。
- 日付は `date` 型で、時刻・タイムゾーン・`SET DATEFIRST` に左右されません（曜日は自前で計算）。営業日の計算の上限・下限は 0001〜9999 年です。
- 関数はすべて `WITH INLINE = OFF`（スカラー関数のインライン化なし）です。エラーを起こすための代入が最適化で消えないようにするためです。

## エラー

T-SQL のスカラー関数は `RAISERROR`・`THROW` を使えません。そこで **意図的な型変換エラー**で止めます。
エラーのとき、関数は `CAST(N'RANGE: …' AS int)` のような変換を実行し、SQL Server のエラー **245**
（`Conversion failed when converting the nvarchar value 'RANGE: …' to data type int.`）で終わります。
引用された値の頭で種類が分かります。`TRY…CATCH` の `CATCH` の中で **`hikarikit.error_kind(ERROR_MESSAGE())`** を呼ぶと、種類が文字列で返ります。

| 種類 | `error_kind` の戻り値 | 値の頭 | 意味 |
|---|---|---|---|
| RANGE | `RANGE` | `RANGE: ` | 対応範囲の外（1873 年より前の和暦、1955〜2099 年の外の祝日など） |
| INVALID | `INVALID` | `INVALID: ` | 存在しない日付・不正な引数・使えない文字 |
| INVALID（位置つき） | `INVALID@3` | `INVALID@3: ` | 全銀カナの変換・口座名義で使えない文字の位置（コードポイント単位・0 始まり） |
| PARSE | `PARSE` | `PARSE: ` | 文字列を読み取れない |

```sql
BEGIN TRY
    SELECT hikarikit.text_zengin_to_zengin(N'ヤマ田', DEFAULT);
END TRY
BEGIN CATCH
    SELECT hikarikit.error_kind(ERROR_MESSAGE()) AS kind;   -- INVALID@2
END CATCH;
```

- JP Hikari Kit 以外のエラーなら `error_kind` は NULL を返します（`ERROR_NUMBER()` が 245 でも、値の頭が上の形でなければ別のエラーです）。
- メッセージの値は長いと `...` で切られますが、頭（種類・位置・番号）は残ります。
- 呼び出し側が `TRY…CATCH` を使えない場面（ビューなど）では、エラーになる入力を渡さないでください（先に `is_valid_*` で検査する、など）。
- 金額・税金・法律・医療・金融モジュールのエラーはほとんど INVALID（法律の期間の末日の祝日判定が表の範囲 1955〜2099 年の外なら RANGE）（Java 版・正解表と同じ）。NULL を渡すと、`is_valid_*` は 0、それ以外の多くの関数は NULL を返します（`dates_wareki_parse(NULL)` は PARSE）。

### エラー番号

値の頭は `種類: [番号] 文面`（位置つきは `INVALID@3: [番号] 文面`、カレンダー定義の誤りは `INVALID@yearly:2: [番号] 文面`）です。
番号（`HK-TAX-0001` など）は、理由ごとに付いていて、どの言語の版でも同じ誤りには同じ番号です。番号の意味・原因・直し方の一覧は `エラー番号の一覧.md`（リポジトリでは `docs/error-codes.md`）にあります。
種類は頭にそのまま残っているので、`hikarikit.error_kind(ERROR_MESSAGE())` の答え（`INVALID@2` など）は番号が付く前と同じです。

番号の取り出し方（`CATCH` の中で `hikarikit.error_code(ERROR_MESSAGE())` を呼ぶと、`[ ]` の中が返ります。`error_kind` と対の関数です）:

```sql
BEGIN TRY
    SELECT hikarikit.money_tax_tax_of_net(100, 101, DEFAULT);   -- 税率が範囲外
END TRY
BEGIN CATCH
    SELECT hikarikit.error_kind(ERROR_MESSAGE()) AS kind,       -- INVALID
           hikarikit.error_code(ERROR_MESSAGE()) AS code;       -- HK-MONEY-0002
END CATCH;
```

- `error_code` も、JP Hikari Kit 以外のエラーなら NULL を返します。変換エラーの文面は長い値を途中で切りますが、番号は値の頭（種類のすぐあと）にあるので必ず残ります。
- 番号は、この版が持つ関数の、起こりうるエラーすべてに付きます（番号が付く前と、止まる入力・種類・場所は同じです）。
- 次のものには番号が付きません: データベース自身のエラー（存在しない日付の日付リテラルを渡したときの 241・242、インボイスの合計があふれたときの算術あふれ 8115 など。関数に入る前、または関数の外で止まる）と、
  埋め込みデータの表が空のときの `cp932_bitmap が空です`（データを流し忘れたときの案内）。
- 試験（`test/`）は、手本（Python 版）が返す番号まで比べます（`!INVALID[HK-TAX-0001]` の形）。手本に同じ呼び出しが無い件（SQL だけの書き方・NULL を渡す件・日付型に入らない引数）は種類だけで比べ、その件数を試験の出力に出します。

## 共通の引数の決まり

- 営業日の休み `flags`（足し算）: 1=土 2=日 4=祝日 8=年末年始（12/29〜1/3） 16=銀行（12/31〜1/3）。標準（土日祝休み）=**7**、官公庁=**15**、銀行=**23**。
- 寄せ方 `mode`: 0=寄せない 1=翌営業日 2=前営業日 3=翌営業日（月をまたぐなら前） 4=前営業日（月をまたぐなら翌）
- 和暦の書式 `style`: 0=`令和元年5月1日` 1=`令和1年5月1日` 2=`R1.5.1` 3=`R01.05.01`
- 全角半角の `flags`: 1=英数字 2=記号 4=空白 8=カナ（15=全部）
- 端数処理 `mode`: 0=切り捨て 1=四捨五入（0.5 は 0 から遠いほう） 2=切り上げ 3=銀行型（0.5 は偶数へ）。金額は円の整数（`bigint`）、絶対値 1,000 兆円未満、税率 0〜100。
- 元号の番号: 1=明治 2=大正 3=昭和 4=平成 5=令和

## 関数の一覧

### 日付（`dates_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `dates_wareki_format` | `(@d date, @style int = 0)` | nvarchar | 和暦の文字列にする |
| `dates_wareki_parse` | `(@input nvarchar(max))` | date | 和暦の文字列を読む（全角・空白・`R1.5.1`・`令1.5.1` など） |
| `dates_wareki_to_date` | `(@era int, @era_year int, @month int, @day int)` | date | 元号・和暦年・月・日 → 日付 |
| `dates_wareki_era_code` | `(@d date)` | int | 元号の番号（1873-01-01 より前は RANGE） |
| `dates_wareki_era_kanji` | `(@era int)` | nvarchar | 元号の名前 |
| `dates_wareki_era_year` | `(@d date)` | int | 和暦の年（元年は 1） |
| `dates_holidays_name_of` | `(@d date)` | nvarchar | 祝日・休日の名称。祝日でなければ NULL。1955〜2099 年 |
| `dates_holidays_is_holiday` | `(@d date)` | bit | 祝日・休日か |
| `dates_business_calendar_is_business_day` | `(@d date, @flags int = 7, @closed_days nvarchar(max) = N'')` | bit | 営業日か |
| `dates_business_calendar_add_business_days` | `(@d date, @n int, @flags = 7, @closed_days = N'')` | date | n 営業日後（負なら前。n=0 は起点のまま） |
| `dates_business_calendar_adjust` | `(@d date, @mode int, @flags = 7, @closed_days = N'')` | date | 休みの日を営業日に寄せる |
| `dates_business_calendar_count_business_days` | `(@from_date date, @to_date date, @flags = 7, @closed_days = N'')` | bigint | 両端を含む営業日数（from が後なら負） |
| `dates_business_calendar_payment_date` | `(@d date, @closing_day int, @months_after int, @pay_day int, @mode int, @flags = 7, @closed_days = N'')` | date | 締め日・支払日（0 は月末） |
| `dates_business_calendar_nth_business_day_of_month` | `(@year int, @month int, @n int, @flags = 7, @closed_days = N'')` | date | その月の n 番目（負は月末から）の営業日 |
| `dates_business_calendar_first_business_day` / `dates_business_calendar_last_business_day` | `(@year int, @month int, @flags = 7, @closed_days = N'')` | date | 月初・月末の営業日 |
| `dates_ages_age` | `(@birth date, @on_date date)` | int | 満年齢（2/29 生まれは平年なら 3/1 に加算） |
| `dates_ages_school_entry_year` | `(@birth date)` | int | 小学校に入学する年 |

### 文字（`text_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `text_kana_to_hankaku` | `(@input nvarchar(max), @flags int = 15)` | nvarchar | 全角 → 半角（濁点つきカナは 2 文字） |
| `text_kana_to_zenkaku` | `(@input nvarchar(max), @flags int = 15)` | nvarchar | 半角 → 全角（ｶﾞ は 1 文字にまとめる） |
| `text_kana_hiragana_to_katakana` / `text_kana_katakana_to_hiragana` | `(@input nvarchar(max))` | nvarchar | かな変換 |
| `text_zengin_to_zengin` | `(@input nvarchar(max), @ext bit = 0)` | nvarchar | 全銀フォーマット用の半角カナ。使えない文字は `INVALID@位置` |
| `text_zengin_to_zengin_bytes` | `(@input nvarchar(max), @ext bit = 0)` | varbinary | 同じものを JIS X 0201 のバイト列で |
| `text_zengin_account_name` | `(@input nvarchar(max), @ext bit = 0)` | nvarchar | 口座名義（法人略語つき。例 `ｶ)ﾕｳﾁﾖ`） |
| `text_zengin_abbreviation` | `(@name nvarchar(max))` | nvarchar | 略語表から探す（無ければ NULL）。表そのものは `hikarikit.zengin_abbreviation` |
| `text_cp932_find_non_cp932` | `(@input nvarchar(max))` | int | CP932 で表せない最初の文字の位置（無ければ -1） |
| `text_cp932_is_cp932` | `(@input nvarchar(max))` | bit | 全部 CP932 で表せるか |
| `text_cp932_to_cp932_safe` | `(@input nvarchar(max))` | nvarchar | 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を表せる字に置き換える |

### 番号（`number_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `number_check_digits_is_valid_my_number` `_corporate_number` `_invoice_number` `_gtin` `_luhn` | `(@input nvarchar(max))` | bit | 検査用数字が合うか（`number_check_digits_is_valid_my_number` のように `_is_valid_` の後ろに付く） |
| `number_check_digits_my_number_check_digit` `number_check_digits_corporate_number_check_digit` `number_check_digits_gtin_check_digit` `number_check_digits_luhn_check_digit` | `(@body nvarchar(max))` | int | 検査用数字の計算（不正な入力は INVALID） |
| `number_check_digits_normalize` | `(@input nvarchar(max))` | nvarchar | 全角英数を半角に、空白とハイフン類を除く |
| `number_phone_numbers_format_phone` / `number_phone_numbers_is_valid_phone` | `(@input nvarchar(max))` | nvarchar / bit | 電話番号のハイフン区切り（固定電話の市外局番は総務省の番号指定状況による） |
| `number_phone_numbers_format_postal_code` | `(@input nvarchar(max))` | nvarchar | 郵便番号を `123-4567` に |
| `number_public_codes_prefecture_name` | `(@code nvarchar(max))` | nvarchar | 都道府県コード → 名前（不正は NULL） |
| `number_public_codes_is_valid_local_government_code` / `number_public_codes_local_government_code_check_digit` | `(@code)` / `(@body)` | bit / int | 全国地方公共団体コード |
| `number_public_codes_is_valid_school_code` / `number_public_codes_school_code_check_digit` | `(@code, @lenient bit = 0)` / `(@body)` | bit / int | 学校コード（lenient は積の桁を足さない計算も許す） |
| `number_public_codes_is_valid_insurer_number` / `number_public_codes_insurer_number_check_digit` | `(@code)` / `(@body)` | bit / int | 保険者番号 |

### 金額（`money_`）

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `money_tax_round` | `(@numerator bigint, @denominator bigint, @mode int)` | bigint | 端数処理して整数にする |
| `money_tax_tax_of_net` / `money_tax_gross_of_net` | `(@net bigint, @rate int, @mode int = 0)` | bigint | 外税の消費税 / 税込 |
| `money_tax_tax_in_gross` / `money_tax_net_of_gross` | `(@gross bigint, @rate int, @mode int = 0)` | bigint | 内税の消費税 / 税抜 |
| `money_tax_invoice` | `(@lines nvarchar(max), @inclusive bit = 0, @mode int = 0)` | table(rate int, net bigint, tax bigint, gross bigint, ord int) | インボイス（税率ごとに合計して 1 回だけ端数処理。税率の大きい順） |
| `money_kanji_numbers_to_kanji` / `money_kanji_numbers_to_daiji` | `(@n bigint)` | nvarchar | 漢数字・大字（0 以上 1 京未満） |
| `money_kanji_numbers_receipt_amount` | `(@n bigint)` | nvarchar | 領収書の書き方（金壱万円也） |
| `money_kanji_numbers_with_commas` | `(@n bigint)` | nvarchar | 3 桁区切り |

### 名寄せ（`nayose_nayose_`）

名寄せ・突合の土台になる「ゆれをそろえる」処理です（手順は `説明書_名寄せモジュール.md`）。SQL Server の正規化機能も照合順序による同一視も使わず、表を埋め込んで全言語と同じ結果にします。
flags は足し算: 1=WIDTH 2=COMPAT 4=KANJI 8=SPACE 16=CASE 32=HYPHEN 64=SYMBOL 128=KANA_LOOSE（STANDARD=63・LOOSE=255）。`corp_mode`: 0=そのまま 1=法人格を取り除く 2=正式名にそろえる。範囲外は INVALID。NULL を渡すと NULL（`company_parts` は 0 行）。

| 関数 | 引数 | 戻り値 | 説明 |
|---|---|---|---|
| `nayose_nayose_normalize_text` | `(@input nvarchar(max), @flags int)` | nvarchar | 汎用のそろえ |
| `nayose_nayose_normalize_company` | `(@input nvarchar(max), @flags int, @corp_mode int)` | nvarchar | 会社・法人名 |
| `nayose_nayose_company_parts` | `(@input nvarchar(max))` | 表（`corp_type int, corp_position int, body nvarchar(max)`） | 法人格の種類（0=なし）・位置（0=なし 1=前 2=後）・本体。表値関数（1 行） |
| `nayose_nayose_company_parts_text` | `(@input nvarchar(max))` | nvarchar | 同じものを `種類|位置|本体` の文字列で（補助） |
| `nayose_nayose_normalize_person` | `(@input nvarchar(max), @flags int)` | nvarchar | 個人の氏名 |
| `nayose_nayose_normalize_kana` | `(@input nvarchar(max), @flags int)` | nvarchar | 読みのカナ（ひらがな → カタカナ・WIDTH は必ず） |
| `nayose_nayose_normalize_address` | `(@input nvarchar(max), @flags int)` | nvarchar | 住所（漢数字・丁目番地号・ヶ・ノ・ハイフン） |
| `nayose_nayose_standard_kanji` | `(@input nvarchar(max))` | nvarchar | 旧字体・異体字を標準の字に置き換えるだけ |

```sql
SELECT hikarikit.nayose_nayose_normalize_text(N'㈱ｻﾝﾌﾟﾙ　ＡＢＣ', 63);                    -- (株)サンプルABC
SELECT hikarikit.nayose_nayose_normalize_company(N'ｶ)ｻﾝﾌﾟﾙ', 63, 2);                    -- 株式会社サンプル
SELECT * FROM hikarikit.nayose_nayose_company_parts(N'サンプル株式会社');                  -- 1, 2, サンプル
SELECT hikarikit.nayose_nayose_normalize_address(N'東京都千代田区丸の内一丁目２番３号', 63);  -- 東京都千代田区丸の内1-2-3
SELECT hikarikit.nayose_nayose_normalize_person(N'𠮷田　太郎', 63);                          -- 吉田太郎
```

作りの要点（`src/70_nayose.sql`）:

- **文字の単位は UTF-16 の「1 文字」**。𠮷 のような 2 単位（サロゲートペア）も 1 文字として表を引き、単独のサロゲートはそのまま残します（4000 単位を超える長い文字列も同じ結果）。
- **速さのために、表の引き方を工夫しています**（スカラー関数の中で文字を 1 つずつ T-SQL で回すと遅いため）。文字列を 1 文字ずつの行に分け（`_nayose_chars4`）、表を結合で 1 回引いて `STRING_AGG` で戻します。
  - COMPAT → WIDTH → KANJI は、順にかけた結果を表 `nayose_map`（mask = フラグの組み合わせ別）に前もって持たせ、**1 回の表引き**で済ませます。KANA_LOOSE も表 `nayose_loose` 1 回です。
  - 非 ASCII の字が無い、ハイフン類が無い、漢数字が無い、などは表を引かずにそのまま返します。ハイフン・半角の濁点・住所の漢数字・丁目番地号は、該当の場所だけ `PATINDEX` で探して置き換えます。
  - 空白・記号の取り除きと大文字化は `TRANSLATE` と `REPLACE`（バイナリ照合）で一度に行います。
  - `nvarchar(max)` の `SUBSTRING` は遅いので、4000 単位までは `nvarchar(4000)` の変数にして処理します（結合は `LOOP JOIN` で表を索引で引かせます）。
- 表: 幅・互換・旧字体の置き換え（`nayose_map`）・半角濁点の合成（`nayose_compose`）・カナのゆれ（`nayose_loose`）・法人格（`nayose_corp`・`nayose_corp_variant`）・連番（`nayose_seq`）。元は `tests/vectors/nayose_table_*.tsv`、生成は `tools/sql/sqlserver_nayose.py`。法人格の検出用の形は流すときに SQL の中で作ります。
- `company_parts` は複数ステートメントの表値関数です。

**性能**（SQL Server 2022・Apple シリコンの Docker（Rosetta）・メモリ 2GB。1 行ずつ関数を呼ぶ `SELECT SUM(LEN(関数(列)))` を 5,000 行で測定。実機の amd64 はもっと速い見込みです）:

| 呼び出し | 5,000 行の時間 | 1 秒あたり |
|---|---|---|
| `normalize_text(…, 63)`（氏名の長さ・漢字かな） | 約 0.9〜1.1 秒 | 約 5,000 行 |
| `normalize_text(…, 63)`（ASCII だけ） | 約 0.55 秒 | 約 9,000 行 |
| `normalize_text(…, 255)`（半角カナの濁点まじり） | 約 3.6〜4.9 秒 | 約 1,200 行 |
| `normalize_company(…, 63, 2)` | 約 4.0〜5.6 秒 | 約 1,000 行 |
| `company_parts`（表値関数） | 約 1.1 秒 | 約 4,500 行 |
| `normalize_address(…, 63)` | 約 4.4〜5.9 秒 | 約 1,000 行 |

（参考: 既存の `text_kana_to_zenkaku` は 5,000 行で約 0.8 秒。測定中は同じ機械で別の処理も動いていたので、数割はぶれます。）
100 万行のような大量の名寄せは、夜間などのバッチで正規化した列に書き戻しておくのがおすすめです（`UPDATE … SET name_norm = hikarikit.nayose_nayose_normalize_text(name, 63)`）。照合は書き戻した列（索引つき）どうしで行います。

## 埋め込みデータ

| 表 | 中身 | 元データ |
|---|---|---|
| `hikarikit.phone_area_rule` | 市外局番の長さの規則 | `data/phone_area_rules.tsv`（総務省「電気通信番号指定状況」） |
| `hikarikit.cp932_bitmap` | CP932 で表せる文字のビット表（U+0000〜U+FFFF） | `data/cp932_bmp.b64` |
| `hikarikit.zengin_abbreviation` | 口座名義の略語表（64 行） | Java 版の略語表と同じ |
| `hikarikit.nayose_map` ほか `nayose_*` | 名寄せの表（幅・互換・旧字体・カナ・法人格） | `tests/vectors/nayose_table_*.tsv`（Unicode 18.0.0・常用漢字表ほか。`説明書_名寄せモジュール.md` の第 3 節） |

祝日の規則・元号・都道府県名は関数の中の定数です。生成は `python3 tools/sql/gen_sqlserver.py data`（名寄せの表は `tools/sql/sqlserver_nayose.py` が呼ばれます）。

## テスト

```sh
sql/sqlserver/build.sh                       # 2019-latest と 2022-latest を順に
sql/sqlserver/build.sh 2022-latest           # イメージのタグを指定
HIKARIKIT_DB_COLLATION=Japanese_XJIS_100_CI_AI_KS_WS_SC sql/sqlserver/build.sh   # データベースの照合順序を変えて確かめる（2019 の Linux 版は _140 系が無いので _100 系）
```

`build.sh` は次を行います: 生成（`tools/sql/gen_sqlserver.py all`）→ Docker でコンテナを起動（`--platform linux/amd64`・メモリ 2GB）→
`hikarikit.sql` を流して作成（2 回流して、流し直せることも確かめる）→ テストの SQL（`test/*.sql`。正解表から生成）を流す → 最後に `成功 n / 失敗 n` を出す →
`drop.sql` で取り除く → コンテナと作業用ファイルを片付ける。失敗があれば異常終了します。

- SQL Server は amd64 のコンテナだけです。Apple シリコンの Docker Desktop では Rosetta で動きます（Docker Desktop の設定で Rosetta を有効に。メモリは 4GB 以上を推奨）。
- テストは各ケースを `uf_test.cases` に入れ、`uf_test.run_pending` が 1 件ずつ動的 SQL で実行し、`TRY…CATCH` で結果かエラーの種類（`!RANGE` `!INVALID` `!PARSE` `!INVALID@位置`）を取って期待値と比べます（比較はバイナリ照合・長さも一致）。
- 作業用ファイルは `/tmp`（環境変数 `HIKARIKIT_TMP` で変更可）に作り、終わったら消します。
- 正解表の場所は環境変数 `HIKARIKIT_VECTORS`（既定 `tests/vectors`）。
- 名寄せは正解表 `nayose_*.tsv` の全件（5,520 件）を照合します。別に、ランダムな文字列 約 1.9 万件（半角カナの濁点・サロゲートペア・旧字体・法人格・住所の漢数字・4000 単位を超える長い文字列）を Python の参照実装と突き合わせて、すべて一致することを確かめました（使い捨ての確認で、リポジトリには入れていません）。
- 祝日は 1955-01-01 から内閣府の表の最後の年（2027）まで全日（26,663 日）を表と照合します。

## Java 版との違い

- 真偽は `bit`、配列は文字列、省略する引数は `DEFAULT`、エラーは変換エラー 245 の値の頭（上の「エラー」）。
- 春分・秋分の近似式は `decimal` で計算します（Java 版は double ですが、1955〜2099 年で結果は同じです）。
- 日付の計算は `date` 型の範囲（0001〜9999 年）です。端（9999-12-31 など）を越える計算は SQL Server の算術あふれのエラーになります（Java 版などは別の扱い）。
- 利息・延滞税・贈与税の途中計算は `decimal(38,0)` と、商と余りに分けた `bigint` で行い（浮動小数点なし）、あふれません。
- インボイスの明細の合計が bigint をあふれると、SQL Server の算術あふれのエラー（8115）になります（Java 版は黙ってあふれます）。
- 名寄せ: Java 版は NULL を渡すと例外ですが、SQL では NULL を返します。`company_parts` は 0 行です。
- 名前が `_` で始まる関数と `_raise`・`_cp_flatten` は内部用です。
