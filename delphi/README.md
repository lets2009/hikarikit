# JP Hikari Kit Delphi（Object Pascal）版

日本の実務で毎回書くことになる処理（和暦・祝日・営業日・全角半角・全銀カナ・番号の検査など）を、
外部ライブラリなしの Object Pascal で提供します。Java 版と同じ仕様で、全言語共通の正解表（`../tests/vectors/`）で照合しています。

この版に入っているモジュール:

| モジュール | ユニット | 主な型 |
|---|---|---|
| 日付 | `HikariKit.Dates` | `TUniDate`・`TWareki`・`THolidays`・`TBusinessCalendar`・`TAges` |
| 文字 | `HikariKit.Text` | `TKana`・`TZengin`・`TCp932` |
| 番号 | `HikariKit.Number` | `TCheckDigits`・`TPhoneNumbers`・`TPublicCodes`（公的コード） |
| 金額 | `HikariKit.Money` | `TConsumptionTax`（端数処理・消費税・インボイス）・`TKanjiNumbers`（漢数字・大字・3 桁区切り） |
| ファイル形式 | `HikariKit.ZenginFile` | `TZenginTransferFile`（全銀の振込ファイルの作成・読み込み） |
| 税金 | `HikariKit.Tax` | `TIncomeTax`・`TRetirementIncome`・`TGiftTax`・`TLateTax`・`TStampTax`・`TSimplifiedTax` |
| 法律 | `HikariKit.Law` | `TPeriod`・`TDeadlines`・`TInheritance`（`TFraction`・`TDescendant`・`TSibling`）・`TInterest`・`TCourtFee` |
| 医療 | `HikariKit.Medical` | `TCopayment`・`THighCostMedical`・`TMedicalCodes` |
| 金融 | `HikariKit.Finance` | `TDepositTax`・`TDailyInterest`・`TLoan` |
| 名寄せ | `HikariKit.Nayose` | `TNayose`（表は `HikariKit.Nayose.Tables`。生成物） |
| 日付の計算 | `HikariKit.DatesCalc` | `TDateCalc`（曜日・足し引き・差・週・年度・期間・元号・元号の番号つきの和暦・干支・学年。53 関数） |
| 日付の読み書き | `HikariKit.DatesText` | `TDateText`（いろいろな書き方の日付を読む・Excel の書式で書く。5 関数） |
| 会社のカレンダー | `HikariKit.DatesCalendar` | `TCompanyCalendar`・`THolidayList`（文字で書いた定義・営業日・営業時間・祝日の一覧。18 関数） |
| 旧暦・六曜 | `HikariKit.Koyomi` | `TKoyomi`（旧暦・六曜・二十四節気・雑節。6 関数。表は `HikariKit.Koyomi.Tables`。生成物） |

共通部品は `HikariKit.Common`（例外の基底・UTF-8 変換・コードポイント操作）、`HikariKit.Wide`（64 ビットを超える積の割り算）。
実行役（`runner/`。適合テスト・テスト実施ツール用）も入っています（下の「実行役」）。

## 対応版

- Delphi 10.x（Seattle）以降。Windows の 32/64 ビットを想定（文字列は 1 始まり）。
- Free Pascal 3.2 以上（`{$MODE DELPHI}`）。このリポジトリのテストは Free Pascal 3.2.2 で流しています。
- Free Pascal 独自の機能は使っていません。FPC 向けの指定（`{$MODE DELPHI}`・`{$H+}`・`{$CODEPAGE UTF8}`）は、
  各ユニットの先頭の `{$IFDEF FPC}` の中だけです。
- 浮動小数点は計算に使いません（春分・秋分の式も整数に直してあります）。
  唯一 `UniDateFromDateTime` / `UniDateToDateTime` が `TDateTime` を受け渡しますが、日付の部分を取り出す・作るだけです。

## 文字列の型

**`UnicodeString`（UTF-16）に統一しています。** `string` ではなく `UnicodeString` と書いてあります
（Delphi の `string` は UnicodeString ですが、Free Pascal の `{$H+}` では AnsiString になるため）。
理由は、Delphi の既定の型であること、Java 版の `String`（UTF-16）と文字の数え方が同じで、
正解表の結果をそのまま比べられること。

- 位置（`EHikariKitTextError.Index`・`TCp932.FindNonCp932`）は **コードポイント単位**（𠮷 のようなサロゲートペアは 1 文字）。
- UTF-8 の `UTF8String` で受けたい場合は、`UnicodeString(S)` に変えて渡してください。
- ソースファイルは **UTF-8（BOM つき）**。Delphi は BOM があると UTF-8 として読みます。
  編集するときも BOM を落とさないでください（落とすと日本語の文字列定数が化けます）。

## 使い方

