# JP Hikari Kit SQL 版（MySQL）

日本の業務で使う計算（和暦・祝日・営業日・年齢、全角半角・全銀カナ・CP932、検査用数字・電話番号・公的コード、消費税・端数処理・漢数字、所得税・贈与税・延滞税・印紙税、期間・相続分・利息・裁判所の手数料、自己負担・高額療養費・医療機関コード、預金利子の税・日割り利息・返済予定表、名寄せ（表記ゆれをそろえる））を、
**MySQL のストアド関数**として使えるようにしたものです。Java 版と同じ正解表（`tests/vectors/`）で全件確かめています。

- 対応: **MySQL 8.0 以上**（8.0 と最新で確認）。**MariaDB は対象外**（ストアド関数の構文・JSON・照合順序の扱いが異なるため）。
- 外部の部品は要りません。関数は `hikarikit` データベースに作ります（関数名は `hikarikit.<関数の一覧の id の . を _ にしたもの>`。下の「決まり」）。
- 入っているモジュール: 日付（`dates_`）・文字（`text_`）・番号（`number_`）・金額（`money_`）・税金（`tax_`）・法律（`law_`）・医療（`medical_`）・金融（`finance_`）・名寄せ（`nayose_nayose_`）、日付の拡充 4 つ（`dates_calc_`・`dates_wareki_`・`dates_ages_school_grade`＝計算、`dates_text_`＝読み書き、`dates_calendar_`・`dates_holidays_list_*`＝会社のカレンダー・祝日の一覧、`dates_koyomi_`＝旧暦・六曜・二十四節気・雑節）。
- **ファイル形式（全銀ファイルの作成・読み込み）は SQL 版の対象外**です。バイト列の組み立てはデータベースの外でするものなので、ほかの言語版を使ってください。

## 入れ方

```sh
# 作成（ファイル名の順に流す。サーバーの文字コードは気にしなくて構いません：各ファイルの先頭で utf8mb4 にします）
cat sql/mysql/src/*.sql | mysql -u root -p --default-character-set=utf8mb4
```

- 各ファイルは `DELIMITER $$` を使います。**`mysql` コマンドで流してください**（`DELIMITER` を解釈しない画面ツールでは、そのツールの「区切り文字」の設定で `$$` を使います）。
- 作成には `CREATE ROUTINE` と `CREATE`（データベース `hikarikit` の作成・表 10 個）の権限が要ります。バイナリログが有効でも、関数は `DETERMINISTIC` と `READS SQL DATA` を宣言しているので `log_bin_trust_function_creators` の設定は要りません。
- 使う側は `SELECT` と `EXECUTE`（`hikarikit.*`）の権限があれば足ります。
- 使う接続の文字コードは **utf8mb4** にしてください（`SET NAMES utf8mb4`）。

```sql
SELECT hikarikit.dates_wareki_format('2026-12-10', 0);                 -- 令和8年12月10日
SELECT hikarikit.dates_wareki_parse('R8.12.10');                       -- 2026-12-10
SELECT hikarikit.dates_business_calendar_add_business_days('2026-12-25', 3, 7, NULL);  -- 3 営業日後（土日祝休み）
SELECT hikarikit.money_tax_tax_of_net(1000, 10, 1);                 -- 100（四捨五入）
SELECT hikarikit.money_kanji_numbers_to_daiji(1234567);                       -- 壱百弐拾参万四千五百六拾七
SELECT hikarikit.number_phone_numbers_format_phone('0312345678');             -- 03-1234-5678
SELECT hikarikit.text_zengin_account_name('株式会社ユウチヨシヨウジ', 0);  -- ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
```

## 決まり

