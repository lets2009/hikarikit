# JP Hikari Kit Go 版

日本の業務でよく使う処理（日付・文字・番号・金額・振込ファイル・税金・法律・医療・金融）の定番コード集の Go 版です。
ほかの言語版と同じ仕様で、同じ正解表（`../tests/vectors/`）でテストしています。

- 外部ライブラリは使いません（標準ライブラリだけ）。
- 対応版: Go 1.21 以上（`go.mod` は `go 1.21`）。**64 ビットの環境が前提**（`int` を 64 ビットとして使う所がある。32 ビットの GOARCH（386・arm）は対象外）。
- モジュール名: `mileage-techno.com/hikarikit`

| パッケージ | 内容 | 説明書 |
|---|---|---|
| `mileage-techno.com/hikarikit/dates` | 和暦・祝日・営業日・締め日と支払日・年齢と入学年 | `../説明書_日付モジュール.md` |
| `mileage-techno.com/hikarikit/text` | 全角半角・ひらがなカタカナ・全銀カナ・口座名義の略語・CP932 の検査 | `../説明書_文字モジュール.md` |
| `mileage-techno.com/hikarikit/number` | 検査用数字・電話番号と郵便番号の整形・公的コード（地方公共団体・学校・保険者・都道府県） | `../説明書_番号モジュール.md` |
| `mileage-techno.com/hikarikit/money` | 端数処理・消費税（外税・内税）・インボイス・漢数字と大字・領収書の金額・3 桁区切り | `../説明書_金額モジュール.md` |
| `mileage-techno.com/hikarikit/zengin` | 全銀協規定形式の振込ファイル（総合振込・給与振込・賞与振込）の作成と読み込み（Java 版の `file`） | `../PACKS.md`（追加パック・非公開） |
| `mileage-techno.com/hikarikit/tax` | 所得税・復興特別所得税・源泉徴収・退職所得・贈与税・延滞税・印紙税・簡易課税 | `../PACKS.md`（追加パック・非公開） |
| `mileage-techno.com/hikarikit/law` | 期間の計算（民法）・法定利率と利息・利息制限法・クーリング・オフ・取適法の支払期日・訴訟費用の手数料・法定相続分と遺留分 | `../PACKS.md`（追加パック・非公開） |
| `mileage-techno.com/hikarikit/medical` | 自己負担割合と窓口負担・高額療養費の限度額・医療機関コードと公費負担者番号の検証 | `../PACKS.md`（追加パック・非公開） |
| `mileage-techno.com/hikarikit/finance` | 日割り利息・預金利息の税・返済予定表（元金均等・元利均等） | `../PACKS.md`（追加パック・非公開） |
| `mileage-techno.com/hikarikit/nayose` | 名寄せの正規化（幅・互換・旧字体・空白・ハイフン・カナのゆれ・法人格・住所の漢数字）。表は埋め込み・`golang.org/x/text` 不使用 | `../説明書_名寄せモジュール.md` |
| `mileage-techno.com/hikarikit/tsugo` | 突合（2 つの表の突き合わせ `Reconcile`・`Summary`、合算が合う組み合わせ `Find`）。名寄せを使う | `../説明書_突合モジュール.md` |
| `mileage-techno.com/hikarikit/shokomi` | 入金消込（全銀協規定形式の振込入金通知・入出金取引明細を読む `ReadDepositNotice`・`ReadStatement`、依頼人名のキー `Normalize`、消込 `Apply`）。名寄せ・文字・日付・全銀（エラーの型）を使う | `../PACKS.md`（追加パック・非公開） |
| `mileage-techno.com/hikarikit/dates_calc` | 日付の計算（曜日・足し引き・差・月と年・週・年度と四半期・期間・干支・学年）。パッケージ名は `datescalc` | `../説明書_日付の拡充モジュール.md` |
| `mileage-techno.com/hikarikit/dates_text` | 日付の読み書き（いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く）。パッケージ名は `datestext` | `../説明書_日付の拡充モジュール.md` |
| `mileage-techno.com/hikarikit/dates_calendar` | 会社のカレンダー（文字で書いた定義から営業日・営業時間・祝日の一覧）。パッケージ名は `datescalendar` | `../説明書_日付の拡充モジュール.md` |
| `mileage-techno.com/hikarikit/koyomi` | 旧暦・六曜・二十四節気・雑節（埋め込みの表を引くだけ。天文の計算はしない） | `../PACKS.md`（追加パック・非公開） |