```pascal
uses HikariKit.Common, HikariKit.Dates, HikariKit.Text, HikariKit.Number;

var
  Cal: TBusinessCalendar;
  D: TUniDate;
begin
  // 日付（年月日だけ。時刻やタイムゾーンに左右されない）
  D := UniDate(2019, 5, 1);                       // 存在しない日付は例外（INVALID）
  Writeln(TWareki.Format(D));                     // 令和元年5月1日
  Writeln(TWareki.Format(D, wsAlphaPad));         // R01.05.01
  D := TWareki.Parse('Ｒ１．５．１');              // 全角・略記も読める
  Writeln(THolidays.NameOf(UniDate(2026, 1, 12))); // 成人の日（祝日でなければ空文字列）
  Cal := TBusinessCalendar.Government;            // 土日祝＋12/29〜1/3 が休み
  D := Cal.AddBusinessDays(UniDate(2026, 12, 25), 3);
  D := Cal.PaymentDate(UniDate(2026, 12, 5), 20, 1, 10, adjFollowing); // 20日締め翌月10日払い
  Writeln(TAges.Age(UniDate(2000, 2, 29), UniDate(2026, 12, 10)));

  // 文字
  Writeln(TKana.ToHankaku('ＡＢＣ　ガギグ', KANA_ALL));
  Writeln(TZengin.ToZengin('ヤマダ　タロウ', False));          // 全銀フォーマット用の半角カナ
  Writeln(TZengin.AccountName('株式会社ユウチヨシヨウジ', False)); // ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
  Writeln(TCp932.FindNonCp932('髙〜'));                          // CP932 で表せない最初の位置

  // 番号
  Writeln(TCheckDigits.IsValidMyNumber('123456789018'));
  Writeln(TPhoneNumbers.FormatPhone('０３－１２３４－５６７８'));   // 03-1234-5678
  Writeln(TPublicCodes.IsValidLocalGovernmentCode('131016'));
end.
```

### 金額・ファイル形式・税金（2 回目）

```pascal
uses HikariKit.Common, HikariKit.Dates, HikariKit.Money, HikariKit.ZenginFile, HikariKit.Tax;

var
  Lines: TTaxLineArray;
  Totals: TRateTotalArray;
  H: TZenginHeader;
  Ts: TZenginTransferArray;
  Bytes: TUniBytes;
  C: TZenginContents;
begin
  // 金額（すべて Int64 の円。浮動小数点は使わない）
  Writeln(TConsumptionTax.TaxOfNet(1234, 10, rmDown));          // 123（外税）
  Writeln(TConsumptionTax.TaxInGross(1100, 10, rmHalfUp));      // 100（内税。税込 1,100 に含まれる税）
  Writeln(TConsumptionTax.RoundDiv(25, 10, rmHalfEven));        // 2（銀行型の丸め）
  SetLength(Lines, 2);
  Lines[0] := TaxLine(10, 1000);
  Lines[1] := TaxLine(8, 500);
  Totals := TConsumptionTax.Invoice(Lines, False, rmDown);      // 税率ごとに 1 回だけ端数処理（10% → 8% の順）
  Writeln(Totals[0].Rate, ' ', Totals[0].Net, ' ', Totals[0].Tax, ' ', Totals[0].Gross);
  Writeln(TKanjiNumbers.ToKanji(12345));                         // 一万二千三百四十五
  Writeln(TKanjiNumbers.ReceiptAmount(12345));                   // 金壱万弐千参百四拾五円也
  Writeln(TKanjiNumbers.WithCommas(-1234567));                   // -1,234,567

  // 全銀の振込ファイル（120 桁・総合振込 21／給与振込 11／賞与振込 12）
  H := NewZenginHeader;                                          // 種別 21・コード区分 0・預金種目 1 が入っている
  H.ClientCode := '1234567890';  H.ClientName := 'カ）テストシヨウジ';  H.Date := '1225';
  H.BankCode := '0288';  H.BranchCode := '220';  H.AccountNumber := '5000001';
  SetLength(Ts, 1);
  Ts[0] := NewZenginTransfer;
  Ts[0].BankCode := '0288';  Ts[0].BranchCode := '110';  Ts[0].AccountNumber := '8000001';
  Ts[0].ReceiverName := 'ヤマダ　タロウ';  Ts[0].Amount := '100000';
  Bytes := TZenginTransferFile.Write(H, Ts);                     // 改行は既定で CRLF。nlLf・nlNone も選べる
  C := TZenginTransferFile.Read(Bytes);                          // トレーラーの件数・合計が合わなければ例外
  Writeln(C.Transfers[0].ReceiverName);                          // ﾔﾏﾀﾞ ﾀﾛｳ（半角カナ）

  // 税金（円。0 以上 1,000 兆円未満）
  Writeln(TIncomeTax.IncomeTax(5000000));                        // 所得税（速算表）
  Writeln(TIncomeTax.WithholdingOnRemuneration(100000));         // 報酬の源泉徴収（10.21%）
  Writeln(TRetirementIncome.Withholding(5000000, 10, rkNormal, False));
  Writeln(TGiftTax.GiftTax(5000000, 0));                         // 贈与税（一般贈与）
  Writeln(TLateTax.LateTax(1000000, UniDate(2026, 3, 16), UniDate(2026, 3, 16), UniDate(2026, 4, 15))); // 延滞税
  Writeln(TStampTax.StampTax(skNo2, True, 3000000, UniDate(2026, 12, 8)));   // 印紙税（金額なしは HasAmount=False）
  Writeln(TSimplifiedTax.DeemedPurchaseRate(5));                 // みなし仕入率 50
end.
```

