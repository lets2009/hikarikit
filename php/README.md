# JP Hikari Kit PHP 版

PHP 7.4 以上・64 ビット（`src/require64bit.php` が確かめます）。外部のライブラリ・拡張（gmp・bcmath・mbstring・intl・iconv）は使いません。
ビルドとテスト: `./build.sh`（`composer install` のあと PHPUnit）。正解表の場所は環境変数 `HIKARIKIT_VECTORS`（無ければ `../tests/vectors`）。
実行役（標準入出力で 1 行ずつ関数を呼ぶ小さなプログラム）: `php runner/runner.php`（取り決めは `docs/runner-protocol.md`）。

## 業務ロジックの拡充（グループ A: time〜shuunou の 24 モジュール・286 関数）

`time`（時刻）・`dates_terms`（締め・支払い・契約の期間）・`kintai`（勤怠）・`encoding`（文字コード）・`text_check`（文字の検査）・`fixed`（固定長）・`csv`・
`numtext`（数の書き方）・`allocate`（按分・単価）・`kinshu`（金種）・`decimal_format`（パック・ゾーン 10 進）・`units`（単位）・
`migrate`・`codemap`・`reconcile_totals`・`delta`・`validate`（データ移行・検査）・`chihouzei`（地方税）・`kokuho`（国民健康保険）・`fukushi`（福祉）・`gyousei`（行政手続）・`shuunou`（収納）。
内部の共通部品は `Bizcore`（エラー・端数処理・小さな多倍長・小数・spec・表）と `Jichitai`（自治体の共通部品）です。
仕様は `docs/<モジュール>.md`・`docs/<モジュール>-design.md`。モジュールは `src/<名前>/`（名前は CamelCase。`DatesTerms`・`TextCheck`・`DecimalFormat`・`ReconcileTotals` など）、
名前空間は `MileageTechno\HikariKit\<名前>`、公開の関数は Python 版の関数と 1 対 1（`snake_case` → `camelCase`。クラスは Python のクラス名のまま。
PHP の `DateTime` と紛れる `time.datetime` は `Time\DateTimeOps`）。

```php
use MileageTechno\HikariKit\Time\Clock;
use MileageTechno\HikariKit\Allocate\Split;

echo Clock::parse('午後3時30分');                    // 15:30
print_r(Split::byRatio(1000, [1, 1, 1], 0));          // [334, 333, 333]
```

- 日付の引数は `DateTimeInterface`（年月日だけを見る）、戻りは `DateTimeImmutable`。中身は通日（0001-01-01 = 1）で計算し、言語の日時型・時差を使いません。
- エラーは `MileageTechno\HikariKit\Bizcore\HikariKitError`（`getKind()` が `RANGE`・`INVALID`・`PARSE`・`PROTOCOL`、`getWhere()` が場所、`code()` が `!INVALID@場所` の書き方）。
  日付の部品のエラー（`HikariKitCalcException` など）はそのまま通します。
- 多倍長: PHP の整数はあふれると浮動小数点になるので、途中が 64 ビットを超えうる計算は `Bizcore\Big`（自前の多倍長。10^9 を底とする配列）と `Bizcore\N`（int と Big を混ぜて計算）を通し、
  **答えが 64 ビットに入れば正しい答えを返します**（入らなければ `!RANGE`）。浮動小数点は使いません。
- 文字は UTF-8 のバイト列のまま持ち、位置・長さが答えに響くところは `Bizcore\Utf8` でコードポイントに分けて数えます（`mb_*` は使いません）。
  PHP 7.4 の `substr` が長さちょうどの開始で `false` を返す違いは `Bizcore\Str::sub` で吸収しています。
- 表の埋め込み（生成物。手で直さない）: CP932・EBCDIC の表 `src/Encoding/Cp932Data.php`・`EbcdicData.php`（`tools/embed_encoding.py`。EBCDIC の表は ICU のデータ・Unicode License v3 で、権利表示をファイルに添えています）。
- 実行役の関数の表は `runner/modules/<モジュール>.php`。単体テストは `tests/<名前>/<名前>Test.php` で、正解表を `tests/Wire.php`（実行役と同じ読み方）で全件照合します。
