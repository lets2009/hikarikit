{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 金額モジュールのテスト（Java 版 MoneyVectorsTest と同じ内容）。
  全言語共通の正解表 tests/vectors の money_*.tsv で照合する。 }
unit TestMoney;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Money, HikariKit.TestKit;

function L(const S: UnicodeString): Int64;
begin
  Result := StrToInt64(string(S));
end;

{ 例外なら '!INVALID'、そうでなければ整数の文字列 }
function RunRound(Num, Den: Int64; Mode: TRounding): UnicodeString;
begin
  try
    Result := IntStr(TConsumptionTax.RoundDiv(Num, Den, Mode));
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

function RunTaxOfNet(Net: Int64; Rate: Integer; Mode: TRounding): UnicodeString;
begin
  try
    Result := IntStr(TConsumptionTax.TaxOfNet(Net, Rate, Mode));
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

function RunGross(Net: Int64; Rate: Integer; Mode: TRounding): UnicodeString;
begin
  try
    Result := IntStr(TConsumptionTax.GrossOfNet(Net, Rate, Mode));
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

function RunTaxInGross(Gross: Int64; Rate: Integer; Mode: TRounding): UnicodeString;
begin
  try
    Result := IntStr(TConsumptionTax.TaxInGross(Gross, Rate, Mode));
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

function RunNet(Gross: Int64; Rate: Integer; Mode: TRounding): UnicodeString;
begin
  try
    Result := IntStr(TConsumptionTax.NetOfGross(Gross, Rate, Mode));
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

procedure TestRound;
var
  Rows: TVectorRows;
  R, M: Integer;