- **名前**: `hikarikit.` ＋ 関数の一覧（`catalog/functions.json`）の id の `.` を `_` にしたもの（4 種類の SQL で共通。CLI の id とも 1 対 1）。例 `dates.wareki.format` → `hikarikit.dates_wareki_format`、`money.tax.tax_of_net` → `hikarikit.money_tax_tax_of_net`。引数の順は一覧の params の順（`p_` を付けた名前）。名前が `_` で始まるものは内部用なので直接は呼ばないでください。MySQL の識別子は 64 文字までですが、いちばん長い名前も 53 文字なので短縮はありません。
- **型**: 日付は `DATE`（時刻・タイムゾーンは見ません）、整数は `INT`、金額は `BIGINT`（円。浮動小数点は使いません）、真偽は `TINYINT(1)`（1 / 0）、文字は `TEXT`（utf8mb4）。
- **文字の比べ方**: 全角と半角・大文字と小文字を区別するため、`hikarikit` データベースは照合順序 `utf8mb4_0900_bin`、関数の引数と戻り値も同じ指定にしています。呼ぶ側の列の照合順序が違っても、関数の中の比較には影響しません。
- **エラー**: `SIGNAL SQLSTATE '45000'`。メッセージは `種類: [番号] 文面` の形です（番号は下の「エラー番号」）。
  - `RANGE: …`（対応範囲の外）、`INVALID: …`（存在しない日付・不正な引数）、`PARSE: …`（文字列を読み取れない）。
  - 全銀カナにできない文字は `INVALID@位置: …`（位置は 0 始まりのコードポイント位置）。
  - 種類は `SUBSTRING_INDEX(MESSAGE_TEXT, ':', 1)` で取り出せます（例は下の「エラーを受け取る」）。
- **NULL**: `NULL` を渡すと多くの関数は `NULL`（文字の関数は `NULL`、番号の `is_valid_*` は 0）を返します。厳密に決めているのは、祝日でない日の `dates_holidays_name_of`（`NULL`）、コードが不正な `number_public_codes_prefecture_name`（`NULL`）です。
- **引数の列挙・フラグ**: Java 版・正解表と同じ番号です。
  - 和暦の書式 `style`: 0=令和元年5月1日 1=令和1年5月1日 2=R1.5.1 3=R01.05.01。
  - 休みの種類 `flags`: 1=土 2=日 4=祝日・休日 8=年末年始（12/29〜1/3）16=銀行（12/31〜1/3）。土日祝休みは 7。
  - 寄せ方 `mode`: 0=寄せない 1=翌営業日 2=前営業日 3=翌（月をまたぐなら前）4=前（月をまたぐなら翌）。
  - 端数処理 `mode`（金額）: 0=切り捨て 1=四捨五入 2=切り上げ 3=銀行型。
  - 全角半角の `flags`: 1=英数字 2=記号 4=空白 8=カナ（15 で全部）。
- **リスト引数**: 会社独自の休み `closed_days` は `'2026-12-28|2026-12-29'` のように `YYYY-MM-DD` を `|`（`,` `;` も可）でつなぎます。無ければ `NULL` か `''`。

### エラーを受け取る

```sql
USE 自分のデータベース;
DELIMITER $$
CREATE PROCEDURE demo()
BEGIN
  DECLARE EXIT HANDLER FOR SQLSTATE '45000'
  BEGIN
    GET DIAGNOSTICS CONDITION 1 @msg = MESSAGE_TEXT;
    SELECT SUBSTRING_INDEX(@msg, ':', 1) AS error_kind, @msg AS message;   -- INVALID | INVALID: [HK-COM-0002] 存在しない日付です
  END;
  SELECT hikarikit.dates_wareki_parse('令和8年2月30日');
END$$
DELIMITER ;
```

### エラー番号

メッセージは `種類: [番号] 文面`（位置つきは `INVALID@3: [番号] 文面`、カレンダー定義の誤りは `INVALID@yearly:2: [番号] 文面`）です。
番号（`HK-TAX-0001` など）は、理由ごとに付いていて、どの言語の版でも同じ誤りには同じ番号です。番号の意味・原因・直し方の一覧は `エラー番号の一覧.md`（リポジトリでは `docs/error-codes.md`）にあります。
種類は頭にそのまま残っているので、`SUBSTRING_INDEX(@msg, ':', 1)` で種類を取り出す書き方は、番号が付く前と同じに使えます。