- 消費税・端数処理は `TRounding`（`rmDown` / `rmHalfUp` / `rmUp` / `rmHalfEven`）。番号との変換は `RoundingOfCode` / `RoundingCode`。
- 範囲外の金額・不正な税率などは `EHikariKitMoneyError`、税金は `EHikariKitTaxError`、ファイルは `EHikariKitFileError`
  （`RecordNo`＝何レコード目か、`Field`＝どの項目か）。いずれも `Kind` は `ukInvalid`。
- 全銀ファイルの名前（委託者名・受取人名など）は、ひらがな・全角カナ・小文字を半角カナ（全銀カナ）に自動変換します。
  桁数を超えると切り詰めずにエラー。読み込みで返る名前は後ろの空白を除いた半角カナ、数字は 0 埋めのままです。
- 延滞税の割合は 2027 年分まで（それ以後は `EHikariKitTaxError`）。

### 法律・医療・金融・名寄せ（3 回目）

```pascal
uses HikariKit.Common, HikariKit.Dates, HikariKit.Law, HikariKit.Medical, HikariKit.Finance, HikariKit.Nayose;

var
  Ch: TDescendantArray;
  Sib: TSiblingArray;
  Rows: TLoanRowArray;
  P: TCompanyParts;
begin
  // 法律（利率は 0.01% 単位。300 = 年 3%）
  Writeln(DateToIso(TPeriod.EndOf(UniDate(2026, 1, 31), 1, puMonth)));            // 2026-02-28（応当日が無ければ月末）
  Writeln(DateToIso(TPeriod.EndOf(UniDate(2026, 12, 25), 1, puWeek, False, hrCivil)));
  Writeln(DateToIso(TDeadlines.CoolingOffDeadline(UniDate(2026, 12, 8), coDoorToDoor)));  // 受け取った日を 1 日目に 8 日
  Writeln(TInterest.LegalRate(UniDate(2026, 12, 10), False));                      // 300
  Writeln(TInterest.Interest(1000000, 300, UniDate(2026, 1, 1), UniDate(2026, 12, 31), False)); // 30000
  Writeln(TCourtFee.SuitFee(3000000, cfNewPaper, 1));
  // 相続人（子・兄弟姉妹の系統は自分で作って Free する）。子 2 人のうち 1 人は亡くなっていて孫が 2 人
  Ch := nil;
  SetLength(Ch, 2);
  Ch[0] := TDescendant.Alive;
  Ch[1] := TDescendant.Predeceased([TDescendant.Alive, TDescendant.Alive]);   // 渡した孫は Ch[1] が持ち主
  Sib := nil;
  try
    Writeln(FractionToStr(TInheritance.LegalShares(True, Ch, 0, Sib)[2].Part));  // 配偶者あり。孫の分 1/8
  finally
    FreeDescendants(Ch);
  end;

  // 医療
  Writeln(TCopayment.Ratio(UniDate(1950, 4, 1), UniDate(2026, 12, 10), icGeneral));   // 10（75 歳以上）
  Writeln(TCopayment.Copay(12345, 30));                                                // 窓口負担（円）
  Writeln(THighCostMedical.Limit(UniDate(2026, 9, 1), htUnder70U, 1000000, False));
  Writeln(TMedicalCodes.IsValidFacilityCode('34', '0712362'));

  // 金融
  Writeln(TDepositTax.NationalTax(10000));                                   // 1531（15.315%）
  Writeln(TDailyInterest.Interest(1000000, 100, UniDate(2026, 1, 1), UniDate(2026, 12, 31), True, False));
  Rows := TLoan.Annuity(30000000, 150, 420);                                 // 元利均等（月額は最小の整数円）
  Writeln(Rows[0].Payment, ' ', Length(Rows));

  // 名寄せ（文字は符号位置で扱うので 𠮷 も 1 文字）
  Writeln(TNayose.NormalizeText('ＡＢＣ　ａｂｃ', NAYOSE_STANDARD));         // ABCABC
  Writeln(TNayose.NormalizeCompany('（株）サンプル商事', NAYOSE_STANDARD, NAYOSE_CORP_REMOVE));
  P := TNayose.CompanyParts('サンプル商事株式会社');                         // P.CorpType=1・P.Position=2・P.Body='サンプル商事'
  Writeln(TNayose.NormalizeAddress('東京都架空区サンプル町一丁目二番三号', NAYOSE_STANDARD));
end.
```

- 例外は `EHikariKitLawError`・`EHikariKitMedicalError`・`EHikariKitFinanceError`・`EHikariKitNayoseError`（いずれも `Kind` は `ukInvalid`）。
  法定利率が未定の時期（令和 11 年 4 月 1 日以後）・高額療養費の表が無い診療月・範囲外の元本や回数・`flags`（0〜255）や `corp_mode`（0〜2）の範囲外などで出ます。
