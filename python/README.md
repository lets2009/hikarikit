# JP Hikari Kit（Python 版）

日本の業務でよく使う定番の処理を、**標準ライブラリだけ**で提供する部品集の Python 版です。
Java 版と同じ仕様で、全言語共通の正解表（`../tests/vectors/`）でテストしています。

この版で使えるモジュール：

| モジュール | 内容 | 説明書 |
|---|---|---|
| `hikarikit.dates` | 和暦・祝日・営業日・締め日／支払日・年齢 | `../docs/date.md` |
| `hikarikit.text` | 全角⇔半角・ひらがな⇔カタカナ・全銀カナ・口座名義の略語・CP932 判定 | `../docs/text.md` |
| `hikarikit.number` | 検査用数字（マイナンバー・法人番号・GTIN・Luhn）・電話番号・郵便番号・公的コード | `../docs/number.md` |
| `hikarikit.money` | 消費税・端数処理・インボイス・漢数字／大字・3 桁区切り | `../docs/money.md` |
| `hikarikit.file` | 全銀協規定形式の振込ファイル（総合振込・給与振込・賞与振込）の作成と読み込み | `../docs/file.md` |
| `hikarikit.tax` | 所得税・復興特別所得税・源泉徴収・退職所得・贈与税・延滞税・印紙税・簡易課税 | `../docs/tax.md` |
| `hikarikit.law` | 期間（民法）・法定相続分と遺留分・法定利率と利息・クーリング・オフ／支払期日・裁判所の手数料 | `../docs/law.md` |
| `hikarikit.medical` | 自己負担割合と窓口負担・高額療養費の限度額・医療機関コードと公費の番号 | `../docs/medical.md` |
| `hikarikit.finance` | 日割り利息・預貯金利子の税・返済予定表（元金均等・元利均等） | `../docs/finance.md` |
| `hikarikit.nayose` | 名寄せの正規化（汎用・会社名と法人格・氏名・読みのカナ・住所・旧字体） | `../docs/nayose.md` |

## 対応版

Python **3.9 以上**（3.10 以降の構文は使っていません）。実行時の外部ライブラリはありません。
3.9.6（macOS 標準）と 3.14 の両方で全テストが通ることを確かめています。

## 入れ方

`hikarikit/` フォルダをプロジェクトに置くだけで使えます。パッケージとして入れる場合：

```sh
pip install ./python      # このリポジトリのルートから
```

## 使い方

日付は標準の `datetime.date` で受け渡します（年月日だけで計算し、時刻・タイムゾーンには左右されません）。
名前は Java 版と 1 対 1 で、Python の流儀（snake_case）にしてあります。

```python
import datetime
from hikarikit.dates import Wareki, Holidays, BusinessCalendar, Adjust, Ages, Era

Wareki.format(datetime.date(2019, 5, 1))            # '令和元年5月1日'
Wareki.format(datetime.date(2019, 5, 1), Wareki.Style.ALPHA_PAD)  # 'R01.05.01'
Wareki.parse("R1.5.1")                              # datetime.date(2019, 5, 1)
Holidays.name_of(datetime.date(2026, 11, 3))        # '文化の日'

cal = BusinessCalendar.GOVERNMENT.with_closed_days([datetime.date(2026, 8, 13)])
cal.add_business_days(datetime.date(2026, 12, 25), 3)
cal.payment_date(datetime.date(2026, 12, 8), 20, 1, 10, Adjust.FOLLOWING)  # 20日締め翌月10日払い
Ages.age(datetime.date(2000, 2, 29), datetime.date(2026, 12, 8))           # 26
```

```python
from hikarikit.text import Kana, Zengin, Cp932

Kana.to_hankaku("ＡＢＣ　ガギグ")                    # 'ABC ｶﾞｷﾞｸﾞ'
Kana.to_zenkaku("ﾔﾏﾀﾞ ﾀﾛｳ")                       # 'ヤマダ　タロウ'
Zengin.to_zengin("やまだ　たろう")                  # 'ﾔﾏﾀﾞ ﾀﾛｳ'
Zengin.account_name("株式会社ユウチヨシヨウジ")      # 'ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ'
Cp932.find_non_cp932("波ダッシュ〜あり")             # 5（表せない最初の文字の位置）
Cp932.to_cp932_safe("〜")                           # '～'
```