番号の取り出し方（`GET DIAGNOSTICS` でメッセージを受けて、`[ ]` の中を取る。`REGEXP_SUBSTR` は MySQL 8.0 以降）:

```sql
DELIMITER $$
CREATE PROCEDURE demo2()
BEGIN
  DECLARE EXIT HANDLER FOR SQLSTATE '45000'
  BEGIN
    GET DIAGNOSTICS CONDITION 1 @msg = MESSAGE_TEXT;
    SELECT SUBSTRING_INDEX(@msg, ':', 1) AS error_kind, REGEXP_SUBSTR(@msg, 'HK-[A-Z]+-[0-9]{4}') AS error_code;
    -- INVALID | HK-MONEY-0002
  END;
  SELECT hikarikit.money_tax_tax_of_net(100, 101, 0);   -- 税率が範囲外
END$$
DELIMITER ;
```

- 番号は、この版が持つ関数の、起こりうるエラーすべてに付きます（番号が付く前と、止まる入力・種類・場所は同じです）。
- 次のものには番号が付きません: データベース自身のエラー（存在しない日付の日付リテラル `'2026-02-30'` を渡したときの `Incorrect date value`・数値のあふれなど。関数に入る前、または関数の外で止まる）。
- MySQL の `MESSAGE_TEXT` は **128 文字まで**です。種類と番号は必ず残し、長くなる文面は短くします（場所つきのメッセージは、場所の後ろを削ります）。また `MESSAGE_TEXT` は 3 バイトまでの文字しか持てないので、場所に入った `𠮷` や絵文字などの 4 バイト文字は `?` になって返ります。
- 試験（`build.sh`）は、手本（Python 版）が返す番号まで比べます（`!INVALID[HK-TAX-0001]` の形）。手本に同じ呼び出しが無い件（NULL を渡す件・日付型に入らない引数）は種類だけで比べ、その件数を出力に出します。
  `HIKARIKIT_FUZZ=300 sh sql/mysql/build.sh` とすると、手本と同じ乱数の入力も関数ごとに最大 300 件流して比べます。

### 表を返すもの（MySQL は表を返す関数が作れません）

Java 版などで表（行の並び）を返すもの、または複数の値を返すものは、**JSON の配列を返す関数**と、実行役と同じ取り決めの**文字列を返す関数（名前の終わりに `_text`）**の組にしています（結果を一時表に入れるストアドプロシージャは、呼び出しが文を分けないといけず SELECT の中で使えないため採りませんでした）。JSON 版は `JSON_TABLE` で表にできます。

| 内容 | JSON 版（配列の中身） | 文字列版 |
|---|---|---|
| インボイスの税率ごとの合計（`money.tax.invoice`） | `money_tax_invoice(lines, inclusive, mode)`（`{"rate","net","tax","gross"}`、税率の大きい順） | `money_tax_invoice_text` … `税率\|税抜合計\|消費税\|税込合計` を `;` でつなぐ。入力の `lines` は `'10\|1000;10\|2000;8\|500'` |

相続分の引数: `children` は 存命の子 `1`、先に亡くなった子 `[…]`（中はその子。`[1,1]`・`[1,[1,1]]`）を `,` でつなぐ（例 `'1,[1,1]'`、いなければ `''`）。`siblings` は 全血 `F`・半血 `H`、先に亡くなった人は `F[1,1]`（中は甥・姪の人数分の `1`）を `,` でつなぐ（例 `'F,H,F[1,1]'`）。書き方が違うと `INVALID`。

```sql
SELECT t.* FROM JSON_TABLE(hikarikit.money_tax_invoice('10|1000;10|2000;8|500', 0, 0), '$[*]'
  COLUMNS (rate INT PATH '$.rate', net BIGINT PATH '$.net', tax BIGINT PATH '$.tax', gross BIGINT PATH '$.gross')) t;

  COLUMNS (no INT PATH '$.no', payment BIGINT PATH '$.payment', principal BIGINT PATH '$.principal',
           interest BIGINT PATH '$.interest', balance BIGINT PATH '$.balance')) t;      -- 返済予定表（420 行）

SELECT hikarikit.law_inheritance_legal_shares_text(1, '1,[1,1]', 0, '');   -- spouse=1/2;c1=1/4;c2.1=1/8;c2.2=1/8
```

