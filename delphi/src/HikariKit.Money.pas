{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 金額モジュール（Java 版 com.mileagetechno.hikarikit.money の Object Pascal 版）。
  端数処理・消費税（外税・内税・インボイス）・漢数字と大字・3 桁区切り。
  すべて整数（Int64・円）で計算し、浮動小数点は使わない。 }
unit HikariKit.Money;

interface

uses
  SysUtils, HikariKit.Common;

type
  { 範囲外の金額・不正な税率や端数処理の指定（Kind は ukInvalid） }
  EHikariKitMoneyError = class(EHikariKitError);

  { 端数処理の方法。番号は C 版・COBOL 版などと同じ }
  TRounding = (
    rmDown,      // 切り捨て（0 に近いほうへ。-1.5 → -1）
    rmHalfUp,    // 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
    rmUp,        // 切り上げ（0 から遠いほうへ。-1.2 → -2）
    rmHalfEven   // 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
  );

  { インボイスの明細 1 行（税率と金額） }
  TTaxLine = record
    Rate: Integer;
    Amount: Int64;
  end;
  TTaxLineArray = array of TTaxLine;

  { 税率ごとの合計 }
  TRateTotal = record
    Rate: Integer;
    Net: Int64;    // 税抜の合計
    Tax: Int64;    // 消費税
    Gross: Int64;  // 税込の合計
  end;
  TRateTotalArray = array of TRateTotal;

const
  { 扱う金額の絶対値の上限（この値未満） }
  MONEY_LIMIT = Int64(1000000000000000);

{ 端数処理の番号（0〜3）→ TRounding。範囲外は EHikariKitMoneyError }
function RoundingOfCode(Code: Integer): TRounding;
{ TRounding → 番号 }
function RoundingCode(Mode: TRounding): Integer;
{ 明細 1 行を作る }
function TaxLine(Rate: Integer; Amount: Int64): TTaxLine;

type
  { 消費税と端数処理（Java 版の money.Tax）。金額の絶対値は 1,000 兆円未満、税率は 0〜100（%）の整数 }
  TConsumptionTax = class
  public
    { Numerator / Denominator を端数処理して整数にする（Denominator は正。Java 版 Tax.round） }
    class function RoundDiv(Numerator, Denominator: Int64; Mode: TRounding): Int64;
    { 税抜金額の消費税（外税）。税込は Net ＋ 戻り値 }
    class function TaxOfNet(Net: Int64; Rate: Integer; Mode: TRounding): Int64;
    { 税抜 → 税込 }
    class function GrossOfNet(Net: Int64; Rate: Integer; Mode: TRounding): Int64;
    { 税込金額に含まれる消費税（内税）＝ Gross × Rate ÷ (100 + Rate)。税抜は Gross − 戻り値 }
    class function TaxInGross(Gross: Int64; Rate: Integer; Mode: TRounding): Int64;
    { 税込 → 税抜 }
    class function NetOfGross(Gross: Int64; Rate: Integer; Mode: TRounding): Int64;
    { インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
      Inclusive が True なら明細の金額は税込、False なら税抜。戻り値は税率の大きい順（10% → 8% → …）。 }
    class function Invoice(const Lines: TTaxLineArray; Inclusive: Boolean; Mode: TRounding): TRateTotalArray;
  end;

  { 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。 }
  TKanjiNumbers = class
  public
    { 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない）。0 は「零」 }
    class function ToKanji(N: Int64): UnicodeString;
    { 大字: 12345 → 壱万弐千参百四拾五（十・百・千の前の 1 も書く）。0 は「零」 }
    class function ToDaiji(N: Int64): UnicodeString;
    { 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上） }
    class function ReceiptAmount(N: Int64): UnicodeString;
    { 3 桁区切り（-1234567 → -1,234,567） }
    class function WithCommas(N: Int64): UnicodeString;
  end;

implementation

uses
  HikariKit.Money.ErrorCodes, HikariKit.ComErrorCodes;

procedure MoneyError(const Msg, Code: UnicodeString);
begin
  raise EHikariKitMoneyError.CreateCoded(ukInvalid, Code, Msg);
end;

function RoundingOfCode(Code: Integer): TRounding;
begin
  if (Code < 0) or (Code > 3) then
    MoneyError('端数処理の番号が不正です: ' + IntStr(Code), COM_E_BAD_ENUM);
  Result := TRounding(Code);
end;