```python
from hikarikit.number import CheckDigits, PhoneNumbers, PublicCodes

CheckDigits.is_valid_my_number("123456789018")      # True
CheckDigits.is_valid_invoice_number(CheckDigits.normalize("Ｔ７０００－０１２０－５０００２"))
PhoneNumbers.format_phone("０９０－１２３４－５６７８")  # '090-1234-5678'
PhoneNumbers.format_postal_code("〒1000001")         # '100-0001'
PublicCodes.prefecture_name("13")                   # '東京都'
```

```python
from hikarikit.money import Tax, Rounding, Line, KanjiNumbers

Tax.tax_of_net(1980, 10, Rounding.HALF_UP)          # 198（外税）
Tax.tax_in_gross(1100, 10, Rounding.DOWN)           # 100（内税）
Tax.round(5, 2, Rounding.HALF_EVEN)                 # 2（銀行型）
for t in Tax.invoice([Line(10, 1000), Line(10, 2000), Line(8, 500)], False, Rounding.DOWN):
    print(t.rate, t.net, t.tax, t.gross)            # 10 3000 300 3300 / 8 500 40 540
KanjiNumbers.to_kanji(12345)                        # '一万二千三百四十五'
KanjiNumbers.receipt_amount(12345)                  # '金壱万弐千参百四拾五円也'
KanjiNumbers.with_commas(-1234567)                  # '-1,234,567'
```

```python
from hikarikit.file import ZenginTransferFile, Header, Transfer, Newline

h = Header(kind="21", client_code="1234567890", client_name="カ）テスト", date="1225",
           bank_code="0288", branch_code="220", account_number="1")
d = Transfer(bank_code="0001", branch_code="001", account_number="1234567",
             receiver_name="やまだ　たろう", amount="100000")   # 名前は全銀カナへ自動変換
data = ZenginTransferFile.write(h, [d])             # bytes（CRLF・120 桁）。Newline.LF / Newline.NONE も選べる
c = ZenginTransferFile.read(data)                   # c.header・c.transfers（トレーラーの照合つき）
```

```python
import datetime
from hikarikit.tax import IncomeTax, RetirementIncome, GiftTax, LateTax, StampTax, SimplifiedTax

IncomeTax.income_tax(5_000_000)                     # 572500
IncomeTax.withholding_on_remuneration(100_000)      # 10210
years = RetirementIncome.service_years(datetime.date(2016, 4, 1), datetime.date(2026, 3, 31))  # 10
RetirementIncome.withholding(5_000_000, years, RetirementIncome.Kind.NORMAL, False)
GiftTax.gift_tax(5_000_000, 0)                      # 530000（一般贈与・特例贈与の順）
LateTax.late_tax(1_000_000, datetime.date(2026, 3, 16), datetime.date(2026, 3, 16), datetime.date(2026, 4, 15))  # 2300
StampTax.stamp_tax(StampTax.Kind.NO2, 3_000_000, datetime.date(2026, 12, 8))
SimplifiedTax.deemed_purchase_rate(5)               # 50
```

名寄せの使い方：

```python
from hikarikit.nayose import Nayose

Nayose.normalize_text("ＡＢＣ　ｶﾞｷﾞ①", Nayose.STANDARD)               # 'ABCガギ1'
Nayose.normalize_company("(株)サンプル商事", Nayose.STANDARD, Nayose.CORP_UNIFY)  # '株式会社サンプル商事'
Nayose.company_parts("サンプル商事株式会社")                              # type=1, position=2（後ろ）, body='サンプル商事'
Nayose.normalize_address("東京都千代田区一丁目二番三号", Nayose.STANDARD)
```

## エラー

Java の例外の種類が分かるようにしてあります。どれも `ValueError` の子です。

