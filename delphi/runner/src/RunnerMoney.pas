{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: money モジュール（HikariKit.Money）の関数。 }
unit RunnerMoney;

interface

implementation

uses
  HikariKit.Money.ErrorCodes, SysUtils, HikariKit.Common, HikariKit.Money, RunnerCore;

function Mode(const A: TRunArgs; K: Integer): TRounding;
begin
  Result := RoundingOfCode(ArgInt(A, K));
end;

function FRound(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TConsumptionTax.RoundDiv(ArgLong(A, 0), ArgLong(A, 1), Mode(A, 2)));
end;

function FTaxOfNet(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TConsumptionTax.TaxOfNet(ArgLong(A, 0), ArgInt(A, 1), Mode(A, 2)));
end;

function FGrossOfNet(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TConsumptionTax.GrossOfNet(ArgLong(A, 0), ArgInt(A, 1), Mode(A, 2)));
end;

function FTaxInGross(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TConsumptionTax.TaxInGross(ArgLong(A, 0), ArgInt(A, 1), Mode(A, 2)));
end;

function FNetOfGross(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TConsumptionTax.NetOfGross(ArgLong(A, 0), ArgInt(A, 1), Mode(A, 2)));
end;

function FInvoice(const A: TRunArgs): TRunValue;
var
  Rows: TRunTable;
  Lines: TTaxLineArray;
  Totals: TRateTotalArray;
  Out_: TRunTable;
  I: Integer;
  Rate: Int64;
  M: TRounding;
begin
  Rows := ArgTable(A, 0);
  M := Mode(A, 2);  // 列挙の番号が先（docs/boundary-rules.md の 4）
  Lines := nil;
  SetLength(Lines, Length(Rows));
  for I := 0 to High(Rows) do
  begin
    if Length(Rows[I]) <> 2 then
      RaiseProtocol('行は 税率|金額 の 2 列です');
    Rate := CellToInt64(Rows[I][0]);
    if (Rate < Low(Integer)) or (Rate > High(Integer)) then
      raise ERunErr.CreateCode('!INVALID', '税率が大きすぎます', MONEY_E_RATE_OUT_OF_RANGE);
    Lines[I] := TaxLine(Integer(Rate), CellToInt64(Rows[I][1]));
  end;
  Totals := TConsumptionTax.Invoice(Lines, ArgBool(A, 1), M);
  Out_ := nil;
  SetLength(Out_, Length(Totals));
  for I := 0 to High(Totals) do
  begin
    SetLength(Out_[I], 4);
    Out_[I][0] := IntStr(Totals[I].Rate);
    Out_[I][1] := IntStr(Totals[I].Net);
    Out_[I][2] := IntStr(Totals[I].Tax);
    Out_[I][3] := IntStr(Totals[I].Gross);
  end;
  Result := RvTable(Out_);
end;

function FToKanji(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKanjiNumbers.ToKanji(ArgLong(A, 0)));
end;

function FToDaiji(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKanjiNumbers.ToDaiji(ArgLong(A, 0)));
end;

function FReceipt(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKanjiNumbers.ReceiptAmount(ArgLong(A, 0)));
end;

function FWithCommas(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKanjiNumbers.WithCommas(ArgLong(A, 0)));
end;

initialization
  RegisterFn('money.tax.round', 'long long enum', 'long', FRound);
  RegisterFn('money.tax.tax_of_net', 'long int enum', 'long', FTaxOfNet);
  RegisterFn('money.tax.gross_of_net', 'long int enum', 'long', FGrossOfNet);
  RegisterFn('money.tax.tax_in_gross', 'long int enum', 'long', FTaxInGross);
  RegisterFn('money.tax.net_of_gross', 'long int enum', 'long', FNetOfGross);
  RegisterFn('money.tax.invoice', 'table bool enum', 'table', FInvoice);
  RegisterFn('money.kanji_numbers.to_kanji', 'long', 'string', FToKanji);
  RegisterFn('money.kanji_numbers.to_daiji', 'long', 'string', FToDaiji);
  RegisterFn('money.kanji_numbers.receipt_amount', 'long', 'string', FReceipt);
  RegisterFn('money.kanji_numbers.with_commas', 'long', 'string', FWithCommas);

end.
