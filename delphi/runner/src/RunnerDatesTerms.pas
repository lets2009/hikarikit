{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: dates_terms モジュールの関数。python/runner/runner.py の _dates_terms() と同じ表。 }
unit RunnerDatesTerms;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, HikariKit.Dates, RunnerCore, RunnerDateConv, RunnerBizcore,
  RunnerDatesCalendar, HikariKit.DatesTerms;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTerms.Parse(ArgStr(A, 0)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTerms.Format(ArgStr(A, 0)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TTerms.ClosingDate(UD(A, 0), ArgLong(A, 1)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvUDateList(TTerms.ClosingPeriod(UD(A, 0), ArgLong(A, 1)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvUDateList(TTerms.ClosingDates(ArgStr(A, 0), ArgStr(A, 1), ArgLong(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TTerms.FiscalMonth(UD(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvUDateList(TTerms.FiscalMonthRange(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TTerms.PaymentDate(UD(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgLong(A, 3)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvUDateList(TTerms.PaymentDates(ArgStr(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgStr(A, 3), ArgLong(A, 4)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TTerms.BillDueDate(UD(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgLong(A, 3)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TContract.ContractEnd(UD(A, 0), ArgStr(A, 1), ArgLong(A, 2)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TContract.WarrantyEnd(UD(A, 0), ArgStr(A, 1)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TContract.RenewalEnd(UD(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvUDateList(TContract.CurrentTerm(UD(A, 0), ArgStr(A, 1), UD(A, 2), ArgLong(A, 3)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TContract.NoticeDeadline(UD(A, 0), ArgStr(A, 1), ArgLong(A, 2), ArgStr(A, 3), ArgLong(A, 4)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TProrate.Prorate(ArgLong(A, 0), UD(A, 1), UD(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TProrate.ProrateBusiness(ArgLong(A, 0), UD(A, 1), UD(A, 2), ArgStr(A, 3), ArgLong(A, 4)));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := RvUDateList(TRecur.RecurNext(ArgStr(A, 0), UD(A, 1), UD(A, 2), ArgLong(A, 3), ArgStr(A, 4)));
end;

initialization
  RegisterFn('dates.terms.parse', 'string', 'string', F0);
  RegisterFn('dates.terms.format', 'string', 'string', F1);
  RegisterFn('dates.terms.closing_date', 'date long', 'date', F2);
  RegisterFn('dates.terms.closing_period', 'date long', 'list:date', F3);
  RegisterFn('dates.terms.closing_dates', 'string string int', 'list:date', F4);
  RegisterFn('dates.terms.fiscal_month', 'date int enum', 'string', F5);
  RegisterFn('dates.terms.fiscal_month_range', 'string int enum', 'list:date', F6);
  RegisterFn('dates.terms.payment_date', 'date string string enum', 'date', F7);
  RegisterFn('dates.terms.payment_dates', 'string string string string enum', 'list:date', F8);
  RegisterFn('dates.terms.bill_due_date', 'date string string enum', 'date', F9);
  RegisterFn('dates.terms.contract_end', 'date string enum', 'date', F10);
  RegisterFn('dates.terms.warranty_end', 'date string', 'date', F11);
  RegisterFn('dates.terms.renewal_end', 'date string int enum', 'date', F12);
  RegisterFn('dates.terms.current_term', 'date string date enum', 'list:date', F13);
  RegisterFn('dates.terms.notice_deadline', 'date string enum string enum', 'date', F14);
  RegisterFn('dates.terms.prorate', 'long date date enum enum', 'long', F15);
  RegisterFn('dates.terms.prorate_business', 'long date date string enum', 'long', F16);
  RegisterFn('dates.terms.recur_next', 'string date date int string', 'list:date', F17);

end.