function RoundingCode(Mode: TRounding): Integer;
begin
  Result := Ord(Mode);
end;

function TaxLine(Rate: Integer; Amount: Int64): TTaxLine;
begin
  Result.Rate := Rate;
  Result.Amount := Amount;
end;

procedure CheckAmount(A: Int64);
begin
  if (A <= -MONEY_LIMIT) or (A >= MONEY_LIMIT) then
    MoneyError('金額が範囲外です（絶対値 1,000 兆円未満）', MONEY_E_AMOUNT_OUT_OF_RANGE);
end;

procedure CheckRate(Rate: Integer);
begin
  if (Rate < 0) or (Rate > 100) then
    MoneyError('税率が範囲外です（0〜100）', MONEY_E_RATE_OUT_OF_RANGE);
end;

class function TConsumptionTax.RoundDiv(Numerator, Denominator: Int64; Mode: TRounding): Int64;
var
  A, Q, R: Int64;
  Up: Boolean;
begin
  try
    if Denominator <= 0 then
      MoneyError('割る数は正にしてください', MONEY_E_DENOMINATOR_NOT_POSITIVE);
    if Numerator = Low(Int64) then
      MoneyError('範囲外です', COM_E_INT64_MIN);
    if Numerator < 0 then
      A := -Numerator
    else
      A := Numerator;
    Q := A div Denominator;
    R := A mod Denominator;
    case Mode of
      rmDown: Up := False;
      rmUp: Up := R > 0;
      rmHalfUp: Up := R >= Denominator - R; // 2R >= D（桁あふれしない書き方）
    else
      Up := (R > Denominator - R) or ((R = Denominator - R) and (Q mod 2 = 1));
    end;
    if Up then
      Result := Q + 1
    else
      Result := Q;
    if Numerator < 0 then
      Result := -Result;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TAX_ROUND, [Numerator, Denominator, RoundingCode(Mode)]);
      raise;
    end;
  end;
end;

class function TConsumptionTax.TaxOfNet(Net: Int64; Rate: Integer; Mode: TRounding): Int64;
begin
  try
    CheckAmount(Net);
    CheckRate(Rate);
    Result := RoundDiv(Net * Rate, 100, Mode);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TAX_TAX_OF_NET, [Net, Rate, RoundingCode(Mode)]);
      raise;
    end;
  end;
end;

class function TConsumptionTax.GrossOfNet(Net: Int64; Rate: Integer; Mode: TRounding): Int64;
begin
  try
    Result := Net + TaxOfNet(Net, Rate, Mode);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TAX_GROSS_OF_NET, [Net, Rate, RoundingCode(Mode)]);
      raise;
    end;
  end;
end;

class function TConsumptionTax.TaxInGross(Gross: Int64; Rate: Integer; Mode: TRounding): Int64;
begin
  try
    CheckAmount(Gross);
    CheckRate(Rate);
    Result := RoundDiv(Gross * Rate, 100 + Rate, Mode);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TAX_TAX_IN_GROSS, [Gross, Rate, RoundingCode(Mode)]);
      raise;
    end;
  end;
end;

class function TConsumptionTax.NetOfGross(Gross: Int64; Rate: Integer; Mode: TRounding): Int64;
begin
  try
    Result := Gross - TaxInGross(Gross, Rate, Mode);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TAX_NET_OF_GROSS, [Gross, Rate, RoundingCode(Mode)]);
      raise;
    end;
  end;
end;

class function TConsumptionTax.Invoice(const Lines: TTaxLineArray; Inclusive: Boolean; Mode: TRounding): TRateTotalArray;
var
  Totals: array[0..100] of Int64;
  Used: array[0..100] of Boolean;
  I, N: Integer;
  T, Tax: Int64;
begin
  try
    for I := 0 to 100 do
    begin
      Totals[I] := 0;
      Used[I] := False;
    end;
    for I := 0 to High(Lines) do
    begin
      CheckAmount(Lines[I].Amount);
      CheckRate(Lines[I].Rate);
      // 1 行 1,000 兆円未満なので 9,000 行まではあふれない
      Totals[Lines[I].Rate] := Totals[Lines[I].Rate] + Lines[I].Amount;
      Used[Lines[I].Rate] := True;
    end;
    Result := nil;
    SetLength(Result, 101);
    N := 0;
    for I := 100 downto 0 do
    begin
      if not Used[I] then
        Continue;
      T := Totals[I];
      Result[N].Rate := I;
      if Inclusive then
      begin
        Tax := TaxInGross(T, I, Mode);
        Result[N].Net := T - Tax;
        Result[N].Tax := Tax;
        Result[N].Gross := T;
      end
      else
      begin
        Tax := TaxOfNet(T, I, Mode);
        Result[N].Net := T;
        Result[N].Tax := Tax;
        Result[N].Gross := T + Tax;
      end;
      Inc(N);
    end;
    SetLength(Result, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TAX_INVOICE, [LkCount(Length(Lines)), Inclusive, RoundingCode(Mode)]);
      raise;
    end;
  end;