日付の拡充の 4 モジュール（`41_dates_calc.sql`〜`44_koyomi.sql`）の一覧・表を返す関数も同じ組です（JSON 版と `_text` 版）。
`_text` は、一覧は要素を `|` で、表は列を `|`・行を `;` でつなぎます（日付は YYYY-MM-DD、値なしは空文字）。
これらの関数は引数を省略できません（MySQL の関数は DEFAULT を持てない）ので、全部渡してください（例 `dates_calc_weekday(d, 0)`）。
会社のカレンダーの定義の誤りだけは、メッセージの頭に場所が付きます（`INVALID@yearly:2: …`。種類は `SUBSTRING_INDEX(MESSAGE_TEXT, ': ', 1)` で取り出す）。
祝日の表は `calendar_holiday`、旧暦の表は `koyomi_month`・`koyomi_term`・`koyomi_zassetsu`・`koyomi_zassetsu_name`（どれも `hikarikit` データベース）。

### 税金・法律・医療・金融の扱う範囲

Java 版と同じです（それより先の年・制度の変更は更新版で足します）。

- 税金: 所得税の速算表・復興特別所得税・報酬の源泉徴収（令和 8 年 4 月 1 日現在）、退職所得、贈与税（暦年課税）、印紙税（第 1・2・17 号。軽減措置は 2027-03-31 まで）、簡易課税。延滞税の割合は 1962〜2027 年分だけで、それ以外の日を含むと `INVALID`。
- 法律: 法定利率は 2029-03-31 までの日だけ（それ以後は `INVALID`）。期間の末日が休日のとき `holiday_rule` を使うと祝日の表（1955〜2099 年）を見るので、範囲外は `RANGE`。
- 医療: 高額療養費は診療月が平成 30 年 8 月〜令和 9 年 7 月の分だけ（範囲外は `INVALID`）。所得区分の番号は `catalog/functions.json` と同じ（0〜4・10〜15）。
- 金融: 利率は 0.01% 単位の整数。返済は最大 1,200 回。計算の途中は DECIMAL で、浮動小数点は使いません。

## 関数の一覧