- 法律の `TDescendant` は **クラス**です（子の系統は入れ子の木なので）。`TDescendant.Predeceased([...])` に渡した子は親が持ち主になり、
  親を `Free` すると中も解放されます。最上位の配列は `FreeDescendants(Ch)` で解放してください。`TSibling` は値型の `record`（`SiblingAlive`・`SiblingPredeceased`）。
- 相続分は `TFraction`（`Num`/`Den`。`Fraction(1, 2)`・`FractionAdd`・`FractionMultiply` … `FractionToStr` で `1/4`）。ラベルは `TShare.Code`（`spouse`・`c1`・`c2.1`・`a1`・`b1`）。
- 医療の所得区分は `THighCostTier`（番号との変換は `HighCostTierOfCode` / `HighCostTierCode`）、自己負担の所得は `TIncomeClass`。
- `TLoan.Annuity` は返済額を指定する形（4 引数目）もあります。`TLoanRow` は `Number`・`Payment`・`Principal`・`Interest`・`Balance`。
- 名寄せの定数は `NAYOSE_WIDTH`・`NAYOSE_COMPAT`・`NAYOSE_KANJI`・`NAYOSE_SPACE`・`NAYOSE_CASE`・`NAYOSE_HYPHEN`・`NAYOSE_SYMBOL`・`NAYOSE_KANA_LOOSE`
  （`NAYOSE_STANDARD` = 63、`NAYOSE_LOOSE` = 255）と `NAYOSE_CORP_KEEP`・`NAYOSE_CORP_REMOVE`・`NAYOSE_CORP_UNIFY`。
  表は初めて使うときに読み込みます（複数のスレッドから同時に初めて呼ぶ場合は、先に 1 度呼んでおいてください）。

### エラー

すべて `EHikariKitError`（`Kind` が `ukRange` / `ukInvalid` / `ukParse`）の子クラスです。

| 例外 | 使うところ |
|---|---|
| `EHikariKitDateError` | 日付。`Kind` で RANGE（範囲外）・INVALID（存在しない日付）・PARSE（読めない）が分かる |
| `EHikariKitTextError` | 文字。`Index` に変換できなかった文字の位置 |
| `EHikariKitNumberError` | 番号。検査用数字を計算できない入力 |

エラーの文の末尾には、確かめる引数の名前と値の形が付きます（例 `[HK-LAW-0012] 訴額が不正です（引数 amount: 負の数）`）。
金額・日付・文字列は値を書かず形だけ（個人情報になり得るため）、区分の番号・人数・桁数などは値を書きます。決まりは `docs/error-detail.md`。
付けているのは `HikariKit.Common` の `LookDetail` です（公開の関数の本体を `try … except … raise` で包み、エラーのときだけ値の形を組み立てます）。
Free Pascal を Unix で使うときは、プログラムの uses の先頭に `cwstring` を入れてください（無いと、文の日本語が `?` になります）。

Java の `null` に当たるものは、文字列では空文字列にしています（`THolidays.NameOf` が祝日でない日に `''`、
`TPublicCodes.PrefectureName` が不正なコードに `''`）。`TZengin.FindAbbreviation` は見つかったかを戻り値で返します。

### Java 版との違い

- 名前は Delphi の流儀（`TWareki.Format`・`TBusinessCalendar.AddBusinessDays` など）。意味は Java 版と 1 対 1。
- `LocalDate` の代わりに `TUniDate`（`UniDate(Y, M, D)` で作る。`DateToIso`・`ParseIsoDate`・`DatePlusDays`・`DateDayOfWeek` など）。
- `BusinessCalendar` は値型の `record`（コピーしても元は変わらない。`Free` は要らない）。
- `Wareki.Style` は `TWarekiStyle`（`wsKanji` / `wsKanjiNum` / `wsAlpha` / `wsAlphaPad`）、
  `Adjust` は `TAdjust`（`adjNone` … `adjModifiedPreceding`）、`Era` は `TEra`（`eraMeiji` … `eraReiwa`）。
- 2 回目のモジュールの名前: Java の `money.Tax` は `TConsumptionTax`（`Tax.round` は `RoundDiv`。Pascal の `Round` と紛れないため）、
  `file.ZenginTransferFile` は `TZenginTransferFile`（ユニット名は `HikariKit.ZenginFile`。`File` が予約語のため）。
  `Header` / `Transfer` は値型の `record`（`NewZenginHeader` / `NewZenginTransfer` で既定値入りを作る）。
  Java の `null`（金額の記載なしの印紙税）は `HasAmount: Boolean` の引数に、`Contents` は `TZenginContents` record に。
- Java の `BigInteger` を使う 2 か所（贈与税の按分・延滞税の 本税×割合×日数）は、`HikariKit.Tax` の `MulDiv64(A, B, C)`
  （A×B÷C。2 進の筆算で、途中の積が Int64 を超えても正確。結果が Int64 に収まらなければ例外）に置き換えています。
  金額モジュールは最大でも 10^15×100 なので Int64 に収まり、128 ビット相当は要りません。
