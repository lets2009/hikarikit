{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 会社のカレンダー・祝日の一覧・営業時間（dates_calendar）のテスト。全言語共通の正解表 tests/vectors の dates_ext_calendar_*・dates_ext_holidays・dates_ext_hours を全関数・全件で照合する。
  見出しの fn 列で関数を選び、引数は a〜e の列を順に使い、答えは expected 列（Python 版のテストと同じ）。 }
unit TestDatesCalendar;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.DatesCalc, HikariKit.DatesCalendar, HikariKit.TestKit;

const
  TABLES: array[0..4] of UnicodeString = ('calendar_def', 'calendar_move', 'calendar_count', 'holidays', 'hours');
  FN_COUNT = 18;
  FNS: array[0..FN_COUNT - 1] of UnicodeString = (
    'dates.calendar.normalize',
    'dates.calendar.is_business_day',
    'dates.calendar.closed_reason',
    'dates.calendar.next_business_day',
    'dates.calendar.prev_business_day',
    'dates.calendar.add_business_days',
    'dates.calendar.adjust',
    'dates.calendar.count_business_days',
    'dates.calendar.list_business_days',
    'dates.calendar.list_closed_days',
    'dates.calendar.business_days_in_month',
    'dates.calendar.nth_business_day',
    'dates.calendar.last_business_day',
    'dates.calendar.add_business_minutes',
    'dates.calendar.business_minutes_between',
    'dates.holidays.list_year',
    'dates.holidays.list_range',
    'dates.holidays.next_holiday'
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


var
  Reason: UnicodeString;

{ 値が無いときは !NULL }
function WOpt(Found: Boolean; const S: UnicodeString): UnicodeString;
begin
  if Found then
    Result := S
  else
    Result := '!NULL';
end;

function OneRow(const Row: TUniStringArray): TCalcTable;
begin
  Result := nil;
  SetLength(Result, 1);
  Result[0] := Row;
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
  if E = '' then
    ;
  if F = 'dates.calendar.normalize' then
    Result := TCompanyCalendar.Normalize(A)
  else if F = 'dates.calendar.is_business_day' then
    Result := WBool(TCompanyCalendar.IsBusinessDay(DateArg(A), B))
  else if F = 'dates.calendar.closed_reason' then
    Result := WOpt(TCompanyCalendar.ClosedReason(DateArg(A), B, Reason), Reason)
  else if F = 'dates.calendar.next_business_day' then
    Result := WDate(TCompanyCalendar.NextBusinessDay(DateArg(A), B))
  else if F = 'dates.calendar.prev_business_day' then
    Result := WDate(TCompanyCalendar.PrevBusinessDay(DateArg(A), B))
  else if F = 'dates.calendar.add_business_days' then
    Result := WDate(TCompanyCalendar.AddBusinessDays(DateArg(A), ToI(B), C))
  else if F = 'dates.calendar.adjust' then
    Result := WDate(TCompanyCalendar.Adjust(DateArg(A), ToI(B), C))
  else if F = 'dates.calendar.count_business_days' then
    Result := IntStr(TCompanyCalendar.CountBusinessDays(DateArg(A), DateArg(B), C))
  else if F = 'dates.calendar.list_business_days' then
    Result := WDates(TCompanyCalendar.ListBusinessDays(DateArg(A), DateArg(B), C))
  else if F = 'dates.calendar.list_closed_days' then
    Result := WTable(TCompanyCalendar.ListClosedDays(DateArg(A), DateArg(B), C))
  else if F = 'dates.calendar.business_days_in_month' then
    Result := IntStr(TCompanyCalendar.BusinessDaysInMonth(ToI(A), ToI(B), C))
  else if F = 'dates.calendar.nth_business_day' then
    Result := WDate(TCompanyCalendar.NthBusinessDay(ToI(A), ToI(B), ToI(C), Dd))
  else if F = 'dates.calendar.last_business_day' then
    Result := WDate(TCompanyCalendar.LastBusinessDay(ToI(A), ToI(B), C))
  else if F = 'dates.calendar.add_business_minutes' then
    Result := TCompanyCalendar.AddBusinessMinutes(A, ToI(B), C, Dd)
  else if F = 'dates.calendar.business_minutes_between' then
    Result := IntStr(TCompanyCalendar.BusinessMinutesBetween(A, B, C, Dd))
  else if F = 'dates.holidays.list_year' then
    Result := WTable(THolidayList.ListYear(ToI(A)))
  else if F = 'dates.holidays.list_range' then
    Result := WTable(THolidayList.ListRange(DateArg(A), DateArg(B)))
  else if F = 'dates.holidays.next_holiday' then
    Result := WTable(OneRow(THolidayList.NextHoliday(DateArg(A))))
  else
    raise Exception.Create(string('知らない関数: ' + F));
end;

function Outcome(const F: UnicodeString; const R: TUniStringArray): UnicodeString;
begin
  try
    Result := Call(F, R);
  except
    on Ex: EHikariKitCalendarError do
      if Ex.HasWhere then
        Result := '!INVALID@' + Ex.Where
      else
        Result := '!INVALID';
    on Ex: ECalcDateError do
      Result := '!' + KindName(Ex.Kind);
  end;
end;

procedure TestVectors;
var
  T, I, J: Integer;
  Rows: TVectorRows;
  Counts: array[0..FN_COUNT - 1] of Integer;
  Total: Integer;
  Got: UnicodeString;
  Idx: Integer;
begin
  Check(Length(FNS) = 18, 'dates_calendar の関数は 18 個');
  for I := 0 to FN_COUNT - 1 do
    Counts[I] := 0;
  Total := 0;
  for T := 0 to High(TABLES) do
  begin
    Rows := ReadVectors('dates_ext_' + TABLES[T] + '.tsv', #9, False);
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
      Inc(Total);
      Got := Outcome(FNS[Idx], Rows[I]);
      CheckEq(Col(Rows[I], 6), Got, FNS[Idx] + ' ' + Col(Rows[I], 1) + ',' + Col(Rows[I], 2) + ',' + Col(Rows[I], 3)
        + ',' + Col(Rows[I], 4) + ',' + Col(Rows[I], 5));
    end;
  end;
  for I := 0 to FN_COUNT - 1 do
    Check(Counts[I] > 0, '正解表に行がありません: ' + FNS[I]);
  Check(Total > 1500, '正解表の行数');
end;

procedure TestApi;
var
  D: TCalcDate;
  R: UnicodeString;
  Raised: Boolean;
  Where: UnicodeString;
  Row: TUniStringArray;
begin
  Raised := False;
  Where := '';
  try
    TCompanyCalendar.Normalize('base=std;yearly=12-29..01-03,13-01');
  except
    on Ex: EHikariKitCalendarError do
    begin
      Raised := Ex.HasWhere and (Ex.Kind = ukInvalid);
      Where := Ex.Where;
    end;
  end;
  Check(Raised and (Where = 'yearly:2'), '定義の誤りは場所つき（yearly:2）');
  Raised := False;
  try
    TCompanyCalendar.Normalize('foo=1');
  except
    on Ex: EHikariKitCalendarError do
      Raised := Ex.HasWhere and (Ex.Where = 'foo');
  end;
  Check(Raised, '知らない名前は場所 foo');
  D.Year := 2026; D.Month := 12; D.Day := 25;
  D := TCompanyCalendar.AddBusinessDays(D, 3, 'base=std');
  CheckEq('2026-12-30', WDate(D), '3 営業日後');
  D.Day := 10;
  Check(not TCompanyCalendar.ClosedReason(D, 'base=std', R), '営業日は理由なし');
  D.Day := 12;
  Check(TCompanyCalendar.ClosedReason(D, 'base=std', R) and (R = '土曜'), '土曜');
  D.Day := 9;
  Row := THolidayList.NextHoliday(D);
  CheckEq('2027-01-01|元日', Row[0] + '|' + Row[1], '次の祝日');
end;

initialization
  RegisterTest('dates_calendar 全関数の正解表', TestVectors);
  RegisterTest('dates_calendar 定義の誤りと日付型', TestApi);

end.
