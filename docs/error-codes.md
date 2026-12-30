# エラー番号の一覧

<!-- tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） -->

エラーの文の先頭に付く `[HK-DATE-0001]` のような番号から、原因と直し方を調べるための一覧です。
同じ誤りには、どの言語でも同じ番号が付きます。番号は一度付けたら変えません。

文の末尾の `（引数 amount: 負の数）` は、確かめる引数の名前と、渡した値の形です。金額・日付・文字列は個人情報になり得るので、
値は書かず形（`負の数`・`16 桁の数`・`12 文字`・`日付` など）だけを書きます。区分の番号・日数・桁数・年などは値を書きます。
SQL と COBOL には付きません（下の一覧の「見る引数」で、同じことが分かります）。

検索できるページ: <https://lets2009.github.io/hikarikit/errors/>

載せているのは、公開している中核の分野の番号です。業務パックの分野の番号は載せていません。

| 言語 | 番号の取り方 |
|---|---|
| C | 失敗のあとに `uf_last_error_code()`（`uf_error.h`。スレッドごと。成功した呼び出しでは変わらない）。「（引数 名前: 形）」は `uf_last_error_detail()`、uf_err を受け取る関数は uf_err の文の末尾にも付く |
| Java | 例外の `getErrorCode()` |
| C# | 例外の `ErrorCode`（`string`。無ければ `null`） |
| PHP | 例外の `getErrorCode()` |
| COBOL | 失敗のあとに外部データ項目 `UF-LAST-ERROR-CODE`（`copy/UFERRCD.cpy`。呼ぶ前に空にしておく。成功した呼び出しでは変わらない） |
| Python | 例外の `error_code` |
| TypeScript | 例外の `errorCode` |
| Go | エラーの型の `ErrorCode() string`（番号が無ければ空文字）。分野の型を知らなくても、`var c interface{ ErrorCode() string }; errors.As(err, &c)` で、どの分野のエラーからでも取れる |
| Rust | エラーの型のメソッド `error_code()`（`Option<&'static str>`） |
| Ruby | 例外の `error_code`（無ければ `nil`） |
| Perl | 例外の `error_code` メソッド |
| Swift | 例外の `errorCode`（`String?`。無ければ `nil`） |
| Dart | 例外の `errorCode`（`String?`。無ければ `null`） |
| VB.NET | 例外の `ErrorCode`（`String`。無ければ `Nothing`） |
| Kotlin | 例外の `errorCode` |
| Delphi | 例外の `ErrorCode`（`UnicodeString`。無ければ空文字） |
| WebAssembly | 例外の `errorCode` |
| SQL（PostgreSQL） | メッセージの頭の番号（`INVALID: [HK-TAX-0001] …` の `[ ]` の中。取り出し方は `sql/postgres/README.md`） |
| SQL（MySQL） | メッセージの頭の番号（`INVALID: [HK-TAX-0001] …` の `[ ]` の中。取り出し方は `sql/mysql/README.md`） |
| SQL（SQL Server） | メッセージの頭の番号（`INVALID: [HK-TAX-0001] …` の `[ ]` の中。取り出し方は `hikarikit.error_code(ERROR_MESSAGE())`・`sql/sqlserver/README.md`） |
| SQL（Oracle） | メッセージの頭の番号（`INVALID: [HK-TAX-0001] …` の `[ ]` の中。取り出し方は `sql/oracle/README.md`） |

番号が付いている分野と言語:

| 分野 | 番号の記号 | 言語 |
|---|---|---|
| 共通 | `HK-COM-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 日付・暦 | `HK-DATE-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 文字 | `HK-TEXT-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 番号 | `HK-NUM-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 金額 | `HK-MONEY-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 名寄せ | `HK-NAYOSE-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 突合 | `HK-TSUGO-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 同一判定 | `HK-DOITSU-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 日付の計算 | `HK-CALC-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 日付の読み書き | `HK-DTEXT-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 会社のカレンダー | `HK-CAL-` | C・Java・C#・PHP・COBOL・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly・SQL（PostgreSQL）・SQL（MySQL）・SQL（SQL Server）・SQL（Oracle） |
| 共通の部品 | `HK-BIZ-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 時刻 | `HK-TIME-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 締め・支払い・契約の期間 | `HK-TERMS-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 文字コード | `HK-ENC-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 文字の検査 | `HK-TCHK-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 固定長 | `HK-FIXED-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| CSV・TSV | `HK-CSV-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 数の書き方 | `HK-NTEXT-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 按分・単価 | `HK-ALLOC-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 10 進の形式（パック・ゾーン） | `HK-DEC-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| データ移行の変換 | `HK-MIG-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| コード変換表 | `HK-CMAP-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 移行の照合 | `HK-RECON-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 差分の抽出 | `HK-DELTA-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 入力の検査 | `HK-VALID-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 統計 | `HK-STATS-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 順位・ABC 分析 | `HK-RANK-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 期間・分類の集計 | `HK-AGG-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 比率・伸び率 | `HK-RATIO-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 階層（ツリー） | `HK-TREE-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 階層コード | `HK-HCODE-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |
| 帳票の組み立て | `HK-REPORT-` | C・Java・C#・PHP・Python・TypeScript・Go・Rust・Ruby・Perl・Swift・Dart・VB.NET・Kotlin・Delphi・WebAssembly |

## 共通

### HK-COM-0001 区分の番号が表にありません

- 種類: 不正な値（`INVALID`）
- 原因: 区分（単位・種類・端数処理など）に、決められていない番号を渡しています。
- 直し方: 関数の説明で、使える番号を確かめてください。言語の列挙型を使うと防げます。
- 起きる所: 区分の番号を受け取る関数

### HK-COM-0002 存在しない日付です

- 種類: 不正な値（`INVALID`）
- 原因: 2 月 30 日や、平年の 2 月 29 日など、暦に無い日付を渡しています。
- 直し方: 元のデータの日付を確かめてください。月末にしたいときは、その月の末日を求めてから渡してください。
- 起きる所: 日付を受け取る関数

### HK-COM-0003 必要なポインタが NULL です

- 種類: 不正な値（`INVALID`）
- 原因: C 版で、結果の置き場や配列に NULL を渡しています。
- 直し方: 結果を受け取る変数のアドレスを渡してください。
- 起きる所: C 版の関数
- この番号が出る言語: C

### HK-COM-0004 結果の置き場が足りません

- 種類: 置き場不足（`BUFFER`）
- 原因: C 版で、結果を入れる配列が、相続人の人数より小さくなっています。
- 直し方: 配列を大きくして、もう一度呼び出してください。
- 起きる所: C 版で、結果を配列に受け取る関数
- この番号が出る言語: C

### HK-COM-0005 64 ビットの最小値は使えません

- 種類: 不正な値（`INVALID`）
- 原因: 整数の引数に -9223372036854775808 を渡しています。符号を変えるとあふれるため受けません。
- 直し方: -9223372036854775807 以上の値を渡してください。
- 起きる所: 64 ビットの整数を受け取る関数
- この番号が出ない言語: COBOL
- C 版の戻り値は `UF_ERR_RANGE` です（ほかの言語の種類は `INVALID`）。

### HK-COM-0006 UTF-8 として読めない文字列です

- 種類: 読み取れない（`PARSE`）
- 原因: 渡した文字列に、UTF-8 の規則に合わないバイトの並び（途中で切れた文字・別の文字コードのままのデータなど）があります。
- 直し方: データの文字コードを確かめ、Shift_JIS などなら UTF-8 に直してから渡してください。途中で切っているなら、文字の切れ目で切ってください。
- 起きる所: 文字列をバイトの並びで受け取る言語で、文字列を受け取る関数
- この番号が出る言語: C・PHP

## 日付・暦

### HK-DATE-0001 祝日の表にない年です

- 種類: 範囲外（`RANGE`）
- 原因: 祝日を調べる年が、1955〜2099 年の外です。
- 直し方: 年を確かめてください。祝日を考えなくてよいときは、休日の扱いを「延ばさない」にしてください。
- 起きる関数: `dates.business_calendar.add_business_days`（n 営業日後の日付を求める。見る引数: 起点の日付、営業日の数）・`dates.business_calendar.adjust`（休みの日を営業日に寄せる。見る引数: 日付、休みの種類）・`dates.business_calendar.count_business_days`（期間の営業日数を数える。見る引数: 開始日、終了日）・`dates.business_calendar.is_business_day`（営業日かどうか調べる。見る引数: 日付）・`dates.business_calendar.nth_business_day_of_month`（その月の n 番目の営業日を求める）・`dates.business_calendar.payment_date`（締め日と支払日から支払日を求める。見る引数: 請求日）・`dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定）。見る引数: 起点の日付、営業日の数）・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める。見る引数: 営業時間）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定）。見る引数: 日付）・`dates.calendar.business_days_in_month`（月の営業日数を数える）・`dates.calendar.business_minutes_between`（2 つの日時の間の営業時間（分）を求める）・`dates.calendar.closed_reason`（休みの理由を調べる。見る引数: 日付）・`dates.calendar.count_business_days`（期間の営業日数を数える（定義で指定）。見る引数: 開始日、終了日）・`dates.calendar.is_business_day`（営業日かどうか調べる（定義で指定）。見る引数: 日付）・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定））・`dates.calendar.list_business_days`（期間の営業日の一覧を作る。見る引数: 開始日）・`dates.calendar.list_closed_days`（期間の休みの日と理由の一覧を作る。見る引数: 開始日）・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定）。見る引数: 日付）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定））・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定）。見る引数: 日付）・`dates.holidays.is_holiday`（祝日かどうか調べる。見る引数: 日付）・`dates.holidays.list_range`（期間の祝日の一覧を作る。見る引数: 開始日、終了日）・`dates.holidays.list_year`（その年の祝日の一覧を作る。見る引数: 年）・`dates.holidays.name_of`（祝日の名前を調べる。見る引数: 日付）・`dates.holidays.next_holiday`（次の祝日を調べる。見る引数: 日付）・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める。見る引数: 起算の日付）・`dates.terms.notice_deadline`（解約の申し出の期限を求める。見る引数: 基準の日）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める）・`dates.terms.prorate_business`（月額を営業日で日割りする）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める。見る引数: 起点、この日より後）

### HK-DATE-0002 日付が扱える範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 計算の結果か、渡した年月が 0001-01-01〜9999-12-31 の外になりました。
- 直し方: 足し引きする日数・月数や、元の日付を確かめてください。
- 起きる関数: `aggregate.period.by_period`（期間ごとに集計する）・`aggregate.period.list_periods`（期間の名前の一覧）・`aggregate.period.period_of`（日付の属する期間の名前）・`dates.business_calendar.add_business_days`（n 営業日後の日付を求める。見る引数: 起点の日付）・`dates.business_calendar.adjust`（休みの日を営業日に寄せる）・`dates.business_calendar.payment_date`（締め日と支払日から支払日を求める。見る引数: 請求日）・`dates.calc.add_days`（日数を足す。見る引数: 日付、日数）・`dates.calc.add_months`（月を足す。見る引数: 日付、月数）・`dates.calc.add_weeks`（週を足す。見る引数: 日付、週）・`dates.calc.add_year_month`（年月に月を足す。見る引数: 月数）・`dates.calc.add_ymd`（年・月・日をまとめて足す。見る引数: 日付、年、月、日）・`dates.calc.diff_year_month`（年月の差（月数）を求める）・`dates.calc.next_weekday`（次の○曜日を求める。見る引数: 日付）・`dates.calc.prev_weekday`（前の○曜日を求める。見る引数: 日付）・`dates.calc.quarter_end`（四半期の末日を求める。見る引数: 日付）・`dates.calc.quarter_start`（四半期の初日を求める）・`dates.calc.week_end`（その週の最後の日を求める。見る引数: 日付）・`dates.calc.week_start`（その週の初めの日を求める）・`dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定）。見る引数: 起点の日付）・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定））・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定）。見る引数: 日付）・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定）。見る引数: 日付）・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める。見る引数: 起算の日付）・`dates.terms.closing_date`（その日が入る締めの期間の締め日を求める。見る引数: 日付）・`dates.terms.closing_dates`（期間の月ごとの締め日の一覧を作る）・`dates.terms.closing_period`（その日が入る締めの期間（開始日と終了日）を求める。見る引数: 日付）・`dates.terms.contract_end`（契約期間の満了日を求める。見る引数: 開始日）・`dates.terms.current_term`（ある日が入る契約期間（開始日と満了日）を求める。見る引数: 調べる日）・`dates.terms.fiscal_month`（日付の月度（20 日締めの 12 月度など）を求める。見る引数: 日付）・`dates.terms.fiscal_month_range`（月度の期間（開始日と終了日）を求める）・`dates.terms.notice_deadline`（解約の申し出の期限を求める。見る引数: 基準の日）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める。見る引数: 取引日）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める。見る引数: 起点、この日より後）・`dates.terms.renewal_end`（n 回目の更新後の満了日を求める。見る引数: 開始日）・`dates.terms.warranty_end`（保証期間の満了日を求める。見る引数: 引渡日）・`dates.text.format_year_month`（年月を文字にする）

### HK-DATE-0003 和暦で扱えない年です

- 種類: 範囲外（`RANGE`）
- 原因: 和暦は 1873-01-01（明治 6 年）〜2099-12-31 だけを扱います。
- 直し方: 範囲の中の日付か確かめ、外の日付は西暦のまま扱ってください。
- 起きる関数: `dates.text.format_date`（書式を指定して日付を文字にする。見る引数: 日付）・`dates.text.format_range`（期間を文字にする。見る引数: 開始日、終了日）・`dates.text.format_year_month`（年月を文字にする）・`dates.text.parse_date`（いろいろな書き方の日付を読む。見る引数: 日付の文字列）・`dates.text.parse_year_month`（年月を読む。見る引数: 年月の文字列）・`dates.wareki.code_to_ymd`（元号の番号つきの 7 けた（5080401）を西暦の 8 けた（20260401）にする）・`dates.wareki.era_of`（元号を求める。見る引数: 日付）・`dates.wareki.era_year`（元号の年を求める。見る引数: 日付）・`dates.wareki.format`（和暦の文字列にする。見る引数: 日付）・`dates.wareki.format_with_rule`（元号の切り替わりのルールを選んで和暦の文字列にする。見る引数: 日付）・`dates.wareki.from_code`（元号の番号つきの日付（5040401 など）を日付にする）・`dates.wareki.parse`（和暦の文字列を日付にする。見る引数: 和暦の文字列）・`dates.wareki.to_code`（日付を元号の番号つきの 7 けたにする。見る引数: 日付）・`dates.wareki.to_seireki`（元号と年から西暦の年を求める。見る引数: 元号の年）・`dates.wareki.year_from_code`（元号の番号つきの年（504 など）を西暦の年にする）・`dates.wareki.ymd_to_code`（西暦の 8 けた（20260401）を元号の番号つきの 7 けた（5080401）にする）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）

### HK-DATE-0004 その元号の期間にない日です

- 種類: 不正な値（`INVALID`）
- 原因: 平成 31 年 5 月 1 日のように、元号が替わったあとか、始まる前の日を指定しています。
- 直し方: 正しい元号に直してください（例: 令和元年 5 月 1 日）。
- 起きる関数: `dates.text.parse_date`（いろいろな書き方の日付を読む。見る引数: 日付の文字列）・`dates.text.parse_year_month`（年月を読む。見る引数: 年月の文字列）・`dates.wareki.code_to_ymd`（元号の番号つきの 7 けた（5080401）を西暦の 8 けた（20260401）にする）・`dates.wareki.from_code`（元号の番号つきの日付（5040401 など）を日付にする）・`dates.wareki.parse`（和暦の文字列を日付にする。見る引数: 和暦の文字列）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）

### HK-DATE-0005 和暦の年が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 和暦の年が 0 以下か、大きすぎます。
- 直し方: 和暦の年は 1（元年）以上で指定してください。
- 起きる関数: `dates.text.parse_date`（いろいろな書き方の日付を読む。見る引数: 日付の文字列）・`dates.text.parse_year_month`（年月を読む。見る引数: 年月の文字列）・`dates.wareki.parse`（和暦の文字列を日付にする。見る引数: 和暦の文字列）

### HK-DATE-0006 和暦として読めません

- 種類: 読み取れない（`PARSE`）
- 原因: 元号・年・月・日の並びか書き方が、読み取れる形ではありません。
- 直し方: 「令和8年4月1日」「R8.4.1」「5080401」のような形で渡してください。
- 起きる関数: `dates.wareki.parse`（和暦の文字列を日付にする。見る引数: 和暦の文字列）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）

### HK-DATE-0007 基準日が生年月日より前です

- 種類: 不正な値（`INVALID`）
- 原因: 年齢や学年を数える日が、生年月日より前になっています。
- 直し方: 生年月日と基準日の順番・値を確かめてください。
- 起きる関数: `dates.ages.age`（満年齢を求める。見る引数: 生年月日、基準日）・`dates.ages.school_grade`（基準日の学年を求める。見る引数: 生年月日、基準日）

### HK-DATE-0008 営業日が見つかりません

- 種類: 不正な値（`INVALID`）
- 原因: 会社の休みが続きすぎていて、近くに営業日がありません。
- 直し方: 会社の休みの一覧と、休みの扱いの指定を確かめてください。
- 起きる所: 営業日を数える関数・寄せる関数

### HK-DATE-0009 締め日・支払日の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 締め日か支払日が 0〜31 と 99 のどれでもないか、何か月後の指定が 0〜120 の外です。
- 直し方: 締め日と支払日は 1〜31 の日にちか、月末なら 0 か 99、何か月後は 0（当月）〜120 で指定してください。
- 起きる関数: `dates.business_calendar.payment_date`（締め日と支払日から支払日を求める。見る引数: 締め日、何か月後に払うか、支払日）

### HK-DATE-0010 何番目か、月の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 何番目の営業日かに 0 を渡しているか、月が 1〜12 の外です。
- 直し方: 月は 1〜12、何番目かは 0 以外で指定してください（後ろから数えるときは負の数）。
- 起きる関数: `dates.business_calendar.nth_business_day_of_month`（その月の n 番目の営業日を求める。見る引数: 月、何番目か）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定）。見る引数: 何番目か）

### HK-DATE-0011 年が 1〜9999 の外です

- 種類: 範囲外（`RANGE`）
- 原因: 年に 0 以下か 10000 以上を渡しています。計算の結果の年が外に出たときも起きます。
- 直し方: 西暦の 4 桁の年を渡しているか確かめてください。
- 起きる関数: `dates.business_calendar.nth_business_day_of_month`（その月の n 番目の営業日を求める。見る引数: 年）・`dates.calc.add_years`（年を足す。見る引数: 日付、年数）・`dates.calc.days_in_month`（月の日数を求める。見る引数: 年）・`dates.calc.eto_of_year`（年の干支を求める。見る引数: 西暦の年）・`dates.calc.fiscal_year_end`（年度の末日を求める。見る引数: 年度）・`dates.calc.fiscal_year_start`（年度の初日を求める。見る引数: 年度）・`dates.calc.is_leap_year`（うるう年か調べる。見る引数: 年）・`dates.calc.nth_weekday`（第 n ○曜日を求める。見る引数: 年）・`dates.calendar.business_days_in_month`（月の営業日数を数える。見る引数: 年）・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定）。見る引数: 年）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定）。見る引数: 年）・`dates.text.parse_date`（いろいろな書き方の日付を読む。見る引数: 日付の文字列）・`dates.text.parse_year_month`（年月を読む。見る引数: 年月の文字列）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）

### HK-DATE-0012 その月に、指定した番目の営業日はありません

- 種類: 不正な値（`INVALID`）
- 原因: その月の営業日の数より大きい番目を指定しています。
- 直し方: 指定する番目を小さくするか、月末の営業日は最後から数える指定にしてください。
- 起きる関数: `dates.business_calendar.nth_business_day_of_month`（その月の n 番目の営業日を求める。見る引数: 何番目か）・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定））・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定）。見る引数: 何番目か）

## 文字

### HK-TEXT-0001 全銀フォーマットで使えない文字です

- 種類: 不正な値（`INVALID`）
- 原因: 全銀フォーマットで使える文字（半角の英大文字・数字・カナ・空白・「( ) - .」、拡張では「\ / ｢ ｣」も）に変換できない文字があります（場所は文字の位置）。
- 直し方: 場所の文字を、使える文字に直してください。漢字は読みのカナにします。
- 起きる関数: `text.zengin.account_name`（口座名義を略語と全銀カナにする。見る引数: 口座名義）・`text.zengin.to_zengin`（全銀フォーマット用の半角カナにする。見る引数: 文字列）・`text.zengin.to_zengin_bytes`（全銀フォーマット用のバイト列にする。見る引数: 文字列）

### HK-TEXT-0002 同じ種類の略語が 2 回あります

- 種類: 不正な値（`INVALID`）
- 原因: 口座名義に、法人略語・営業所略語・事業略語などの同じ種類の名称（株式会社が 2 回など）が 2 回出ています（場所は 2 回目の位置）。
- 直し方: 同じ種類の名称は 1 回だけにして、残りはカナで書いてください。
- 起きる関数: `text.zengin.account_name`（口座名義を略語と全銀カナにする。見る引数: 口座名義）

## 番号

### HK-NUM-0001 検査用数字の元の桁が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 検査用数字を計算する文字列が、半角数字だけの決まった桁数（マイナンバー・法人番号・インボイス番号などはそれぞれの桁数）になっていません。
- 直し方: 検査用数字を除いた、半角数字だけの正しい桁数で渡してください。
- 起きる関数: `number.check_digits.corporate_number_check_digit`（法人番号の検査用数字を計算する。見る引数: 検査用数字を除いた部分）・`number.check_digits.gtin_check_digit`（GTIN（JAN）の検査用数字を計算する。見る引数: 検査用数字を除いた部分）・`number.check_digits.luhn_check_digit`（Luhnの検査用数字を計算する。見る引数: 検査用数字を除いた部分）・`number.check_digits.my_number_check_digit`（マイナンバーの検査用数字を計算する。見る引数: 検査用数字を除いた部分）

### HK-NUM-0002 GTIN の桁数が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 検査用数字を除いた桁数が、7・11・12・13 のどれでもありません。
- 直し方: 検査用数字を除いて 7（EAN-8）・11（UPC-A の本体）・12（EAN-13）・13（ITF-14）桁で渡してください。
- 起きる関数: `number.check_digits.gtin_check_digit`（GTIN（JAN）の検査用数字を計算する。見る引数: 検査用数字を除いた部分）

### HK-NUM-0003 公的コードの元の桁が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 地方公共団体コード（半角数字 5 桁）、学校コード（先頭の英大文字 A〜H と数字 11 桁）、保険者番号（7 桁。国民健康保険は 5 桁）の、検査数字を除いた部分が決まった形ではありません。
- 直し方: 検査数字を除いた、決まった桁数・形の文字列で渡してください。
- 起きる関数: `number.public_codes.insurer_number_check_digit`（保険者番号の検査番号を計算する。見る引数: 検査番号を除いた 7 桁）・`number.public_codes.local_government_code_check_digit`（全国地方公共団体コードの検査数字を計算する。見る引数: 第 1〜5 桁）・`number.public_codes.school_code_check_digit`（学校コードの検査数字を計算する。見る引数: 先頭 12 桁）

### HK-NUM-0004 電話番号として整形できません

- 種類: 不正な値（`INVALID`）
- 原因: 固定電話（10 桁）・携帯など（11 桁）・0120 などの形のどれにも当たらない、または市外局番が表にありません。
- 直し方: 数字の桁数と市外局番を確かめてください。空白・ハイフン・かっこ・全角数字・先頭の +81 は受けます。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）・`number.phone_numbers.format_phone`（電話番号をハイフン区切りにする。見る引数: 電話番号）

### HK-NUM-0005 郵便番号として整形できません

- 種類: 不正な値（`INVALID`）
- 原因: 郵便番号が、数字 7 桁（先頭の〒・空白・ハイフン類・全角数字は可）ではありません。
- 直し方: 7 桁の数字で渡してください。
- 起きる関数: `migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）・`number.phone_numbers.format_postal_code`（郵便番号を 123-4567 の形にする。見る引数: 郵便番号）

