{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: dates_calc モジュール（HikariKit.DatesCalc）の関数。 }
unit RunnerDatesCalc;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.DatesCalc, RunnerDateConv, RunnerCore;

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


function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.Weekday(UD(A, 0), ArgLong(A, 1)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.WeekdayName(UD(A, 0), ArgLong(A, 1)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TDateCalc.IsWeekend(UD(A, 0)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.NextWeekday(UD(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.PrevWeekday(UD(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.NthWeekday(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.AddDays(UD(A, 0), ArgLong(A, 1)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.AddWeeks(UD(A, 0), ArgLong(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.AddMonths(UD(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.AddYears(UD(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.AddYmd(UD(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.DiffDays(UD(A, 0), UD(A, 1)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.DiffWeeks(UD(A, 0), UD(A, 1)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.DiffMonths(UD(A, 0), UD(A, 1)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.DiffYears(UD(A, 0), UD(A, 1)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := LongsOf(TDateCalc.DiffYmd(UD(A, 0), UD(A, 1)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.FirstOfMonth(UD(A, 0)));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.EndOfMonth(UD(A, 0)));
end;

function F18(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.DaysInMonth(ArgLong(A, 0), ArgLong(A, 1)));
end;

function F19(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TDateCalc.IsLeapYear(ArgLong(A, 0)));
end;

function F20(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.DayOfYear(UD(A, 0)));
end;

function F21(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.AddYearMonth(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F22(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.DiffYearMonth(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F23(const A: TRunArgs): TRunValue;
begin
  Result := RvStrList(TDateCalc.ListYearMonths(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F24(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.WeekStart(UD(A, 0), ArgLong(A, 1)));
end;

function F25(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.WeekEnd(UD(A, 0), ArgLong(A, 1)));
end;

function F26(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.IsoWeek(UD(A, 0)));
end;

function F27(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.IsoWeekYear(UD(A, 0)));
end;

function F28(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.WeekOfMonth(UD(A, 0), ArgLong(A, 1)));
end;

function F29(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.FiscalYear(UD(A, 0), ArgLong(A, 1)));
end;

function F30(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.FiscalYearStart(ArgLong(A, 0), ArgLong(A, 1)));
end;

function F31(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.FiscalYearEnd(ArgLong(A, 0), ArgLong(A, 1)));
end;

function F32(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.FiscalQuarter(UD(A, 0), ArgLong(A, 1)));
end;

function F33(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.QuarterStart(UD(A, 0), ArgLong(A, 1)));
end;

function F34(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.QuarterEnd(UD(A, 0), ArgLong(A, 1)));
end;

function F35(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.FiscalHalf(UD(A, 0), ArgLong(A, 1)));
end;

function F36(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TDateCalc.Overlaps(UD(A, 0), UD(A, 1), UD(A, 2), UD(A, 3)));
end;

function F37(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.OverlapDays(UD(A, 0), UD(A, 1), UD(A, 2), UD(A, 3)));
end;

function F38(const A: TRunArgs): TRunValue;
begin
  Result := DatesOf(TDateCalc.ListDays(UD(A, 0), UD(A, 1), ArgLong(A, 2)));
end;

function F39(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TDateCalc.IsValidDate(ArgStr(A, 0)));
end;

function F40(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.EraOf(UD(A, 0)));
end;

function F41(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.EraYear(UD(A, 0)));
end;

function F42(const A: TRunArgs): TRunValue;
begin
  Result := TableOf(TDateCalc.Eras);
end;

function F43(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.ToSeireki(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F44(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.EtoOfYear(ArgLong(A, 0)));
end;

function F45(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.EtoOfDay(UD(A, 0)));
end;

function F46(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.SchoolGrade(UD(A, 0), UD(A, 1)));
end;

function F47(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateCalc.YearFromCode(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F48(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateCalc.FromCode(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F49(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.ToCode(UD(A, 0), ArgLong(A, 1)));
end;

function F50(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.FormatWithRule(UD(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F51(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.CodeToYmd(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F52(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateCalc.YmdToCode(ArgStr(A, 0), ArgLong(A, 1)));
end;

initialization
  RegisterFn('dates.calc.weekday', 'date enum', 'int', F0);
  RegisterFn('dates.calc.weekday_name', 'date enum', 'string', F1);
  RegisterFn('dates.calc.is_weekend', 'date', 'bool', F2);
  RegisterFn('dates.calc.next_weekday', 'date enum bool', 'date', F3);
  RegisterFn('dates.calc.prev_weekday', 'date enum bool', 'date', F4);
  RegisterFn('dates.calc.nth_weekday', 'int int int enum', 'date', F5);
  RegisterFn('dates.calc.add_days', 'date int', 'date', F6);
  RegisterFn('dates.calc.add_weeks', 'date int', 'date', F7);
  RegisterFn('dates.calc.add_months', 'date int enum', 'date', F8);
  RegisterFn('dates.calc.add_years', 'date int enum', 'date', F9);
  RegisterFn('dates.calc.add_ymd', 'date int int int enum', 'date', F10);
  RegisterFn('dates.calc.diff_days', 'date date', 'int', F11);
  RegisterFn('dates.calc.diff_weeks', 'date date', 'int', F12);
  RegisterFn('dates.calc.diff_months', 'date date', 'int', F13);
  RegisterFn('dates.calc.diff_years', 'date date', 'int', F14);
  RegisterFn('dates.calc.diff_ymd', 'date date', 'list:int', F15);
  RegisterFn('dates.calc.first_of_month', 'date', 'date', F16);
  RegisterFn('dates.calc.end_of_month', 'date', 'date', F17);
  RegisterFn('dates.calc.days_in_month', 'int int', 'int', F18);
  RegisterFn('dates.calc.is_leap_year', 'int', 'bool', F19);
  RegisterFn('dates.calc.day_of_year', 'date', 'int', F20);
  RegisterFn('dates.calc.add_year_month', 'string int', 'string', F21);
  RegisterFn('dates.calc.diff_year_month', 'string string', 'int', F22);
  RegisterFn('dates.calc.list_year_months', 'string string', 'list:string', F23);
  RegisterFn('dates.calc.week_start', 'date enum', 'date', F24);
  RegisterFn('dates.calc.week_end', 'date enum', 'date', F25);
  RegisterFn('dates.calc.iso_week', 'date', 'int', F26);
  RegisterFn('dates.calc.iso_week_year', 'date', 'int', F27);
  RegisterFn('dates.calc.week_of_month', 'date enum', 'int', F28);
  RegisterFn('dates.calc.fiscal_year', 'date int', 'int', F29);
  RegisterFn('dates.calc.fiscal_year_start', 'int int', 'date', F30);
  RegisterFn('dates.calc.fiscal_year_end', 'int int', 'date', F31);
  RegisterFn('dates.calc.fiscal_quarter', 'date int', 'int', F32);
  RegisterFn('dates.calc.quarter_start', 'date int', 'date', F33);
  RegisterFn('dates.calc.quarter_end', 'date int', 'date', F34);
  RegisterFn('dates.calc.fiscal_half', 'date int', 'int', F35);
  RegisterFn('dates.calc.overlaps', 'date date date date', 'bool', F36);
  RegisterFn('dates.calc.overlap_days', 'date date date date', 'int', F37);
  RegisterFn('dates.calc.list_days', 'date date int', 'list:date', F38);
  RegisterFn('dates.calc.is_valid_date', 'string', 'bool', F39);
  RegisterFn('dates.wareki.era_of', 'date', 'string', F40);
  RegisterFn('dates.wareki.era_year', 'date', 'int', F41);
  RegisterFn('dates.wareki.eras', '', 'table', F42);
  RegisterFn('dates.wareki.to_seireki', 'string int', 'int', F43);
  RegisterFn('dates.calc.eto_of_year', 'int', 'string', F44);
  RegisterFn('dates.calc.eto_of_day', 'date', 'string', F45);
  RegisterFn('dates.ages.school_grade', 'date date', 'int', F46);
  RegisterFn('dates.wareki.year_from_code', 'string enum', 'int', F47);
  RegisterFn('dates.wareki.from_code', 'string enum', 'date', F48);
  RegisterFn('dates.wareki.to_code', 'date enum', 'string', F49);
  RegisterFn('dates.wareki.format_with_rule', 'date enum enum', 'string', F50);
  RegisterFn('dates.wareki.code_to_ymd', 'string enum', 'string', F51);
  RegisterFn('dates.wareki.ymd_to_code', 'string enum', 'string', F52);

end.
