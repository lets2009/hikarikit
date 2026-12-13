{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: dates モジュール（HikariKit.Dates）の関数。 }
unit RunnerDates;

interface

implementation

uses
  SysUtils, HikariKit.Common, RunnerDateConv, HikariKit.Dates, RunnerCore;

function DateErrMap(E: Exception): UnicodeString;
begin
  if E is EHikariKitDateError then
    Result := '!' + KindName(EHikariKitDateError(E).Kind)
  else
    Result := '';
end;

{ 営業日カレンダー: 引数 F が休みの指定（OFF_*）、F+1 が会社独自の休みの日の一覧 }
function Cal(const A: TRunArgs; F: Integer): TBusinessCalendar;
var
  Base: TBusinessCalendar;
begin
  Base := TBusinessCalendar.FromFlags(ArgInt(A, F));
  Result := Base.WithClosedDays(UDates(A, F + 1));
end;

function FWarekiFormat(const A: TRunArgs): TRunValue;
var
  K: Integer;
begin
  K := ArgInt(A, 1);
  if (K < 0) or (K > Ord(wsAlphaPad)) then
    RaiseBadEnum(K);
  Result := RvStr(TWareki.Format(UD(A, 0), TWarekiStyle(K)));
end;

function FWarekiParse(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TWareki.Parse(ArgStr(A, 0)));
end;

function FHolidayName(const A: TRunArgs): TRunValue;
var
  N: UnicodeString;
begin
  N := THolidays.NameOf(UD(A, 0));
  if N = '' then
    Result := RvNull
  else
    Result := RvStr(N);
end;

function FIsHoliday(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(THolidays.IsHoliday(UD(A, 0)));
end;

function FIsBusinessDay(const A: TRunArgs): TRunValue;
var
  C: TBusinessCalendar;
begin
  C := Cal(A, 1);
  Result := RvBool(C.IsBusinessDay(UD(A, 0)));
end;

function FAddBusinessDays(const A: TRunArgs): TRunValue;
var
  C: TBusinessCalendar;
begin
  C := Cal(A, 2);
  Result := RvUDate(C.AddBusinessDays(UD(A, 0), ArgInt(A, 1)));
end;

function FAdjust(const A: TRunArgs): TRunValue;
var
  C: TBusinessCalendar;
begin
  C := Cal(A, 2);
  Result := RvUDate(C.Adjust(UD(A, 0), AdjustOfCode(ArgInt(A, 1))));
end;

function FCountBusinessDays(const A: TRunArgs): TRunValue;
var
  C: TBusinessCalendar;
begin
  C := Cal(A, 2);
  Result := RvInt(C.CountBusinessDays(UD(A, 0), UD(A, 1)));
end;

function FPaymentDate(const A: TRunArgs): TRunValue;
var
  C: TBusinessCalendar;
begin
  C := Cal(A, 5);
  Result := RvUDate(C.PaymentDate(UD(A, 0), ArgInt(A, 1), ArgInt(A, 2), ArgInt(A, 3), AdjustOfCode(ArgInt(A, 4))));
end;

function FNthBusinessDay(const A: TRunArgs): TRunValue;
var
  C: TBusinessCalendar;
begin
  C := Cal(A, 3);
  Result := RvUDate(C.NthBusinessDayOfMonth(ArgInt(A, 0), ArgInt(A, 1), ArgInt(A, 2)));
end;

function FAge(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TAges.Age(UD(A, 0), UD(A, 1)));
end;

function FSchoolEntryYear(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TAges.SchoolEntryYear(UD(A, 0)));
end;

initialization
  RegisterErrMap(DateErrMap);
  RegisterFn('dates.wareki.format', 'date enum', 'string', FWarekiFormat);
  RegisterFn('dates.wareki.parse', 'string', 'date', FWarekiParse);
  RegisterFn('dates.holidays.name_of', 'date', 'string', FHolidayName);
  RegisterFn('dates.holidays.is_holiday', 'date', 'bool', FIsHoliday);
  RegisterFn('dates.business_calendar.is_business_day', 'date int list:date', 'bool', FIsBusinessDay);
  RegisterFn('dates.business_calendar.add_business_days', 'date int int list:date', 'date', FAddBusinessDays);
  RegisterFn('dates.business_calendar.adjust', 'date enum int list:date', 'date', FAdjust);
  RegisterFn('dates.business_calendar.count_business_days', 'date date int list:date', 'int', FCountBusinessDays);
  RegisterFn('dates.business_calendar.payment_date', 'date int int int enum int list:date', 'date', FPaymentDate);
  RegisterFn('dates.business_calendar.nth_business_day_of_month', 'int int int int list:date', 'date',
    FNthBusinessDay);
  RegisterFn('dates.ages.age', 'date date', 'int', FAge);
  RegisterFn('dates.ages.school_entry_year', 'date', 'int', FSchoolEntryYear);

end.