| 例外 | 種類の見方 |
|---|---|
| `hikarikit.dates.HikariKitDateError` | `e.kind`（`DateErrorKind.RANGE` / `INVALID` / `PARSE`） |
| `hikarikit.text.HikariKitTextError` | `e.index`（変換できなかった文字の位置。コードポイント単位・0 始まり） |
| `hikarikit.number.HikariKitNumberError` | 検査用数字を計算できない入力・整形できない番号 |
| `hikarikit.money.HikariKitMoneyError` | 範囲外の金額・不正な税率や端数処理の番号 |
| `hikarikit.tax.HikariKitTaxError` | 範囲外の金額・日付、割合のデータが無い年（延滞税） |
| `hikarikit.law.HikariKitLawError` | 不正な引数・範囲外、法定利率が未定の時期 |
| `hikarikit.medical.HikariKitMedicalError` | 不正な引数、高額療養費の表が無い診療月（令和 9 年 8 月以後） |
| `hikarikit.finance.HikariKitFinanceError` | 元本・利率・回数の範囲外、利息以下の返済額 |
| `hikarikit.nayose.HikariKitNayoseError` | flags が 0〜255 の外、corp_mode が 0〜2 の外 |
| `hikarikit.file.HikariKitFileError` | `e.record`（何レコード目か・1 始まり）と `e.field`（項目名。`"receiver_name"` など） |

Java 版との違い：`Wareki.Style` は `Wareki.Style`（`WarekiStyle`）、`Zengin.Category` は `Zengin.Category`
（`ZenginCategory`）、略語表は `Abbreviation` の `category`・`name`・`kana` 属性、
`toZenginBytes` は `bytes` を返します。
金額モジュールの `Rounding` は Enum（`.code`・`Rounding.of_code(n)`）、`Tax.Line` は `Line`、`Tax.RateTotal` は
名前付きタプル（`rate`・`net`・`tax`・`gross`）です。ファイル形式の `Header`・`Transfer` の項目は snake_case の文字列、
`write` は `bytes` を返し `read` は `bytes` を受けます。税金の `RetirementIncome.Kind`・`StampTax.Kind` は Enum です。
Python の `int` は多倍長なので、Java 版が `BigInteger` で桁あふれを避けている箇所も（Java 版の `long` の範囲検査を除き）
そのまま整数で計算します。
法律の `Fraction`（相続分）は標準の `fractions` を使わず、整数だけの自前の既約分数です（`numerator`・`denominator`・`str` は `"1/4"`）。
`Period.Unit`・`Period.HolidayRule`・`CourtFee.Kind` は Enum（`Unit`・`HolidayRule`・`CoolingOffKind` も `hikarikit.law` から取れます。`Period.end` の初日算入・休日の扱いは省略可）。
医療の `Tier` は Enum（`.code`・`Tier.of_code(n)`）、金融の `Loan` の返済予定表は `Row`（名前付きタプル）のタプルで、`Loan.annuity` は返済額を省くと `annuity_payment` で求めます。`Era` の `kanji`・`letter`・`start`・`code` は属性です。

名寄せの `CompanyParts` は `type`・`position`・`body` の属性を持ちます（`tuple()` でも取れます）。表は `hikarikit/nayose/_tables.py`（`tools/embed_nayose_python.py` が生成。手で編集しない）で、標準の `unicodedata` は使いません。

法律・医療・金融の使い方：

```python
import datetime
from hikarikit.law import Period, Unit, HolidayRule, Inheritance, Descendant, Interest, CourtFee
from hikarikit.medical import Copayment, Income, HighCostMedical, Tier, MedicalCodes
from hikarikit.finance import Loan, DailyInterest, DepositTax

Period.end(datetime.date(2026, 4, 1), 3, Unit.MONTH, False, HolidayRule.CIVIL)         # 期間の満了日
Inheritance.legal_shares(True, [Descendant.alive(), Descendant.alive()], 0, [])        # spouse=1/2, c1=1/4, c2=1/4
Interest.interest(1_000_000, 300, datetime.date(2026, 1, 1), datetime.date(2026, 12, 31), False)
Copayment.ratio(datetime.date(1950, 5, 1), datetime.date(2026, 12, 1), Income.GENERAL)  # 10
HighCostMedical.limit(datetime.date(2026, 9, 1), Tier.UNDER70_U, 1_000_000, False)
Loan.annuity(10_000_000, 150, 120)[0]                                                   # 1 回目の Row
DepositTax.national_tax(100_000)                                                        # 15315
```