## 使い方

```go
import (
	"time"

	"mileage-techno.com/hikarikit/dates"
	"mileage-techno.com/hikarikit/finance"
	"mileage-techno.com/hikarikit/law"
	"mileage-techno.com/hikarikit/medical"
	"mileage-techno.com/hikarikit/money"
	"mileage-techno.com/hikarikit/number"
	"mileage-techno.com/hikarikit/tax"
	"mileage-techno.com/hikarikit/text"
	"mileage-techno.com/hikarikit/zengin"
)

// 和暦
s, _ := dates.Format(time.Date(2026, 12, 8, 0, 0, 0, 0, time.UTC)) // 令和8年12月8日
d, _ := dates.Parse("R1.5.1")                                      // 2019-05-01

// 営業日（土日祝休み）。3 営業日後
d, err := dates.Standard.AddBusinessDays(time.Date(2026, 12, 25, 0, 0, 0, 0, time.UTC), 3)

// 全銀カナ・口座名義
z, _ := text.ToZengin("ヤマダ　タロウ", false)       // ﾔﾏﾀﾞ ﾀﾛｳ
n, _ := text.AccountName("株式会社ユウチヨシヨウジ", false) // ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ

// 番号
ok := number.IsValidMyNumber("123456789018")
p, _ := number.FormatPhone("０３－１２３４－５６７８") // 03-1234-5678

// 金額（int64・円）。10% の消費税を切り捨てで
t, _ := money.TaxOfNet(12345, 10, money.Down) // 1234
k, _ := money.ToDaiji(12345)                  // 壱万弐千参百四拾五

// 税金。課税所得 700 万円の所得税
it, _ := tax.IncomeTax(7_000_000) // 974000

// 法律・医療・金融
end, _ := law.PeriodEnd(time.Date(2026, 1, 31, 0, 0, 0, 0, time.UTC), 1, law.UnitMonth, false, law.HolidayNone) // 2026-02-28
sh, _ := law.LegalShares(true, []law.Descendant{law.AliveDescendant(), law.AliveDescendant()}, 0, nil)         // spouse=1/2, c1=1/4, c2=1/4
r, _ := medical.Ratio(time.Date(2000, 4, 1, 0, 0, 0, 0, time.UTC), time.Date(2026, 12, 8, 0, 0, 0, 0, time.UTC), medical.IncomeGeneral) // 30
rows, _ := finance.Annuity(30_000_000, 150, 420) // 年 1.5%・420 回。毎月 91,855 円

// 全銀の総合振込ファイル（CRLF・120 バイト/レコード）
h := zengin.NewHeader()
h.ClientCode, h.ClientName, h.Date = "1234567890", "カ）テストシヨウジ", "1225"
h.BankCode, h.BranchCode, h.AccountNumber = "0288", "220", "5000001"
d := zengin.NewTransfer()
d.BankCode, d.BranchCode, d.AccountNumber = "0288", "110", "8000001"
d.ReceiverName, d.Amount = "マルマルシンブン（カ", "100000"
data, err := zengin.Write(h, []zengin.Transfer{d})
c, err := zengin.Read(data) // 読み込み。トレーラーの件数・合計も検査
```

### 決まり