- 3 回目のモジュールの名前: Java の `law.Period.end` は `TPeriod.EndOf`（`end` が予約語に近いため）、`Deadlines.CoolingOffKind` は `TCoolingOffKind`（`coDoorToDoor` …）、
  `Copayment.Income` は `TIncomeClass`、`CourtFee.Kind` は `TCourtFeeKind`、`Inheritance.Share.label()` は `TShare.Code`（`Label` が予約語のため）、
  `CompanyParts.getType()` は `TCompanyParts.CorpType`。Java の `BigInteger`（日割り利息・月利の 元本×利率×日数 ÷ 定数）は `HikariKit.Wide.MulDivMod64`（商と余りを
  64 ビットを超える積でも正確に求める）に置き換えています。名寄せの表は Java の `NayoseTables`（文字列の配列）と同じ行の形で
  `HikariKit.Nayose.Tables`（`tools/embed_nayose_delphi.py` が生成。1 行 1 要素にして Delphi の 1 行の長さの制限を避け、二分探索のため符号位置の昇順に並べてあります）。
- Java 版テストの「CP932 の表を Java の MS932 と全コードポイントで突き合わせる」は、Pascal に MS932 が無いので、
  表の立っているビットの数（9397）と代表的な文字の検査に置き換えています。

## 日付の拡充（日付の計算・読み書き・会社のカレンダー・旧暦）

4 つのユニット（`HikariKit.DatesCalc`・`DatesText`・`DatesCalendar`・`Koyomi`）。仕様は `docs/dates-ext.md`・`docs/koyomi.md`、正解は共通の正解表
（`tests/vectors/dates_ext_*.tsv`・`koyomi_*.tsv`）。手本は Python 版（`python/hikarikit/dates_calc/` など）。

- 日付は `TUniDate`（`HikariKit.Dates`）で受け渡し、中では 0001-01-01 を 1 とする通日（`Int64`）で計算します（先発グレゴリオ暦。範囲は 0001-01-01〜9999-12-31、外は RANGE）。
  `DatesText`・`DatesCalendar`・`Koyomi` は `HikariKit.Dates` を直接 uses せず、`HikariKit.DatesCalc` の別名の型（`TCalcDate` = `TUniDate`・`ECalcDateError` = `EHikariKitDateError`・`TCalcTable`）を使います。
  同じ型なので、`TUniDate` や `EHikariKitDateError` のまま渡す・受けることができます。整数の引数・戻り値は `Int64`。浮動小数点は使いません。
- エラーは `EHikariKitDateError`（`Kind` が `ukRange`・`ukInvalid`・`ukParse`）。会社のカレンダーの定義の誤りだけ `EHikariKitCalendarError`（`Where` に場所。場所が無い誤りは `HasWhere = False`）。
- 値が無い戻り値（休みの理由・節気の名前）は、`ClosedReason`・`SolarTerm` が `Boolean`（無ければ `False`）と `out` の引数で返します。
- 一覧・表は配列で返します（`TUniDateArray`・`TUniStringArray`・`TCalcInt64Array`・`TCalcTable`）。一覧と営業日を探す日数は 3,700 まで（超えると RANGE）。
- 文字列の比較・並べ替えは言語の `CompareStr` に頼らず、同じ（序数の）比較か整数の比較だけです。
- 旧暦の表は `HikariKit.Koyomi.Tables`（`python3 tools/embed_koyomi.py --lang delphi` が `tests/vectors/koyomi_table_*.tsv` から生成。手で編集しない。`--check` で最新か確かめる）。
  1 行 1 要素の `UnicodeString` の定数の配列で、初回の呼び出しで 1 回だけ読みます（`TCriticalSection` で守る）。旧暦の日付は朔の日の表を二分探索します。

```pascal
uses HikariKit.Dates, HikariKit.DatesCalc, HikariKit.DatesText, HikariKit.DatesCalendar, HikariKit.Koyomi;

var D: TUniDate; Reason, Term: UnicodeString;
begin
  D := UniDate(2026, 12, 10);
  Writeln(TDateCalc.WeekdayName(D, TDateCalc.NAME_LONG));                 // 木曜日
  D := TDateCalc.AddMonths(UniDate(2026, 1, 31), 1);                      // 2026-02-28（月末は丸める）
  D := TDateText.ParseDate('令和8年1月5日（月）');                        // 2026-01-05
  Writeln(TDateText.FormatDate(D, 'ggge年m月d日(aaa)'));                   // 令和8年1月5日(月)
  D := TCompanyCalendar.AddBusinessDays(UniDate(2026, 12, 25), 3, 'base=std;weekly=wed');
  if TCompanyCalendar.ClosedReason(UniDate(2026, 12, 12), 'base=std', Reason) then Writeln(Reason);   // 土曜
  Writeln(TDateCalc.ToCode(UniDate(2022, 4, 1), TDateCalc.ERA_RULE_LAW));         // 5040401（令和 4 年 4 月 1 日）
  Writeln(TDateCalc.FormatWithRule(UniDate(2020, 1, 15), 0, TDateCalc.ERA_RULE_FISCAL));   // 平成32年1月15日（年度で切り替え）
  Writeln(TKoyomi.Rokuyo(UniDate(2026, 12, 10)));                         // 赤口
  if TKoyomi.SolarTerm(UniDate(2026, 2, 4), Term) then Writeln(Term);     // 立春
end;
```