begin
  Rows := ReadVectors('money_round.tsv', #9, False);
  Check(Length(Rows) > 20, 'money_round.tsv の行数');
  for R := 0 to High(Rows) do
    for M := 0 to 3 do
      CheckEq(Rows[R][2 + M], RunRound(L(Rows[R][0]), L(Rows[R][1]), RoundingOfCode(M)),
        'round ' + Rows[R][0] + '/' + Rows[R][1] + ' mode=' + IntStr(M));
end;

procedure TestTaxOfNet;
var
  Rows: TVectorRows;
  R, M: Integer;
  Net: Int64;
  Rate: Integer;
begin
  Rows := ReadVectors('money_tax.tsv', #9, False);
  Check(Length(Rows) > 20, 'money_tax.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    Net := L(Rows[R][0]);
    Rate := Integer(L(Rows[R][1]));
    for M := 0 to 3 do
    begin
      CheckEq(Rows[R][2 + M], RunTaxOfNet(Net, Rate, RoundingOfCode(M)),
        'tax ' + Rows[R][0] + ' ' + Rows[R][1] + '% mode=' + IntStr(M));
      if Copy(Rows[R][2 + M], 1, 1) <> '!' then
        CheckEq(IntStr(Net + L(Rows[R][2 + M])), RunGross(Net, Rate, RoundingOfCode(M)), 'gross ' + Rows[R][0]);
    end;
  end;
end;

procedure TestTaxInGross;
var
  Rows: TVectorRows;
  R, M: Integer;
  Gross: Int64;
  Rate: Integer;
begin
  Rows := ReadVectors('money_tax_included.tsv', #9, False);
  Check(Length(Rows) > 20, 'money_tax_included.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    Gross := L(Rows[R][0]);
    Rate := Integer(L(Rows[R][1]));
    for M := 0 to 3 do
    begin
      CheckEq(Rows[R][2 + M], RunTaxInGross(Gross, Rate, RoundingOfCode(M)),
        'taxIn ' + Rows[R][0] + ' ' + Rows[R][1] + '% mode=' + IntStr(M));
      if Copy(Rows[R][2 + M], 1, 1) <> '!' then
        CheckEq(IntStr(Gross - L(Rows[R][2 + M])), RunNet(Gross, Rate, RoundingOfCode(M)), 'net ' + Rows[R][0]);
    end;
  end;
end;

function RunInvoice(const Spec: UnicodeString; Inclusive: Boolean; Mode: TRounding): UnicodeString;
var
  Parts, X: TUniStringArray;
  Lines: TTaxLineArray;
  Totals: TRateTotalArray;
  I, N: Integer;
begin
  try
    Parts := SplitChar(Spec, ';');
    Lines := nil;
    SetLength(Lines, Length(Parts));
    N := 0;
    for I := 0 to High(Parts) do
      if Parts[I] <> '' then
      begin
        X := SplitChar(Parts[I], ':');
        Lines[N] := TaxLine(Integer(L(X[0])), L(X[1]));
        Inc(N);
      end;
    SetLength(Lines, N);
    Totals := TConsumptionTax.Invoice(Lines, Inclusive, Mode);
    Result := '';
    for I := 0 to High(Totals) do
    begin
      if I > 0 then
        Result := Result + ';';
      Result := Result + IntStr(Totals[I].Rate) + ':' + IntStr(Totals[I].Net) + ':' + IntStr(Totals[I].Tax)
        + ':' + IntStr(Totals[I].Gross);
    end;
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

procedure TestInvoice;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('money_invoice.tsv', #9, False);
  Check(Length(Rows) > 10, 'money_invoice.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][3], RunInvoice(Rows[R][0], Rows[R][1] = '1', RoundingOfCode(Integer(L(Rows[R][2])))),
      'invoice [' + Rows[R][0] + '] inclusive=' + Rows[R][1] + ' mode=' + Rows[R][2]);
end;

function RunCommas(N: Int64): UnicodeString;
begin
  try
    Result := TKanjiNumbers.WithCommas(N);
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

function RunKanji(N: Int64; Which: Integer): UnicodeString;
begin
  try
    case Which of
      0: Result := TKanjiNumbers.ToKanji(N);
      1: Result := TKanjiNumbers.ToDaiji(N);
    else
      Result := TKanjiNumbers.ReceiptAmount(N);
    end;
  except
    on E: EHikariKitMoneyError do
      Result := '!INVALID';
  end;
end;

procedure TestKanji;
var
  Rows: TVectorRows;
  R: Integer;
  N: Int64;
begin
  Rows := ReadVectors('money_kanji.tsv', #9, False);
  Check(Length(Rows) > 20, 'money_kanji.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    N := L(Rows[R][0]);
    CheckEq(Rows[R][1], RunKanji(N, 0), 'kanji ' + Rows[R][0]);
    CheckEq(Rows[R][2], RunKanji(N, 1), 'daiji ' + Rows[R][0]);
    CheckEq(Rows[R][3], RunKanji(N, 2), 'receipt ' + Rows[R][0]);
  end;
  Rows := ReadVectors('money_commas.tsv', #9, False);
  Check(Length(Rows) > 5, 'money_commas.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][1], RunCommas(L(Rows[R][0])), 'commas ' + Rows[R][0]);
end;

procedure TestOthers;
var
  Raised: Boolean;
begin
  Raised := False;
  try
    RoundingOfCode(4);
  except
    on E: EHikariKitMoneyError do
      Raised := (E.Kind = ukInvalid);
  end;
  Check(Raised, 'RoundingOfCode(4) は例外');
  Check(RunRound(1, 0, rmDown) = '!INVALID', '割る数 0 は例外');
  CheckEqInt(-2, TConsumptionTax.RoundDiv(-3, 2, rmHalfUp), '-3/2 四捨五入');
  // 端数処理の境目: 大きな数でも桁あふれしない
  CheckEqInt(High(Int64) div 2 + 1, TConsumptionTax.RoundDiv(High(Int64), 2, rmHalfUp), 'Int64 最大の半分');
end;

initialization
  RegisterTest('金額: 端数処理', TestRound);
  RegisterTest('金額: 外税', TestTaxOfNet);
  RegisterTest('金額: 内税', TestTaxInGross);
  RegisterTest('金額: インボイス', TestInvoice);
  RegisterTest('金額: 漢数字と大字・3 桁区切り', TestKanji);
  RegisterTest('金額: その他', TestOthers);

end.