- 日付は `time.Time` で受けます。年・月・日だけを使い、時刻とタイムゾーンには左右されません。
- エラーは `error` で返します。エラーの文の末尾には、確かめる引数の名前と値の形が付きます（例 `[HK-LAW-0012] 訴額が不正です（引数 amount: 負の数）`。金額・日付・文字列は値を書かず形だけ。決まりは `docs/error-detail.md`）。
  - `dates`: `*dates.Error`。`dates.KindOf(err)` で `KindRange`（範囲外）・`KindInvalid`（存在しない日付など）・`KindParse`（読めない）が分かります。
  - `text`: `*text.Error`。`Index` に、変換できなかった文字の位置（コードポイント単位・0 始まり）が入ります。
  - `number`: `*number.Error`。`IsValid*` は形式の検査だけで、不正なら `false` を返します（実在するかは分かりません）。
  - `money`・`tax`: `*money.Error`・`*tax.Error`。`KindOf(err)` で `KindInvalid`（範囲外の金額・不正な税率や日付など）が分かります。金額は `int64`（円）で、絶対値 1,000 兆円未満。
  - `law`・`medical`・`finance`: `*law.Error`・`*medical.Error`・`*finance.Error`。`KindOf(err)` で `KindInvalid`（範囲外・不正な引数・制度の表が無い時期。法定利率が未定の令和 11 年 4 月以後、高額療養費の令和 9 年 8 月以後など）が分かります。利率は 0.01% 単位の整数（300 = 年 3%）。
  - `zengin`: `*zengin.Error`。`Record`（何レコード目か・1 始まり）と `Field`（`"receiver_name"` など）が入ります。変換後に桁数を超える名前は切り詰めずにエラーです。
- 数値の計算はすべて整数です（浮動小数点は使いません。春分・秋分の近似式は係数を 100 万倍した整数で計算します）。大きな掛け算（贈与税の按分・延滞税・法律の利息・金融の日割り利息・相続分の分数）は `math/big` を使います。
- `tax` の延滞税の割合は 2027 年分まで（それより後の日が含まれるとエラー）。印紙税の軽減措置は 2027-03-31 まで。
- 祝日の対応範囲は 1955〜2099 年。内閣府の公表済みの年まで全日照合済みで、それより先は予測です。

## テスト

```sh
./build.sh
```

`gofmt`・`go vet`・ビルド・`go test ./...` を順に行います。正解表の場所は環境変数 `HIKARIKIT_VECTORS`
（無ければ `../tests/vectors`）で指定できます。

Go は `PATH` に通しておいてください（`GOCACHE`・`GOMODCACHE` は環境変数で変えられます）。

## 生成ファイルについて

次の 2 つは `tools/embed_more.py go` が生成します。手で直さないでください。

- `text/cp932_table.go` … CP932 で表せる文字の表
- `number/phone_area_table.go` … 市外局番の長さの規則（総務省「電気通信番号指定状況」から）

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `tsugo/`・`shokomi/`・`doitsu/` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `doitsu.Pair(a, b, spec)`・`doitsu.Group(rows, spec)`・`doitsu.Pairs(rows, spec)`（エラーは `*doitsu.Error`）。仕様と使用例は `説明書_突合モジュール.md`・`PACKS.md`（追加パック・非公開）・`説明書_同一判定モジュール.md`。

## 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）

82 関数（日付の計算 53・読み書き 5・会社のカレンダー 18・旧暦 6）。ディレクトリは `dates_calc` などで、Go のパッケージ名は `datescalc`・`datestext`・`datescalendar`・`koyomi`（import は別名をつけると読みやすい）。
日付は `time.Time` で受け渡し（年月日だけを見る。時刻・タイムゾーンは見ない。戻り値は UTC の 0 時）、範囲は 0001-01-01〜9999-12-31 です。浮動小数点は使いません。
計算は 0001-01-01 を 1 とする通日の整数で行い、境目だけで `time.Time` と変換します（`datescalc.ToOrd`・`FromOrd` などは、ほかの 3 つのモジュールが使う部品です）。