## 金額

### HK-MONEY-0001 金額が扱える範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: 消費税を計算する金額の絶対値が、1,000 兆円以上です。
- 直し方: 金額を 1,000 兆円未満（円単位の整数）にしてください。
- 起きる関数: `money.tax.gross_of_net`（税抜金額から税込金額を求める。見る引数: 税抜金額）・`money.tax.invoice`（インボイスの税率ごとの合計を求める。見る引数: 明細）・`money.tax.net_of_gross`（税込金額から税抜金額を求める。見る引数: 税込金額）・`money.tax.tax_in_gross`（税込金額に含まれる消費税（内税）を求める。見る引数: 税込金額）・`money.tax.tax_of_net`（税抜金額から消費税（外税）を求める。見る引数: 税抜金額）
- C 版の戻り値は `UF_ERR_RANGE` です（ほかの言語の種類は `INVALID`）。

### HK-MONEY-0002 税率が 0〜100 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 税率に、0 より小さい値か 100 より大きい値を渡しています。
- 直し方: 税率を 0〜100（%）の整数で渡してください。
- 起きる関数: `money.tax.gross_of_net`（税抜金額から税込金額を求める。見る引数: 税率）・`money.tax.invoice`（インボイスの税率ごとの合計を求める。見る引数: 明細）・`money.tax.net_of_gross`（税込金額から税抜金額を求める。見る引数: 税率）・`money.tax.tax_in_gross`（税込金額に含まれる消費税（内税）を求める。見る引数: 税率）・`money.tax.tax_of_net`（税抜金額から消費税（外税）を求める。見る引数: 税率）
- C 版の戻り値は `UF_ERR_RANGE` です（ほかの言語の種類は `INVALID`）。

### HK-MONEY-0003 割る数が 0 以下です

- 種類: 不正な値（`INVALID`）
- 原因: 端数処理の「割る数」に 0 か負の数を渡しています。
- 直し方: 割る数は 1 以上にしてください。
- 起きる関数: `money.tax.round`（分数を整数に丸める。見る引数: 分母）

### HK-MONEY-0004 漢数字・大字にできる範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: 漢数字・大字に直す数が、0 より小さいか、1 京（10^16）以上です。
- 直し方: 0 以上 1 京未満の数を渡してください。
- 起きる関数: `money.kanji_numbers.to_daiji`（金額を大字（壱 弐 参 拾）にする。見る引数: 金額）・`money.kanji_numbers.to_kanji`（金額を漢数字にする。見る引数: 金額）
- C 版の戻り値は `UF_ERR_RANGE` です（ほかの言語の種類は `INVALID`）。

### HK-MONEY-0005 領収書の金額が扱える範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: 領収書の金額欄に書く金額が、0 以下か、1 京（10^16）以上です。
- 直し方: 1 以上 1 京未満の金額を渡してください。
- 起きる関数: `money.kanji_numbers.receipt_amount`（領収書の書き方（金…円也）にする。見る引数: 金額）
- C 版の戻り値は `UF_ERR_RANGE` です（ほかの言語の種類は `INVALID`）。

### HK-MONEY-0006 表の欄が整数ではありません

- 種類: 不正な値（`INVALID`）
- 原因: インボイスの明細表の税率・金額の欄に、整数として読めない文字（小数点・カンマ・全角の数字・空など）か、64 ビットに入らない数が入っています。
- 直し方: 半角数字だけ（負なら先頭に -）の整数にしてください。
- 起きる関数: `money.tax.invoice`（インボイスの税率ごとの合計を求める。見る引数: 明細）

## 名寄せ

### HK-NAYOSE-0001 flags が 0〜255 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 文字をそろえる指定（flags）が、0〜255 の整数ではありません。
- 直し方: flags は 0〜255 の整数にしてください（ビットの組み合わせ）。
- 起きる関数: `nayose.nayose.normalize_address`（住所のゆれをそろえる（漢数字・丁目番地号・ヶ・ノ・ハイフン）。見る引数: そろえる内容）・`nayose.nayose.normalize_company`（会社名のゆれをそろえる（法人格の扱いを選べる）。見る引数: そろえる内容）・`nayose.nayose.normalize_kana`（読みのカナをそろえる（ひらがな → カタカナ・半角 → 全角）。見る引数: そろえる内容）・`nayose.nayose.normalize_person`（氏名のゆれをそろえる。見る引数: そろえる内容）・`nayose.nayose.normalize_text`（文字列のゆれをそろえる。見る引数: そろえる内容）

## 突合

### HK-TSUGO-0001 spec の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: spec の項目に「=」がありません。
- 直し方: spec は「名前=値」を「;」でつないで書いてください。
- 起きる関数: `tsugo.combination.find`（合計が合う組み合わせを探す（まとめ払いの消込）。見る引数: 探し方）・`tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ）。見る引数: 突合の指定）

### HK-TSUGO-0002 spec の名前が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 突合の spec に、key・cmp・norm・match 以外の名前、または同じ名前の重複があります。
- 直し方: 使える名前（key・cmp・norm・match）を 1 回ずつ書いてください。
- 起きる関数: `tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ）。見る引数: 突合の指定）

### HK-TSUGO-0003 spec に key がありません

- 種類: 不正な値（`INVALID`）
- 原因: 突合の spec に、突き合わせの鍵（key）の指定がありません。
- 直し方: 「key=1:1」のように、左右の列番号の組を指定してください。
- 起きる関数: `tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ））

### HK-TSUGO-0004 key の列の組が不正です

- 種類: 不正な値（`INVALID`）
- 原因: key が「左の列:右の列」（1 以上の数字）をカンマで並べた形になっていません。
- 直し方: 「key=1:2,3:4」のように書いてください。
- 起きる関数: `tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ）。見る引数: 突合の指定）

### HK-TSUGO-0005 cmp の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: cmp が「左の列:右の列:種類:許容」の形になっていない、種類が text・amount・date・number 以外、許容が数字でない、または text・number に 0 以外の許容を付けています。
- 直し方: 「cmp=3:3:amount:0」のように書き、text・number の許容は 0 にしてください。
- 起きる関数: `tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ）。見る引数: 突合の指定）

### HK-TSUGO-0006 norm が 0〜255 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 文字をそろえる指定（norm）が、0〜255 の整数ではありません。
- 直し方: norm は 0〜255 の整数にしてください。
- 起きる関数: `tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ））

### HK-TSUGO-0007 match が不正です

- 種類: 不正な値（`INVALID`）
- 原因: match に、order と best 以外を指定しています。
- 直し方: match は order か best にしてください。
- 起きる関数: `tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ）。見る引数: 突合の指定）

### HK-TSUGO-0008 列の番号が表の幅を超えています

- 種類: 不正な値（`INVALID`）
- 原因: key や cmp の列番号が、その側の表の最大の列数より大きくなっています。
- 直し方: 表の列数以内の列番号を指定してください。
- 起きる関数: `tsugo.match.reconcile`（2 つの表を突き合わせる（一致・違い・片方だけ）。見る引数: 左の表、右の表）

### HK-TSUGO-0009 状態が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 集計する結果に、MATCH・DIFF・LEFT・RIGHT・BAD 以外の状態が入っています。
- 直し方: 突合の結果の状態は、この 5 つのどれかにしてください。
- 起きる関数: `tsugo.match.summary`（突合の結果を数える。見る引数: 突合の結果の表）

### HK-TSUGO-0010 組み合わせ探索の spec が不正です

- 種類: 不正な値（`INVALID`）
- 原因: spec の名前が max・tol・limit 以外か重複している、または値が決まった形（max は 1〜3 桁、tol は 0 以上の 15 桁まで、limit は 1 以上の 12 桁まで）の数字ではありません。
- 直し方: 「max=5;tol=0;limit=1000000」のように、名前を 1 回ずつ、範囲内の数字で書いてください。
- 起きる関数: `tsugo.combination.find`（合計が合う組み合わせを探す（まとめ払いの消込）。見る引数: 探し方）

### HK-TSUGO-0011 max が 100 を超えています

- 種類: 不正な値（`INVALID`）
- 原因: 組み合わせる件数の上限（max）が 100 を超えています。
- 直し方: max は 1〜100 にしてください。
- 起きる関数: `tsugo.combination.find`（合計が合う組み合わせを探す（まとめ払いの消込））

### HK-TSUGO-0012 金額が範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: 目標の金額か、探す対象の金額に、0 未満か 10 の 15 乗を超える値があります。
- 直し方: 金額は 0〜10^15 にしてください。
- 起きる関数: `tsugo.combination.find`（合計が合う組み合わせを探す（まとめ払いの消込）。見る引数: 金額の並び、合わせたい合計）

## 同一判定

### HK-DOITSU-0001 spec の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: spec の項目に「=」がありません。
- 直し方: spec は「名前=値」を「;」でつないで書いてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック）。見る引数: 比べ方・束ね方の指定）・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用）。見る引数: 比べ方・束ね方の指定）・`doitsu.score.pair`（2 件がどれだけ同じか、項目ごとの点を重みで合わせた点数を出す。見る引数: 比べ方の指定）

### HK-DOITSU-0002 spec の名前が不正です

- 種類: 不正な値（`INVALID`）
- 原因: spec に、fields・threshold・block・max_pairs 以外の名前、または同じ名前の重複があります。
- 直し方: 使える名前を 1 回ずつ書いてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック）。見る引数: 比べ方・束ね方の指定）・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用）。見る引数: 比べ方・束ね方の指定）・`doitsu.score.pair`（2 件がどれだけ同じか、項目ごとの点を重みで合わせた点数を出す。見る引数: 比べ方の指定）

### HK-DOITSU-0003 spec に fields がありません

- 種類: 不正な値（`INVALID`）
- 原因: 比べる項目（fields）の指定がありません。
- 直し方: 「fields=1:company:50,2:phone:50」のように、列:種類:重みを指定してください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック））・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用））

### HK-DOITSU-0004 fields の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: fields が「列:種類:重み」をカンマで並べた形になっていない、種類が決められた名前（exact・company・person・kana・address・phone・postal・similar）でない、または重みが 1000 を超えています。
- 直し方: 「列:種類:重み」の形で、種類は決められた名前、重みは 1〜1000 にしてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック）。見る引数: 比べ方・束ね方の指定）・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用）。見る引数: 比べ方・束ね方の指定）・`doitsu.score.pair`（2 件がどれだけ同じか、項目ごとの点を重みで合わせた点数を出す。見る引数: 比べ方の指定）

### HK-DOITSU-0005 fields が多すぎます

- 種類: 不正な値（`INVALID`）
- 原因: 比べる項目が 100 を超えています。
- 直し方: 比べる項目は 100 までにしてください。
- 起きる関数: `doitsu.score.pair`（2 件がどれだけ同じか、項目ごとの点を重みで合わせた点数を出す）

### HK-DOITSU-0006 threshold が 1〜100 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 同じと判定する点数（threshold）が、1〜100 の整数ではありません。
- 直し方: threshold は 1〜100 の整数にしてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック））・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用））

### HK-DOITSU-0007 block の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: block が「列:種類:長さ」をカンマで並べた形になっていない、種類が決められた名前でない、または長さが 20 を超えています。
- 直し方: 「列:種類:長さ」の形で、長さは 1〜20 にしてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック）。見る引数: 比べ方・束ね方の指定）・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用）。見る引数: 比べ方・束ね方の指定）

### HK-DOITSU-0008 block が多すぎます

- 種類: 不正な値（`INVALID`）
- 原因: 絞り込みの指定（block）が 10 を超えています。
- 直し方: block は 10 までにしてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック））・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用））

### HK-DOITSU-0009 max_pairs が 1〜10000000 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 比べる組の数の上限（max_pairs）が、1〜10,000,000 の整数ではありません。
- 直し方: max_pairs は 1〜10000000 の整数にしてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック））・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用））

### HK-DOITSU-0010 比べる組の数が上限を超えています

- 種類: 不正な値（`INVALID`）
- 原因: 比べる必要のある組の数が、max_pairs を超えています。
- 直し方: block で絞り込むか、max_pairs を大きくするか、件数を減らしてください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック））・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用））

### HK-DOITSU-0011 列の番号が表の幅を超えています

- 種類: 不正な値（`INVALID`）
- 原因: fields や block の列番号が、表の最大の列数より大きくなっています。
- 直し方: 表の列数以内の列番号を指定してください。
- 起きる関数: `doitsu.cluster.group`（1 つの表の中の「同じ」を束ねる（取引先マスタの重複チェック）。見る引数: 表）・`doitsu.cluster.pairs`（比べた組のうち、しきい値以上のものを点数つきで並べる（人が確認する画面用）。見る引数: 表）

## 日付の計算

### HK-CALC-0001 日付が YYYY-MM-DD の形ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 日付の文字列に、区切りの違い・ゼロ埋めの漏れ・全角文字などがあります。
- 直し方: 「2026-04-01」のように、半角・ゼロ埋めの 10 文字で渡してください。
- 起きる所: 日付を文字列や表の欄で受け取る関数

### HK-CALC-0002 年月が YYYY-MM の形ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 年月の文字列に、区切りの違い・ゼロ埋めの漏れ・全角文字などがあります。
- 直し方: 「2026-04」のように、半角・ゼロ埋めの 7 文字で渡してください。
- 起きる関数: `dates.calc.add_year_month`（年月に月を足す。見る引数: 年月）・`dates.calc.diff_year_month`（年月の差（月数）を求める。見る引数: 開始の年月、終了の年月）・`dates.calc.list_year_months`（年月の一覧を作る。見る引数: 開始の年月、終了の年月）・`dates.terms.closing_dates`（期間の月ごとの締め日の一覧を作る。見る引数: 開始の年月、終了の年月）・`dates.terms.fiscal_month_range`（月度の期間（開始日と終了日）を求める。見る引数: 月度）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る。見る引数: 開始の年月、終了の年月）・`dates.text.format_year_month`（年月を文字にする。見る引数: 年月）

### HK-CALC-0003 月が 1〜12 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 月に 0 か 13 以上を渡しています。
- 直し方: 月は 1〜12 で指定してください。0 から数える言語の月をそのまま渡していないか確かめてください。
- 起きる関数: `dates.calc.add_year_month`（年月に月を足す）・`dates.calc.days_in_month`（月の日数を求める。見る引数: 月）・`dates.calc.diff_year_month`（年月の差（月数）を求める）・`dates.calc.list_year_months`（年月の一覧を作る）・`dates.calc.nth_weekday`（第 n ○曜日を求める。見る引数: 月）・`dates.calendar.business_days_in_month`（月の営業日数を数える。見る引数: 月）・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定）。見る引数: 月）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定）。見る引数: 月）・`dates.terms.closing_dates`（期間の月ごとの締め日の一覧を作る）・`dates.terms.fiscal_month_range`（月度の期間（開始日と終了日）を求める）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る）・`dates.text.format_year_month`（年月を文字にする）・`dates.text.parse_year_month`（年月を読む。見る引数: 年月の文字列）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）

### HK-CALC-0004 年度の始まりの月が 1〜12 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 年度の始まりの月に 0 か 13 以上を渡しています。
- 直し方: 年度の始まりの月は 1〜12 で指定してください（4 月始まりなら 4）。
- 起きる関数: `dates.calc.fiscal_half`（上期・下期を求める。見る引数: 年度の始まりの月）・`dates.calc.fiscal_quarter`（年度の四半期を求める。見る引数: 年度の始まりの月）・`dates.calc.fiscal_year`（年度を求める。見る引数: 年度の始まりの月）・`dates.calc.fiscal_year_end`（年度の末日を求める。見る引数: 年度の始まりの月）・`dates.calc.fiscal_year_start`（年度の初日を求める。見る引数: 年度の始まりの月）・`dates.calc.quarter_end`（四半期の末日を求める。見る引数: 年度の始まりの月）・`dates.calc.quarter_start`（四半期の初日を求める。見る引数: 年度の始まりの月）

### HK-CALC-0005 何番目か、曜日の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 何番目かが 1〜5・-1〜-5 の外か、曜日の番号が 1〜7 の外です。
- 直し方: 曜日は 1（月）〜7（日）、何番目かは 1〜5（後ろから数えるなら -1〜-5）で指定してください。
- 起きる関数: `dates.calc.nth_weekday`（第 n ○曜日を求める。見る引数: 何番目か、曜日）

### HK-CALC-0006 その月に該当の曜日がありません

- 種類: 不正な値（`INVALID`）
- 原因: 第 5 金曜日が無い月のように、指定した番目の曜日がその月にありません。
- 直し方: 指定を第 4 までにするか、最後の曜日を求める指定にしてください。
- 起きる関数: `dates.calc.nth_weekday`（第 n ○曜日を求める）

### HK-CALC-0007 終了日が開始日より前です

- 種類: 不正な値（`INVALID`）
- 原因: 期間の長さを求める 2 つの日付の順番が逆です。
- 直し方: 開始日・終了日の順に渡しているか確かめてください。
- 起きる関数: `dates.calc.diff_ymd`（年・月・日の差を求める。見る引数: 開始日、終了日）・`dates.terms.prorate`（月額を日割りする。見る引数: 開始日、終了日）・`dates.terms.prorate_business`（月額を営業日で日割りする。見る引数: 開始日、終了日）・`dates.text.format_range`（期間を文字にする。見る引数: 開始日、終了日）

### HK-CALC-0008 期間の始めが終わりより後です

- 種類: 不正な値（`INVALID`）
- 原因: 重なりを調べる期間の、始めと終わりが逆です。
- 直し方: それぞれの期間を、始め・終わりの順に渡してください。
- 起きる関数: `aggregate.period.list_periods`（期間の名前の一覧）・`dates.calc.overlap_days`（重なる日数を求める。見る引数: 期間 A の始め、期間 A の終わり、期間 B の始め、期間 B の終わり）・`dates.calc.overlaps`（期間が重なるか調べる。見る引数: 期間 A の始め、期間 A の終わり、期間 B の始め、期間 B の終わり）

### HK-CALC-0009 一覧が 3,700 個を超えます

- 種類: 範囲外（`RANGE`）
- 原因: 期間が長すぎて、結果の一覧が上限を超えます。
- 直し方: 期間を分けて呼び出してください。
- 起きる関数: `dates.calc.list_days`（期間の日付の一覧を作る。見る引数: 開始日、終了日）・`dates.calc.list_year_months`（年月の一覧を作る）・`dates.calendar.list_business_days`（期間の営業日の一覧を作る。見る引数: 開始日、終了日）・`dates.calendar.list_closed_days`（期間の休みの日と理由の一覧を作る。見る引数: 開始日、終了日）

### HK-CALC-0010 曜日の組み合わせが 1〜127 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 曜日の組み合わせ（月 1・火 2・水 4…を足した数）が範囲の外です。
- 直し方: 使う曜日の数を足して 1〜127 で指定してください。
- 起きる関数: `dates.calc.list_days`（期間の日付の一覧を作る。見る引数: 曜日）

### HK-CALC-0011 元号の名前か年が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 知らない元号の名前か、0 以下の年を渡しています。
- 直し方: 元号は 令和・R・令 の形、年は 1 以上で渡してください。
- 起きる関数: `dates.wareki.to_seireki`（元号と年から西暦の年を求める。見る引数: 元号、元号の年）

### HK-CALC-0012 その元号にない年です

- 種類: 不正な値（`INVALID`）
- 原因: 昭和 65 年のように、その元号が続いた年数より大きい年です。
- 直し方: 元号と年の組み合わせを確かめてください。年度で切り替える指定が必要な場合もあります。
- 起きる関数: `dates.wareki.code_to_ymd`（元号の番号つきの 7 けた（5080401）を西暦の 8 けた（20260401）にする）・`dates.wareki.from_code`（元号の番号つきの日付（5040401 など）を日付にする）・`dates.wareki.to_seireki`（元号と年から西暦の年を求める。見る引数: 元号の年）・`dates.wareki.year_from_code`（元号の番号つきの年（504 など）を西暦の年にする）

### HK-CALC-0013 決まった桁数の半角数字ではありません

- 種類: 読み取れない（`PARSE`）
- 原因: 元号の番号つきの年・日付か、西暦 8 桁の日付が、半角数字の決まった桁数になっていません。
- 直し方: 年は 3 桁、和暦の日付は 7 桁、西暦の日付は 8 桁の半角数字で渡してください。
- 起きる関数: `dates.wareki.code_to_ymd`（元号の番号つきの 7 けた（5080401）を西暦の 8 けた（20260401）にする。見る引数: 元号の番号つきの日付）・`dates.wareki.from_code`（元号の番号つきの日付（5040401 など）を日付にする。見る引数: 元号の番号つきの日付）・`dates.wareki.year_from_code`（元号の番号つきの年（504 など）を西暦の年にする。見る引数: 元号の番号と年）・`dates.wareki.ymd_to_code`（西暦の 8 けた（20260401）を元号の番号つきの 7 けた（5080401）にする。見る引数: 西暦の日付）

### HK-CALC-0014 元号の番号か年が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 先頭の元号の番号が 1〜5 の外か、年が 00 です。
- 直し方: 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和、年は 01 以上にしてください。
- 起きる関数: `dates.wareki.code_to_ymd`（元号の番号つきの 7 けた（5080401）を西暦の 8 けた（20260401）にする）・`dates.wareki.from_code`（元号の番号つきの日付（5040401 など）を日付にする）・`dates.wareki.year_from_code`（元号の番号つきの年（504 など）を西暦の年にする）

## 日付の読み書き

### HK-DTEXT-0001 日付・年月の書き方が読み取れません

- 種類: 読み取れない（`PARSE`）
- 原因: 西暦・和暦・漢数字のどの書き方としても読めません。年・月・日の並びや「年」「月」「日」の抜け、数字の途中の空白、桁数のあいまいな年（2 桁・3 桁の西暦）などが原因です。
- 直し方: 「2026年4月1日」「令和8年4月1日」「2026-04-01」「R8.4.1」のような形で渡してください。西暦の年は 4 桁です。
- 起きる関数: `dates.text.parse_date`（いろいろな書き方の日付を読む。見る引数: 日付の文字列）・`dates.text.parse_year_month`（年月を読む。見る引数: 年月の文字列）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）

### HK-DTEXT-0002 日付と曜日が合いません

- 種類: 不正な値（`INVALID`）
- 原因: 日付のあとに付けた曜日が、その日の実際の曜日と違います。
- 直し方: 曜日を直すか、曜日を付けずに日付だけを渡してください。
- 起きる関数: `dates.text.parse_date`（いろいろな書き方の日付を読む。見る引数: 日付の文字列）

### HK-DTEXT-0003 表示形式の引用符が閉じていません

- 種類: 不正な値（`INVALID`）
- 原因: 表示形式の中の「"」で始まった文字列に、終わりの「"」がありません。
- 直し方: 文字をそのまま出したい部分を「"」で閉じてください。
- 起きる関数: `dates.text.format_date`（書式を指定して日付を文字にする）

## 会社のカレンダー

### HK-CAL-0001 定義の項目の名前が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 使えない名前（base・weekly・nth・yearly・holiday・dates・work 以外）か、同じ名前を 2 回書いています。
- 直し方: 使える名前だけを、1 つずつ書いてください。
- 起きる関数: `dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める。見る引数: カレンダーの定義）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.business_days_in_month`（月の営業日数を数える。見る引数: カレンダーの定義）・`dates.calendar.business_minutes_between`（2 つの日時の間の営業時間（分）を求める。見る引数: カレンダーの定義）・`dates.calendar.closed_reason`（休みの理由を調べる。見る引数: カレンダーの定義）・`dates.calendar.count_business_days`（期間の営業日数を数える（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.is_business_day`（営業日かどうか調べる（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.list_business_days`（期間の営業日の一覧を作る。見る引数: カレンダーの定義）・`dates.calendar.list_closed_days`（期間の休みの日と理由の一覧を作る。見る引数: カレンダーの定義）・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.normalize`（カレンダーの定義を検査して整える。見る引数: カレンダーの定義）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める。見る引数: カレンダーの定義）・`dates.terms.notice_deadline`（解約の申し出の期限を求める。見る引数: カレンダーの定義）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める。見る引数: カレンダーの定義）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る。見る引数: カレンダーの定義）・`dates.terms.prorate_business`（月額を営業日で日割りする。見る引数: カレンダーの定義）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める。見る引数: カレンダーの定義）