## 業務ロジックの拡充（第 4 期。共通部品と業務のモジュール）

共通部品 `HikariKit.Bizcore`（エラー `EBizError`＝種類 RANGE・INVALID・PARSE・PROTOCOL と場所、端数処理 `RoundDiv`・`MulDiv`、小さな多倍長 `TBig`、
整数・小数の読み書き、spec `ParseSpec`、表 `NeedColumns`、小数の一覧の部品 `ParseDList` など。仕様は `docs/bizcore.md`・`docs/boundary-rules.md`）の上に、次のモジュールがあります。
Python 版と同じ仕様・同じ正解表（`tests/vectors/<モジュール>_*.tsv`）で、手本は `python/hikarikit/<モジュール>/` です。

| モジュール | ユニット | 主なクラス |
|---|---|---|
| 統計 | `HikariKit.Stats` | `TStats`（17 関数） |
| 順位・ABC 分析 | `HikariKit.Ranking` | `TRank`・`TAbc` |
| 期間・分類の集計 | `HikariKit.Aggregate` | `TPeriod`・`TAge`・`THistogram`・`TCross`・`TGroup`（`HikariKit.DatesTerms` に依存） |
| 比率・伸び率 | `HikariKit.Ratio` | `TRate`・`TSeries` |
| 階層（ツリー） | `HikariKit.Tree` | `TTree`（読み込み `LoadTree` は階層コードも使う） |
| 部品表 | `HikariKit.Bom` | `TBom` |
| 階層コード | `HikariKit.Hiercode` | `THierCode` |
| 帳票の組み立て | `HikariKit.Report` | `TBreak`・`TPage`・`TFormat` |
| 公務員の給与 | `HikariKit.KoumuinKyuyo`（表は `HikariKit.KoumuinKyuyo.Tables`。生成物） | `TSalary`（上の部分は公務員の 6 モジュールが共有する内部の部品） |
| 公務員の手当 | `HikariKit.KoumuinTeate` | `TFuyo`・`TJuukyo`・`TTsukin`・`TChiiki`・`TKouiki`・`TTanshin`・`TKanrei`・`TKyoshoku`・`TTokushu`・`THekichi`・`TJieikan` |
| 期末・勤勉手当 | `HikariKit.KimatsuKinben` | `TKinbenDate`・`TPeriod`・`TRatio`・`TBase`・`TAmount`・`TRate` |
| 共済の掛金 | `HikariKit.Kyousai`（表は `HikariKit.Kyousai.Tables`。生成物） | `TGrade`・`TBonus`・`TPremium`・`TRate`・`TDeduct`・`TTeiji`・`TKaigo` |
| 退職手当 | `HikariKit.TaishokuTeate` | `TService`・`TRate`・`TBasic`・`TChosei`・`TEarly`・`TJakunen`・`TNinki`・`TShoubou`・`TChoshu` |
| 特別職 | `HikariKit.Tokubetsushoku` | `TKimatsu`・`TExpense`・`TReduction`・`TTerm`・`TElection`・`TKaikei`・`TSenkyo`・`TDan` |
| 社会保険・給与計算 | `HikariKit.Shaho`（表は `HikariKit.Shaho.Tables`。生成物） | `TGrade`・`TRate`・`TPremium`・`TBonus`・`TTax`・`TJumin`・`TWage`・`TAvgWage`・`TLeave` |
| 在庫 | `HikariKit.Zaiko` | `TCost`・`TAllocate`・`TShelf`・`TUnit`・`TReorder`・`TFlow` |
| 決済 | `HikariKit.Kessai` | `TCard`・`TFee`・`TInstall`・`TRefund`・`TSettle` |
| 通販 | `HikariKit.Tsuhan` | `TShip`・`TPoint`・`TCoupon`・`TDiscount`・`TOrder`・`TReturn`・`TSubscribe`（`HikariKit.Allocate` に依存） |
| 予約 | `HikariKit.Yoyaku` | `TSlot`・`TCancel`・`TFee`・`TStay`・`TTax` |
| 複利・積立 | `HikariKit.Compound` | `TCompoundInterest`・`TCompoundDeposit`・`TCompoundSaving`（利率は 0.001% 単位。理論の計算は `TBig`） |
| 時刻 | `HikariKit.Time` | `TClock`・`TDuration`・`TDateTimeCalc` |
| 締め・支払い・契約の期間 | `HikariKit.DatesTerms` | `TTerms`・`TContract`・`TProrate`・`TRecur` |
| 勤怠 | `HikariKit.Kintai` | `TWork`・`TLimit`・`TPay`・`TLeave` |
| 文字コード | `HikariKit.Encoding`（表は `HikariKit.Encoding.Tables`。生成物） | `TConvert`・`TUtf8`・`TUtf16`・`TBom`・`TEncCp932`・`TEbcdic`・`TCustom` |
| 文字の検査 | `HikariKit.TextCheck` | `TKind`・`TClean` |
| 固定長 | `HikariKit.Fixed` | `TWidth`・`TPad`・`TRecord` |
| CSV・TSV | `HikariKit.Csv` | `TCsvLine`・`TCsvSheet`・`TCsvCell` |
| 数の書き方 | `HikariKit.Numtext` | `TNumParse`・`TNumKanji`・`TNumFormat`・`TNumFixed` |
| 按分・単価 | `HikariKit.Allocate` | `TSplit`・`TPrice`・`TAverage` |
| 金種 | `HikariKit.Kinshu` | `TKinshuCount`・`TKinshuDenoms` |
| 10 進の形式 | `HikariKit.DecimalFormat` | `TPacked`・`TZoned`・`TBinary` |
| 単位 | `HikariKit.Units` | `TUnitsArea`・`TUnitsLength`・`TUnitsMass`・`TUnitsVolume` |
| データ移行の変換 | `HikariKit.Migrate`（内部の共通部品 `Mig…` を含む） | `TMigrateValue`・`TMigrateConvert` |
| コード変換表 | `HikariKit.Codemap` | `TCodeMap` |
| 移行の照合 | `HikariKit.ReconcileTotals`（SHA-256 は自前） | `TTotals` |
| 差分の抽出 | `HikariKit.Delta` | `TDiff` |
| 入力の検査 | `HikariKit.Validate` | `TValueCheck`・`TRuleCheck`・`TTableCheck` |
| 自治体・公務の共通部品（内部） | `HikariKit.Jichitai` | 関数 `Jc…`（利用者が直接呼ぶ関数は無い） |
| 地方税 | `HikariKit.Chihouzei` | `TChzRound`・`TChzInstallments`・`TChzResident`・`TChzKotei`・`TChzKei`・`TChzDelay`・`TChzDue` |
| 国民健康保険 | `HikariKit.Kokuho` | `TKokuhoLimit`・`TKokuhoReduction`・`TKokuhoChild`・`TKokuhoKouki`・`TKokuhoAssess`・`TKokuhoKaigo` |
| 福祉 | `HikariKit.Fukushi` | `TFukushiJidou`・`TFukushiFuyou`・`TFukushiHoiku`・`TFukushiKaigo` |
| 行政手続 | `HikariKit.Gyousei` | `TGyDisclosure`・`TGyAppeal`・`TGySuffrage`・`TGyDocno` |
| 収納 | `HikariKit.Shuunou` | `TShCvs`・`TShPayeasy`・`TShElqr`・`TShKoufuri` |