```go
import (
	cal "mileage-techno.com/hikarikit/dates_calc"
	cc "mileage-techno.com/hikarikit/dates_calendar"
	"mileage-techno.com/hikarikit/dates_text"
	"mileage-techno.com/hikarikit/koyomi"
)

d, _ := cal.AddMonths(date(2026, 1, 31), 1, cal.EndClamp) // 2026-02-28
ymd, _ := cal.DiffYMD(date(2026, 1, 31), date(2027, 3, 1)) // []int{1, 1, 1}
t, _ := datestext.ParseDate("令和8年12月10日（木）")          // 2026-12-10
s, _ := datestext.FormatDate(t, `ggge年m月d日(aaa)`)        // 令和8年12月10日(木)
n, _ := cc.AddBusinessDays(date(2026, 12, 25), 3, "base=std") // 2026-12-30
r, ok, _ := cc.ClosedReason(date(2026, 12, 12), "base=std")  // "土曜", true（営業日なら ok=false）
y, _ := koyomi.Rokuyo(date(2026, 12, 10))                    // "赤口"
y2, _ := cal.YearFromCode("504", 0)                          // 2022（元号の番号 5 令和 + 年 04）
c, _ := cal.ToCode(date(2022, 4, 1), 0)                      // "5040401"（FromCode は逆。rule 1 は年度で切り替え）
ymd, _ := cal.CodeToYmd("5080401", 0)                        // "20260401"（YmdToCode は逆）
w, _ := cal.FormatWithRule(date(2020, 1, 15), 0, 1)          // "平成32年1月15日"
```

- 元号の番号つきの和暦（`YearFromCode`・`FromCode`・`ToCode`・`FormatWithRule`）の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。`rule` は 0 法律どおり（改元の日に切り替え）・1 年度で切り替え（令和は 2 年 4 月 1 日から）。
- エラーは日付モジュールと同じ `*dates.Error`（`dates.KindOf(err)` で RANGE・INVALID・PARSE）。カレンダーの定義の誤りだけ `*datescalendar.CalendarError`（`Where` に場所。実行役では `!INVALID@yearly:2`）。
- 一覧は `[]time.Time`・`[]int`・`[]string`、表は `[][]string`。3,700 個を超える一覧は RANGE。値が無い戻り値（休みの理由・節気）は `ok` が false。
- 旧暦の表は `koyomi/tables.go`（`tools/embed_koyomi.py --lang go` が生成。手で直さない）。初回の呼び出しで 1 回だけ読みます。

## 業務ロジックの拡充（stats〜yoyaku の 19 モジュール・330 関数。グループ B）

`stats`（統計）・`ranking`（順位・ABC 分析）・`aggregate`（期間・分類の集計）・`ratio`（比率・伸び率）・`tree`（階層）・`bom`（部品表）・`hiercode`（階層コード）・`report`（帳票の組み立て）・
`koumuin_kyuyo`（公務員の給与。Go のパッケージ名は `koumuinkyuyo`）・`koumuin_teate`（`koumuinteate`）・`kimatsu_kinben`（`kimatsukinben`）・`kyousai`・`taishoku_teate`（`taishokuteate`）・`tokubetsushoku`・
`shaho`（社会保険・給与計算）・`zaiko`（在庫）・`kessai`（決済）・`tsuhan`（通販）・`yoyaku`（予約）。ディレクトリ名は説明書のモジュール名、パッケージ名は 1 語（アンダースコアを除く）です。
Python 版と同じ仕様・同じ正解表（`tests/vectors/<モジュール>_*.tsv`）で、仕様は `docs/<モジュール>.md`・`docs/<モジュール>-design.md` にあります。

共通部品は `bizcore`（エラー `*bizcore.Error`・端数処理・`MulDiv`・整数と小数の ASCII の読み取り・spec・表）と、その上の薄い層 `bizcore/bz`（失敗を panic で投げて公開の関数の入口の `defer bz.Catch(&err)` で `error` に戻す書き方と、
小数の一覧の部品 `bz.ParseDList`・`bz.ScaledDiv`・`bz.SqrtRatioRound` など）です。途中が 64 ビットを超える計算は `math/big` で行い、**答えが 64 ビットに入れば正しい答えを返します**（入らなければ `!RANGE`）。浮動小数点は使いません。

