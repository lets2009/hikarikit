{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: allocate モジュールの関数。python/runner/runner.py の _allocate() と同じ表。 }
unit RunnerAllocate;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.Allocate;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TAverage.Moving(ArgTable(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStrList(TAverage.Total(ArgTable(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TAverage.Weighted(ListStr(A, 0), ListStr(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPrice.ApplyRate(ArgLong(A, 0), ArgStr(A, 1), ArgLong(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPrice.Discount(ArgLong(A, 0), ArgLong(A, 1), ArgStr(A, 2), ArgLong(A, 3)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPrice.LineTotal(ArgStr(A, 0), ArgStr(A, 1), ArgLong(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TPrice.MarginToMarkup(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TPrice.MarkupToMargin(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPrice.PriceFromCost(ArgLong(A, 0), ArgLong(A, 1), ArgStr(A, 2), ArgLong(A, 3)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TSplit.ByRatio(ArgLong(A, 0), ArgLongs(A, 1), ArgLong(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TSplit.Discount(ArgLongs(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TSplit.Equal(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TSplit.TaxToLines(ArgLongs(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

initialization
  RegisterFn('allocate.average.moving', 'table int enum', 'table', F0);
  RegisterFn('allocate.average.total', 'table string int enum', 'list:string', F1);
  RegisterFn('allocate.average.weighted', 'list:string list:string int enum', 'string', F2);
  RegisterFn('allocate.price.apply_rate', 'long string enum', 'long', F3);
  RegisterFn('allocate.price.discount', 'long enum string enum', 'long', F4);
  RegisterFn('allocate.price.line_total', 'string string enum', 'long', F5);
  RegisterFn('allocate.price.margin_to_markup', 'string int enum', 'string', F6);
  RegisterFn('allocate.price.markup_to_margin', 'string int enum', 'string', F7);
  RegisterFn('allocate.price.price_from_cost', 'long enum string enum', 'long', F8);
  RegisterFn('allocate.split.by_ratio', 'long list:long enum', 'list:long', F9);
  RegisterFn('allocate.split.discount', 'list:long long enum', 'list:long', F10);
  RegisterFn('allocate.split.equal', 'long int enum', 'list:long', F11);
  RegisterFn('allocate.split.tax_to_lines', 'list:long int enum enum', 'table', F12);

end.
