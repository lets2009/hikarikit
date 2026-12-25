{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 日付の計算モジュール（dates_calc）のテスト。
  全言語共通の正解表 tests/vectors の dates_ext_calc_*.tsv を、全関数・全件で照合する。
  見出しの fn 列で関数を選び、引数は a〜e の列を順に使い、答えは expected 列（Python 版 tests/test_dates_calc.py と同じ）。 }
unit TestDatesCalc;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.DatesCalc, HikariKit.TestKit;

const
  TABLES: array[0..7] of UnicodeString = ('weekday', 'add', 'diff', 'month', 'week', 'fiscal', 'period', 'era');
  FN_COUNT = 53;
  FNS: array[0..FN_COUNT - 1] of UnicodeString = (
    'dates.calc.weekday',
    'dates.calc.weekday_name',
    'dates.calc.is_weekend',
    'dates.calc.next_weekday',
    'dates.calc.prev_weekday',
    'dates.calc.nth_weekday',
    'dates.calc.add_days',
    'dates.calc.add_weeks',
    'dates.calc.add_months',
    'dates.calc.add_years',
    'dates.calc.add_ymd',
    'dates.calc.diff_days',
    'dates.calc.diff_weeks',
    'dates.calc.diff_months',
    'dates.calc.diff_years',
    'dates.calc.diff_ymd',
    'dates.calc.first_of_month',
    'dates.calc.end_of_month',
    'dates.calc.days_in_month',
    'dates.calc.is_leap_year',
    'dates.calc.day_of_year',
    'dates.calc.add_year_month',
    'dates.calc.diff_year_month',
    'dates.calc.list_year_months',
    'dates.calc.week_start',
    'dates.calc.week_end',
    'dates.calc.iso_week',
    'dates.calc.iso_week_year',
    'dates.calc.week_of_month',
    'dates.calc.fiscal_year',
    'dates.calc.fiscal_year_start',
    'dates.calc.fiscal_year_end',
    'dates.calc.fiscal_quarter',
    'dates.calc.quarter_start',
    'dates.calc.quarter_end',
    'dates.calc.fiscal_half',
    'dates.calc.overlaps',
    'dates.calc.overlap_days',
    'dates.calc.list_days',
    'dates.calc.is_valid_date',
    'dates.wareki.era_of',
    'dates.wareki.era_year',
    'dates.wareki.eras',
    'dates.wareki.to_seireki',
    'dates.wareki.year_from_code',
    'dates.wareki.from_code',
    'dates.wareki.to_code',
    'dates.wareki.code_to_ymd',
    'dates.wareki.ymd_to_code',
    'dates.wareki.format_with_rule',
    'dates.calc.eto_of_year',
    'dates.calc.eto_of_day',
    'dates.ages.school_grade'
  );

function ToI(const S: UnicodeString): Int64;
begin
  if Copy(S, 1, 1) = '-' then
    Result := -DxDigitsToInt(Copy(S, 2, Length(S)))
  else
    Result := DxDigitsToInt(S);
end;

{ 正解表の日付の引数。存在しない日（2100-02-29 など）は INVALID }
function DateArg(const S: UnicodeString): TCalcDate;
begin
  Result := DxDateOf(DxParseIso(S));
end;

function WBool(B: Boolean): UnicodeString;
begin
  if B then
    Result := 'true'
  else
    Result := 'false';
end;

function WDate(const D: TCalcDate): UnicodeString;
begin
  Result := PadInt(D.Year, 4) + '-' + PadInt(D.Month, 2) + '-' + PadInt(D.Day, 2);
end;

function WInts(const A: TCalcInt64Array): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(A) do
  begin
    if I > 0 then
      Result := Result + '|';
    Result := Result + IntStr(A[I]);
  end;
end;

function WStrs(const A: TUniStringArray): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(A) do
  begin
    if I > 0 then
      Result := Result + '|';
    Result := Result + A[I];
  end;
end;

function WDates(const A: TCalcDateArray): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(A) do
  begin
    if I > 0 then
      Result := Result + '|';
    Result := Result + WDate(A[I]);
  end;
end;