### HK-CAL-0002 定義の項目に「=」がありません

- 種類: 不正な値（`INVALID`）
- 原因: 「weekly」のように名前だけで、「=」と値がありません。
- 直し方: 「名前=値」の形で書いてください（値が空なら「weekly=」）。
- 起きる関数: `dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定））・`dates.calendar.business_days_in_month`（月の営業日数を数える）・`dates.calendar.closed_reason`（休みの理由を調べる）・`dates.calendar.is_business_day`（営業日かどうか調べる（定義で指定））・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定））・`dates.calendar.list_business_days`（期間の営業日の一覧を作る）・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定））・`dates.calendar.normalize`（カレンダーの定義を検査して整える。見る引数: カレンダーの定義）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定））・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定））・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める）・`dates.terms.notice_deadline`（解約の申し出の期限を求める）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める）・`dates.terms.prorate_business`（月額を営業日で日割りする）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める）

### HK-CAL-0003 base か holiday の値が不正です

- 種類: 不正な値（`INVALID`）
- 原因: base は none・std・bank・gov、holiday は jp・none 以外を書いています（空も不可）。
- 直し方: 使える値のどれかを書いてください。
- 起きる関数: `dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める。見る引数: カレンダーの定義）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.business_days_in_month`（月の営業日数を数える。見る引数: カレンダーの定義）・`dates.calendar.business_minutes_between`（2 つの日時の間の営業時間（分）を求める。見る引数: カレンダーの定義）・`dates.calendar.closed_reason`（休みの理由を調べる。見る引数: カレンダーの定義）・`dates.calendar.count_business_days`（期間の営業日数を数える（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.is_business_day`（営業日かどうか調べる（定義で指定））・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.list_business_days`（期間の営業日の一覧を作る。見る引数: カレンダーの定義）・`dates.calendar.list_closed_days`（期間の休みの日と理由の一覧を作る。見る引数: カレンダーの定義）・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.normalize`（カレンダーの定義を検査して整える。見る引数: カレンダーの定義）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める。見る引数: カレンダーの定義）・`dates.terms.notice_deadline`（解約の申し出の期限を求める。見る引数: カレンダーの定義）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める。見る引数: カレンダーの定義）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る。見る引数: カレンダーの定義）・`dates.terms.prorate_business`（月額を営業日で日割りする。見る引数: カレンダーの定義）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める。見る引数: カレンダーの定義）

### HK-CAL-0004 毎週・第何曜日の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: weekly の曜日が mon〜sun でないか、nth が「2wed」「-1fri」（何番目は 1〜5・-1〜-5 ＋ 曜日）の形になっていません。
- 直し方: weekly は「sat,sun」、nth は「2wed,-1fri」のように書いてください。
- 起きる関数: `dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定））・`dates.calendar.business_days_in_month`（月の営業日数を数える。見る引数: カレンダーの定義）・`dates.calendar.closed_reason`（休みの理由を調べる）・`dates.calendar.count_business_days`（期間の営業日数を数える（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.is_business_day`（営業日かどうか調べる（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.list_business_days`（期間の営業日の一覧を作る。見る引数: カレンダーの定義）・`dates.calendar.list_closed_days`（期間の休みの日と理由の一覧を作る。見る引数: カレンダーの定義）・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.normalize`（カレンダーの定義を検査して整える。見る引数: カレンダーの定義）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定）。見る引数: カレンダーの定義）・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める）・`dates.terms.notice_deadline`（解約の申し出の期限を求める。見る引数: カレンダーの定義）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める。見る引数: カレンダーの定義）・`dates.terms.prorate_business`（月額を営業日で日割りする。見る引数: カレンダーの定義）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める）

### HK-CAL-0005 毎年の休みの日付が不正です

- 種類: 不正な値（`INVALID`）
- 原因: yearly の日が「MM-DD」か「MM-DD..MM-DD」の形でないか、存在しない月日です（2-29 は書けます）。
- 直し方: 「01-01..01-03,12-29」のように、半角・ゼロ埋めで書いてください。
- 起きる関数: `dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定））・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定））・`dates.calendar.business_days_in_month`（月の営業日数を数える）・`dates.calendar.business_minutes_between`（2 つの日時の間の営業時間（分）を求める）・`dates.calendar.closed_reason`（休みの理由を調べる）・`dates.calendar.count_business_days`（期間の営業日数を数える（定義で指定））・`dates.calendar.is_business_day`（営業日かどうか調べる（定義で指定））・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定））・`dates.calendar.list_business_days`（期間の営業日の一覧を作る）・`dates.calendar.list_closed_days`（期間の休みの日と理由の一覧を作る）・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定））・`dates.calendar.normalize`（カレンダーの定義を検査して整える。見る引数: カレンダーの定義）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定））・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定））・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める）・`dates.terms.notice_deadline`（解約の申し出の期限を求める）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める）・`dates.terms.prorate_business`（月額を営業日で日割りする）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める）

### HK-CAL-0006 dates・work の日付の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: dates・work の要素が「YYYY-MM-DD」か「YYYY-MM-DD..YYYY-MM-DD」の形でないか、存在しない日、または終わりが始めより前です。
- 直し方: 「2026-08-13..2026-08-16,2026-12-31」のように書いてください。
- 起きる関数: `dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定））・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定））・`dates.calendar.business_days_in_month`（月の営業日数を数える）・`dates.calendar.business_minutes_between`（2 つの日時の間の営業時間（分）を求める）・`dates.calendar.closed_reason`（休みの理由を調べる。見る引数: カレンダーの定義）・`dates.calendar.count_business_days`（期間の営業日数を数える（定義で指定））・`dates.calendar.is_business_day`（営業日かどうか調べる（定義で指定））・`dates.calendar.last_business_day`（月の最後の営業日を求める（定義で指定））・`dates.calendar.list_business_days`（期間の営業日の一覧を作る）・`dates.calendar.list_closed_days`（期間の休みの日と理由の一覧を作る）・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定））・`dates.calendar.normalize`（カレンダーの定義を検査して整える。見る引数: カレンダーの定義）・`dates.calendar.nth_business_day`（月の n 番目の営業日を求める（定義で指定））・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定））・`dates.terms.bill_due_date`（手形の満期（支払期日）を求める）・`dates.terms.notice_deadline`（解約の申し出の期限を求める）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る）・`dates.terms.prorate_business`（月額を営業日で日割りする）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める）

### HK-CAL-0007 営業時間の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 営業時間が「09:00-12:00,13:00-18:00」の形でないか、時刻が不正（24:00 は終わりだけ）、開始が終了以後、時間帯が重なっています。
- 直し方: 時間帯を早い順に、重ならないように、空白なしで書いてください。
- 起きる関数: `dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める。見る引数: 営業時間）・`dates.calendar.business_minutes_between`（2 つの日時の間の営業時間（分）を求める。見る引数: 営業時間）

### HK-CAL-0008 日時が YYYY-MM-DD HH:MM の形ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 日時の文字列が、半角・ゼロ埋めの「YYYY-MM-DD HH:MM」になっていないか、時刻が不正です（時は 00〜23）。
- 直し方: 「2026-04-01 09:30」のように渡してください。
- 起きる関数: `dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める。見る引数: 起点の日時）・`dates.calendar.business_minutes_between`（2 つの日時の間の営業時間（分）を求める。見る引数: 開始の日時、終了の日時）

### HK-CAL-0009 分に負の数は渡せません