## テストの流し方

```sh
cd python
./build.sh                       # 依存の取得（なし）→ テスト
PYTHON=/usr/bin/python3 ./build.sh   # 使う Python を指定
python3 -m unittest              # テストだけ
```

正解表の場所は環境変数 `HIKARIKIT_VECTORS`（無ければ `../tests/vectors`）。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `hikarikit/tsugo/`・`hikarikit/shokomi/`・`hikarikit/doitsu/` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `from hikarikit.doitsu import Cluster, Score`。`Score.pair(a, b, spec)`・`Cluster.group(rows, spec)`・`Cluster.pairs(rows, spec)`。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。

## 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）

日付の計算・読み書き・会社のカレンダー・旧暦のモジュールは `hikarikit/dates_calc/`・`dates_text/`・`dates_calendar/`・`koyomi/` にあります（`dates` に依存。日付は `datetime.date`、範囲は 0001-01-01〜9999-12-31）。

```python
import datetime
from hikarikit.dates_calc import DateCalc
from hikarikit.dates_text import DateText
from hikarikit.dates_calendar import Calendar, HolidayList
from hikarikit.koyomi import Koyomi

DateCalc.add_months(datetime.date(2026, 1, 31), 1)                 # 2026-02-28（月末は丸める）
DateText.parse_date("令和8年12月9日(水)")                           # 2026-12-09
Calendar.add_business_days(datetime.date(2026, 12, 25), 3, "base=gov;dates=2026-12-30")
Koyomi.rokuyo(datetime.date(2026, 12, 10))                          # 赤口
```

エラーは日付モジュールと同じ `HikariKitDateError`（会社のカレンダーの定義の誤りは `HikariKitCalendarError`。`where` に `yearly:2` のような場所が入る）。
旧暦の表は `hikarikit/koyomi/_tables.py`（`tools/embed_koyomi.py --lang python` が `tests/vectors/koyomi_table_*.tsv` から生成。手で編集しない）。
仕様は `docs/dates-ext.md`・`docs/koyomi.md`（配布物では `説明書_日付の拡充モジュール.md`・`説明書_旧暦モジュール.md`）。

## 業務ロジックの拡充（41 モジュール・616 関数）

時刻・勤怠・締めと支払い・文字の検査・固定長・CSV・文字コード・数の書き方・按分・金種・パック 10 進・単位・データ移行・入力の検査・統計・集計・階層・帳票・
地方税・国保・福祉・行政手続・収納・公務員の給与と手当・社会保険・在庫・決済・通販・予約のモジュールが `hikarikit/<モジュール>/` にあります
（一覧と依存は `docs/porting-guide-4.md`。共通の部品は `hikarikit/bizcore/`・自治体の 4 モジュールの部品は `hikarikit/jichitai/`）。

```python
from hikarikit.time import Clock
from hikarikit.allocate import Split
from hikarikit.shaho import Premium

Clock.parse("午後3時30分")                       # "15:30"
Split.by_ratio(1000, [1, 1, 1], 0)               # [334, 333, 333]（最大剰余法）
```

エラーは `hikarikit.bizcore.HikariKitError`（`kind` が RANGE・INVALID・PARSE・PROTOCOL、`where` に場所。場所が付くのは INVALID だけ）。日付の部品のエラーはそのまま通ります。
浮動小数点は使いません（途中の値が 64 ビットを超えても、答えが入れば正しい答えを返します）。

## ライセンス

リポジトリのルートの `LICENSE.md` に従います。