```go
import (
	"mileage-techno.com/hikarikit/stats"
	"mileage-techno.com/hikarikit/shaho"
)

mean, ok, err := stats.Mean([]string{"2", "4", "4", "9"}, 2, 1) // "4.75", true, nil（件数が 0 なら ok=false）
res, err := shaho.PremiumKenpo("13", "2026-04", 300000, false, 0, 0) // []int64{全額, 被保険者負担}
```

- 引数・戻り値は Python 版と同じ意味（小数・金額は文字列か整数、日付は `time.Time`、一覧は `[]string`、表は `[][]string`）。値が無いことがある関数は `(値, ok, error)` で、ok が false なら実行役の `!NULL`。
- エラーは `*bizcore.Error`（`Code()` が `!RANGE`・`!INVALID@場所`・`!PARSE`・`!PROTOCOL`）。日付・カレンダーのエラー（`*dates.Error`・`*datescalendar.CalendarError`）は種類を変えずに通します。
- 表の埋め込み（生成物。手で直さない）: 公務員の俸給表 `koumuin_kyuyo/tables.go`・共済の等級 `kyousai/tables.go`（`tools/embed_koumuin_tables.py`）、社会保険の料率・等級・源泉徴収税額表 `shaho/tables.go`（`tools/embed_shaho_tables.py`）。
- 実行役 `runner/mod_<モジュール>.go` は Python の実行役と同じ関数・型・戻り値の表です。単体テストは各パッケージの `<モジュール>_test.go`（正解表を全件照合）。

## 拡充のモジュール（時刻・勤怠・文字・按分・移行・検査・地方税など）

`time`（パッケージ hktime）・`dates_terms`・`kintai`・`encoding`（hkencoding。表は `tools/embed_encoding.py` が作る `encoding/tables.go`）・`text_check`・`fixed`・`csv`（hkcsv）・
`numtext`・`allocate`・`kinshu`・`decimal_format`・`units`・`migrate`・`codemap`・`reconcile_totals`・`delta`・`validate`・`chihouzei`・`kokuho`・`fukushi`・`gyousei`・`shuunou`。
共通部品は `bizcore`（エラー・端数処理・`MulDiv`・小数・spec・表。多倍長は標準の `math/big`）と `jichitai`（自治体の共通部品）。
公開の関数は Python 版のクラス名＋関数名を CamelCase でつないだ名前（`kintai.WorkNetMinutes`・`hktime.ClockParse`）で、戻り値は `(値, error)`。

```go
v, err := hktime.ClockParse("午後3時30分") // "15:30"
```

## 複利・積立（`compound`）

`compound`（8 関数）: 複利の元利合計・実質年利・現在価値（`InterestTotal`・`InterestEffectiveRate`・`InterestPresentValue`）、預金の複利（税引後。`DepositSummary`・`DepositTable`）、
積立の満期額・目標額に届く積立額の逆算・明細（`SavingFutureValue`・`SavingRequiredPayment`・`SavingTable`）。仕様は `PACKS.md`（追加パック・非公開）・非公開の設計メモ、依存は `bizcore` だけ。
利率は 0.001% 単位の整数（1500 = 年 1.5%。`finance` の 0.01% 単位とは別）。実務の計算（期ごとの端数処理）は `MulDiv`、理論の計算（`(b+a)^n` が最大約 24,300 ビット）は `math/big` で、浮動小数点は使いません。
戻り値は `(値, error)`（一覧は `[]int64`、表は `[][]string`）。

```go
v, err := compound.InterestTotal(1000000, 1000, 120, 1, 1, 1) // 100 万円・年 1%・10 年・年複利・理論・四捨五入 → 1104622
```