- 引数・戻り値は Python 版の関数と 1 対 1（整数は `Int64`、日付は `TCalcDate`＝`TUniDate`、表は `TBizTable`＝`array of TUniStringArray`、一覧は `TUniStringArray`・`TI64Array`）。
  メソッド名は PascalCase（`stats.basic.weighted_mean` → `TStats.WeightedMean`）。Pascal の予約語と重なる名前だけ `Of_`・`Unit_` のように後ろに `_` を付けています。
- 答えの値が無いとき（Python の `None`）は、文字列・一覧・表は `NULL_STR` 系の目印（`NullList`・`NullTable`）、整数は `NULL_INT`、日付は年 0 で返し、実行役が `!NULL` にします。
- 2 乗の和・積の和など 64 ビットを超える途中の計算は、自前の多倍長 `TBig`（32 ビットずつの配列）で行い、答えが 64 ビットに入るなら正しい答えを返します。浮動小数点は使いません。
- 表の埋め込み: 俸給表・共済の等級（`tools/embed_koumuin_tables.py`）と社会保険の料率・源泉徴収税額表（`tools/embed_shaho_tables.py`）が `.Tables.pas` を書きます（手で編集しない。`--check` で最新か確かめる）。
- テストは `tests/HikariKit.WireVectors.pas`（正解表の行を実行役 `RunnerCore.HandleLine` に渡して答えを比べる共通部品）と、モジュールごとの `tests/Test<名前>.pas`。
  `build.sh` は検索パスに `runner/src` を足してあります。
- 文字コード（`encoding`）の表（CP932・EBCDIC）は `tools/embed_encoding.py` が `src/HikariKit.Encoding.Tables.pas` に書く（手で編集しない。`--check` で最新か確かめる）。
  EBCDIC の表は ICU のデータ（Unicode License v3）。ソースの先頭に権利表示がある（`LICENSE-THIRD-PARTY.md` の 5）。変換は埋め込んだ表だけで行い、OS の変換機能は使わない。
- 実行役の性能: 表・一覧の読み書きは件数に比例する時間で行う（入金消込 10 万行 0.96 秒 → 0.19 秒、100 万行 58.6 秒 → 2.1 秒）。長い 1 行の読み取りを頭から調べ直さない・文字列の組み立てを倍々の容量で行う・関数の表は二分探索。

## ビルドとテスト

```sh
./build.sh          # コンパイル → 正解表の全件照合
./build.sh clean
```

`build.sh` は Free Pascal を次の順に探します。

1. 環境変数 `FPC`
2. `PATH` の `fpc`
3. Docker（イメージ `hikarikit-fpc:bookworm`。無ければ `debian:bookworm` に `apt install fpc` して作る。
   リポジトリは読み取り専用でマウントし、コンテナの中の作業用コピーでビルド・実行するので、ホストには何も書かない）