| 関数 | 戻り値 | 内容 |
|---|---|---|
| `dates_wareki_format(date, style)` | 文字列 | 和暦の文字列にする |
| `dates_wareki_parse(text)` | DATE | 和暦の文字列を日付にする |
| `dates_holidays_name_of(date)` | 文字列 | 祝日の名前を調べる |
| `dates_holidays_is_holiday(date)` | 0/1 | 祝日かどうか調べる |
| `dates_business_calendar_is_business_day(date, flags, closed_days)` | 0/1 | 営業日かどうか調べる |
| `dates_business_calendar_add_business_days(date, n, flags, closed_days)` | DATE | n 営業日後の日付を求める |
| `dates_business_calendar_adjust(date, mode, flags, closed_days)` | DATE | 休みの日を営業日に寄せる |
| `dates_business_calendar_count_business_days(from, to, flags, closed_days)` | INT | 期間の営業日数を数える |
| `dates_business_calendar_payment_date(date, closing_day, months_after, pay_day, mode, flags, closed_days)` | DATE | 締め日と支払日から支払日を求める |
| `dates_business_calendar_nth_business_day_of_month(year, month, n, flags, closed_days)` | DATE | その月の n 番目の営業日を求める |
| `dates_ages_age(birth, on)` | INT | 満年齢を求める |
| `dates_ages_school_entry_year(birth)` | INT | 小学校に入学する年を求める |
| `text_kana_to_hankaku(input, flags)` | 文字列 | 全角を半角にする |
| `text_kana_to_zenkaku(input, flags)` | 文字列 | 半角を全角にする |
| `text_kana_hiragana_to_katakana(input)` | 文字列 | ひらがなをカタカナにする |
| `text_kana_katakana_to_hiragana(input)` | 文字列 | カタカナをひらがなにする |
| `text_zengin_to_zengin(input, ext)` | 文字列 | 全銀フォーマット用の半角カナにする |
| `text_zengin_to_zengin_bytes(input, ext)` | VARBINARY | 全銀フォーマット用のバイト列にする |
| `text_zengin_account_name(input, ext)` | 文字列 | 口座名義を略語と全銀カナにする |
| `text_cp932_find_non_cp932(input)` | INT | CP932 で表せない最初の文字の位置を探す |
| `text_cp932_is_cp932(input)` | 0/1 | CP932 で全部表せるか調べる |
| `text_cp932_to_cp932_safe(input)` | 文字列 | 化けやすい文字を置き換える |
| `number_check_digits_is_valid_my_number(input)` | 0/1 | マイナンバーとして正しいか調べる |
| `number_check_digits_is_valid_corporate_number(input)` | 0/1 | 法人番号として正しいか調べる |
| `number_check_digits_is_valid_invoice_number(input)` | 0/1 | インボイス登録番号として正しいか調べる |
| `number_check_digits_is_valid_gtin(input)` | 0/1 | GTIN（JAN）として正しいか調べる |
| `number_check_digits_is_valid_luhn(input)` | 0/1 | クレジットカード番号（Luhn）として正しいか調べる |
| `number_check_digits_my_number_check_digit(body)` | INT | マイナンバーの検査用数字を計算する |
| `number_check_digits_corporate_number_check_digit(body)` | INT | 法人番号の検査用数字を計算する |
| `number_check_digits_gtin_check_digit(body)` | INT | GTIN（JAN）の検査用数字を計算する |
| `number_check_digits_luhn_check_digit(body)` | INT | Luhnの検査用数字を計算する |
| `number_check_digits_normalize(input)` | 文字列 | 全角の英数字・ハイフン類・空白を取り除いて半角にそろえる |
| `number_phone_numbers_format_phone(input)` | 文字列 | 電話番号をハイフン区切りにする |
| `number_phone_numbers_is_valid_phone(input)` | 0/1 | 電話番号として正しいか調べる |
| `number_phone_numbers_format_postal_code(input)` | 文字列 | 郵便番号を 123-4567 の形にする |
| `number_public_codes_prefecture_name(code)` | 文字列 | 都道府県コードから都道府県名を調べる |
| `number_public_codes_is_valid_local_government_code(code)` | 0/1 | 全国地方公共団体コードとして正しいか調べる |
| `number_public_codes_local_government_code_check_digit(body)` | INT | 全国地方公共団体コードの検査数字を計算する |
| `number_public_codes_is_valid_school_code(code, lenient)` | 0/1 | 学校コードとして正しいか調べる |
| `number_public_codes_school_code_check_digit(body)` | INT | 学校コードの検査数字を計算する |
| `number_public_codes_is_valid_insurer_number(code)` | 0/1 | 保険者番号として正しいか調べる |
| `number_public_codes_insurer_number_check_digit(body)` | INT | 保険者番号の検査番号を計算する |
| `money_tax_round(numerator, denominator, mode)` | BIGINT | 分数を整数に丸める |
| `money_tax_tax_of_net(net, rate, mode)` | BIGINT | 税抜金額から消費税（外税）を求める |
| `money_tax_gross_of_net(net, rate, mode)` | BIGINT | 税抜金額から税込金額を求める |
| `money_tax_tax_in_gross(gross, rate, mode)` | BIGINT | 税込金額に含まれる消費税（内税）を求める |
| `money_tax_net_of_gross(gross, rate, mode)` | BIGINT | 税込金額から税抜金額を求める |
| `money_tax_invoice_text(lines, inclusive, mode)` | 文字列 | インボイスの税率ごとの合計を求める（文字列版） |
| `money_kanji_numbers_to_kanji(number)` | 文字列 | 金額を漢数字にする |
| `money_kanji_numbers_to_daiji(number)` | 文字列 | 金額を大字（壱 弐 参 拾）にする |
| `money_kanji_numbers_receipt_amount(number)` | 文字列 | 領収書の書き方（金…円也）にする |
| `money_kanji_numbers_with_commas(number)` | 文字列 | 3 桁区切りにする |
| `money_tax_invoice(lines, inclusive, mode)` | JSON | インボイスの税率ごとの合計（JSON の配列） |
| `law_inheritance_legal_shares_text(spouse, children, ascendants, siblings)` | 文字列 | 法定相続分を求める（文字列版） |
| `law_inheritance_reserved_shares_text(spouse, children, ascendants, siblings)` | 文字列 | 遺留分を求める（文字列版） |
| `finance_loan_equal_principal_text(principal, rate_bp, count, remainder_first)` | 文字列 | 元金均等返済の返済予定表を作る（文字列版） |
| `finance_loan_annuity_text(principal, rate_bp, count, payment)` | 文字列 | 元利均等返済の返済予定表を作る（文字列版） |
| `nayose_nayose_normalize_text(input, flags)` | 文字列 | 文字列のゆれをそろえる（flags で選ぶ。63 で標準、255 で全部） |
| `nayose_nayose_normalize_company(input, flags, corp_mode)` | 文字列 | 会社名のゆれをそろえる（法人格を取り除く・正式名にそろえる・そのまま） |
| `nayose_nayose_company_parts(input)` | JSON | 会社名を法人格と本体に分ける（`{"corp_type","corp_position","body"}`。予約語を避けた名前で、4 種類の SQL 版で共通） |
| `nayose_nayose_company_parts_text(input)` | 文字列 | 同（文字列版。`種類\|位置\|本体`） |
| `nayose_nayose_normalize_person(input, flags)` | 文字列 | 氏名のゆれをそろえる |
| `nayose_nayose_normalize_kana(input, flags)` | 文字列 | 読みのカナのゆれをそろえる（ひらがな → カタカナ） |
| `nayose_nayose_normalize_address(input, flags)` | 文字列 | 住所のゆれをそろえる（漢数字・丁目番地号・ヶ・ノ・ハイフン） |
| `nayose_nayose_standard_kanji(input)` | 文字列 | 旧字体・異体字を標準の字に置き換える |