- 種類: 不正な値（`INVALID`）
- 原因: 営業時間で数える分に負の数を渡しています。
- 直し方: 0 以上の分を渡してください。
- 起きる関数: `dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める。見る引数: 営業時間）

### HK-CAL-0010 3,700 日探しても営業日がありません

- 種類: 範囲外（`RANGE`）
- 原因: 全部の日が休みの定義などで、探す上限の 3,700 日の中に営業日がありません。
- 直し方: 定義（休みの指定）を見直してください。
- 起きる関数: `dates.calendar.add_business_days`（n 営業日後の日付を求める（定義で指定））・`dates.calendar.add_business_minutes`（営業時間だけを数えて期限を求める）・`dates.calendar.adjust`（休みの日を営業日に寄せる（定義で指定））・`dates.calendar.next_business_day`（次の営業日を求める（定義で指定））・`dates.calendar.prev_business_day`（前の営業日を求める（定義で指定））・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める）

## 共通の部品

### HK-BIZ-0001 答えが 64 ビットの整数に入りません

- 種類: 範囲外（`RANGE`）
- 原因: 計算の結果が ±9,223,372,036,854,775,807 を超えました。
- 直し方: 金額・数量の桁を確かめ、必要なら分けて計算してください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0002 割る数が 0 以下です

- 種類: 不正な値（`INVALID`）
- 原因: 割合・人数・分母などに 0 以下の値が渡っています。
- 直し方: 割る数になる値が 1 以上か確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0003 答えが扱える範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: かけ算と割り算の結果が、その関数の上限を超えました。
- 直し方: 金額・率の桁や単位（円と千円、% と小数）を確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品
- この番号が出ない言語: C#・VB.NET

### HK-BIZ-0004 負の数の平方根は求められません

- 種類: 不正な値（`INVALID`）
- 原因: 平方根を求める値が負です。
- 直し方: 渡している値を確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0005 整数として読めません

- 種類: 不正な値（`INVALID`）
- 原因: 整数の欄に、空・小数点・カンマ・全角の数字・18 桁を超える数などが入っています。
- 直し方: 半角数字だけ（負なら先頭に -）の、18 桁までの整数にしてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0006 整数が決められた範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: 表の欄か spec の値の整数が、その項目で使える範囲の外です。
- 直し方: エラーの場所（@ の後ろ）の項目について、説明書の範囲を確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0007 整数が大きすぎます

- 種類: 範囲外（`RANGE`）
- 原因: 表の欄か spec の値の整数が、扱える上限を超えています。
- 直し方: 値の桁と単位を確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0008 小数として読めません

- 種類: 不正な値（`INVALID`）
- 原因: 小数の欄に、空・カンマ・全角の数字・許されていない符号などが入っています。
- 直し方: 「12.5」のように半角数字と小数点だけで書いてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0009 小数点以下の桁が多すぎます

- 種類: 不正な値（`INVALID`）
- 原因: その項目で使える小数点以下の桁数を超えています。
- 直し方: 説明書にある桁数に丸めてから渡してください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0010 整数部の桁が多すぎます

- 種類: 不正な値（`INVALID`）
- 原因: その項目で使える整数部の桁数を超えています。
- 直し方: 値と単位を確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0011 小数の桁が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 小数の全体の桁数か、小数点以下の桁数が扱える上限を超えています。
- 直し方: 必要な桁数に丸めてから渡してください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0012 spec の小数の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: spec の値を小数として読めません。
- 直し方: spec の値を「0.05」のような半角の小数で書いてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0013 値が大きすぎます

- 種類: 範囲外（`RANGE`）
- 原因: 計算の途中か答えの値が、扱える上限を超えています。
- 直し方: 値の桁と単位を確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0014 件数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 一覧の件数が上限を超えています。
- 直し方: 件数を分けて呼び出してください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0015 表の行が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 表の行数が上限を超えています。
- 直し方: 行を分けて呼び出してください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0016 小数点以下の桁数の指定が 0〜9 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 丸める桁数に、負の数か 10 以上を渡しています。
- 直し方: 桁数は 0〜9 で指定してください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0017 spec の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: spec が「名前=値;名前=値」の形になっていません。
- 直し方: = と ; の位置、名前の書き漏れを確かめてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0018 spec の名前が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 使えない名前か、同じ名前を 2 回書いています。
- 直し方: エラーの場所（@ の後ろ）の名前を、説明書の一覧と見比べてください。
- 起きる所: 表や spec を受け取る関数・計算の部品

### HK-BIZ-0019 spec に必要な名前がありません

- 種類: 不正な値（`INVALID`）
- 原因: 必ず書く名前が spec にありません。
- 直し方: エラーの場所（@ の後ろ）の名前を spec に足してください。
- 起きる所: 表や spec を受け取る関数・計算の部品

## 時刻

### HK-TIME-0001 時刻が HH:MM の形ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 時刻の文字列が、半角・ゼロ埋めの「HH:MM」（5 文字）になっていません。
- 直し方: 「09:05」「25:30」のように、半角・ゼロ埋めで渡してください。
- 起きる関数: `time.clock.add_minutes`（時刻に分を足す。見る引数: 時刻）・`time.clock.diff_minutes`（2 つの時刻の間の分を求める。見る引数: 開始の時刻、終了の時刻）・`time.clock.format`（時刻を指定の書き方にする。見る引数: 時刻）・`time.clock.overlap_minutes`（2 つの時間帯の重なる分を求める。見る引数: A の開始、A の終了、B の開始、B の終了）・`time.clock.to_minutes`（時刻を 0:00 からの分にする。見る引数: 時刻）

### HK-TIME-0002 分・秒が 00〜59 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 時刻・時間・秒の「分」「秒」の部分が 60 以上です。
- 直し方: 分・秒は 00〜59 にしてください（90 分は「1:30」のように時間へ繰り上げます）。
- 起きる関数: `time.clock.add_minutes`（時刻に分を足す）・`time.clock.diff_minutes`（2 つの時刻の間の分を求める）・`time.clock.format`（時刻を指定の書き方にする）・`time.clock.overlap_minutes`（2 つの時間帯の重なる分を求める）・`time.clock.parse`（時刻の書き方を読んで HH:MM にする。見る引数: 時刻の文字列）・`time.clock.to_minutes`（時刻を 0:00 からの分にする。見る引数: 時刻）・`time.duration.hms_to_seconds`（時:分:秒を秒にする。見る引数: H:MM:SS）・`time.duration.parse`（時間（長さ）の書き方を読んで分にする。見る引数: 時間の文字列）

### HK-TIME-0003 時が 00〜47 の外です

- 種類: 範囲外（`RANGE`）
- 原因: 時刻の「時」が 48 以上です。翌日にかかる時刻は 47:59 まで書けます。
- 直し方: 時は 00〜47 で指定してください。
- 起きる関数: `time.clock.diff_minutes`（2 つの時刻の間の分を求める）・`time.clock.format`（時刻を指定の書き方にする）・`time.clock.overlap_minutes`（2 つの時間帯の重なる分を求める）・`time.clock.parse`（時刻の書き方を読んで HH:MM にする。見る引数: 時刻の文字列）・`time.clock.to_minutes`（時刻を 0:00 からの分にする。見る引数: 時刻）

### HK-TIME-0004 時刻・時間の書き方が読み取れません

- 種類: 読み取れない（`PARSE`）
- 原因: 9:05・0905・9時5分・7時間半・7.75時間・450分 など、読める形になっていません。
- 直し方: 読める書き方（半角か全角の数字と「:」「時」「分」「半」など）で書き直してください。
- 起きる関数: `time.clock.parse`（時刻の書き方を読んで HH:MM にする。見る引数: 時刻の文字列）・`time.duration.from_decimal`（小数の時間を分にする。見る引数: 小数の時間）・`time.duration.hms_to_seconds`（時:分:秒を秒にする。見る引数: H:MM:SS）・`time.duration.parse`（時間（長さ）の書き方を読んで分にする。見る引数: 時間の文字列）

### HK-TIME-0005 午前・午後の時が 0〜11 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 「午前」「午後」を付けた時刻の時が 12 以上です。
- 直し方: 午前・午後の時は 0〜11 で書いてください（午後 12 時は「午後0時」）。
- 起きる関数: `time.clock.parse`（時刻の書き方を読んで HH:MM にする。見る引数: 時刻の文字列）

### HK-TIME-0006 24 時以上は午前・午後で表せません

- 種類: 範囲外（`RANGE`）
- 原因: 24:00 以後の時刻を午前・午後の書き方にしようとしています。
- 直し方: 24 時以上の時刻は、午前・午後以外の書き方を選んでください。
- 起きる関数: `time.clock.format`（時刻を指定の書き方にする）

### HK-TIME-0007 小数点以下の桁数が 0〜4 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 小数の時間にするときの桁数に、負の数か 5 以上を渡しています。
- 直し方: 桁数は 0〜4 で指定してください。
- 起きる関数: `time.duration.to_decimal`（分を小数の時間にする。見る引数: 小数点以下の桁数）

### HK-TIME-0008 丸める単位が 1〜1440 分の外です

- 種類: 不正な値（`INVALID`）
- 原因: 分を丸める単位に 0 以下か 1441 以上を渡しています。
- 直し方: 単位は 1〜1440（分）で指定してください。
- 起きる関数: `time.duration.round_minutes`（分を 15 分・30 分などの単位に丸める。見る引数: 単位）

### HK-TIME-0009 分・結果が 00:00〜47:59 の外です

- 種類: 範囲外（`RANGE`）
- 原因: 0:00 からの分が 0〜2879 の外か、時刻に分を足した結果が 00:00〜47:59 を出ました。
- 直し方: 足す分を見直すか、日をまたぐ計算は日時（YYYY-MM-DD HH:MM）で行ってください。
- 起きる関数: `time.clock.add_minutes`（時刻に分を足す。見る引数: 分）・`time.clock.from_minutes`（0:00 からの分を時刻にする。見る引数: 分）

### HK-TIME-0010 足す分の絶対値が大きすぎます

- 種類: 範囲外（`RANGE`）
- 原因: 時刻に足す分が 10,000,000、日時に足す分が 10,000,000,000 を超えています。
- 直し方: 足す分を上限以内にしてください。
- 起きる関数: `time.clock.add_minutes`（時刻に分を足す。見る引数: 分）・`time.datetime.add_minutes`（日時に分を足す。見る引数: 分）

### HK-TIME-0011 終了が開始より前です

- 種類: 不正な値（`INVALID`）
- 原因: 時間帯の開始が終了より後です（日をまたぐ指定をしていない場合も含みます）。
- 直し方: 開始・終了の順に渡してください。日をまたぐ長さは「翌日とみなす」指定を使います。
- 起きる関数: `time.clock.diff_minutes`（2 つの時刻の間の分を求める）・`time.clock.overlap_minutes`（2 つの時間帯の重なる分を求める）

### HK-TIME-0012 時間が 99999 時間 59 分の外です

- 種類: 範囲外（`RANGE`）
- 原因: 時間（分・秒・時間の桁）が、扱える 0〜5,999,999 分（秒は 0〜359,999,999）の外です。
- 直し方: 値を範囲内にしてください。
- 起きる関数: `time.duration.format`（分を時間の書き方にする。見る引数: 分）・`time.duration.from_decimal`（小数の時間を分にする。見る引数: 小数の時間）・`time.duration.parse`（時間（長さ）の書き方を読んで分にする。見る引数: 時間の文字列）・`time.duration.round_minutes`（分を 15 分・30 分などの単位に丸める。見る引数: 分）・`time.duration.seconds_to_hms`（秒を時:分:秒にする。見る引数: 秒）・`time.duration.to_decimal`（分を小数の時間にする。見る引数: 分）

### HK-TIME-0013 小数の時間が分で割り切れません

- 種類: 不正な値（`INVALID`）
- 原因: 「7.333時間」のように、小数の時間が整数の分になりません。
- 直し方: 分で割り切れる小数にするか、丸めて読む「小数の時間を分にする」を使ってください。
- 起きる関数: `time.duration.parse`（時間（長さ）の書き方を読んで分にする。見る引数: 時間の文字列）

### HK-TIME-0014 日時が YYYY-MM-DD HH:MM の形ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 日時の文字列が、半角・ゼロ埋めの「YYYY-MM-DD HH:MM」（16 文字）になっていません。
- 直し方: 「2026-04-01 09:30」のように渡してください。
- 起きる関数: `time.datetime.add_minutes`（日時に分を足す。見る引数: 日時）・`time.datetime.diff_minutes`（2 つの日時の間の分を求める。見る引数: 開始の日時、終了の日時）

### HK-TIME-0015 日時の時刻が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 日時の時が 24 以上、または分が 60 以上です。
- 直し方: 時は 00〜23、分は 00〜59 にしてください。
- 起きる関数: `time.datetime.add_minutes`（日時に分を足す）・`time.datetime.diff_minutes`（2 つの日時の間の分を求める）

### HK-TIME-0016 日時が範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 足した結果が 0001-01-01 00:00〜9999-12-31 23:59 の外です。
- 直し方: 日時か足す分を見直してください。
- 起きる関数: `time.datetime.add_minutes`（日時に分を足す）

## 締め・支払い・契約の期間

### HK-TERMS-0001 締め・支払い・期間・サイトの書き方が読み取れません

- 種類: 読み取れない（`PARSE`）
- 原因: 「20日締め翌月10日払い」「90日」「1年6か月」のような決まった書き方になっていません（数字・単位の抜けや並び違い、桁が多すぎる数など）。
- 直し方: 例にある書き方（半角か全角の数字と「日」「か月」「年」「週」など）で書き直してください。spec の場合は「close=20;after=1;pay=10」の形です。
- 起きる関数: `dates.terms.bill_due_date`（手形の満期（支払期日）を求める。見る引数: サイト）・`dates.terms.contract_end`（契約期間の満了日を求める。見る引数: 期間）・`dates.terms.current_term`（ある日が入る契約期間（開始日と満了日）を求める。見る引数: 更新ごとの期間）・`dates.terms.format`（締めと支払いを決まった日本語にする。見る引数: 書き方か spec）・`dates.terms.notice_deadline`（解約の申し出の期限を求める。見る引数: 何前か）・`dates.terms.parse`（締めと支払いの書き方を読んで決まった形にする。見る引数: 書き方）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める。見る引数: 締めと支払いの書き方）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る。見る引数: 締めと支払いの書き方）・`dates.terms.renewal_end`（n 回目の更新後の満了日を求める。見る引数: 更新ごとの期間）・`dates.terms.warranty_end`（保証期間の満了日を求める。見る引数: 期間）

### HK-TERMS-0002 一緒に使えない名前が書かれています

- 種類: 不正な値（`INVALID`）
- 原因: 締めと支払いで days と after・pay を同時に書いたり、繰り返しの規則で種類（type）に使えない名前を書いたりしています。
- 直し方: 種類に合う名前だけを書いてください（締めは days か after＋pay のどちらか一方）。
- 起きる関数: `dates.terms.format`（締めと支払いを決まった日本語にする。見る引数: 書き方か spec）・`dates.terms.parse`（締めと支払いの書き方を読んで決まった形にする。見る引数: 書き方）・`dates.terms.recur_next`（繰り返しの予定の次の n 回を求める）

### HK-TERMS-0003 締め日・支払日の日が範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: 日が 1〜31 の外です。締め日の引数は 0〜31 です（0 と 31 は月末）。
- 直し方: 日は 1〜31（月末は 0 か 31）で指定してください。
- 起きる関数: `dates.terms.closing_date`（その日が入る締めの期間の締め日を求める。見る引数: 締め日）・`dates.terms.closing_dates`（期間の月ごとの締め日の一覧を作る。見る引数: 締め日）・`dates.terms.closing_period`（その日が入る締めの期間（開始日と終了日）を求める。見る引数: 締め日）・`dates.terms.fiscal_month`（日付の月度（20 日締めの 12 月度など）を求める。見る引数: 締め日）・`dates.terms.fiscal_month_range`（月度の期間（開始日と終了日）を求める。見る引数: 締め日）・`dates.terms.format`（締めと支払いを決まった日本語にする。見る引数: 書き方か spec）・`dates.terms.parse`（締めと支払いの書き方を読んで決まった形にする。見る引数: 書き方）・`dates.terms.payment_date`（締めと支払いの書き方から支払日を求める）

### HK-TERMS-0004 期間・サイトの長さが不正です

- 種類: 不正な値（`INVALID`）
- 原因: 期間・手形のサイトが 0 以下か、書き方で受けられる範囲（日数 1〜3650・月数 1〜120）の外です。
- 直し方: 1 以上で、範囲の中の長さにしてください。
- 起きる関数: `dates.terms.bill_due_date`（手形の満期（支払期日）を求める）・`dates.terms.contract_end`（契約期間の満了日を求める）・`dates.terms.current_term`（ある日が入る契約期間（開始日と満了日）を求める）・`dates.terms.format`（締めと支払いを決まった日本語にする。見る引数: 書き方か spec）・`dates.terms.notice_deadline`（解約の申し出の期限を求める）・`dates.terms.parse`（締めと支払いの書き方を読んで決まった形にする。見る引数: 書き方）・`dates.terms.warranty_end`（保証期間の満了日を求める）

### HK-TERMS-0005 期間・サイトが長すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 契約の期間が 1,000 年を超えるか、手形のサイトが 3650 日・120 か月を超えています。
- 直し方: 期間・サイトを上限以内にしてください。
- 起きる関数: `dates.terms.bill_due_date`（手形の満期（支払期日）を求める）・`dates.terms.contract_end`（契約期間の満了日を求める）

### HK-TERMS-0006 月度の名づけ方と締め日が合いません

- 種類: 不正な値（`INVALID`）
- 原因: 期間の始まりの月で月度を名づける指定は、締め日が 0〜28 のときだけ使えます。
- 直し方: 締め日を 0〜28 にするか、期間の終わりの月で名づける指定にしてください。
- 起きる関数: `dates.terms.fiscal_month`（日付の月度（20 日締めの 12 月度など）を求める）・`dates.terms.fiscal_month_range`（月度の期間（開始日と終了日）を求める）

### HK-TERMS-0007 月の一覧が 1,200 か月を超えます

- 種類: 範囲外（`RANGE`）
- 原因: 年月の始めと終わりの間が 1,200 か月（100 年）を超えています。
- 直し方: 期間を分けて呼び出してください。
- 起きる関数: `dates.terms.closing_dates`（期間の月ごとの締め日の一覧を作る）・`dates.terms.payment_dates`（月ごとの支払日の一覧を作る）

### HK-TERMS-0008 回数・個数が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 更新の回数が負か、繰り返しの予定の個数が 1 未満です。
- 直し方: 更新の回数は 0 以上、個数は 1 以上で指定してください。
- 起きる関数: `dates.terms.recur_next`（繰り返しの予定の次の n 回を求める。見る引数: 個数）・`dates.terms.renewal_end`（n 回目の更新後の満了日を求める。見る引数: 更新の回数）

### HK-TERMS-0009 更新の回数が 10,000 回を超えます

- 種類: 範囲外（`RANGE`）
- 原因: 更新の回数の指定か、日付までに必要な更新の数が 10,000 回を超えます。
- 直し方: 期間を長くするか、調べる日を開始日に近づけてください。
- 起きる関数: `dates.terms.current_term`（ある日が入る契約期間（開始日と満了日）を求める。見る引数: 開始日、調べる日）・`dates.terms.renewal_end`（n 回目の更新後の満了日を求める。見る引数: 更新の回数）

### HK-TERMS-0010 調べる日が開始日より前です

- 種類: 不正な値（`INVALID`）
- 原因: 契約の期間を調べる日が、契約の開始日より前です。
- 直し方: 開始日以後の日を指定してください。
- 起きる関数: `dates.terms.current_term`（ある日が入る契約期間（開始日と満了日）を求める。見る引数: 開始日、調べる日）

### HK-TERMS-0011 金額が負です

- 種類: 不正な値（`INVALID`）
- 原因: 日割りする金額に負の数を渡しています。
- 直し方: 0 以上の金額を渡してください。
- 起きる関数: `dates.terms.prorate`（月額を日割りする。見る引数: 月額）・`dates.terms.prorate_business`（月額を営業日で日割りする。見る引数: 月額）

### HK-TERMS-0012 金額が 10^12 を超えます

- 種類: 範囲外（`RANGE`）
- 原因: 日割りする金額が 1 兆円（10^12）を超えています。
- 直し方: 金額を上限以内にしてください。
- 起きる関数: `dates.terms.prorate`（月額を日割りする。見る引数: 月額）・`dates.terms.prorate_business`（月額を営業日で日割りする。見る引数: 月額）

### HK-TERMS-0013 開始と終了が同じ月ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 日割りの期間の開始日と終了日が、別の月にまたがっています。
- 直し方: 月ごとに分けて呼び出してください。
- 起きる関数: `dates.terms.prorate`（月額を日割りする。見る引数: 開始日、終了日）・`dates.terms.prorate_business`（月額を営業日で日割りする。見る引数: 開始日、終了日）

### HK-TERMS-0014 その月に営業日がありません

- 種類: 不正な値（`INVALID`）
- 原因: 営業日で日割りする月に、営業日が 1 日もありません。
- 直し方: 会社のカレンダーの定義を見直してください。
- 起きる関数: `dates.terms.prorate_business`（月額を営業日で日割りする）

### HK-TERMS-0015 繰り返しの規則の種類か値が不正です

- 種類: 不正な値（`INVALID`）
- 原因: type が無い・使えない種類か、曜日・何番目・日・short の値が不正です（nth に 0、存在しない月日など）。
- 直し方: 規則の書き方を見直してください（例: type=monthly_nth;nth=2;weekday=tue）。
- 起きる関数: `dates.terms.recur_next`（繰り返しの予定の次の n 回を求める。見る引数: 規則）

### HK-TERMS-0016 探す範囲が広すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 予定を探す途中で、調べる回数の上限（カレンダーの確認 30 万回など）を超えました。
- 直し方: 起点・基準の日を近づけるか、休みの多い定義を見直してください。
- 起きる関数: `dates.terms.recur_next`（繰り返しの予定の次の n 回を求める）

## 文字コード

### HK-ENC-0001 置き換え表の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 置き換え表の項目が「U+301C=U+FF5E」の形でない、コードが U+ と 16 進 4〜6 桁でない・使えない値、右側が 9 個以上、同じ元の文字の重複のいずれかです（場所は何番目の項目か）。
- 直し方: 場所の項目を直してください。項目は「;」でつなぎ、右側を空にすると削除、「,」で最大 8 文字まで並べられます。
- 起きる関数: `encoding.convert.apply_replace_table`（外字の置き換え表を適用する。見る引数: 置き換え表）・`encoding.cp932.encode`（CP932（Windows の Shift_JIS）のバイト列にする。見る引数: 外字の置き換え表）・`encoding.cp932.find_unconvertible`（CP932 に変換できない最初の文字の位置を探す。見る引数: 外字の置き換え表）

### HK-ENC-0002 表の項目が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 置き換え表の項目が 10,000 件、または利用者の変換表の項目が 100,000 件を超えています。
- 直し方: 項目を減らしてください。
- 起きる関数: `encoding.convert.apply_replace_table`（外字の置き換え表を適用する）・`encoding.cp932.encode`（CP932（Windows の Shift_JIS）のバイト列にする）・`encoding.custom.check_table`（利用者の変換表を検査する。見る引数: 変換表）

### HK-ENC-0003 UTF-8 として読めないバイトがあります

- 種類: 不正な値（`INVALID`）
- 原因: UTF-8 の規則に合わない並び（最短でない形・サロゲート・U+10FFFF 超・途中で切れた並び）があります（場所は並びの先頭のバイト位置）。
- 直し方: 場所のバイトを確かめ、データが UTF-8 か、途中で切れていないかを確かめてください。
- 起きる関数: `encoding.utf8.decode`（UTF-8 のバイト列を文字列にする。見る引数: バイト列）

### HK-ENC-0004 UTF-16 として読めないバイトがあります

- 種類: 不正な値（`INVALID`）
- 原因: 奇数バイトの長さ、または対になっていないサロゲートがあります（場所はバイト位置）。
- 直し方: データが UTF-16 か、バイト順の指定が合っているか、途中で切れていないかを確かめてください。
- 起きる関数: `encoding.utf16.decode`（UTF-16 のバイト列を文字列にする。見る引数: バイト列）

### HK-ENC-0005 先頭に BOM がありません

- 種類: 不正な値（`INVALID`）
- 原因: バイト順を「BOM で判定」にしたのに、データの先頭に BOM（FE FF か FF FE）がありません。
- 直し方: データに BOM を付けるか、バイト順（ビッグ・リトル）を指定してください。
- 起きる関数: `encoding.utf16.decode`（UTF-16 のバイト列を文字列にする。見る引数: バイト列）

### HK-ENC-0006 変換できない文字があります

- 種類: 不正な値（`INVALID`）
- 原因: 変換先の文字コード（CP932・EBCDIC・利用者の表）に無い文字があり、「エラーにする」扱いです（場所は文字の位置）。
- 直し方: 文字を置き換えるか、置き換え表を使うか、変換できない文字の扱いを「?」「〓」「読み飛ばす」などにしてください。
- 起きる関数: `encoding.cp932.encode`（CP932（Windows の Shift_JIS）のバイト列にする。見る引数: 文字列）・`encoding.custom.encode`（利用者の変換表でバイト列にする）・`encoding.ebcdic.encode`（EBCDIC（IBM の日本語）のバイト列にする。見る引数: 文字列）

### HK-ENC-0007 読めないバイトがあります

- 種類: 不正な値（`INVALID`）
- 原因: 変換元の文字コード（CP932・EBCDIC・利用者の表）として読めないバイトがあり、「エラーにする」扱いです。シフトアウトのまま終わるデータも含みます（場所はバイト位置）。
- 直し方: データの文字コードか、バイトの位置がずれていないかを確かめるか、読めないバイトの扱いを「代わりの文字」「読み飛ばす」にしてください。
- 起きる関数: `encoding.cp932.decode`（CP932 のバイト列を文字列にする。見る引数: バイト列）・`encoding.custom.decode`（利用者の変換表で文字列にする。見る引数: バイト列、変換表）・`encoding.ebcdic.decode`（EBCDIC（IBM の日本語）のバイト列を文字列にする）

### HK-ENC-0008 変換表の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 利用者の変換表の項目が決まった書き方でない、コードの桁数・値が合わない、重複や矛盾（シフトの定義・1 バイトと 2 バイトの先頭の衝突）があります（場所は何番目の項目か）。
- 直し方: 場所の項目を直してください。書き方は「so=0E;si=0F;s:41=U+0041;d:4040=U+3000」です。
- 起きる関数: `encoding.custom.check_table`（利用者の変換表を検査する。見る引数: 変換表）・`encoding.custom.decode`（利用者の変換表で文字列にする。見る引数: 変換表）・`encoding.custom.encode`（利用者の変換表でバイト列にする。見る引数: 変換表）

## 文字の検査

### HK-TCHK-0001 flags の値が範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: flags に、負の数か、その関数の上限（関数により 3・7・15）を超える数を渡しています。
- 直し方: 関数の説明にあるビットを足し合わせた、範囲内の数を指定してください。
- 起きる関数: `text_check.clean.remove_control`（制御文字・ゼロ幅文字を取り除く。見る引数: 取り除く種類）・`text_check.kind.find_control`（制御文字・ゼロ幅文字の位置を探す。見る引数: 探す種類）・`text_check.kind.is_hankaku_kana`（半角カタカナだけか調べる。見る引数: 許す文字）・`text_check.kind.is_hiragana`（ひらがなだけか調べる。見る引数: 許す文字）・`text_check.kind.is_zenkaku_kana`（全角カタカナだけか調べる。見る引数: 許す文字）

### HK-TCHK-0002 1 文字ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 1 文字を調べる関数に、空か 2 文字以上の文字列を渡しています。
- 直し方: 1 文字だけを渡してください。
- 起きる関数: `text_check.kind.jis_level`（文字の JIS の水準を調べる。見る引数: 1 文字）

### HK-TCHK-0003 水準が 1・2 以外です

- 種類: 不正な値（`INVALID`）
- 原因: JIS X 0208 の水準の上限に、1（第 1 水準まで）か 2（第 2 水準まで）以外を渡しています。
- 直し方: 1 か 2 を指定してください。
- 起きる関数: `text_check.kind.is_jis_x0208`（JIS 第 1・第 2 水準の字だけか調べる。見る引数: 許す水準）

### HK-TCHK-0004 郵便番号の形ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 整形する郵便番号が「123-4567」か「1234567」（半角数字）の形ではありません。
- 直し方: 半角数字 7 桁（3 桁と 4 桁の間のハイフンは付けても付けなくても可）で渡してください。
- 起きる関数: `text_check.kind.format_postal_code`（郵便番号を整える。見る引数: 文字列）

## 固定長

### HK-FIXED-0001 CP932 に無い文字があります

- 種類: 不正な値（`INVALID`）
- 原因: 固定長の位置・長さは CP932 のバイトで数えますが、その文字帳（CP932）に無い文字が入っています。
- 直し方: CP932 にある文字に直すか、「CP932 に無い文字の扱い」で置き換える方法を選んでください。
- 起きる関数: `fixed.pad.ljust`（左詰めにする（右を埋める））・`fixed.pad.rjust`（右詰めにする（左を埋める）。見る引数: 文字列）・`fixed.record.join`（項目から固定長の 1 行を作る）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る）・`fixed.record.split`（固定長の 1 行を項目に分ける。見る引数: 1 行）・`fixed.width.byte_length`（CP932 のバイト数を数える。見る引数: 文字列）・`fixed.width.fits`（幅に収まるか調べる。見る引数: 文字列）・`fixed.width.truncate`（2 バイト文字の途中で切らずに切り詰める。見る引数: 文字列）

### HK-FIXED-0002 幅が小さすぎます

- 種類: 不正な値（`INVALID`）
- 原因: 幅に負の数を渡しています（数の 0 埋めでは 0 も使えません）。
- 直し方: 幅は 0 以上（数の 0 埋めは 1 以上）の整数で指定してください。
- 起きる関数: `fixed.pad.ljust`（左詰めにする（右を埋める）。見る引数: 幅）・`fixed.pad.rjust`（右詰めにする（左を埋める）。見る引数: 幅）・`fixed.pad.zero_pad`（ゼロ埋めにする。見る引数: 幅）・`fixed.width.fits`（幅に収まるか調べる。見る引数: 幅）・`fixed.width.truncate`（2 バイト文字の途中で切らずに切り詰める。見る引数: 幅）

### HK-FIXED-0003 幅が大きすぎます

- 種類: 範囲外（`RANGE`）
- 原因: 幅が 100,000 バイトを超えています。
- 直し方: 100,000 バイト以内の幅を指定してください。
- 起きる関数: `fixed.pad.ljust`（左詰めにする（右を埋める）。見る引数: 幅）・`fixed.pad.rjust`（右詰めにする（左を埋める）。見る引数: 幅）・`fixed.pad.zero_pad`（ゼロ埋めにする。見る引数: 幅）・`fixed.width.fits`（幅に収まるか調べる。見る引数: 幅）・`fixed.width.truncate`（2 バイト文字の途中で切らずに切り詰める。見る引数: 幅）

### HK-FIXED-0004 埋め文字が 1 文字ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 埋め文字が空か、2 文字以上です。
- 直し方: 埋め文字は 1 文字だけで指定してください。
- 起きる関数: `fixed.pad.ljust`（左詰めにする（右を埋める）。見る引数: 埋める 1 文字）・`fixed.pad.rjust`（右詰めにする（左を埋める）。見る引数: 埋める 1 文字）

### HK-FIXED-0005 埋め文字が CP932 に無い文字です

- 種類: 不正な値（`INVALID`）
- 原因: 埋め文字に、CP932 に無い文字を指定しています。
- 直し方: CP932 にある文字（空白・0・全角空白など）を指定してください。
- 起きる関数: `fixed.pad.ljust`（左詰めにする（右を埋める）。見る引数: 埋める 1 文字）・`fixed.pad.rjust`（右詰めにする（左を埋める）。見る引数: 埋める 1 文字）

### HK-FIXED-0006 値が幅・項目の長さを超えています

- 種類: 範囲外（`RANGE`）
- 原因: 値のバイト数が、指定した幅か項目の長さより大きいです。
- 直し方: 幅・項目の長さを広げるか、値を短くしてください（埋めの関数なら、あふれたら切り詰める扱いも選べます）。
- 起きる関数: `fixed.pad.ljust`（左詰めにする（右を埋める））・`fixed.pad.rjust`（右詰めにする（左を埋める））・`fixed.record.join`（項目から固定長の 1 行を作る。見る引数: 項目）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る）

### HK-FIXED-0007 数の桁があふれます

- 種類: 範囲外（`RANGE`）
- 原因: 数が、指定した桁数（負の数は「-」も 1 桁に数える）に入りません。
- 直し方: 桁数を増やすか、数を小さくしてください。
- 起きる関数: `fixed.pad.zero_pad`（ゼロ埋めにする。見る引数: 数）・`fixed.record.join`（項目から固定長の 1 行を作る。見る引数: 項目）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る。見る引数: 項目）

### HK-FIXED-0008 負の数は書けません

- 種類: 不正な値（`INVALID`）
- 原因: 符号を付けない指定で、負の数を渡しています。
- 直し方: 符号を付ける指定にするか、0 以上の数を渡してください。
- 起きる関数: `fixed.pad.zero_pad`（ゼロ埋めにする。見る引数: 数）

### HK-FIXED-0009 項目の定義が空です

- 種類: 不正な値（`INVALID`）
- 原因: 項目の定義（名前:位置:長さ:種類 をつないだ文字列）が空です。
- 直し方: 1 項目以上、「名前:位置:長さ:種類」を「,」でつないで渡してください。
- 起きる関数: `fixed.record.join`（項目から固定長の 1 行を作る。見る引数: 項目の定義）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る。見る引数: 項目の定義）・`fixed.record.record_length`（項目の定義から 1 行の長さを求める。見る引数: 項目の定義）・`fixed.record.split`（固定長の 1 行を項目に分ける。見る引数: 項目の定義）・`fixed.record.split_hex`（固定長の 1 行（CP932 のバイト列）を項目に分ける。見る引数: 項目の定義）

### HK-FIXED-0010 項目が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 項目の定義が 1,000 項目を超えています。
- 直し方: 1,000 項目以内にしてください。
- 起きる関数: `fixed.record.record_length`（項目の定義から 1 行の長さを求める。見る引数: 項目の定義）

### HK-FIXED-0011 項目の定義が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 項目の定義が「名前:位置:長さ:種類」の形でない、名前や種類が使えない、位置・長さが 1 以上の数字でない、全角の項目の長さが奇数、名前の重複、項目どうしの重なりのいずれかです（場所は何番目の項目か）。
- 直し方: 場所の項目を直してください。名前は英字か「_」で始め、種類は X・M・C・9・S、位置と長さは 1 以上の数字にし、全角（M）の長さは偶数にしてください。
- 起きる関数: `fixed.record.join`（項目から固定長の 1 行を作る。見る引数: 項目の定義）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る。見る引数: 項目の定義）・`fixed.record.record_length`（項目の定義から 1 行の長さを求める。見る引数: 項目の定義）・`fixed.record.split`（固定長の 1 行を項目に分ける。見る引数: 項目の定義）・`fixed.record.split_hex`（固定長の 1 行（CP932 のバイト列）を項目に分ける。見る引数: 項目の定義）

### HK-FIXED-0012 レコードが長すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 項目の定義の末尾（位置＋長さ）が 100,000 バイトを超えています。
- 直し方: レコードの長さを 100,000 バイト以内にしてください。
- 起きる関数: `fixed.record.record_length`（項目の定義から 1 行の長さを求める。見る引数: 項目の定義）

### HK-FIXED-0013 CP932 として読めません

- 種類: 読み取れない（`PARSE`）
- 原因: 項目のバイト列に、CP932 として読めないものがあります。
- 直し方: データの文字コードが CP932（Shift_JIS 系）か、項目の位置がずれていないか確かめてください。
- 起きる関数: `fixed.record.split`（固定長の 1 行を項目に分ける）・`fixed.record.split_hex`（固定長の 1 行（CP932 のバイト列）を項目に分ける。見る引数: 1 行）

### HK-FIXED-0014 項目の中身が種類と合いません

- 種類: 読み取れない（`PARSE`）
- 原因: 半角の項目に全角の文字がある、または全角の項目に半角の文字があります。
- 直し方: データか、項目の定義の種類（X・M・C）を直してください。
- 起きる関数: `fixed.record.split`（固定長の 1 行を項目に分ける）・`fixed.record.split_hex`（固定長の 1 行（CP932 のバイト列）を項目に分ける）

### HK-FIXED-0015 数字の項目が数字ではありません

- 種類: 読み取れない（`PARSE`）
- 原因: 数字の項目（9・S）に、数字・符号以外が入っているか、前後に空白があります。
- 直し方: 右詰め・左ゼロ埋めの半角数字（S は先頭に符号も可）にしてください。空白だけなら空として読みます。
- 起きる関数: `fixed.record.split`（固定長の 1 行を項目に分ける。見る引数: 1 行）・`fixed.record.split_hex`（固定長の 1 行（CP932 のバイト列）を項目に分ける。見る引数: 1 行）

### HK-FIXED-0016 レコードの長さが定義と違います

- 種類: 読み取れない（`PARSE`）
- 原因: 渡したレコードのバイト数が、項目の定義から決まる長さと違います。
- 直し方: 定義の位置・長さと、データのバイト数（全角は 2）を合わせてください。
- 起きる関数: `fixed.record.split`（固定長の 1 行を項目に分ける。見る引数: 1 行）・`fixed.record.split_hex`（固定長の 1 行（CP932 のバイト列）を項目に分ける。見る引数: 1 行）

### HK-FIXED-0017 値が項目の種類に合いません

- 種類: 不正な値（`INVALID`）
- 原因: 半角の項目（X）に全角などが、全角の項目（M）に半角が入っています。
- 直し方: 項目の種類に合う文字（X は半角、M は全角）にしてください。
- 起きる関数: `fixed.record.join`（項目から固定長の 1 行を作る。見る引数: 項目）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る。見る引数: 項目）

### HK-FIXED-0018 数字の項目の値が数字ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 数字の項目（9・S）に、半角数字以外が入っています（S 以外の負の符号も含む）。
- 直し方: 半角数字だけ（S は先頭に「-」も可）で渡してください。空は空白で埋めます。
- 起きる関数: `fixed.record.join`（項目から固定長の 1 行を作る。見る引数: 項目）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る。見る引数: 項目）

### HK-FIXED-0019 項目の名前が定義と合いません

- 種類: 不正な値（`INVALID`）
- 原因: 書き出す表に、同じ名前が 2 回ある・定義に無い名前がある・定義にある名前が足りないのいずれかです（場所はその名前）。
- 直し方: 表の名前を、項目の定義（名前が「_」で始まるものを除く）と過不足なく合わせてください。
- 起きる関数: `fixed.record.join`（項目から固定長の 1 行を作る。見る引数: 項目）・`fixed.record.join_hex`（項目から固定長の 1 行（CP932 のバイト列）を作る。見る引数: 項目）

## CSV・TSV

### HK-CSV-0001 引用符が閉じていません

- 種類: 読み取れない（`PARSE`）
- 原因: 「"」で始まった項目に、終わりの「"」がありません。
- 直し方: 項目の中の「"」は「""」と 2 つ重ねて書いてください。
- 起きる関数: `csv.line.parse_record`（CSV の 1 件を読む。見る引数: 1 件）・`csv.sheet.check_columns`（列の数がそろっているか検査する）・`csv.sheet.column_counts`（各件の列の数を調べる）・`csv.sheet.get_cell`（セルの値を取り出す）・`csv.sheet.parse`（CSV の全体を読む）・`csv.sheet.record_count`（件数を数える）

### HK-CSV-0002 閉じ引用符のあとに余計な文字があります

- 種類: 読み取れない（`PARSE`）
- 原因: 「"」で囲んだ項目の終わりのあとに、区切りでも改行でもない文字が続いています。
- 直し方: 囲んだ項目の直後は区切りか改行にしてください。項目の中の「"」は「""」と 2 つ重ねて書いてください。
- 起きる関数: `csv.line.parse_record`（CSV の 1 件を読む）・`csv.sheet.check_columns`（列の数がそろっているか検査する）・`csv.sheet.column_counts`（各件の列の数を調べる）・`csv.sheet.get_cell`（セルの値を取り出す）・`csv.sheet.parse`（CSV の全体を読む）・`csv.sheet.record_count`（件数を数える。見る引数: CSV の文字列）

### HK-CSV-0003 行が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 読み取った件数が 1,000,000 件を超えました。
- 直し方: 1,000,000 件以下に分けて渡してください。
- 起きる関数: `csv.sheet.parse`（CSV の全体を読む）・`csv.sheet.record_count`（件数を数える）

### HK-CSV-0004 1 件ではありません

- 種類: 読み取れない（`PARSE`）
- 原因: 1 件として読む文字列に、0 件か 2 件以上の行が入っています。
- 直し方: 改行（引用符の外）を含まない 1 件だけを渡してください。複数行は表全体の読み取りを使ってください。
- 起きる関数: `csv.line.parse_record`（CSV の 1 件を読む。見る引数: 1 件）

### HK-CSV-0005 1 行ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 1 件に書き出す表の行の数が 1 ではありません。
- 直し方: 行が 1 つだけの表を渡してください。複数行は表全体の書き出しを使ってください。
- 起きる関数: `csv.line.format_record`（CSV の 1 件を書く。見る引数: 項目）

### HK-CSV-0006 flags が 0〜3 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 書き出しの flags に 0〜3 以外を渡しています。
- 直し方: 1（先頭に BOM）と 2（最後の行にも改行）を足した 0〜3 で指定してください。
- 起きる関数: `csv.sheet.format`（CSV の全体を書く。見る引数: オプション）

### HK-CSV-0007 項目の数が負です

- 種類: 不正な値（`INVALID`）
- 原因: 期待する項目の数に負の数を渡しています。
- 直し方: 0（1 行目に合わせる）か 1 以上の数を渡してください。
- 起きる関数: `csv.sheet.check_columns`（列の数がそろっているか検査する。見る引数: 期待する列の数）

### HK-CSV-0008 行・列が 1 より小さいです

- 種類: 不正な値（`INVALID`）
- 原因: 取り出す項目の行か列に 0 か負の数を渡しています。
- 直し方: 行・列は 1 から数えて指定してください。
- 起きる関数: `csv.sheet.get_cell`（セルの値を取り出す。見る引数: 行、列）

### HK-CSV-0009 列が XFD（16384 列目）を超えています

- 種類: 範囲外（`RANGE`）
- 原因: Excel の最終列 XFD（16384 列目）より右の列です。
- 直し方: XFD（16384）以内の列で指定してください。
- 起きる関数: `csv.cell.column_to_number`（Excel の列名を番号にする。見る引数: 列名）・`csv.cell.format_ref`（列・行からセル番地を作る。見る引数: 列）・`csv.cell.number_to_column`（番号を Excel の列名にする。見る引数: 列の番号）・`csv.cell.parse_range`（セル範囲を読む。見る引数: セル範囲）・`csv.cell.parse_ref`（セル番地を列・行にする。見る引数: セル番地）

### HK-CSV-0010 列名の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 列名に英字以外が含まれているか、セル番地の列の英字がありません。
- 直し方: 列名は半角の英字（A〜XFD）だけで書いてください。
- 起きる関数: `csv.cell.column_to_number`（Excel の列名を番号にする。見る引数: 列名）・`csv.cell.parse_range`（セル範囲を読む。見る引数: セル範囲）・`csv.cell.parse_ref`（セル番地を列・行にする。見る引数: セル番地）

### HK-CSV-0011 列番号が 1 より小さいです

- 種類: 不正な値（`INVALID`）
- 原因: 列番号に 0 か負の数を渡しています。
- 直し方: 列番号は 1（A 列）から数えて指定してください。
- 起きる関数: `csv.cell.format_ref`（列・行からセル番地を作る。見る引数: 列）・`csv.cell.number_to_column`（番号を Excel の列名にする。見る引数: 列の番号）

### HK-CSV-0012 行番号が不正です

- 種類: 不正な値（`INVALID`）
- 原因: セル番地の行番号が空・数字以外・0 始まり、または 1 より小さい数です。
- 直し方: 行番号は半角数字で 1 以上を指定してください（先頭に 0 を付けない）。
- 起きる関数: `csv.cell.format_ref`（列・行からセル番地を作る。見る引数: 行）・`csv.cell.parse_range`（セル範囲を読む。見る引数: セル範囲）・`csv.cell.parse_ref`（セル番地を列・行にする。見る引数: セル番地）

### HK-CSV-0013 行が 1048576 を超えています

- 種類: 範囲外（`RANGE`）
- 原因: Excel の最終行 1048576 より下の行です。
- 直し方: 1048576 以内の行で指定してください。
- 起きる関数: `csv.cell.format_ref`（列・行からセル番地を作る。見る引数: 行）・`csv.cell.parse_range`（セル範囲を読む。見る引数: セル範囲）・`csv.cell.parse_ref`（セル番地を列・行にする。見る引数: セル番地）

### HK-CSV-0014 範囲の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 範囲の「:」が 2 つ以上あります。
- 直し方: 「A1:C3」のように「:」は 1 つだけで書いてください。
- 起きる関数: `csv.cell.parse_range`（セル範囲を読む。見る引数: セル範囲）

## 数の書き方

### HK-NTEXT-0001 文字列が長すぎます

- 種類: 読み取れない（`PARSE`）
- 原因: 読み取る文字列が上限を超えています（数字のゆれは 100 文字、漢数字は 60 文字まで）。
- 直し方: 上限以内に短くしてください。
- 起きる関数: `numtext.kanji.parse`（漢数字・大字を数にする。見る引数: 文字列）・`numtext.parse.amount`（数字のゆれを読んで金額（円）にする。見る引数: 文字列）

### HK-NTEXT-0002 「¥」と「円」が両方あります

- 種類: 読み取れない（`PARSE`）
- 原因: 金額に、先頭の「¥」と末尾の「円」が両方付いています。
- 直し方: どちらか一方にしてください。
- 起きる関数: `numtext.parse.amount`（数字のゆれを読んで金額（円）にする）・`numtext.parse.fixed`（数字のゆれを読んで固定小数（整数）にする）

### HK-NTEXT-0003 符号が 2 つ以上あります

- 種類: 読み取れない（`PARSE`）
- 原因: 「-」「▲」「△」「(…)」などの負の印や「+」が、2 つ以上重なっています。
- 直し方: 符号は 1 つだけにしてください。
- 起きる関数: `numtext.parse.amount`（数字のゆれを読んで金額（円）にする）

### HK-NTEXT-0004 数字として読めません

- 種類: 読み取れない（`PARSE`）
- 原因: 数字がない、または数字の並びに読めない文字・書き方（桁区切りの崩れなど）があります。
- 直し方: 「1,234.5」「3億5千万」「一万二千」のような、数字・桁区切り・単位だけの書き方にしてください。
- 起きる関数: `numtext.kanji.parse`（漢数字・大字を数にする。見る引数: 文字列）・`numtext.parse.amount`（数字のゆれを読んで金額（円）にする。見る引数: 文字列）・`numtext.parse.fixed`（数字のゆれを読んで固定小数（整数）にする。見る引数: 文字列）

### HK-NTEXT-0005 単位の順序が不正です

- 種類: 読み取れない（`PARSE`）
- 原因: 「千・百・十」や「兆・億・万」の単位が、大きい順に並んでいないか、同じ単位が 2 回あります。
- 直し方: 「三億五千万」のように、大きい単位から順に 1 回ずつ書いてください。
- 起きる関数: `numtext.kanji.parse`（漢数字・大字を数にする。見る引数: 文字列）・`numtext.parse.amount`（数字のゆれを読んで金額（円）にする）

### HK-NTEXT-0006 桁数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 数字の並びが、整数部 18 桁・小数部（金額は 6 桁、固定小数は 18 桁）を超えています。漢数字の位取りの書き方は 16 桁までです。
- 直し方: 桁数を減らしてください。
- 起きる関数: `numtext.kanji.parse`（漢数字・大字を数にする。見る引数: 文字列）・`numtext.parse.amount`（数字のゆれを読んで金額（円）にする。見る引数: 文字列）・`numtext.parse.fixed`（数字のゆれを読んで固定小数（整数）にする。見る引数: 文字列）

### HK-NTEXT-0007 値が扱える範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 値または計算結果が、金額は 10^15 未満、固定小数は 10^18 未満、漢数字・万億の書き出しは 0 以上（書き出しは絶対値）1 京（10^16）未満の範囲の外です。
- 直し方: 範囲内の値にしてください。
- 起きる関数: `numtext.fixed.rescale`（固定小数の桁数を変える。見る引数: 整数）・`numtext.format.from_unit`（千円・百万円などの単位から円にする。見る引数: 整数）・`numtext.format.man_oku`（3億5,000万 の形にする。見る引数: 金額）・`numtext.format.to_unit`（千円・百万円などの単位にする。見る引数: 金額）・`numtext.kanji.to_positional`（数を位取りの漢数字（二〇二六）にする。見る引数: 数）・`numtext.parse.amount`（数字のゆれを読んで金額（円）にする）・`numtext.parse.fixed`（数字のゆれを読んで固定小数（整数）にする）

### HK-NTEXT-0008 小数点以下の桁数が 0〜18 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 固定小数の小数点以下の桁数に、0〜18 の外の数を渡しています。
- 直し方: 0〜18 で指定してください。
- 起きる関数: `numtext.fixed.rescale`（固定小数の桁数を変える。見る引数: 今の小数点以下の桁数、変える桁数）・`numtext.format.fixed`（固定小数を小数の文字列にする。見る引数: 小数点以下の桁数）

## 按分・単価

### HK-ALLOC-0001 数量の小数点以下が 3 桁を超えています

- 種類: 不正な値（`INVALID`）
- 原因: 在庫の受払の数量に、小数点以下 4 桁以上を書いています。
- 直し方: 数量は小数点以下 3 桁までにしてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移）

### HK-ALLOC-0002 負の値は使えません

- 種類: 不正な値（`INVALID`）
- 原因: 単価・数量・金額・掛け率・原価・値引きの対象の金額など、0 以上の値を渡す所に、負の数を渡しています。
- 直し方: 0 以上の値にしてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移。見る引数: 受払の表）・`allocate.average.weighted`（加重平均の単価。見る引数: 単価、数量）・`allocate.price.apply_rate`（掛け率をかける。見る引数: 掛け率）・`allocate.price.discount`（値引き後の金額を求める。見る引数: 金額、率）・`allocate.price.price_from_cost`（原価から売価を求める。見る引数: 原価）

### HK-ALLOC-0003 数量が 0 以下です

- 種類: 不正な値（`INVALID`）
- 原因: 在庫の受払の行の数量が 0 か負です。
- 直し方: 数量は 0 より大きい値にしてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移）・`allocate.average.total`（総平均法の単価と期末在庫）

### HK-ALLOC-0004 金額が 0 以上の整数ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 在庫の受入の金額に、小数点のある数か負の数を書いています。
- 直し方: 金額は 0 以上の整数（円）にしてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移。見る引数: 受払の表）

### HK-ALLOC-0005 表が空です

- 種類: 不正な値（`INVALID`）
- 原因: 在庫の受払の表に行が 1 行もありません。
- 直し方: 1 行以上の受払を渡してください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移。見る引数: 受払の表）・`allocate.average.total`（総平均法の単価と期末在庫。見る引数: 受入の表）

### HK-ALLOC-0006 受払の行の形が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 在庫の受払の行が、受入「I|数量|金額」・払出「O|数量」のどちらの形でもありません（総平均法に払出の行は書けません）。
- 直し方: 行の形を確かめてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移。見る引数: 受払の表）・`allocate.average.total`（総平均法の単価と期末在庫。見る引数: 受入の表）

### HK-ALLOC-0007 加重平均の件数・桁数が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 単価と数量の件数が 0 か食い違っています。または、結果の小数点以下の桁数が 0〜6 の外です。
- 直し方: 単価と数量を同じ件数（1 件以上）にし、桁数を 0〜6 にしてください。
- 起きる関数: `allocate.average.weighted`（加重平均の単価。見る引数: 単価、数量、結果の小数点以下の桁数）

### HK-ALLOC-0008 数量の合計が 0 です

- 種類: 不正な値（`INVALID`）
- 原因: 加重平均の数量の合計が 0 のため、割れません。
- 直し方: 0 より大きい数量を 1 件以上入れてください。
- 起きる関数: `allocate.average.weighted`（加重平均の単価）

### HK-ALLOC-0009 平均単価の桁数が 0〜6 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 平均単価の小数点以下の桁数が、0 より小さいか 6 より大きいです。
- 直し方: 桁数は 0〜6 にしてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移。見る引数: 平均単価の小数点以下の桁数）・`allocate.average.total`（総平均法の単価と期末在庫。見る引数: 平均単価の小数点以下の桁数）

### HK-ALLOC-0010 払出が在庫より多いです

- 種類: 不正な値（`INVALID`）
- 原因: 払い出す数量が、そのときの在庫の数量より多いです。
- 直し方: 払出の数量か、受払の順序を確かめてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移）・`allocate.average.total`（総平均法の単価と期末在庫。見る引数: 払出数量）

### HK-ALLOC-0011 払出数量が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 総平均法の払出数量が負、または小数点以下 4 桁以上です。
- 直し方: 払出数量は 0 以上・小数点以下 3 桁までにしてください。
- 起きる関数: `allocate.average.total`（総平均法の単価と期末在庫。見る引数: 払出数量）

### HK-ALLOC-0012 値引きの率が 100 を超えています

- 種類: 不正な値（`INVALID`）
- 原因: 値引きを率で指定したとき、100（%）を超える値を渡しています。
- 直し方: 率は 0〜100 にしてください。
- 起きる関数: `allocate.price.discount`（値引き後の金額を求める）

### HK-ALLOC-0013 値引きの額が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 値引きを額で指定したとき、小数点のある値か、金額より大きい値を渡しています。
- 直し方: 値引きの額は 0 以上・金額以下の整数（円）にしてください。
- 起きる関数: `allocate.price.discount`（値引き後の金額を求める。見る引数: 金額、率）

### HK-ALLOC-0014 利益率（または桁数）が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 利益率が 100（%）以上です。または、結果の小数点以下の桁数が 0〜9 の外です。
- 直し方: 利益率は 100 未満にし、桁数は 0〜9 にしてください。
- 起きる関数: `allocate.price.margin_to_markup`（利益率から値入率にする。見る引数: 結果の小数点以下の桁数）・`allocate.price.price_from_cost`（原価から売価を求める）

### HK-ALLOC-0015 値入率（または桁数）が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 値入率が −100（%）以下です。または、結果の小数点以下の桁数が 0〜9 の外です。
- 直し方: 値入率は −100 より大きくし、桁数は 0〜9 にしてください。
- 起きる関数: `allocate.price.markup_to_margin`（値入率から利益率にする。見る引数: 結果の小数点以下の桁数）・`allocate.price.price_from_cost`（原価から売価を求める）

### HK-ALLOC-0016 重みが正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 按分の重みが空、負の値を含む、または合計が 0 です。
- 直し方: 重みは 0 以上で、合計が 1 以上になるようにしてください。
- 起きる関数: `allocate.split.by_ratio`（比率で按分する。見る引数: 重み）

### HK-ALLOC-0017 人数が 1 より小さいです

- 種類: 不正な値（`INVALID`）
- 原因: 均等割りの人数に 0 か負の数を渡しています。
- 直し方: 人数は 1 以上にしてください。
- 起きる関数: `allocate.split.equal`（均等に割る。見る引数: 人数）

### HK-ALLOC-0018 明細・値引きが正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 明細が空、負の金額を含む、値引きが負、または値引きが明細の合計より大きいです。
- 直し方: 明細は 0 以上で 1 件以上、値引きは 0 以上・明細の合計以下にしてください。
- 起きる関数: `allocate.split.discount`（明細ごとの値引きの配分。見る引数: 明細の金額、値引きの合計）

### HK-ALLOC-0019 明細・税率が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 税抜の明細が空、負の金額を含む、または税率が 0〜100 の外です。
- 直し方: 明細は 0 以上で 1 件以上、税率は 0〜100 にしてください。
- 起きる関数: `allocate.split.tax_to_lines`（消費税を明細に戻す。見る引数: 明細の税抜金額、税率）

### HK-ALLOC-0020 金額が扱える範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 金額か計算結果の絶対値が 1,000 兆円以上です。
- 直し方: 金額を 1,000 兆円未満にしてください。
- 起きる関数: `allocate.price.apply_rate`（掛け率をかける。見る引数: 金額）・`allocate.price.discount`（値引き後の金額を求める。見る引数: 金額）・`allocate.price.line_total`（単価×数量を金額にする）・`allocate.price.price_from_cost`（原価から売価を求める。見る引数: 原価）・`allocate.split.by_ratio`（比率で按分する。見る引数: 合計）・`allocate.split.equal`（均等に割る。見る引数: 合計）・`allocate.split.tax_to_lines`（消費税を明細に戻す）

### HK-ALLOC-0021 結果が扱える範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 小数で求めた結果が、扱える大きさ（小数点を除いて 10^18 未満）を超えました。
- 直し方: 単価・数量・率の大きさと桁数を確かめてください。
- 起きる関数: `allocate.price.margin_to_markup`（利益率から値入率にする）

### HK-ALLOC-0022 在庫の数量・金額が扱える範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 在庫の数量か金額が 10^15 以上、または平均単価が 10^18 以上になりました。
- 直し方: 受入の数量・金額を確かめてください。
- 起きる関数: `allocate.average.moving`（移動平均法の在庫の推移）・`allocate.average.total`（総平均法の単価と期末在庫）

### HK-ALLOC-0023 合計が扱える範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 重みの合計か、明細の合計が 1,000 兆円（10^15）以上です。
- 直し方: 重み・明細の金額を小さくしてください。
- 起きる関数: `allocate.split.by_ratio`（比率で按分する）・`allocate.split.discount`（明細ごとの値引きの配分）

### HK-ALLOC-0024 調整した値が負になります

- 種類: 範囲外（`RANGE`）
- 原因: 四捨五入して最後で調整する方式で、最後の配分が負になりました。
- 直し方: 端数処理の方式を変えるか、重みを確かめてください。
- 起きる関数: `allocate.split.by_ratio`（比率で按分する）・`allocate.split.tax_to_lines`（消費税を明細に戻す）

### HK-ALLOC-0025 人数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 均等割りの人数が 1000 を超えています。
- 直し方: 人数は 1000 以下にしてください。
- 起きる関数: `allocate.split.equal`（均等に割る。見る引数: 人数）

## 10 進の形式（パック・ゾーン）

### HK-DEC-0001 桁数が 1〜18 の外です

- 種類: 不正な値（`INVALID`）
- 原因: PICTURE の桁数（9 の数）に、1〜18 の外の数を渡しています。
- 直し方: 1〜18 で指定してください。
- 起きる関数: `decimal_format.binary.decode`（バイナリ（COMP）を読む。見る引数: 桁数）・`decimal_format.binary.encode`（バイナリ（COMP）にする。見る引数: 桁数）・`decimal_format.binary.size`（バイナリ（COMP）のバイト数。見る引数: 桁数）・`decimal_format.packed.encode`（パック 10 進（COMP-3）にする。見る引数: 桁数）・`decimal_format.zoned.encode`（ゾーン 10 進にする。見る引数: 桁数）

### HK-DEC-0002 値が桁数に入りません

- 種類: 範囲外（`RANGE`）
- 原因: 書き込む値が、指定した桁数（符号なしでは負の数も）に入りません。
- 直し方: 桁数を増やすか、値を小さくするか、あふれたら上位を切り捨てる扱いを選んでください。
- 起きる関数: `decimal_format.binary.encode`（バイナリ（COMP）にする。見る引数: 値）・`decimal_format.packed.encode`（パック 10 進（COMP-3）にする。見る引数: 値）・`decimal_format.zoned.encode`（ゾーン 10 進にする。見る引数: 値）

### HK-DEC-0003 データが空です

- 種類: 読み取れない（`PARSE`）
- 原因: 読むバイト列が空です。
- 直し方: 1 バイト以上のデータを渡してください。
- 起きる関数: `decimal_format.packed.decode`（パック 10 進を読む。見る引数: 16 進）・`decimal_format.zoned.decode`（ゾーン 10 進を読む。見る引数: 16 進）

### HK-DEC-0004 桁の部分が読めません

- 種類: 読み取れない（`PARSE`）
- 原因: 桁に 0〜9 以外の値がある、またはゾーン 10 進の桁のバイトが規則（ゾーンが F、ASCII の数字など）と合いません。
- 直し方: データの形式（パック・ゾーン、符号の流儀）の指定が合っているか、データが途中で切れていないか確かめてください。
- 起きる関数: `decimal_format.packed.decode`（パック 10 進を読む。見る引数: 16 進）・`decimal_format.zoned.decode`（ゾーン 10 進を読む。見る引数: 16 進）

### HK-DEC-0005 符号が読めません

- 種類: 読み取れない（`PARSE`）
- 原因: 符号の半バイト・ゾーン・文字が、選んだ符号の流儀で使えない値です。
- 直し方: 符号の流儀（IBM・IBM 拡張・GnuCOBOL・ASCII）の指定が合っているか、符号なしの指定が合っているか確かめてください。
- 起きる関数: `decimal_format.packed.decode`（パック 10 進を読む。見る引数: 16 進）・`decimal_format.zoned.decode`（ゾーン 10 進を読む。見る引数: 16 進）

### HK-DEC-0006 バイト数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 読むバイト列が、パック 10 進は 16 バイト、ゾーン 10 進は 31 バイトを超えています。
- 直し方: 上限以内のバイト列にしてください。
- 起きる関数: `decimal_format.packed.decode`（パック 10 進を読む）・`decimal_format.zoned.decode`（ゾーン 10 進を読む）

### HK-DEC-0007 18 桁を超えます

- 種類: 範囲外（`RANGE`）
- 原因: 読んだ値が 18 桁を超えています。
- 直し方: 18 桁以内の値のデータにしてください。
- 起きる関数: `decimal_format.packed.decode`（パック 10 進を読む）・`decimal_format.zoned.decode`（ゾーン 10 進を読む）

### HK-DEC-0008 バイト数が桁数と合いません

- 種類: 読み取れない（`PARSE`）
- 原因: バイナリのデータの長さが、桁数と表の選び方から決まるバイト数と違います。
- 直し方: 桁数・2-4-8 か 1-2-4-8 かの指定と、データの長さを合わせてください。
- 起きる関数: `decimal_format.binary.decode`（バイナリ（COMP）を読む。見る引数: 16 進）

### HK-DEC-0009 値が PICTURE の桁数に収まりません

- 種類: 範囲外（`RANGE`）
- 原因: 読んだバイナリの値が、桁数（9 の数）で表せる範囲の外です。
- 直し方: 桁数を合わせるか、桁の検査をしない指定にしてください。
- 起きる関数: `decimal_format.binary.decode`（バイナリ（COMP）を読む）

## データ移行の変換

### HK-MIG-0001 列番号の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 列番号の並びが「1,3,5」のような 1〜1000 の数（4 桁まで・先頭に 0 を付けない）のカンマ区切りになっていない、同じ列番号が重なっている、または個数が上限を超えています。
- 直し方: 列番号を 1〜1000 の数字で、重複なしに、上限の個数以内で書いてください。
- 起きる関数: `delta.diff.added`（追加された行。見る引数: 指定）・`delta.diff.changed_columns`（列ごとの変更の件数。見る引数: 指定）・`delta.diff.changed_rows`（変更された行（後の姿）。見る引数: 指定）・`delta.diff.deleted`（削除された行。見る引数: 指定）・`delta.diff.diff`（前後の表の差分（追加・変更の列・削除）。見る引数: 指定）・`delta.diff.is_same`（前後で差分が無いか。見る引数: 指定）・`delta.diff.summary`（追加・変更・削除・変更なしの件数。見る引数: 指定）・`reconcile_totals.total.block_hashes`（行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）。見る引数: オプション）・`reconcile_totals.total.control_totals`（コントロールトータル（件数・合計・ハッシュ）を出す）・`reconcile_totals.total.row_hash`（1 行のハッシュ）・`reconcile_totals.total.table_hash`（表のハッシュ（行の順によらない））・`reconcile_totals.total.table_hash_ordered`（表のハッシュ（行の順を含む）。見る引数: オプション）・`reconcile_totals.total.unmatched_rows`（移行の前後で、相手のない行を特定する）

### HK-MIG-0002 表の行が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 表の行数が 2,000,000 を超えています。
- 直し方: 表を分けて渡してください。
- 起きる関数: `migrate.convert.apply_column`（表の 1 列だけを変換する）

### HK-MIG-0003 列番号が 1 未満です

- 種類: 不正な値（`INVALID`）
- 原因: 列番号に 0 以下を指定しています。
- 直し方: 列番号は 1 以上にしてください。
- 起きる関数: `codemap.map.apply_column`（表の 1 列のコードを変える。見る引数: 列）・`migrate.convert.apply_column`（表の 1 列だけを変換する。見る引数: 列）・`reconcile_totals.total.column_hash`（列のハッシュ（行の順によらない）。見る引数: 列）・`reconcile_totals.total.column_hash_ordered`（列のハッシュ（行の順を含む）。見る引数: 列）・`reconcile_totals.total.column_sum`（列の合計（小数も正確に）。見る引数: 列）・`reconcile_totals.total.group_totals`（キーごとの件数と合計。見る引数: キーの列、金額の列）

### HK-MIG-0004 列番号が大きすぎます

- 種類: 範囲外（`RANGE`）
- 原因: 列番号が 1000 を超えています。
- 直し方: 列番号は 1000 以下にしてください。
- 起きる関数: `codemap.map.apply_column`（表の 1 列のコードを変える。見る引数: 列）・`migrate.convert.apply_column`（表の 1 列だけを変換する。見る引数: 列）・`reconcile_totals.total.column_hash`（列のハッシュ（行の順によらない）。見る引数: 列）・`reconcile_totals.total.column_hash_ordered`（列のハッシュ（行の順を含む）。見る引数: 列）・`reconcile_totals.total.column_sum`（列の合計（小数も正確に）。見る引数: 列）・`reconcile_totals.total.group_totals`（キーごとの件数と合計。見る引数: キーの列、金額の列）

### HK-MIG-0005 数として読めません

- 種類: 読み取れない（`PARSE`）
- 原因: 数のゆれ（1,234・△5・(5)・¥1,234円・全角など）として読み取れません。負の印が 2 つ以上ある、3 桁区切りが正しくない、数字以外の文字が混じっているなどです。
- 直し方: 数として読める書き方にしてください。
- 起きる関数: `migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける。見る引数: 値）・`migrate.value.fit_decimal`（DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）。見る引数: 数）・`migrate.value.fit_int`（整数の型（8・16・32・64 ビット）に収まるか確かめる。見る引数: 数）・`migrate.value.parse_number`（数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。見る引数: 値）・`migrate.value.set_scale`（小数点以下の桁数をそろえる（端数処理を選ぶ）。見る引数: 数）・`validate.rule.check_value`（値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）。見る引数: 引数の一覧）・`validate.value.compare_decimal`（2 つの数を比べる（-1・0・1）。見る引数: 数 1、数 2）