end;

{ ---- 漢数字 ---- }

const
  KANJI_MAX = Int64(10000000000000000);

function KanjiDigit(D: Integer; Daiji: Boolean): UnicodeString;
const
  PLAIN = '〇一二三四五六七八九';
begin
  if Daiji then
    case D of
      1: begin Result := '壱'; Exit; end;
      2: begin Result := '弐'; Exit; end;
      3: begin Result := '参'; Exit; end;
    end;
  Result := Copy(PLAIN, D + 1, 1);
end;

function BuildKanji(N: Int64; Daiji: Boolean): UnicodeString;
const
  GROUP_UNITS: array[0..3] of UnicodeString = ('', '万', '億', '兆');
  VALS: array[0..3] of Integer = (1000, 100, 10, 1);
var
  Pow: array[0..3] of Int64;
  Units: array[0..3] of UnicodeString;
  GI, K, G, D: Integer;
begin
  if (N < 0) or (N >= KANJI_MAX) then
    MoneyError('範囲外です（0 以上 1 京未満）', MONEY_E_KANJI_OUT_OF_RANGE);
  if N = 0 then
  begin
    Result := '零';
    Exit;
  end;
  Pow[0] := 1;
  Pow[1] := 10000;
  Pow[2] := 100000000;
  Pow[3] := Int64(1000000000000);
  Units[0] := '千';
  Units[1] := '百';
  Units[2] := '十';
  Units[3] := '';
  Result := '';
  for GI := 3 downto 0 do
  begin
    G := Integer((N div Pow[GI]) mod 10000);
    if G = 0 then
      Continue;
    for K := 0 to 3 do
    begin
      D := (G div VALS[K]) mod 10;
      if D = 0 then
        Continue;
      if not ((D = 1) and (K < 3) and not Daiji) then
        Result := Result + KanjiDigit(D, Daiji);
      if Daiji and (K = 2) then
        Result := Result + '拾'
      else
        Result := Result + Units[K];
    end;
    Result := Result + GROUP_UNITS[GI];
  end;
end;

class function TKanjiNumbers.ToKanji(N: Int64): UnicodeString;
begin
  try
    Result := BuildKanji(N, False);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KANJI_NUMBERS_TO_KANJI, [N]);
      raise;
    end;
  end;
end;

class function TKanjiNumbers.ToDaiji(N: Int64): UnicodeString;
begin
  try
    Result := BuildKanji(N, True);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KANJI_NUMBERS_TO_DAIJI, [N]);
      raise;
    end;
  end;
end;

class function TKanjiNumbers.ReceiptAmount(N: Int64): UnicodeString;
begin
  try
    if (N <= 0) or (N >= KANJI_MAX) then
      MoneyError('金額が範囲外です（1 以上 1 京未満）', MONEY_E_RECEIPT_AMOUNT_OUT_OF_RANGE);
    Result := '金' + ToDaiji(N) + '円也';
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, [N]);
      raise;
    end;
  end;
end;

class function TKanjiNumbers.WithCommas(N: Int64): UnicodeString;
var
  S: UnicodeString;
  First, I: Integer;
begin
  try
    if N = Low(Int64) then
      MoneyError('範囲外です', COM_E_INT64_MIN);
    if N < 0 then
      S := IntStr(-N)
    else
      S := IntStr(N);
    if Length(S) mod 3 = 0 then
      First := 3
    else
      First := Length(S) mod 3;
    Result := Copy(S, 1, First);
    I := First + 1;
    while I <= Length(S) do
    begin
      Result := Result + ',' + Copy(S, I, 3);
      Inc(I, 3);
    end;
    if N < 0 then
      Result := '-' + Result;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KANJI_NUMBERS_WITH_COMMAS, [N]);
      raise;
    end;
  end;
end;

end.