（引数名は SQL の中では `p_` を付けています。引数の並びが関数の呼び方です。）

## 埋め込みデータ

生成物です（`python3 tools/sql/mysql_gen_data.py`、名寄せの表は `python3 tools/sql/mysql_gen_nayose.py`。手で編集しません）。作成時に `hikarikit` データベースへ表として入ります。

| 表 | 内容 |
|---|---|
| `text_cp932_bits` | CP932 で表せる文字（U+0000〜U+FFFF のビット表。8192 行） |
| `text_zengin_abbreviation` | 全銀の略語表（法人・営業所・事業） |
| `number_phone_area` | 固定電話の市外局番の長さの規則（総務省「電気通信番号指定状況」から） |
| `nayose_compat` | 互換文字の分解（㈱ → (株) など。1,897 件） |
| `nayose_width` | 全角・半角の対応（172 件）。`nayose_compose` は半角の濁点・半濁点の合成（31 件） |
| `nayose_kanji` | 旧字体・異体字 → 標準の字（378 件） |
| `nayose_kana_loose` | カナのゆれ（濁点・小書き・ヴ ヂ ヅ ヰ ヱ ヲ など。ひらがな含め 88 件） |
| `nayose_corp` / `nayose_corp_variant` | 法人格 43 種と、検出に使う形（正式名・括弧つきの略記・全銀の略語。135 件） |

祝日の規則・和暦の元号の境目・各種コードの規則は関数の中の定数です。

## テスト

```sh
sql/mysql/build.sh                 # mysql:8.0 と最新の mysql を順に確かめる
sql/mysql/build.sh mysql:8.4       # 指定した版だけ
```

