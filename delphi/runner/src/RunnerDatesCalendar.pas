{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: dates_calendar モジュール（HikariKit.DatesCalendar）の関数。 }
unit RunnerDatesCalendar;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.DatesCalc, HikariKit.DatesCalendar, RunnerDateConv, RunnerCore;

function LongsOf(const L: TCalcInt64Array): TRunValue;
var
  R: TRunLongArray;
  I: Integer;
begin
  R := nil;
  SetLength(R, Length(L));
  for I := 0 to High(L) do
    R[I] := L[I];
  Result := RvLongList(R);
end;

function TableOf(const T: TCalcTable): TRunValue;
var
  R: TRunTable;
  I: Integer;
begin
  R := nil;
  SetLength(R, Length(T));
  for I := 0 to High(T) do
    R[I] := T[I];
  Result := RvTable(R);
end;

function DatesOf(const L: TCalcDateArray): TRunValue;
begin
  Result := RvUDateList(L);
end;

function OneRow(const Row: TUniStringArray): TCalcTable;
begin
  Result := nil;
  SetLength(Result, 1);
  Result[0] := Row;
end;

var
  Reason: UnicodeString;

{ 会社のカレンダーの定義の誤りは !INVALID@場所（場所が空文字のときも @ は付ける。場所が無いときは付けない） }
function ErrMap(E: Exception): UnicodeString;
begin
  if E is EHikariKitCalendarError then
  begin
    if EHikariKitCalendarError(E).HasWhere then
      Result := '!INVALID@' + EHikariKitCalendarError(E).Where
    else
      Result := '!INVALID';
  end
  else if E is ECalcDateError then
    Result := '!' + KindName(ECalcDateError(E).Kind)
  else
    Result := '';
end;


function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCompanyCalendar.Normalize(ArgStr(A, 0)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TCompanyCalendar.IsBusinessDay(UD(A, 0), ArgStr(A, 1)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  if TCompanyCalendar.ClosedReason(UD(A, 0), ArgStr(A, 1), Reason) then
    Result := RvStr(Reason)
  else
    Result := RvNull;
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TCompanyCalendar.NextBusinessDay(UD(A, 0), ArgStr(A, 1)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TCompanyCalendar.PrevBusinessDay(UD(A, 0), ArgStr(A, 1)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TCompanyCalendar.AddBusinessDays(UD(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TCompanyCalendar.Adjust(UD(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCompanyCalendar.CountBusinessDays(UD(A, 0), UD(A, 1), ArgStr(A, 2)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := DatesOf(TCompanyCalendar.ListBusinessDays(UD(A, 0), UD(A, 1), ArgStr(A, 2)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := TableOf(TCompanyCalendar.ListClosedDays(UD(A, 0), UD(A, 1), ArgStr(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCompanyCalendar.BusinessDaysInMonth(ArgLong(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TCompanyCalendar.NthBusinessDay(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgStr(A, 3)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TCompanyCalendar.LastBusinessDay(ArgLong(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCompanyCalendar.AddBusinessMinutes(ArgStr(A, 0), ArgLong(A, 1), ArgStr(A, 2), ArgStr(A, 3)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCompanyCalendar.BusinessMinutesBetween(ArgStr(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgStr(A, 3)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := TableOf(THolidayList.ListYear(ArgLong(A, 0)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := TableOf(THolidayList.ListRange(UD(A, 0), UD(A, 1)));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := TableOf(OneRow(THolidayList.NextHoliday(UD(A, 0))));
end;

initialization
  RegisterErrMap(ErrMap);
  RegisterFn('dates.calendar.normalize', 'string', 'string', F0);
  RegisterFn('dates.calendar.is_business_day', 'date string', 'bool', F1);
  RegisterFn('dates.calendar.closed_reason', 'date string', 'string', F2);
  RegisterFn('dates.calendar.next_business_day', 'date string', 'date', F3);
  RegisterFn('dates.calendar.prev_business_day', 'date string', 'date', F4);
  RegisterFn('dates.calendar.add_business_days', 'date int string', 'date', F5);
  RegisterFn('dates.calendar.adjust', 'date enum string', 'date', F6);
  RegisterFn('dates.calendar.count_business_days', 'date date string', 'int', F7);
  RegisterFn('dates.calendar.list_business_days', 'date date string', 'list:date', F8);
  RegisterFn('dates.calendar.list_closed_days', 'date date string', 'table', F9);
  RegisterFn('dates.calendar.business_days_in_month', 'int int string', 'int', F10);
  RegisterFn('dates.calendar.nth_business_day', 'int int int string', 'date', F11);
  RegisterFn('dates.calendar.last_business_day', 'int int string', 'date', F12);
  RegisterFn('dates.calendar.add_business_minutes', 'string int string string', 'string', F13);
  RegisterFn('dates.calendar.business_minutes_between', 'string string string string', 'int', F14);
  RegisterFn('dates.holidays.list_year', 'int', 'table', F15);
  RegisterFn('dates.holidays.list_range', 'date date', 'table', F16);
  RegisterFn('dates.holidays.next_holiday', 'date', 'table', F17);

end.