### HK-MIG-0006 整数にできません

- 種類: 不正な値（`INVALID`）
- 原因: 整数として読む指定なのに、小数点以下に 0 以外の数字があります。
- 直し方: 整数だけを渡すか、小数を受ける指定にしてください。
- 起きる関数: `migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける。見る引数: 値）・`migrate.value.fit_int`（整数の型（8・16・32・64 ビット）に収まるか確かめる。見る引数: 数）・`migrate.value.parse_number`（数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする）

### HK-MIG-0007 数の桁が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 数の桁数の合計が 38 桁を超えています。
- 直し方: 桁数を 38 桁以内にしてください。
- 起きる関数: `migrate.value.parse_number`（数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。見る引数: 値）・`migrate.value.set_scale`（小数点以下の桁数をそろえる（端数処理を選ぶ）。見る引数: 数）・`reconcile_totals.total.column_sum`（列の合計（小数も正確に）。見る引数: 表）

### HK-MIG-0008 真偽として読めません

- 種類: 不正な値（`INVALID`）
- 原因: 真偽のゆれ（1・Y・有・○・はい／0・N・無・×・いいえ など）にない語です。
- 直し方: 決められた語に直すか、先にコード変換表で 1 と 0 に直してください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する）・`migrate.convert.apply_column`（表の 1 列だけを変換する。見る引数: オプション）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）・`migrate.value.parse_bool`（真偽のゆれ（1・Y・有・○ など）を真偽にする。見る引数: 値）

### HK-MIG-0009 CP932 で表せない文字があります

- 種類: 不正な値（`INVALID`）
- 原因: CP932 のバイト数を数える指定なのに、CP932 で表せない文字が含まれています。
- 直し方: CP932 で表せる文字に直してください。
- 起きる関数: `migrate.value.fit_text`（文字列を上限の長さに切る／誤りにする）・`migrate.value.length`（文字列の長さを数える（文字数・CP932 のバイト数・UTF-8 のバイト数）。見る引数: 文字列）

### HK-MIG-0010 文字列に不正な文字が含まれています

- 種類: 不正な値（`INVALID`）
- 原因: 文字列に、単独のサロゲート（UTF-8 に直せない文字）が含まれています。
- 直し方: 元の文字列の文字化けを直してください。
- 起きる所: 文字列に単独のサロゲートが含まれるとき
- この番号が出ない言語: Go・Rust・C・WebAssembly・Swift

### HK-MIG-0011 小数点以下の桁数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 合計する数の小数点以下の桁数が 9 を超えています。
- 直し方: 小数点以下を 9 桁以内にそろえてください。
- 起きる関数: `reconcile_totals.total.column_sum`（列の合計（小数も正確に））・`reconcile_totals.total.group_totals`（キーごとの件数と合計）・`validate.table.check_sum`（合計が明細の和と合うか調べる）

### HK-MIG-0012 合計が範囲の外です

- 種類: 範囲外（`RANGE`）
- 原因: 合計の値が 64 ビットの符号つき整数（±9,223,372,036,854,775,807）に入りません。
- 直し方: 対象を分けて合計してください。
- 起きる関数: `reconcile_totals.total.column_sum`（列の合計（小数も正確に））・`reconcile_totals.total.control_totals`（コントロールトータル（件数・合計・ハッシュ）を出す）・`reconcile_totals.total.group_totals`（キーごとの件数と合計）

### HK-MIG-0013 引数の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 長さ・位置・幅・区切り文字・詰める文字・桁数などの指定が、使える形（0 以上や 1 以上の整数、空でない区切り、1 文字の詰め文字など）になっていません。
- 直し方: 関数の説明で、その引数に使える値を確かめてください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する）・`migrate.convert.check_defs`（変換の定義の誤りを調べる。見る引数: 元の列の数）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）・`migrate.value.fit_decimal`（DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）。見る引数: 全体の桁数、小数点以下の桁数）・`migrate.value.fit_text`（文字列を上限の長さに切る／誤りにする。見る引数: 上限）・`migrate.value.pad`（決まった幅まで詰める（ゼロ埋めなど）。見る引数: 幅、詰める 1 文字、詰める側）・`migrate.value.set_scale`（小数点以下の桁数をそろえる（端数処理を選ぶ）。見る引数: 小数点以下の桁数）・`migrate.value.split_part`（区切り文字で分けて n 番目を取る。見る引数: 区切り、何番目か）・`migrate.value.substr`（文字列を切り出す（1 始まり・文字単位）。見る引数: 開始位置、長さ）

### HK-MIG-0014 指定の値が大きすぎます

- 種類: 範囲外（`RANGE`）
- 原因: 長さ・幅・位置・番目の指定が 1,000,000 を超えています。
- 直し方: 1,000,000 以下にしてください。
- 起きる関数: `migrate.value.fit_text`（文字列を上限の長さに切る／誤りにする。見る引数: 上限）・`migrate.value.pad`（決まった幅まで詰める（ゼロ埋めなど）。見る引数: 幅）・`migrate.value.split_part`（区切り文字で分けて n 番目を取る。見る引数: 何番目か）・`migrate.value.substr`（文字列を切り出す（1 始まり・文字単位）。見る引数: 開始位置、長さ）

### HK-MIG-0015 DECIMAL に収まりません

- 種類: 範囲外（`RANGE`）
- 原因: 丸めた後の整数部の桁数が、全体の桁数から小数点以下の桁数を引いた数を超えます。
- 直し方: 全体の桁数を増やすか、値を直してください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）・`migrate.value.fit_decimal`（DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り））

### HK-MIG-0016 整数の型に収まりません

- 種類: 範囲外（`RANGE`）
- 原因: 値が、指定したビット数（8・16・32・64、符号の有無）の整数の範囲に入りません。
- 直し方: 大きいビット数の型にするか、値を直してください。
- 起きる関数: `migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）・`migrate.value.fit_int`（整数の型（8・16・32・64 ビット）に収まるか確かめる。見る引数: 数）