Docker で MySQL を起動（データは tmpfs）→ `src/*.sql` を流す → `tools/sql/mysql_gen_tests.py` が正解表から作ったテスト SQL を流す → コンテナを消す、までを自動でします。
テストは関数ごとに正解表の全行を呼び、期待値（`!RANGE`・`!INVALID@3` などのエラーも）と比べて、最後に「成功 n / 失敗 n」を出します。祝日は 1955〜2027 年の全日を内閣府の表と照合します。返済予定表は JSON 版と文字列版の両方を呼んで、件数・初回・最終回・返済総額・利息総額を正解表と照合します。
作業用のファイルは `/tmp/hikarikit-mysql/`（環境変数 `HIKARIKIT_TMP` で変更可）に置き、終われば消します。正解表の場所は `HIKARIKIT_VECTORS`（既定 `tests/vectors`）。

## ほかの言語との違い

- 実行役（ランナー）は作りません。適合テストは上の SQL テストで代えています。
- 関数の中のループは営業日の計算などで日数分回るため、非常に長い期間（数十年分の営業日数など）を 1 行ごとに計算すると遅くなります。
- DATE の範囲は MySQL に従い 1000-01-01〜9999-12-31 です（Java 版は年 1〜9999）。和暦・祝日・営業日は 1873 年以降を扱うので影響しません。
- 文字は MySQL のコードポイント単位（utf8mb4）で扱います。Java 版の UTF-16 のサロゲートペアの扱いとは、位置の数え方が違う場合があります（`text_cp932_find_non_cp932` など。コードポイント単位の位置を返します）。

## 名寄せ（`nayose_nayose_*`）

表記のゆれをそろえて、名寄せ・突合・入金消込の土台にする関数です。仕様は `説明書_名寄せモジュール.md`、手本は Java 版（`nayose/`）、正解表は `tests/vectors/nayose_*.tsv`（全件。表の全件の 1 字ずつの確認を含む）です。

```sql
SELECT hikarikit.nayose_nayose_normalize_text('ＡＢＣ　㈱ｻﾝﾌﾟﾙ', 63);                 -- ABC(株)サンプル（標準 = 63）
SELECT hikarikit.nayose_nayose_normalize_company('（株）サンプル商事', 63, 2);       -- 株式会社サンプル商事（正式名にそろえる）
SELECT hikarikit.nayose_nayose_normalize_company('サンプル商事株式会社', 63, 1);     -- サンプル商事（法人格を取り除く）
SELECT hikarikit.nayose_nayose_company_parts_text('サンプル商事株式会社');          -- 1|2|サンプル商事（種類|位置|本体。位置 0 なし・1 前・2 後）
SELECT hikarikit.nayose_nayose_normalize_address('東京都架空区サンプル町一丁目二番三号', 0);   -- 東京都架空区サンプル町1-2-3
```

- `flags`（足し合わせる）: 1=幅 2=互換 4=旧字体 8=空白を取る 16=大文字 32=ハイフン 64=区切り記号を取る 128=カナのゆれ（63 が標準、255 が全部）。`corp_mode`: 0=そのまま 1=法人格を取り除く 2=正式名。範囲外は `INVALID`。`NULL` を渡すと `NULL`。
- 文字はコードポイントで数えるので、𠮷 のような 4 バイトの文字も 1 文字です（MySQL は utf8mb4）。
- 表は上の「埋め込みデータ」のとおり `hikarikit` の表です。表の元は `tests/vectors/nayose_table_*.tsv` で、`tools/sql/mysql_gen_nayose.py` が `tools/embed_nayose.py` を使って作ります。
- 速さ（MySQL 8.0・Docker 内の目安）: 1 件 0.1〜0.5 ミリ秒（氏名 0.1・住所 0.5・会社名の法人格の分離つき 0.4）。100 万件で数分です。大量のデータを 1 回だけそろえるときは、結果を表に取っておいて（`UPDATE … SET key = hikarikit.nayose_nayose_normalize_text(…)` など）、そこで突き合わせるのがおすすめです。