function CellEsc(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    case S[I] of
      '\': Result := Result + '\\';
      ';': Result := Result + '\;';
      '|': Result := Result + '\|';
      #9: Result := Result + '\t';
      #10: Result := Result + '\n';
    else
      Result := Result + S[I];
    end;
end;

function WTable(const T: TCalcTable): UnicodeString;
var
  R, C: Integer;
begin
  Result := '';
  for R := 0 to High(T) do
  begin
    if R > 0 then
      Result := Result + ';';
    for C := 0 to High(T[R]) do
    begin
      if C > 0 then
        Result := Result + '|';
      Result := Result + CellEsc(T[R][C]);
    end;
  end;
end;

{ 関数 F を正解表の 1 行（R。見出しの fn・a〜e・expected の順）の引数で呼び、取り決めの書き方の文字列にする }
function Call(const F: UnicodeString; const R: TUniStringArray): UnicodeString;
var
  A, B, C, Dd, E: UnicodeString;
begin
  A := Col(R, 1);
  B := Col(R, 2);
  C := Col(R, 3);
  Dd := Col(R, 4);
  E := Col(R, 5);
  if F = 'dates.calc.weekday' then
    Result := IntStr(TDateCalc.Weekday(DateArg(A), ToI(B)))
  else if F = 'dates.calc.weekday_name' then
    Result := TDateCalc.WeekdayName(DateArg(A), ToI(B))
  else if F = 'dates.calc.is_weekend' then
    Result := WBool(TDateCalc.IsWeekend(DateArg(A)))
  else if F = 'dates.calc.next_weekday' then
    Result := WDate(TDateCalc.NextWeekday(DateArg(A), ToI(B), C = 'true'))
  else if F = 'dates.calc.prev_weekday' then
    Result := WDate(TDateCalc.PrevWeekday(DateArg(A), ToI(B), C = 'true'))
  else if F = 'dates.calc.nth_weekday' then
    Result := WDate(TDateCalc.NthWeekday(ToI(A), ToI(B), ToI(C), ToI(Dd)))
  else if F = 'dates.calc.add_days' then
    Result := WDate(TDateCalc.AddDays(DateArg(A), ToI(B)))
  else if F = 'dates.calc.add_weeks' then
    Result := WDate(TDateCalc.AddWeeks(DateArg(A), ToI(B)))
  else if F = 'dates.calc.add_months' then
    Result := WDate(TDateCalc.AddMonths(DateArg(A), ToI(B), ToI(C)))
  else if F = 'dates.calc.add_years' then
    Result := WDate(TDateCalc.AddYears(DateArg(A), ToI(B), ToI(C)))
  else if F = 'dates.calc.add_ymd' then
    Result := WDate(TDateCalc.AddYmd(DateArg(A), ToI(B), ToI(C), ToI(Dd), ToI(E)))
  else if F = 'dates.calc.diff_days' then
    Result := IntStr(TDateCalc.DiffDays(DateArg(A), DateArg(B)))
  else if F = 'dates.calc.diff_weeks' then
    Result := IntStr(TDateCalc.DiffWeeks(DateArg(A), DateArg(B)))
  else if F = 'dates.calc.diff_months' then
    Result := IntStr(TDateCalc.DiffMonths(DateArg(A), DateArg(B)))
  else if F = 'dates.calc.diff_years' then
    Result := IntStr(TDateCalc.DiffYears(DateArg(A), DateArg(B)))
  else if F = 'dates.calc.diff_ymd' then
    Result := WInts(TDateCalc.DiffYmd(DateArg(A), DateArg(B)))
  else if F = 'dates.calc.first_of_month' then
    Result := WDate(TDateCalc.FirstOfMonth(DateArg(A)))
  else if F = 'dates.calc.end_of_month' then
    Result := WDate(TDateCalc.EndOfMonth(DateArg(A)))
  else if F = 'dates.calc.days_in_month' then
    Result := IntStr(TDateCalc.DaysInMonth(ToI(A), ToI(B)))
  else if F = 'dates.calc.is_leap_year' then
    Result := WBool(TDateCalc.IsLeapYear(ToI(A)))
  else if F = 'dates.calc.day_of_year' then
    Result := IntStr(TDateCalc.DayOfYear(DateArg(A)))
  else if F = 'dates.calc.add_year_month' then
    Result := TDateCalc.AddYearMonth(A, ToI(B))
  else if F = 'dates.calc.diff_year_month' then
    Result := IntStr(TDateCalc.DiffYearMonth(A, B))
  else if F = 'dates.calc.list_year_months' then
    Result := WStrs(TDateCalc.ListYearMonths(A, B))
  else if F = 'dates.calc.week_start' then
    Result := WDate(TDateCalc.WeekStart(DateArg(A), ToI(B)))
  else if F = 'dates.calc.week_end' then
    Result := WDate(TDateCalc.WeekEnd(DateArg(A), ToI(B)))
  else if F = 'dates.calc.iso_week' then
    Result := IntStr(TDateCalc.IsoWeek(DateArg(A)))
  else if F = 'dates.calc.iso_week_year' then
    Result := IntStr(TDateCalc.IsoWeekYear(DateArg(A)))
  else if F = 'dates.calc.week_of_month' then
    Result := IntStr(TDateCalc.WeekOfMonth(DateArg(A), ToI(B)))
  else if F = 'dates.calc.fiscal_year' then
    Result := IntStr(TDateCalc.FiscalYear(DateArg(A), ToI(B)))
  else if F = 'dates.calc.fiscal_year_start' then
    Result := WDate(TDateCalc.FiscalYearStart(ToI(A), ToI(B)))
  else if F = 'dates.calc.fiscal_year_end' then
    Result := WDate(TDateCalc.FiscalYearEnd(ToI(A), ToI(B)))
  else if F = 'dates.calc.fiscal_quarter' then
    Result := IntStr(TDateCalc.FiscalQuarter(DateArg(A), ToI(B)))
  else if F = 'dates.calc.quarter_start' then
    Result := WDate(TDateCalc.QuarterStart(DateArg(A), ToI(B)))
  else if F = 'dates.calc.quarter_end' then
    Result := WDate(TDateCalc.QuarterEnd(DateArg(A), ToI(B)))
  else if F = 'dates.calc.fiscal_half' then
    Result := IntStr(TDateCalc.FiscalHalf(DateArg(A), ToI(B)))
  else if F = 'dates.calc.overlaps' then
    Result := WBool(TDateCalc.Overlaps(DateArg(A), DateArg(B), DateArg(C), DateArg(Dd)))
  else if F = 'dates.calc.overlap_days' then
    Result := IntStr(TDateCalc.OverlapDays(DateArg(A), DateArg(B), DateArg(C), DateArg(Dd)))
  else if F = 'dates.calc.list_days' then
    Result := WDates(TDateCalc.ListDays(DateArg(A), DateArg(B), ToI(C)))
  else if F = 'dates.calc.is_valid_date' then
    Result := WBool(TDateCalc.IsValidDate(A))
  else if F = 'dates.wareki.era_of' then
    Result := TDateCalc.EraOf(DateArg(A))
  else if F = 'dates.wareki.era_year' then
    Result := IntStr(TDateCalc.EraYear(DateArg(A)))
  else if F = 'dates.wareki.eras' then
    Result := WTable(TDateCalc.Eras)
  else if F = 'dates.wareki.to_seireki' then
    Result := IntStr(TDateCalc.ToSeireki(A, ToI(B)))
  else if F = 'dates.wareki.year_from_code' then
    Result := IntStr(TDateCalc.YearFromCode(A, ToI(B)))
  else if F = 'dates.wareki.from_code' then
    Result := WDate(TDateCalc.FromCode(A, ToI(B)))
  else if F = 'dates.wareki.to_code' then
    Result := TDateCalc.ToCode(DateArg(A), ToI(B))
  else if F = 'dates.wareki.code_to_ymd' then
    Result := TDateCalc.CodeToYmd(A, ToI(B))
  else if F = 'dates.wareki.ymd_to_code' then
    Result := TDateCalc.YmdToCode(A, ToI(B))
  else if F = 'dates.wareki.format_with_rule' then
    Result := TDateCalc.FormatWithRule(DateArg(A), ToI(B), ToI(C))
  else if F = 'dates.calc.eto_of_year' then
    Result := TDateCalc.EtoOfYear(ToI(A))
  else if F = 'dates.calc.eto_of_day' then
    Result := TDateCalc.EtoOfDay(DateArg(A))
  else if F = 'dates.ages.school_grade' then
    Result := IntStr(TDateCalc.SchoolGrade(DateArg(A), DateArg(B)))
  else
    raise Exception.Create(string('知らない関数: ' + F));
end;

function Outcome(const F: UnicodeString; const R: TUniStringArray): UnicodeString;
begin
  try
    Result := Call(F, R);
  except
    on Ex: ECalcDateError do
      Result := '!' + KindName(Ex.Kind);
  end;
end;

procedure TestVectors;
var
  T, I, J: Integer;
  Rows: TVectorRows;
  Counts: array[0..FN_COUNT - 1] of Integer;
  Got: UnicodeString;
  Idx: Integer;
begin
  Check(Length(FNS) = 53, 'dates_calc の関数は 53 個');
  for I := 0 to FN_COUNT - 1 do
    Counts[I] := 0;
  for T := 0 to High(TABLES) do
  begin
    Rows := ReadVectors('dates_ext_calc_' + TABLES[T] + '.tsv', #9, False);
    for I := 0 to High(Rows) do
    begin
      Idx := -1;
      for J := 0 to FN_COUNT - 1 do
        if FNS[J] = Col(Rows[I], 0) then
          Idx := J;
      if Idx < 0 then
      begin
        if Col(Rows[I], 0) <> '' then
          Check(False, '知らない関数の行: ' + Col(Rows[I], 0));
        Continue;
      end;
      Inc(Counts[Idx]);
      Got := Outcome(FNS[Idx], Rows[I]);
      CheckEq(Col(Rows[I], 6), Got, FNS[Idx] + ' ' + Col(Rows[I], 1) + ',' + Col(Rows[I], 2) + ',' + Col(Rows[I], 3)
        + ',' + Col(Rows[I], 4) + ',' + Col(Rows[I], 5));
    end;
  end;
  for I := 0 to FN_COUNT - 1 do
    Check(Counts[I] > 0, '正解表に行がありません: ' + FNS[I]);
end;

procedure TestApi;
var
  D: TCalcDate;
  Y: TCalcInt64Array;
begin
  D.Year := 2026; D.Month := 1; D.Day := 31;
  CheckEq('2026-02-28', PadInt(TDateCalc.AddMonths(D, 1).Year, 4) + '-' + PadInt(TDateCalc.AddMonths(D, 1).Month, 2)
    + '-' + PadInt(TDateCalc.AddMonths(D, 1).Day, 2), 'add_months 丸める');
  CheckEqInt(3, TDateCalc.AddMonths(D, 1, TDateCalc.END_OVERFLOW).Day, 'add_months あふれる');
  Y := TDateCalc.DiffYmd(D, TDateCalc.AddMonths(D, 14, TDateCalc.END_OVERFLOW));
  CheckEqInt(3, Length(Y), 'diff_ymd は 3 要素');
  CheckEq('令和', TDateCalc.EraOf(D), 'era_of');
  Check(TDateCalc.IsValidDate('2024-02-29') and not TDateCalc.IsValidDate('2023-02-29'), 'is_valid_date');
end;

procedure TestRangeAndErrors;
var
  D: TCalcDate;
  Kind: THikariKitErrorKind;
  Raised: Boolean;
begin
  D.Year := 9999; D.Month := 12; D.Day := 31;
  Raised := False;
  Kind := ukParse;
  try
    TDateCalc.AddDays(D, 1);
  except
    on Ex: ECalcDateError do
    begin
      Raised := True;
      Kind := Ex.Kind;
    end;
  end;
  Check(Raised and (Kind = ukRange), '9999-12-31 の次の日は RANGE');
  Raised := False;
  try
    TDateCalc.NthWeekday(2026, 2, 5, 1);
  except
    on Ex: ECalcDateError do
    begin
      Raised := True;
      Kind := Ex.Kind;
    end;
  end;
  Check(Raised and (Kind = ukInvalid), 'その月に無い第 5 ○曜日は INVALID');
  D.Year := 1872; D.Month := 12; D.Day := 31;
  Raised := False;
  try
    TDateCalc.EraOf(D);
  except
    on Ex: ECalcDateError do
    begin
      Raised := True;
      Kind := Ex.Kind;
    end;
  end;
  Check(Raised and (Kind = ukRange), '1872 年の元号は RANGE');
end;

procedure TestListLimit;
var
  A, B: TCalcDate;
  L: TCalcDateArray;
  Raised: Boolean;
begin
  A.Year := 2026; A.Month := 1; A.Day := 1;
  B.Year := 2036; B.Month := 1; B.Day := 1;
  L := TDateCalc.ListDays(A, B, 127);
  CheckEqInt(3653, Length(L), 'list_days 3653 日');
  A.Year := 2000;
  B.Year := 2020;
  Raised := False;
  try
    TDateCalc.ListDays(A, B, 127);
  except
    on Ex: ECalcDateError do
      Raised := True;
  end;
  Check(Raised, '一覧は 3,700 個まで');
end;

initialization
  RegisterTest('dates_calc 全関数の正解表', TestVectors);
  RegisterTest('dates_calc 日付型で受け渡す', TestApi);
  RegisterTest('dates_calc 範囲とエラーの種類', TestRangeAndErrors);
  RegisterTest('dates_calc 一覧は 3,700 個まで', TestListLimit);

end.