### HK-MIG-0017 文字列が上限の長さを超えます

- 種類: 範囲外（`RANGE`）
- 原因: 「誤りにする」指定で、文字列が上限の長さ（文字数・CP932 のバイト数・UTF-8 のバイト数）を超えています。
- 直し方: 上限を増やすか、文字列を短くしてください。
- 起きる関数: `migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）・`migrate.value.fit_text`（文字列を上限の長さに切る／誤りにする。見る引数: 文字列）

### HK-MIG-0018 変換の引数が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 変換の種類にない名前、引数の数が多すぎる、整数や候補の指定が使える範囲の外、空にできない引数が空、必要な引数が無い、decimal の小数点以下が全体の桁数より大きい、などです。
- 直し方: 変換の種類ごとの引数の決まり（説明書_データ移行モジュール.md）を確かめてください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する。見る引数: 変換の定義）・`migrate.convert.apply_column`（表の 1 列だけを変換する。見る引数: 変換の種類、引数の一覧）・`migrate.convert.check_defs`（変換の定義の誤りを調べる。見る引数: 変換の定義）・`migrate.convert.errors`（変換で誤りになったセルの一覧（移行の報告書の材料）。見る引数: 変換の定義）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける。見る引数: 変換の種類、引数の一覧）

### HK-MIG-0019 concat は表の変換だけで使えます

- 種類: 不正な値（`INVALID`）
- 原因: 複数の列をつなぐ concat を、1 つの値の変換や 1 列だけの変換で指定しています。
- 直し方: 表の一括変換（定義の表）で使ってください。
- 起きる関数: `migrate.convert.apply_column`（表の 1 列だけを変換する）・`migrate.convert.value`（値を 1 つ、名前で選んだ変換にかける）

### HK-MIG-0020 定義の行が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 変換の定義（または桁あふれを調べる定義）の行が 1000 を超えています。
- 直し方: 定義を分けてください。
- 起きる関数: `migrate.convert.check_defs`（変換の定義の誤りを調べる）・`migrate.convert.find_overflow`（桁あふれ・文字数あふれのセルを探す）

### HK-MIG-0021 定義の表が空です

- 種類: 不正な値（`INVALID`）
- 原因: 変換の定義の表に、行が 1 つもありません。
- 直し方: 1 行以上の定義を渡してください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する。見る引数: 変換の定義）・`migrate.convert.check_defs`（変換の定義の誤りを調べる。見る引数: 変換の定義）・`migrate.convert.errors`（変換で誤りになったセルの一覧（移行の報告書の材料）。見る引数: 変換の定義）

### HK-MIG-0022 定義の行の形が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 定義の行に、新しい列の名前・元の列・種類が揃っていない、種類が一覧にない、const の元の列が 0 でない（0 は const だけ）、元の列を「+」でつなぐのが concat 以外、などの誤りがあります。
- 直し方: 「新しい列の名前|元の列|種類|引数…」の形で、種類の決まりに合わせて書いてください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する。見る引数: 変換の定義）・`migrate.convert.check_defs`（変換の定義の誤りを調べる。見る引数: 変換の定義）・`migrate.convert.errors`（変換で誤りになったセルの一覧（移行の報告書の材料）。見る引数: 変換の定義）

### HK-MIG-0023 定義の元の列が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 元の列が 1〜1000 の数でない、先頭に 0 がある、表の列数を超えている、またはつなぐ列が多すぎます。
- 直し方: 表にある列番号（1 以上）を指定してください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する。見る引数: 変換の定義）・`migrate.convert.check_defs`（変換の定義の誤りを調べる。見る引数: 変換の定義）・`migrate.convert.errors`（変換で誤りになったセルの一覧（移行の報告書の材料）。見る引数: 表、変換の定義）

### HK-MIG-0024 桁あふれの定義の行が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 桁あふれを調べる定義の行が、「列|種類|数値…」の形になっていない、種類が chars・cp932・utf8・decimal・int 以外、数値の個数や範囲が種類に合っていません。
- 直し方: 種類ごとの書き方（説明書_データ移行モジュール.md）に合わせてください。
- 起きる関数: `migrate.convert.find_overflow`（桁あふれ・文字数あふれのセルを探す。見る引数: 上限の表）

### HK-MIG-0025 セルの値が読み取れません

- 種類: 不正な値（`INVALID`）
- 原因: 表の変換で、セルの値が読み取れず（数・日付など）、行と列の場所つきの誤りになりました。
- 直し方: 場所の行・列のセルの書き方を直すか、on_error で誤りの扱いを指定してください。
- 起きる関数: `migrate.convert.apply`（表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する）・`migrate.convert.apply_column`（表の 1 列だけを変換する）・`reconcile_totals.total.column_hash`（列のハッシュ（行の順によらない）。見る引数: 表）・`reconcile_totals.total.column_hash_ordered`（列のハッシュ（行の順を含む）。見る引数: 表）・`reconcile_totals.total.column_sum`（列の合計（小数も正確に）。見る引数: 表、オプション）・`reconcile_totals.total.control_totals`（コントロールトータル（件数・合計・ハッシュ）を出す。見る引数: 表、オプション）・`reconcile_totals.total.group_totals`（キーごとの件数と合計。見る引数: 表）・`reconcile_totals.total.row_hash`（1 行のハッシュ）・`reconcile_totals.total.table_hash`（表のハッシュ（行の順によらない））・`reconcile_totals.total.table_hash_ordered`（表のハッシュ（行の順を含む）。見る引数: 表）・`reconcile_totals.total.unmatched_rows`（移行の前後で、相手のない行を特定する）

## コード変換表

### HK-CMAP-0001 default が指定されていません

- 種類: 不正な値（`INVALID`）
- 原因: 見つからないときの扱いを「決めた値にする」（missing=3）にしているのに、その値（default）がありません。
- 直し方: default=… で、使う値を指定してください。
- 起きる関数: `codemap.map.apply`（旧コードを新コードに変える（見つからないときの扱いを選ぶ））・`codemap.map.apply_all`（コードの一覧をまとめて変える）

### HK-CMAP-0002 変換表の行が 2 列ありません

- 種類: 不正な値（`INVALID`）
- 原因: 変換表の行に、旧コードと新コードの 2 列がそろっていません。場所は、表の名前と行番号です。
- 直し方: 各行を「旧|新」の 2 列にしてください。
- 起きる関数: `codemap.map.apply`（旧コードを新コードに変える（見つからないときの扱いを選ぶ）。見る引数: 変換表）・`codemap.map.apply_all`（コードの一覧をまとめて変える。見る引数: 変換表）・`codemap.map.apply_column`（表の 1 列のコードを変える。見る引数: 変換表）・`codemap.map.check`（変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）。見る引数: 変換表）・`codemap.map.compose`（2 つの変換表をつなぐ（旧→中間→新）。見る引数: 前の表、後の表）・`codemap.map.find_cycles`（変換表の循環を見つける。見る引数: 変換表）・`codemap.map.invert`（新から旧への表にひっくり返す。見る引数: 変換表）・`codemap.map.many_to_one`（多対 1（別の旧コードが同じ新コードになる）を見つける。見る引数: 変換表）・`codemap.map.one_to_many`（1 対多（同じ旧コードに別の新コードがある）を見つける。見る引数: 変換表）・`codemap.map.unmapped`（変換表に無いコード（抜け）を探す。見る引数: 変換表）・`codemap.map.unused`（使われていない旧コードを探す。見る引数: 変換表）

### HK-CMAP-0003 変換表にないコードです

- 種類: 不正な値（`INVALID`）
- 原因: 見つからないときの扱いが「誤りにする」（missing=0）なのに、旧コードが変換表にありません。
- 直し方: 変換表に行を足すか、見つからないときの扱い（missing）を変えてください。
- 起きる関数: `codemap.map.apply`（旧コードを新コードに変える（見つからないときの扱いを選ぶ）。見る引数: 旧コード、変換表、オプション）・`codemap.map.apply_all`（コードの一覧をまとめて変える。見る引数: オプション）・`codemap.map.apply_column`（表の 1 列のコードを変える。見る引数: オプション）

### HK-CMAP-0004 同じコードに別のコードが対応しています

- 種類: 不正な値（`INVALID`）
- 原因: 変換表で、同じ旧コードに別の新コード（つなぐときは同じ中間コードに別の新コード、ひっくり返すときは同じ新コードに別の旧コード）があり、重複の扱い（dup）が「誤りにする」です。
- 直し方: 変換表を直すか、dup で最初・最後を採る指定にしてください。
- 起きる関数: `codemap.map.apply`（旧コードを新コードに変える（見つからないときの扱いを選ぶ））・`codemap.map.apply_all`（コードの一覧をまとめて変える。見る引数: 変換表）・`codemap.map.apply_column`（表の 1 列のコードを変える）・`codemap.map.compose`（2 つの変換表をつなぐ（旧→中間→新））・`codemap.map.invert`（新から旧への表にひっくり返す）

### HK-CMAP-0005 空のコードがあります

- 種類: 不正な値（`INVALID`）
- 原因: ひっくり返す変換表に、旧コードか新コードが空（空白だけを含む）の行があります。
- 直し方: 空のコードの行を消すか、コードを入れてください。
- 起きる関数: `codemap.map.invert`（新から旧への表にひっくり返す。見る引数: 変換表）

### HK-CMAP-0006 つなぐ相手がありません

- 種類: 不正な値（`INVALID`）
- 原因: 変換表をつなぐときに、1 つ目の表の新コードが 2 つ目の表の旧コードになく、「誤りにする」（unmatched=2）の指定です。
- 直し方: 2 つ目の表に行を足すか、unmatched の指定を変えてください。
- 起きる関数: `codemap.map.compose`（2 つの変換表をつなぐ（旧→中間→新）。見る引数: 前の表）

### HK-CMAP-0007 コードの一覧が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: コードの一覧が 1,000,000 個を超えています。
- 直し方: 一覧を分けてください。
- 起きる関数: `codemap.map.apply_all`（コードの一覧をまとめて変える）・`codemap.map.unmapped`（変換表に無いコード（抜け）を探す）・`codemap.map.unused`（使われていない旧コードを探す）

## 移行の照合

### HK-RECON-0001 空のセルがあります

- 種類: 不正な値（`INVALID`）
- 原因: 空のセルを誤りにする指定（blank=1）なのに、合計する列に空のセルがあります。場所は行番号です。
- 直し方: 空のセルを埋めるか、空を読み飛ばす指定（blank=0）にしてください。
- 起きる関数: `reconcile_totals.total.column_sum`（列の合計（小数も正確に））

### HK-RECON-0002 コントロールトータルの指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: cols が「列番号:種類」のカンマ区切りになっていない（列は 1〜1000、種類は sum・hash・ordhash・nonblank・blank・distinct）、個数が多すぎる、または table が hash と ordhash 以外です。
- 直し方: 「cols=2:sum,3:hash;table=hash」のように書いてください。
- 起きる関数: `reconcile_totals.total.control_totals`（コントロールトータル（件数・合計・ハッシュ）を出す。見る引数: 出す項目）

### HK-RECON-0003 行の列数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 1 行のセルの数が 1000 を超えています。
- 直し方: 1 行のセルは 1000 個までにしてください。
- 起きる関数: `reconcile_totals.total.row_hash`（1 行のハッシュ）

### HK-RECON-0004 コントロールトータルの列が数字ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 突き合わせるコントロールトータルの 1 列目（列番号）が、数字ではありません。
- 直し方: 1 列目には、列番号（table のハッシュは 0）を入れてください。
- 起きる関数: `reconcile_totals.total.compare_totals`（移行の前後のコントロールトータルを突き合わせる。見る引数: 前、後）

### HK-RECON-0005 区間の行数が 1 未満です

- 種類: 不正な値（`INVALID`）
- 原因: 区間の行数（size）に 0 以下を指定しています。
- 直し方: size は 1 以上にしてください。
- 起きる関数: `reconcile_totals.total.block_hashes`（行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）。見る引数: 1 区間の行数）

### HK-RECON-0006 区間の行数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 区間の行数（size）が 10,000,000 を超えています。
- 直し方: size は 10,000,000 以下にしてください。
- 起きる関数: `reconcile_totals.total.block_hashes`（行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）。見る引数: 1 区間の行数）

## 差分の抽出

### HK-DELTA-0001 比べる列がキーの列と重なっています

- 種類: 不正な値（`INVALID`）
- 原因: 比べる列（cols）に、キーの列と同じ列番号が入っています。
- 直し方: 比べる列は、キーの列と別の列にしてください。
- 起きる関数: `delta.diff.diff`（前後の表の差分（追加・変更の列・削除））

### HK-DELTA-0002 同じキーの行があります

- 種類: 不正な値（`INVALID`）
- 原因: 前または後の表に、同じキーの行が 2 つ以上あり、重複の扱い（dupkey）が「誤りにする」です。場所は、前（before）か後（after）と、2 つ目以降のうち最初の行番号です。
- 直し方: 重複した行を消すか、dupkey で最初の行・最後の行を採る指定にしてください。
- 起きる関数: `delta.diff.added`（追加された行。見る引数: 前の表、後の表）・`delta.diff.changed_columns`（列ごとの変更の件数。見る引数: 前の表、後の表）・`delta.diff.changed_rows`（変更された行（後の姿）。見る引数: 前の表、後の表）・`delta.diff.deleted`（削除された行。見る引数: 前の表、後の表）・`delta.diff.diff`（前後の表の差分（追加・変更の列・削除）。見る引数: 前の表、後の表）・`delta.diff.is_same`（前後で差分が無いか。見る引数: 前の表、後の表）・`delta.diff.summary`（追加・変更・削除・変更なしの件数。見る引数: 前の表、後の表）

## 入力の検査

### HK-VALID-0001 マスクの指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: マスクが空、または末尾が「\」だけで終わっています。
- 直し方: マスクは 1 文字以上にし、「\」の後ろには文字を付けてください（例 999-9999）。
- 起きる関数: `validate.rule.check_rules`（検査の定義の誤りを調べる。見る引数: 検査の定義）・`validate.rule.check_value`（値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号））・`validate.value.matches_mask`（型（マスク）に合うか調べる（999-9999 など）。見る引数: 型）

### HK-VALID-0002 DECIMAL の桁数の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 全体の桁数が 1〜38 の外、小数点以下の桁数が 0 未満、または全体の桁数より大きくなっています。
- 直し方: 「全体の桁数 1〜38、小数点以下は 0 以上で全体以下」にしてください。
- 起きる関数: `validate.value.is_decimal`（DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる。見る引数: 全体の桁数、小数点以下の桁数）

### HK-VALID-0003 文字の種類の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 使える文字の種類（classes）が 1〜2047 の外です。
- 直し方: 種類の番号（ビット）を足して 1〜2047 にしてください。
- 起きる関数: `validate.value.is_charset`（使える文字の種類だけでできているか調べる。見る引数: 使える文字の種類）

### HK-VALID-0004 検査の種類がありません

- 種類: 不正な値（`INVALID`）
- 原因: 検査の種類の名前が、決められた一覧にありません。
- 直し方: 検査の種類の一覧（validate.rule の説明）から選んでください。
- 起きる関数: `validate.rule.check_rules`（検査の定義の誤りを調べる。見る引数: 検査の定義）・`validate.rule.check_value`（値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）。見る引数: 検査の種類）・`validate.table.check`（表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す。見る引数: 検査の定義）

### HK-VALID-0005 検査の引数が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 検査の引数が、足りない・多すぎる・使える範囲の外・空にできないのに空・日付の形でない、in／notin の候補が 1 つもない、または decimal の小数点以下が全体の桁数より大きい、などです。
- 直し方: 検査の種類ごとの引数の決まり（説明書_入力の検査モジュール.md）を確かめてください。
- 起きる関数: `validate.rule.check_rules`（検査の定義の誤りを調べる。見る引数: 検査の定義）・`validate.rule.check_value`（値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）。見る引数: 引数の一覧）・`validate.table.check`（表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す。見る引数: 検査の定義）

### HK-VALID-0006 規則の行が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 検査の定義、または行の間の検査の定義が、10,000 行を超えています。
- 直し方: 定義を分けてください。
- 起きる関数: `validate.rule.check_rules`（検査の定義の誤りを調べる。見る引数: 検査の定義）・`validate.table.check_rows`（行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など））

### HK-VALID-0007 規則の行の形が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 規則の行が、列番号（1〜1000）・種類・引数の形になっていない、種類が一覧にない、引数の数が種類に合わない、または min・max の基準の数が数として読めない・大きすぎます。場所は「rules:行番号」です。
- 直し方: 「列|種類|引数…」（行の間の検査は「種類|列…」）の形で、種類ごとの決まりに合わせてください。
- 起きる関数: `validate.rule.check_rules`（検査の定義の誤りを調べる。見る引数: 検査の定義）・`validate.table.check`（表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す。見る引数: 検査の定義）・`validate.table.check_rows`（行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）。見る引数: 行の規則）

### HK-VALID-0008 キーの列の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: キーの列が 0 個、21 個以上、または 1〜1000 の数でない・先頭に 0 がある・重複しています。
- 直し方: キーの列は 1〜20 個の、重ならない列番号にしてください。
- 起きる関数: `validate.table.check_ref`（コードが別の表にあるか調べる（参照の検査）。見る引数: 調べる列の一覧、参照先の列の一覧）・`validate.table.find_duplicates`（キーの重複を見つける。見る引数: キーの列の一覧）

### HK-VALID-0009 キーの列の数が合いません

- 種類: 不正な値（`INVALID`）
- 原因: 調べる表のキーの列と、参照先の表のキーの列の数が違います。
- 直し方: 両方の列の数をそろえてください。
- 起きる関数: `validate.table.check_ref`（コードが別の表にあるか調べる（参照の検査））

### HK-VALID-0010 誤りの一覧の番号が数字ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 集計する誤りの一覧の 3 列目（理由の番号）が数字ではありません。
- 直し方: validate.table.check の結果をそのまま渡してください。
- 起きる関数: `validate.table.summary`（誤りの一覧を理由ごとに数える。見る引数: 誤りの一覧）

### HK-VALID-0011 合計の突き合わせの列の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: key・value・tkey・tvalue のどれかが、1〜1000 の数ではありません。場所は、その名前です。
- 直し方: 4 つとも 1〜1000 の列番号にしてください。
- 起きる関数: `validate.table.check_sum`（合計が明細の和と合うか調べる。見る引数: 指定）

## 統計

### HK-STATS-0001 分位の位置が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 分位の位置に、0〜1 の外の値か、小数点以下 5 桁以上の値を渡しています。
- 直し方: 位置は 0〜1 の小数（小数点以下 4 桁まで）にしてください。
- 起きる関数: `stats.basic.quantile`（分位（四分位・パーセンタイル）。見る引数: 位置）

### HK-STATS-0002 2 つの一覧の件数が違います

- 種類: 不正な値（`INVALID`）
- 原因: 共分散の 2 つの値の一覧、または加重平均の値と重みの一覧の件数が合っていません。
- 直し方: 2 つの一覧を同じ件数にしてください。
- 起きる関数: `stats.basic.covariance`（共分散。見る引数: x の一覧、y の一覧）・`stats.basic.weighted_mean`（加重平均。見る引数: 値の一覧、重みの一覧）

### HK-STATS-0003 重みが負です

- 種類: 不正な値（`INVALID`）
- 原因: 加重平均の重みに負の数があります。
- 直し方: 重みは 0 以上にしてください。
- 起きる関数: `stats.basic.weighted_mean`（加重平均。見る引数: 重みの一覧）

## 順位・ABC 分析

### HK-RANK-0001 表の行の列が足りません

- 種類: 不正な値（`INVALID`）
- 原因: 順位をつける表の行に、値の列がありません（名前と値の 2 列が要ります）。
- 直し方: 各行を「名前|値」の形にしてください。
- 起きる関数: `ranking.abc.classify`（ABC 分析。見る引数: キー|金額の表）・`ranking.abc.summary`（ABC 分析の区分ごとの集計。見る引数: classify の結果の表）・`ranking.rank.rank_table`（表に順位をつけて並べる。見る引数: キー|値の表）・`ranking.rank.top_n`（上位 n 件。見る引数: キー|値の表）

### HK-RANK-0002 上位の件数が負です

- 種類: 不正な値（`INVALID`）
- 原因: 上位 N 件の件数に負の数を渡しています。
- 直し方: 件数は 0 以上にしてください。
- 起きる関数: `ranking.rank.top_n`（上位 n 件。見る引数: 件数）

### HK-RANK-0003 百分率の小数点以下が 2 桁を超えています

- 種類: 不正な値（`INVALID`）
- 原因: ABC 分析の境目・累積構成比に、小数点以下 3 桁以上の百分率を渡しています。
- 直し方: 小数点以下 2 桁までにしてください。
- 起きる関数: `ranking.abc.classify`（ABC 分析）・`ranking.abc.pareto_count`（パレート（上位何件で累積が届くか））

### HK-RANK-0004 ABC 分析の境目が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: A の境目が 0 以下、B の境目が A の境目以下、または B の境目が 100 を超えています。
- 直し方: 境目は 0 < a < b ≦ 100 にしてください。
- 起きる関数: `ranking.abc.classify`（ABC 分析）

### HK-RANK-0005 金額が負です

- 種類: 不正な値（`INVALID`）
- 原因: ABC 分析・パレート分析の金額に負の数があります。
- 直し方: 金額は 0 以上にしてください。
- 起きる関数: `ranking.abc.classify`（ABC 分析。見る引数: キー|金額の表）・`ranking.abc.pareto_count`（パレート（上位何件で累積が届くか）。見る引数: 金額の一覧）

### HK-RANK-0006 金額の合計が 0 です

- 種類: 不正な値（`INVALID`）
- 原因: ABC 分析の金額の合計が 0 のため、構成比を求められません。
- 直し方: 0 より大きい金額を 1 件以上入れてください。
- 起きる関数: `ranking.abc.classify`（ABC 分析）

### HK-RANK-0007 ABC 分析の結果の形ではありません

- 種類: 不正な値（`INVALID`）
- 原因: 集計に渡した表の行が、ABC 分析の結果の形（6 列で、最後が A・B・C のどれか）になっていません。
- 直し方: ABC 分析（classify）の結果をそのまま渡してください。
- 起きる関数: `ranking.abc.summary`（ABC 分析の区分ごとの集計。見る引数: classify の結果の表）

### HK-RANK-0008 累積構成比が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: パレート分析の累積構成比が、0 以下か 100 を超えています。
- 直し方: 0 より大きく 100 以下にしてください。
- 起きる関数: `ranking.abc.pareto_count`（パレート（上位何件で累積が届くか）。見る引数: 累積構成比）

### HK-RANK-0009 上位の件数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 上位 N 件の件数が、扱える上限（10 万件）を超えています。
- 直し方: 件数を減らしてください。
- 起きる関数: `ranking.rank.top_n`（上位 n 件。見る引数: 件数）

## 期間・分類の集計

### HK-AGG-0001 表の行の列が足りません

- 種類: 不正な値（`INVALID`）
- 原因: 集計する表の行に、必要な列（日付・キー・値など）が足りません。
- 直し方: 各行に必要な列を入れてください（関数の説明の列の並びを確かめてください）。
- 起きる関数: `aggregate.cross.crosstab`（クロス集計。見る引数: 行キー|列キー|金額の表）・`aggregate.group.group_by`（キーごとの件数・合計・最小・最大・平均。見る引数: キー|値の表）・`aggregate.period.by_period`（期間ごとに集計する。見る引数: 日付|金額の表）

### HK-AGG-0002 月度の名前の付け方と締め日が合いません

- 種類: 不正な値（`INVALID`）
- 原因: 月度を「期間の始まりの月」で呼ぶ指定（naming=1）のとき、締め日に 29〜31 を指定しています。
- 直し方: naming=1 のときは、締め日を 0〜28 にしてください。
- 起きる関数: `aggregate.period.period_of`（日付の属する期間の名前）

### HK-AGG-0003 年齢階級の幅が 1〜100 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 年齢階級の幅が、1 より小さいか 100 より大きいです。
- 直し方: 幅は 1〜100 にしてください。
- 起きる関数: `aggregate.age.age_band`（年齢階級。見る引数: 幅）・`aggregate.age.by_age_band`（生年月日の一覧を年齢階級ごとに数える。見る引数: 幅）

### HK-AGG-0004 「何歳以上」とまとめる年齢が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: まとめる年齢が 0〜200 の外、または 0 でないのに階級の幅の倍数になっていません。
- 直し方: 0（まとめない）か、幅の倍数で 200 以下の年齢にしてください。
- 起きる関数: `aggregate.age.age_band`（年齢階級。見る引数: この年齢以上を 1 つにまとめる）・`aggregate.age.by_age_band`（生年月日の一覧を年齢階級ごとに数える。見る引数: まとめる年齢）

### HK-AGG-0005 年齢が負です

- 種類: 不正な値（`INVALID`）
- 原因: 年齢階級を調べる年齢に負の数を渡しています。
- 直し方: 年齢は 0 以上にしてください。
- 起きる関数: `aggregate.age.age_band`（年齢階級。見る引数: 年齢）

### HK-AGG-0006 基準日より後の生年月日があります

- 種類: 不正な値（`INVALID`）
- 原因: 年齢別の件数を数える一覧に、基準日より後の生年月日が含まれています。
- 直し方: 基準日と生年月日を確かめてください。
- 起きる関数: `aggregate.age.by_age_band`（生年月日の一覧を年齢階級ごとに数える）

### HK-AGG-0007 階級の幅が 0 以下です

- 種類: 不正な値（`INVALID`）
- 原因: 度数分布の階級の幅に 0 か負の数を渡しています。
- 直し方: 階級の幅は 0 より大きい値にしてください。
- 起きる関数: `aggregate.histogram.bins`（度数分布）・`aggregate.histogram.class_of`（値の属する階級。見る引数: 階級の幅）

### HK-AGG-0008 集計方法が sum か count ではありません

- 種類: 不正な値（`INVALID`）
- 原因: クロス集計の agg に、sum と count 以外を指定しています。
- 直し方: agg は sum（合計）か count（件数）にしてください。
- 起きる関数: `aggregate.cross.crosstab`（クロス集計）

### HK-AGG-0009 並び順が first か asc ではありません

- 種類: 不正な値（`INVALID`）
- 原因: クロス集計・グループ集計の order に、first と asc 以外を指定しています。
- 直し方: order は first（出てきた順）か asc（昇順）にしてください。
- 起きる関数: `aggregate.cross.crosstab`（クロス集計。見る引数: 指定）・`aggregate.group.group_by`（キーごとの件数・合計・最小・最大・平均。見る引数: 指定）

### HK-AGG-0010 期間が長すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 期間の名前を一覧にする、または欠けた期間を補う範囲が 36,600 日（約 100 年）を超えています。
- 直し方: 期間を 36,600 日以内にしてください。
- 起きる関数: `aggregate.period.by_period`（期間ごとに集計する）・`aggregate.period.list_periods`（期間の名前の一覧）

### HK-AGG-0011 年齢が 200 を超えています

- 種類: 範囲外（`RANGE`）
- 原因: 年齢（生年月日から求めたものを含む）が 200 を超えています。
- 直し方: 年齢か生年月日を確かめてください。
- 起きる関数: `aggregate.age.age_band`（年齢階級。見る引数: 年齢）・`aggregate.age.by_age_band`（生年月日の一覧を年齢階級ごとに数える）

### HK-AGG-0012 階級の数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 度数分布の階級が 10,000 を超えます。
- 直し方: 階級の幅を広げるか、値の範囲を絞ってください。
- 起きる関数: `aggregate.histogram.bins`（度数分布）

## 比率・伸び率

### HK-RATIO-0001 負の値は使えません

- 種類: 不正な値（`INVALID`）
- 原因: 割合・達成率・上限など、0 以上の値を渡す所に負の数を渡しています。
- 直し方: 0 以上の値にしてください。
- 起きる関数: `ratio.rate.achievement`（達成率（%）。見る引数: 実績、目標、上限）・`ratio.rate.share_fit`（構成比（合計がぴったり 100 になる最大剰余法）。見る引数: 値の一覧）

### HK-RATIO-0002 2 つの一覧の件数が違います

- 種類: 不正な値（`INVALID`）
- 原因: 今期の一覧と前期の一覧の件数が合っていません。
- 直し方: 2 つの一覧を同じ件数にしてください。
- 起きる関数: `ratio.rate.contribution`（寄与度・寄与率。見る引数: 今回の一覧、前回の一覧）

### HK-RATIO-0003 表の行の列が足りません

- 種類: 不正な値（`INVALID`）
- 原因: 期と値の表の行に、期と値の 2 列がありません。
- 直し方: 各行を「期|値」の形にしてください。
- 起きる関数: `ratio.rate.series_change`（前年比・前月比など（さかのぼる期数を指定）。見る引数: 期|値の表）

### HK-RATIO-0004 期の書き方が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 期が、年（YYYY）か年月（YYYY-MM）の形になっていません。
- 直し方: 「2026」か「2026-04」の形で書いてください。
- 起きる関数: `ratio.rate.series_change`（前年比・前月比など（さかのぼる期数を指定）。見る引数: 期|値の表）

### HK-RATIO-0005 期の月が 1〜12 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 年月（YYYY-MM）の月が、01〜12 の外です。
- 直し方: 月を 01〜12 にしてください。
- 起きる関数: `ratio.rate.series_change`（前年比・前月比など（さかのぼる期数を指定））

### HK-RATIO-0006 期の書き方がそろっていません

- 種類: 不正な値（`INVALID`）
- 原因: 年（YYYY）と年月（YYYY-MM）が 1 つの表に混ざっています。
- 直し方: 表の期を、すべて年か、すべて年月にそろえてください。
- 起きる関数: `ratio.rate.series_change`（前年比・前月比など（さかのぼる期数を指定））

### HK-RATIO-0007 同じ期が 2 回あります

- 種類: 不正な値（`INVALID`）
- 原因: 期と値の表に、同じ期の行が 2 つ以上あります。
- 直し方: 同じ期は 1 行にまとめてください。
- 起きる関数: `ratio.rate.series_change`（前年比・前月比など（さかのぼる期数を指定）。見る引数: 期|値の表）

### HK-RATIO-0008 遡る期数が 1〜1200 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 前の期と比べるときの期数が、1 より小さいか 1200 より大きいです。
- 直し方: 期数は 1〜1200 にしてください。
- 起きる関数: `ratio.rate.series_change`（前年比・前月比など（さかのぼる期数を指定）。見る引数: さかのぼる期数）

### HK-RATIO-0009 移動平均の窓が 1〜100000 の外です

- 種類: 不正な値（`INVALID`）
- 原因: 移動平均の窓（いくつ分の平均か）が、1 より小さいか 100000 より大きいです。
- 直し方: 窓は 1〜100000 にしてください。
- 起きる関数: `ratio.series.moving_average`（移動平均。見る引数: 窓の大きさ）

### HK-RATIO-0010 基準の位置が正しくありません

- 種類: 不正な値（`INVALID`）
- 原因: 指数にするときの基準の位置が、1 より小さいか、値の件数を超えています。
- 直し方: 基準の位置は 1 以上、件数以下にしてください。
- 起きる関数: `ratio.series.index`（指数（基準の位置を 100 にする）。見る引数: 値の一覧、基準の位置）

### HK-RATIO-0011 0000 年は扱えません

- 種類: 範囲外（`RANGE`）
- 原因: 期の年が 0000 です。
- 直し方: 年は 0001 以降にしてください。
- 起きる関数: `ratio.rate.series_change`（前年比・前月比など（さかのぼる期数を指定））

## 階層（ツリー）

### HK-TREE-0001 行の形が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 親子の表の行が「子|親|…」の形でありません（列が足りない、子の id が空）。
- 直し方: 各行を、子の id・親の id（根なら空）の順に書いてください。
- 起きる関数: `hiercode.code.from_table`（親子の表から階層コードを採番する。見る引数: 親子の表）・`tree.tree.ancestors`（祖先の一覧（近い親から根へ）。見る引数: 親子の表）・`tree.tree.check`（親子の表の誤りを調べる。見る引数: 親子の表）・`tree.tree.children`（直下の子。見る引数: 親子の表）・`tree.tree.cycle_members`（循環に含まれる id。見る引数: 親子の表）・`tree.tree.depth`（深さ。見る引数: 親子の表）・`tree.tree.descendants`（子孫の一覧（深さ優先）。見る引数: 親子の表）・`tree.tree.dfs_order`（深さ優先の並びと番号（1.2.3）。見る引数: 親子の表）・`tree.tree.has_cycle`（循環があるか。見る引数: 親子の表）・`tree.tree.is_descendant`（子孫か。見る引数: 親子の表）・`tree.tree.is_leaf`（葉か。見る引数: 親子の表）・`tree.tree.leaves`（葉の一覧（深さ優先）。見る引数: 親子の表）・`tree.tree.lowest_common_ancestor`（最も近い共通の祖先。見る引数: 親子の表）・`tree.tree.orphans`（親が表に無い行。見る引数: 親子の表）・`tree.tree.path`（根からの道。見る引数: 親子の表）・`tree.tree.rollup`（子の値を親に積み上げる。見る引数: 親子の表）・`tree.tree.roots`（根の一覧。見る引数: 親子の表）・`tree.tree.subtree_size`（部分木の大きさ（自分を含む）。見る引数: 親子の表）・`tree.tree.would_cycle`（親を付け替えると循環になるか。見る引数: 親子の表）

### HK-TREE-0002 id の重複か循環があります

- 種類: 不正な値（`INVALID`）
- 原因: 同じ id が 2 回以上出ているか、親をたどると自分に戻る輪ができています。
- 直し方: 重複した行を消し、親をたどって輪にならないように直してください。
- 起きる関数: `hiercode.code.from_table`（親子の表から階層コードを採番する。見る引数: 親子の表）・`tree.tree.ancestors`（祖先の一覧（近い親から根へ）。見る引数: 親子の表）・`tree.tree.children`（直下の子。見る引数: 親子の表）・`tree.tree.depth`（深さ。見る引数: 親子の表）・`tree.tree.descendants`（子孫の一覧（深さ優先）。見る引数: 親子の表）・`tree.tree.dfs_order`（深さ優先の並びと番号（1.2.3）。見る引数: 親子の表）・`tree.tree.is_descendant`（子孫か。見る引数: 親子の表）・`tree.tree.is_leaf`（葉か。見る引数: 親子の表）・`tree.tree.leaves`（葉の一覧（深さ優先）。見る引数: 親子の表）・`tree.tree.lowest_common_ancestor`（最も近い共通の祖先。見る引数: 親子の表）・`tree.tree.orphans`（親が表に無い行。見る引数: 親子の表）・`tree.tree.path`（根からの道。見る引数: 親子の表）・`tree.tree.rollup`（子の値を親に積み上げる。見る引数: 親子の表）・`tree.tree.roots`（根の一覧。見る引数: 親子の表）・`tree.tree.subtree_size`（部分木の大きさ（自分を含む）。見る引数: 親子の表）・`tree.tree.would_cycle`（親を付け替えると循環になるか。見る引数: 親子の表）

### HK-TREE-0003 表に無い id です

- 種類: 不正な値（`INVALID`）
- 原因: 調べたい id が、親子の表の子の欄にありません。
- 直し方: 表にある id を指定してください。
- 起きる関数: `tree.tree.ancestors`（祖先の一覧（近い親から根へ）。見る引数: 親子の表、id）・`tree.tree.children`（直下の子。見る引数: 親子の表、id）・`tree.tree.depth`（深さ。見る引数: 親子の表、id）・`tree.tree.descendants`（子孫の一覧（深さ優先）。見る引数: 親子の表、id）・`tree.tree.is_descendant`（子孫か。見る引数: 親子の表、id、祖先の候補）・`tree.tree.is_leaf`（葉か。見る引数: 親子の表、id）・`tree.tree.lowest_common_ancestor`（最も近い共通の祖先。見る引数: 親子の表、id 1、id 2）・`tree.tree.path`（根からの道。見る引数: 親子の表、id）・`tree.tree.subtree_size`（部分木の大きさ（自分を含む）。見る引数: 親子の表、id）・`tree.tree.would_cycle`（親を付け替えると循環になるか。見る引数: 親子の表、動かす id、新しい親）

### HK-TREE-0004 番号が長すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 階層が深く、付ける番号（1.2.3 のような形）の文字数の合計が上限（1,000 万文字）を超えます。
- 直し方: 階層を浅くするか、表を分けてください。
- 起きる関数: `tree.tree.dfs_order`（深さ優先の並びと番号（1.2.3））

## 階層コード

### HK-HCODE-0001 段の桁数の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 段ごとの桁数（widths）が、1 桁の数字をカンマで区切った形になっていないか、段が 8 を超えるか、1 段が 1〜6 桁・全体で 24 桁の範囲を外れています。
- 直し方: widths を「2,2,3」のように書き、段は 8 つまで、1 段は 1〜6 桁、合計は 24 桁以内にしてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から）。見る引数: コードの定義）・`hiercode.code.from_table`（親子の表から階層コードを採番する。見る引数: コードの定義）・`hiercode.code.is_ancestor`（祖先か。見る引数: コードの定義）・`hiercode.code.join`（段をつないで階層コードにする。見る引数: コードの定義）・`hiercode.code.level`（階層コードの段。見る引数: コードの定義）・`hiercode.code.next_sibling`（次の兄弟のコード。見る引数: コードの定義）・`hiercode.code.parent`（親のコード。見る引数: コードの定義）・`hiercode.code.segments`（階層コードを段に分ける。見る引数: コードの定義）・`hiercode.code.sort`（階層コードを木の順に並べる。見る引数: コードの定義）・`hiercode.code.to_table`（階層コードから親子の表を作る。見る引数: コードの定義）・`hiercode.code.validate`（階層コードの形が正しいか。見る引数: コードの定義）

### HK-HCODE-0002 区切り文字の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 区切り（sep）に、使えない文字を指定しています。
- 直し方: sep は、空・「-」「.」「/」「_」「:」のどれかにしてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から））・`hiercode.code.from_table`（親子の表から階層コードを採番する）・`hiercode.code.is_ancestor`（祖先か）・`hiercode.code.join`（段をつないで階層コードにする）・`hiercode.code.level`（階層コードの段）・`hiercode.code.next_sibling`（次の兄弟のコード）・`hiercode.code.parent`（親のコード）・`hiercode.code.segments`（階層コードを段に分ける）・`hiercode.code.sort`（階層コードを木の順に並べる）・`hiercode.code.to_table`（階層コードから親子の表を作る）・`hiercode.code.validate`（階層コードの形が正しいか）

### HK-HCODE-0003 使う文字の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: chars に、digit と alnum 以外を指定しています。
- 直し方: chars は digit（数字）か alnum（英数字）にしてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から））・`hiercode.code.from_table`（親子の表から階層コードを採番する）・`hiercode.code.is_ancestor`（祖先か）・`hiercode.code.join`（段をつないで階層コードにする）・`hiercode.code.level`（階層コードの段）・`hiercode.code.next_sibling`（次の兄弟のコード）・`hiercode.code.parent`（親のコード）・`hiercode.code.segments`（階層コードを段に分ける）・`hiercode.code.sort`（階層コードを木の順に並べる）・`hiercode.code.to_table`（階層コードから親子の表を作る）・`hiercode.code.validate`（階層コードの形が正しいか。見る引数: コードの定義）

### HK-HCODE-0004 コードが空です

- 種類: 不正な値（`INVALID`）
- 原因: コードに空の文字列を渡しています。
- 直し方: コードを入れてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から）。見る引数: コード）・`hiercode.code.is_ancestor`（祖先か。見る引数: コード、コード）・`hiercode.code.level`（階層コードの段。見る引数: コード）・`hiercode.code.next_sibling`（次の兄弟のコード。見る引数: 既存のコードの一覧）・`hiercode.code.parent`（親のコード。見る引数: コード）・`hiercode.code.segments`（階層コードを段に分ける。見る引数: コード）・`hiercode.code.sort`（階層コードを木の順に並べる。見る引数: コードの一覧）・`hiercode.code.to_table`（階層コードから親子の表を作る。見る引数: コードの一覧）

### HK-HCODE-0005 コードの長さが不正です

- 種類: 不正な値（`INVALID`）
- 原因: 区切りなしのコードで、長さがどの段の終わりにも合いません（段を埋める指定のときは全体の長さと合いません）。
- 直し方: 段の桁数（widths）に合う長さのコードにしてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から）。見る引数: コード、コードの定義）・`hiercode.code.is_ancestor`（祖先か。見る引数: コード、コード、コードの定義）・`hiercode.code.level`（階層コードの段。見る引数: コード）・`hiercode.code.next_sibling`（次の兄弟のコード。見る引数: コードの定義）・`hiercode.code.parent`（親のコード。見る引数: コード、コードの定義）・`hiercode.code.segments`（階層コードを段に分ける。見る引数: コード、コードの定義）・`hiercode.code.sort`（階層コードを木の順に並べる。見る引数: コードの定義）・`hiercode.code.to_table`（階層コードから親子の表を作る。見る引数: コードの一覧、コードの定義）

### HK-HCODE-0006 段の数が不正です

- 種類: 不正な値（`INVALID`）
- 原因: コードの段の数が、指定した段数を超えています（段を埋める指定のときは、段数と同じではありません）。段を結合するときは、段が 0 個か、指定した段数を超えています。
- 直し方: 指定した段数に合わせてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から）。見る引数: コード）・`hiercode.code.is_ancestor`（祖先か。見る引数: コード）・`hiercode.code.join`（段をつないで階層コードにする。見る引数: 段の一覧）・`hiercode.code.level`（階層コードの段）・`hiercode.code.next_sibling`（次の兄弟のコード。見る引数: 既存のコードの一覧、親のコード）・`hiercode.code.parent`（親のコード。見る引数: コード）・`hiercode.code.segments`（階層コードを段に分ける。見る引数: コード）・`hiercode.code.sort`（階層コードを木の順に並べる。見る引数: コードの一覧）・`hiercode.code.to_table`（階層コードから親子の表を作る。見る引数: コードの一覧）

### HK-HCODE-0007 段の書き方が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 段の長さが桁数と違う、使えない文字がある、または 0 だけの段を結合しようとしています。
- 直し方: 各段を決まった桁数の数字（chars が alnum なら英数字）で書いてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から）。見る引数: コード）・`hiercode.code.is_ancestor`（祖先か。見る引数: コード、コード）・`hiercode.code.join`（段をつないで階層コードにする。見る引数: 段の一覧）・`hiercode.code.level`（階層コードの段。見る引数: コード）・`hiercode.code.next_sibling`（次の兄弟のコード。見る引数: 既存のコードの一覧、親のコード）・`hiercode.code.parent`（親のコード。見る引数: コード）・`hiercode.code.segments`（階層コードを段に分ける。見る引数: コード）・`hiercode.code.sort`（階層コードを木の順に並べる。見る引数: コードの一覧）・`hiercode.code.to_table`（階層コードから親子の表を作る。見る引数: コードの一覧）

### HK-HCODE-0008 段が 0 です

- 種類: 不正な値（`INVALID`）
- 原因: コードの段が 0 だけの桁（またはコード全体が 0）です。0 は「その下の段がない」ことを表す場合にだけ、段を埋める指定の末尾で使えます。
- 直し方: 段には 1 以上の値を入れてください。
- 起きる関数: `hiercode.code.ancestors`（祖先のコードの一覧（近い親から）。見る引数: コード）・`hiercode.code.is_ancestor`（祖先か）・`hiercode.code.level`（階層コードの段）・`hiercode.code.next_sibling`（次の兄弟のコード）・`hiercode.code.parent`（親のコード）・`hiercode.code.segments`（階層コードを段に分ける。見る引数: コード）・`hiercode.code.sort`（階層コードを木の順に並べる）

### HK-HCODE-0009 段の数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 親子の表の深さ、または親の下の枝番が、指定した段数を超えます。
- 直し方: 段数（widths）を増やすか、階層を浅くしてください。
- 起きる関数: `hiercode.code.from_table`（親子の表から階層コードを採番する）・`hiercode.code.next_sibling`（次の兄弟のコード）

### HK-HCODE-0010 段の桁数に入りません

- 種類: 範囲外（`RANGE`）
- 原因: 兄弟の番号が、その段の桁数に収まりません。
- 直し方: その段の桁数を増やすか、兄弟の数を減らしてください。
- 起きる関数: `hiercode.code.from_table`（親子の表から階層コードを採番する）・`hiercode.code.next_sibling`（次の兄弟のコード）

## 帳票の組み立て

### HK-REPORT-0001 列番号の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 列番号の並びが「1,2,3」のような 1 から始まる数（4 桁まで）のカンマ区切りになっていないか、同じ列番号を 2 回書いています。
- 直し方: 列番号を 1 以上の数字で、重複なしに書いてください。
- 起きる関数: `report.break.break_levels`（各行の直前で切れる段。見る引数: キーの列）・`report.break.insert_totals`（キーが変わる所に小計・合計の行を差し込む。見る引数: 指定）・`report.break.running_total`（累計（キーが変わると 0 から）。見る引数: 指定）・`report.format.blank_repeats`（同じ項目の繰り返しを空白にする。見る引数: 指定）

### HK-REPORT-0002 行の列数がそろっていません

- 種類: 不正な値（`INVALID`）
- 原因: 表の行によって列の数が違います。
- 直し方: 全部の行を同じ列数にそろえてください。
- 起きる関数: `report.break.break_levels`（各行の直前で切れる段。見る引数: 明細の表）・`report.break.insert_totals`（キーが変わる所に小計・合計の行を差し込む。見る引数: 明細の表）・`report.break.running_total`（累計（キーが変わると 0 から）。見る引数: 明細の表）・`report.format.blank_repeats`（同じ項目の繰り返しを空白にする。見る引数: 表）

### HK-REPORT-0003 列がありません

- 種類: 不正な値（`INVALID`）
- 原因: 表の行に列が 1 つもありません。
- 直し方: 1 列以上ある表を渡してください。
- 起きる所: 表の行に列が 1 つも無いとき

### HK-REPORT-0004 列番号が列数を超えています

- 種類: 不正な値（`INVALID`）
- 原因: 指定した列番号が、表の列の数より大きくなっています。
- 直し方: 表の列数以内の列番号を指定してください。
- 起きる関数: `report.break.break_levels`（各行の直前で切れる段。見る引数: 明細の表、キーの列）・`report.break.insert_totals`（キーが変わる所に小計・合計の行を差し込む。見る引数: 明細の表）・`report.break.running_total`（累計（キーが変わると 0 から）。見る引数: 明細の表）・`report.format.blank_repeats`（同じ項目の繰り返しを空白にする。見る引数: 表）

### HK-REPORT-0005 キーが多すぎます

- 種類: 不正な値（`INVALID`）
- 原因: 切れ目を判定するキーの列が 8 つを超えています。
- 直し方: キーは 8 列までにしてください。
- 起きる関数: `report.break.break_levels`（各行の直前で切れる段）・`report.break.insert_totals`（キーが変わる所に小計・合計の行を差し込む）・`report.break.running_total`（累計（キーが変わると 0 から））

### HK-REPORT-0006 見出しの列の指定が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 見出しの列（labelcol）が 1 列ではないか、キーの列・合計の列と重なっています。
- 直し方: 見出しの列は、キー・合計と重ならない列を 1 つだけ指定してください。
- 起きる関数: `report.break.insert_totals`（キーが変わる所に小計・合計の行を差し込む。見る引数: 指定）

### HK-REPORT-0007 キーの列は合計できません

- 種類: 不正な値（`INVALID`）
- 原因: 合計する列に、キーの列と同じ列番号が入っています。
- 直し方: 合計する列とキーの列は別の列にしてください。
- 起きる関数: `report.break.insert_totals`（キーが変わる所に小計・合計の行を差し込む）

### HK-REPORT-0008 合計の列は 1 つです

- 種類: 不正な値（`INVALID`）
- 原因: 累計する列（sum）が 1 列ではありません。
- 直し方: 累計する列を 1 つだけ指定してください。
- 起きる関数: `report.break.running_total`（累計（キーが変わると 0 から）。見る引数: 指定）

### HK-REPORT-0009 キーの数より大きい段の見出しです

- 種類: 不正な値（`INVALID`）
- 原因: キーが 2 つなのに「s3」の見出しを付けるなど、キーの数より下の段の見出しを指定しています。
- 直し方: キーの数以下の段の見出しだけを指定してください。
- 起きる関数: `report.break.insert_totals`（キーが変わる所に小計・合計の行を差し込む）

### HK-REPORT-0010 行の種類が不正です

- 種類: 不正な値（`INVALID`）
- 原因: 行の種類に、D（明細）・G（総合計）・S1〜S8（小計）以外を指定しています。
- 直し方: 行の種類は D・G・S1〜S8 のどれかにしてください。
- 起きる関数: `report.page.breaks`（改ページの位置。見る引数: 各行の種類の一覧）・`report.page.numbers`（各行のページ番号。見る引数: 各行の種類の一覧）

### HK-REPORT-0011 見出しの行数が多すぎます

- 種類: 不正な値（`INVALID`）
- 原因: 見出しの行数が、1 ページの行数以上です。
- 直し方: 見出しの行数を 1 ページの行数より少なくしてください。
- 起きる関数: `report.page.breaks`（改ページの位置）・`report.page.numbers`（各行のページ番号）

### HK-REPORT-0012 1 ページの行数が 1 未満です

- 種類: 不正な値（`INVALID`）
- 原因: 1 ページの行数に 0 以下を指定しています。
- 直し方: 1 ページの行数は 1 以上にしてください。
- 起きる関数: `report.page.breaks`（改ページの位置。見る引数: 1 ページの行数）・`report.page.numbers`（各行のページ番号。見る引数: 1 ページの行数）

### HK-REPORT-0013 1 ページの行数が多すぎます

- 種類: 範囲外（`RANGE`）
- 原因: 1 ページの行数が 1,000 を超えています。
- 直し方: 1 ページの行数は 1,000 までにしてください。
- 起きる関数: `report.page.breaks`（改ページの位置。見る引数: 1 ページの行数）・`report.page.numbers`（各行のページ番号。見る引数: 1 ページの行数）

### HK-REPORT-0014 件数が違います

- 種類: 不正な値（`INVALID`）
- 原因: 金額の一覧とページ番号の一覧で、件数が合っていません。
- 直し方: 2 つの一覧を同じ件数にしてください。
- 起きる関数: `report.page.carry`（ページごとの繰越の金額。見る引数: 金額の一覧、ページ番号の一覧）

### HK-REPORT-0015 ページ番号の並びが不正です

- 種類: 不正な値（`INVALID`）
- 原因: ページ番号が 1 から始まっていないか、前の行から 0 か 1 より多く増えています。
- 直し方: ページ番号は 1 から始め、行ごとに同じか 1 だけ増やしてください。
- 起きる関数: `report.page.carry`（ページごとの繰越の金額。見る引数: ページ番号の一覧）

### HK-REPORT-0016 制御文字は幅を決められません

- 種類: 不正な値（`INVALID`）
- 原因: 文字列に、改行・タブなどの制御文字が入っています。
- 直し方: 制御文字を取り除いてください。
- 起きる関数: `report.format.display_width`（表示の幅（半角 1・全角 2）。見る引数: 文字列）・`report.format.fit`（幅にそろえる（寄せ・切り詰め）。見る引数: 文字列）

### HK-REPORT-0017 幅の指定が範囲の外です

- 種類: 不正な値（`INVALID`）
- 原因: 幅に 0〜1,000 の外の数を指定しています。
- 直し方: 幅は 0〜1,000 にしてください。
- 起きる関数: `report.format.amount`（金額の表示（桁区切り・負の数・全角・桁ぞろえ）。見る引数: 幅）・`report.format.fit`（幅にそろえる（寄せ・切り詰め）。見る引数: 幅）

### HK-REPORT-0018 幅に入りません

- 種類: 範囲外（`RANGE`）
- 原因: 文字列や金額の表示幅が、指定した幅を超えています。
- 直し方: 幅を広げるか、はみ出したときに切り詰める指定にしてください。
- 起きる関数: `report.format.amount`（金額の表示（桁区切り・負の数・全角・桁ぞろえ））・`report.format.fit`（幅にそろえる（寄せ・切り詰め））