正解表の場所は環境変数 `HIKARIKIT_VECTORS`（既定 `../tests/vectors`）。

### モジュールの足し方（2 回目以降）

1. `src/HikariKit.<名前>.pas` を作る（先頭に `{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}`）。
2. `tests/Test<名前>.pas` を作り、`initialization` で `RegisterTest('名前', 手続き)` する（`TestDates.pas` が手本）。
3. `tests/HikariKitTests.dpr` の `uses` に `Test<名前>` を足す。

`build.sh` は変えなくて構いません（`src/` と `tests/` を検索パスにして `tests/HikariKitTests.dpr` をコンパイルします）。
埋め込みデータは `python3 ../tools/embed_more_delphi.py` が生成します（手で編集しない）。

## 実行役（`runner/`）

適合テスト（`tools/runner_conformance.py`）・テスト実施ツール（`hikarikit-test`）が関数を呼ぶための小さなプログラム。取り決めは `docs/runner-protocol.md`。
標準入力から 1 行ずつ読み、1 行ずつ返します（UTF-8・LF）。外部ライブラリ・JSON は使いません。

```sh
sh runner/build.sh      # runner/build/hikarikit-runner を作る（Free Pascal が無ければ Docker の中でビルド）
sh runner/run.sh        # 起動（ネイティブで作ったときはそのまま、Docker で作った Linux 版は Docker の中で動かす）
```

- `runner/src/RunnerCore.pas`（値の読み書き・関数の表・1 行の処理・標準入出力）と、モジュールごとの `RunnerDates.pas` … `RunnerNayose.pas`。
  各ユニットが `initialization` で関数を登録します。
- **`delphi/src/` にあるモジュールのユニットだけ**をビルドに入れます（Pascal の `uses` は静的なので、`build.sh` が `build/HikariKitRunner.dpr` を作ります）。
  組み立てで一部のモジュールだけ書き出したフォルダでも動き、入っていないモジュールの関数は `!PROTOCOL` で断ります（`!hello` と `!list` の数も合います）。
- 日付は `RunnerCore` では自前の `TRunDate` で持ち、`RunnerDateConv` が `TUniDate` に直します（日付のモジュールが無くても `RunnerCore` が通るように）。
- 適合テスト: `python3 tools/runner_conformance.py --strict -- sh delphi/runner/run.sh`
  （Docker で作った場合は `-- docker run -i --rm -v <delphi/runner/build の絶対パス>:/r:ro hikarikit-fpc:bookworm /r/hikarikit-runner` でも同じ）。
- 手で Delphi（RAD Studio）でビルドするときは、`build/HikariKitRunner.dpr`（`build.sh` が作る）を開くか、同じ形の dpr を作って検索パスに `src` と `runner/src` を足します。

## Delphi（RAD Studio）で使う

1. `src/` を、プロジェクトの検索パス（Project > Options > Delphi Compiler > Search path）に足す。
   または `src/*.pas` をプロジェクトに追加する。
2. `uses` に `HikariKit.Dates` などを書く。
3. テストを流すときは `tests/HikariKitTests.dpr` を開いて（検索パスに `src` と `tests` を足して）実行する。
   コンソールに UTF-8 で出すので、Windows では先に `chcp 65001` するか、Windows Terminal を使う。
   正解表の場所は環境変数 `HIKARIKIT_VECTORS`、または実行時のフォルダから見て `../tests/vectors`。

## 検証の状況

- Free Pascal 3.2.2（Linux/aarch64、Docker の debian:bookworm）で全件合格（日付の拡充の 4 モジュール込みで 88 本・31,781 件）。実行役も同じ環境で適合テスト 187 関数・33,673 件が全件合格。
- **Delphi の実機では確かめていません。** Delphi で通るように、FPC 独自の機能・総称型・インライン変数・`Exit(値)`・
  `for in` を使わず、`record` のメソッド・`class function` は Delphi 2010 以降で使える範囲にしています。
  確かめたいのは、(1) UTF-8 BOM つきソースの日本語定数、(2) 1 万文字を超える文字列定数（CP932 の表。100 文字ずつ連結）、
  (3) コンソールの UTF-8 出力、(4) `class function ...; static;` つきの record。

## 突合・入金消込・同一判定

突合（`tsugo`）・入金消込（`shokomi`）・同一判定（`doitsu`）のモジュールは `src/HikariKit.Tsugo.pas`・`HikariKit.Shokomi.pas`・`HikariKit.Doitsu.pas` にあります（COBOL・SQL 以外の言語と同じ仕様・同じ正解表）。
同一判定の呼び方: `TScore.Pair`・`TCluster.Group`・`TCluster.Pairs`（結果は `TPairScore`・`TGroupRow`・`TPairRow`。例外 `EHikariKitDoitsuError`）。仕様と使用例は `docs/tsugo.md`・`docs/shokomi.md`・`docs/doitsu.md`（配布物では `説明書_突合モジュール.md` など）。
