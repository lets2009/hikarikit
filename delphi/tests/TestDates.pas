{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 日付モジュールのテスト（Java 版 date の AgesTest・BusinessCalendarTest・HolidaysTest・WarekiTest と同じ内容）。
  全言語共通の正解表 tests/vectors の *.csv で照合する。 }
unit TestDates;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Dates, HikariKit.TestKit;

function D(const Iso: UnicodeString): TUniDate;
begin
  Result := ParseIsoDate(Iso);
end;

function Cal(const Flags, Extra: UnicodeString): TBusinessCalendar;
var
  Parts: TUniStringArray;
  Days: TUniDateArray;
  I: Integer;
  F: Int64;
begin
  TryParseInt(Flags, F);
  SetLength(Days, 0);
  if Extra <> '' then
  begin
    Parts := SplitChar(Extra, ';');
    SetLength(Days, Length(Parts));
    for I := 0 to High(Parts) do
      Days[I] := D(Parts[I]);
  end;
  Result := TBusinessCalendar.FromFlags(Integer(F)).WithClosedDays(Days);
end;

function ToInt(const S: UnicodeString): Integer;
var
  V: Int64;
  Neg: Boolean;
begin
  Neg := Copy(S, 1, 1) = '-';
  if Neg then
    TryParseInt(Copy(S, 2, MaxInt), V)
  else
    TryParseInt(S, V);
  if Neg then
    V := -V;
  Result := Integer(V);
end;

procedure TestWarekiFormat;
var
  Rows: TVectorRows;
  R, St: Integer;
  Dt: TUniDate;
  Got: UnicodeString;
begin
  Rows := ReadVectors('wareki.csv', ',', True);
  Check(Length(Rows) > 10, 'wareki.csv の行数');
  for R := 0 to High(Rows) do
  begin
    Dt := D(Rows[R][0]);
    for St := Ord(Low(TWarekiStyle)) to Ord(High(TWarekiStyle)) do
    begin
      try
        Got := TWareki.Format(Dt, TWarekiStyle(St));
      except
        on E: EHikariKitDateError do
          Got := KindName(E.Kind);
      end;
      CheckEq(Rows[R][1 + St], Got, Rows[R][0] + ' style=' + IntStr(St));
    end;
  end;
end;

procedure TestWarekiParse;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('wareki_parse.csv', ',', True);
  Check(Length(Rows) > 20, 'wareki_parse.csv の行数');
  for R := 0 to High(Rows) do
  begin
    try
      Got := DateToIso(TWareki.Parse(Rows[R][0]));
    except
      on E: EHikariKitDateError do
        Got := KindName(E.Kind);
    end;
    CheckEq(Rows[R][1], Got, 'parse [' + Rows[R][0] + ']');
  end;
end;

procedure TestWarekiMisc;
var
  Kind: UnicodeString;
begin
  CheckEqInt(Ord(eraReiwa), Ord(TWareki.EraOf(UniDate(2019, 5, 1))), 'EraOf 2019-05-01');
  CheckEqInt(1, TWareki.EraYear(UniDate(2019, 5, 1)), 'EraYear 2019-05-01');
  CheckEq('1989-01-07', DateToIso(TWareki.ToDate(eraShowa, 64, 1, 7)), '昭和64年1月7日');
  Kind := '';
  try
    TWareki.ToDate(eraShowa, 64, 1, 8);
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('INVALID', Kind, '昭和64年1月8日は INVALID');
  Kind := '';
  try
    TWareki.Parse('');
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('PARSE', Kind, '空文字列は PARSE');
  CheckEq('令和8年12月8日', TWareki.Format(UniDate(2026, 12, 8)), '既定の書式');
  CheckEqInt(5, EraCode(eraReiwa), 'EraCode');
  CheckEq('令和', EraKanji(eraReiwa), 'EraKanji');
end;

procedure TestDateBasics;
var
  Dt: TUniDate;
  N: Int64;
begin
  // 曜日（2026-12-10 は木曜）と、日数の往復
  CheckEqInt(4, DateDayOfWeek(UniDate(2026, 12, 10)), '2026-12-10 は木曜');
  CheckEqInt(4, DateDayOfWeek(UniDate(1970, 1, 1)), '1970-01-01 は木曜');
  CheckEqInt(1, DateDayOfWeek(UniDate(1873, 1, 6)), '1873-01-06 は月曜');
  CheckEq('2024-02-29', DateToIso(DatePlusDays(UniDate(2024, 2, 28), 1)), '閏日');
  CheckEq('2024-03-01', DateToIso(DatePlusDays(UniDate(2024, 2, 29), 1)), '閏日の翌日');
  CheckEq('1999-12-31', DateToIso(DatePlusDays(UniDate(2000, 1, 1), -1)), '前日');
  CheckEqInt(365, DateDaysBetween(UniDate(2025, 1, 1), UniDate(2026, 1, 1)), '1 年');
  N := DateToDays(UniDate(1, 1, 1));
  Dt := DaysToDate(N);
  CheckEq('0001-01-01', DateToIso(Dt), '西暦 1 年の往復');
  N := DateToDays(UniDate(9999, 12, 31));
  CheckEq('9999-12-31', DateToIso(DaysToDate(N)), '西暦 9999 年の往復');
  // 全日の往復
  N := DateToDays(UniDate(1900, 1, 1));
  while N <= DateToDays(UniDate(2100, 12, 31)) do
  begin
    Dt := DaysToDate(N);
    if DateToDays(Dt) <> N then
    begin
      Check(False, '日数の往復 ' + IntStr(N));
      Break;
    end;
    Inc(N);
  end;
  Check(True, '日数の往復（1900〜2100 年）');
  // TDateTime との橋渡し
  CheckEq('2026-12-10', DateToIso(UniDateFromDateTime(UniDateToDateTime(UniDate(2026, 12, 10)))), 'TDateTime の往復');
  Dt := UniDate(2026, 2, 28);
  try
    Dt := UniDate(2026, 2, 29);
    Check(False, '2026-02-29 は INVALID のはず');
  except
    on E: EHikariKitDateError do
      CheckEq('INVALID', KindName(E.Kind), '2026-02-29');
  end;
end;

procedure TestHolidaysAll;
var
  Rows: TVectorRows;
  R, MaxYear, Days, Cnt: Integer;
  Dt: TUniDate;
  Names: array of UnicodeString;
  Keys: TInt64Array;
  I: Integer;
  Expect, Got: UnicodeString;
  N, Last, First: Int64;
begin
  Rows := ReadVectors('holidays.csv', ',', True);
  SetLength(Keys, Length(Rows));
  SetLength(Names, Length(Rows));
  MaxYear := 0;
  for R := 0 to High(Rows) do
  begin
    Dt := D(Rows[R][0]);
    Keys[R] := DateToDays(Dt);
    Names[R] := Rows[R][1];
    if Dt.Year > MaxYear then
      MaxYear := Dt.Year;
  end;
  First := DateToDays(UniDate(HOLIDAY_MIN_YEAR, 1, 1));
  Last := DateToDays(UniDate(MaxYear, 12, 31));
  Days := 0;
  N := First;
  while N <= Last do
  begin
    Dt := DaysToDate(N);
    Expect := '';
    for I := 0 to High(Keys) do
      if Keys[I] = N then
      begin
        Expect := Names[I];
        Break;
      end;
    Got := THolidays.NameOf(Dt);
    if Expect <> Got then
      Check(False, DateToIso(Dt) + ' 期待=' + Expect + ' 結果=' + Got);
    if THolidays.IsHoliday(Dt) <> (Expect <> '') then
      Check(False, DateToIso(Dt) + ' IsHoliday');
    Inc(Days);
    Inc(N);
  end;
  Check(Days > 26000, '照合した日数 ' + IntStr(Days));
  CheckEqInt(Last - First + 1, Days, '照合した日数が全日');
  Cnt := Length(Rows);
  Check(Cnt > 1000, 'holidays.csv の祝日の件数 ' + IntStr(Cnt));
end;

procedure TestHolidaysRange;
var
  Kind: UnicodeString;
begin
  Kind := '';
  try
    THolidays.NameOf(UniDate(1954, 12, 31));
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('RANGE', Kind, '1954-12-31');
  Kind := '';
  try
    THolidays.IsHoliday(UniDate(2100, 1, 1));
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('RANGE', Kind, '2100-01-01');
end;

procedure TestHolidaysForecast;
var
  Y, Cnt: Integer;
  Dt: TUniDate;
  N, Last: Int64;
begin
  for Y := 2028 to HOLIDAY_MAX_YEAR do
  begin
    Cnt := 0;
    N := DateToDays(UniDate(Y, 1, 1));
    Last := DateToDays(UniDate(Y, 12, 31));
    while N <= Last do
    begin
      Dt := DaysToDate(N);
      if THolidays.IsHoliday(Dt) then
        Inc(Cnt);
      Inc(N);
    end;
    Check((Cnt >= 16) and (Cnt <= 22), IntStr(Y) + ' 年 ' + IntStr(Cnt));
  end;
  CheckEq('成人の日', THolidays.NameOf(UniDate(2028, 1, 10)), '2028-01-10');
  CheckEq('休日', THolidays.NameOf(UniDate(2032, 9, 21)), '2032-09-21');
  // 春分・秋分（整数の式が元の式と一致する年の例）
  CheckEq('春分の日', THolidays.NameOf(UniDate(2026, 3, 20)), '2026 春分');
  CheckEq('秋分の日', THolidays.NameOf(UniDate(2026, 9, 23)), '2026 秋分');
end;

procedure TestAges;
var
  Rows: TVectorRows;
  R: Integer;
  Kind: UnicodeString;
begin
  Rows := ReadVectors('age.csv', ',', True);
  for R := 0 to High(Rows) do
    CheckEqInt(ToInt(Rows[R][2]), TAges.Age(D(Rows[R][0]), D(Rows[R][1])), 'age ' + Rows[R][0] + ' ' + Rows[R][1]);
  Kind := '';
  try
    TAges.Age(UniDate(2026, 12, 9), UniDate(2026, 12, 8));
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('INVALID', Kind, '基準日が生年月日より前');
end;

procedure TestSchoolEntry;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('school_entry.csv', ',', True);
  for R := 0 to High(Rows) do
    CheckEqInt(ToInt(Rows[R][1]), TAges.SchoolEntryYear(D(Rows[R][0])), 'school ' + Rows[R][0]);
end;

procedure TestBdIs;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('bd_is.csv', ',', True);
  for R := 0 to High(Rows) do
  begin
    try
      if Cal(Rows[R][1], Rows[R][2]).IsBusinessDay(D(Rows[R][0])) then
        Got := '1'
      else
        Got := '0';
    except
      on E: EHikariKitDateError do
        Got := KindName(E.Kind);
    end;
    CheckEq(Rows[R][3], Got, 'is ' + Rows[R][0] + ' flags=' + Rows[R][1]);
  end;
end;

procedure TestBdAdd;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('bd_add.csv', ',', True);
  for R := 0 to High(Rows) do
  begin
    try
      Got := DateToIso(Cal(Rows[R][2], Rows[R][3]).AddBusinessDays(D(Rows[R][0]), ToInt(Rows[R][1])));
    except
      on E: EHikariKitDateError do
        Got := KindName(E.Kind);
    end;
    CheckEq(Rows[R][4], Got, 'add ' + Rows[R][0] + ' n=' + Rows[R][1] + ' flags=' + Rows[R][2]);
  end;
end;

procedure TestBdAdjust;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('bd_adjust.csv', ',', True);
  for R := 0 to High(Rows) do
  begin
    try
      Got := DateToIso(Cal(Rows[R][2], Rows[R][3]).Adjust(D(Rows[R][0]), AdjustOfCode(ToInt(Rows[R][1]))));
    except
      on E: EHikariKitDateError do
        Got := KindName(E.Kind);
    end;
    CheckEq(Rows[R][4], Got, 'adjust ' + Rows[R][0] + ' mode=' + Rows[R][1]);
  end;
end;

procedure TestBdCount;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('bd_count.csv', ',', True);
  for R := 0 to High(Rows) do
  begin
    try
      Got := IntStr(Cal(Rows[R][2], Rows[R][3]).CountBusinessDays(D(Rows[R][0]), D(Rows[R][1])));
    except
      on E: EHikariKitDateError do
        Got := KindName(E.Kind);
    end;
    CheckEq(Rows[R][4], Got, 'count ' + Rows[R][0] + '〜' + Rows[R][1]);
  end;
end;

procedure TestPayment;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('payment.csv', ',', True);
  for R := 0 to High(Rows) do
  begin
    try
      Got := DateToIso(Cal(Rows[R][5], Rows[R][6]).PaymentDate(D(Rows[R][0]), ToInt(Rows[R][1]),
        ToInt(Rows[R][2]), ToInt(Rows[R][3]), AdjustOfCode(ToInt(Rows[R][4]))));
    except
      on E: EHikariKitDateError do
        Got := KindName(E.Kind);
    end;
    CheckEq(Rows[R][7], Got, 'payment ' + Rows[R][0] + ' ' + Rows[R][1] + ' ' + Rows[R][2] + ' ' + Rows[R][3]);
  end;
end;

procedure TestNth;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('bd_nth.csv', ',', True);
  for R := 0 to High(Rows) do
  begin
    try
      Got := DateToIso(Cal(Rows[R][3], Rows[R][4]).NthBusinessDayOfMonth(
        ToInt(Rows[R][0]), ToInt(Rows[R][1]), ToInt(Rows[R][2])));
    except
      on E: EHikariKitDateError do
        Got := KindName(E.Kind);
    end;
    CheckEq(Rows[R][5], Got, 'nth ' + Rows[R][0] + '-' + Rows[R][1] + ' n=' + Rows[R][2] + ' flags=' + Rows[R][3]);
  end;
  CheckEq('2026-12-28', DateToIso(TBusinessCalendar.Government.LastBusinessDayOfMonth(2026, 12)), 'Government 2026-12 末');
  CheckEq('2027-01-04', DateToIso(TBusinessCalendar.Government.FirstBusinessDayOfMonth(2027, 1)), 'Government 2027-01 初');
end;

procedure TestCalendarErrors;
var
  Kind: UnicodeString;
  All: TUniDateArray;
  N, I: Integer;
  Dt: TUniDate;
begin
  Kind := '';
  try
    TBusinessCalendar.Standard.IsBusinessDay(UniDate(2100, 1, 4));
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('RANGE', Kind, '祝日を見る設定で範囲外の年');
  Check(TBusinessCalendar.FromFlags(0).IsBusinessDay(UniDate(2100, 1, 4)), '休みなしなら範囲外の年も営業日');
  Kind := '';
  try
    TBusinessCalendar.Standard.AddBusinessDays(UniDate(2099, 12, 30), 5);
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('RANGE', Kind, '2099 年末から 5 営業日後');
  Kind := '';
  try
    AdjustOfCode(9);
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('INVALID', Kind, '寄せ方の番号 9');
  Kind := '';
  try
    TBusinessCalendar.Standard.PaymentDate(UniDate(2026, 1, 1), -1, 1, 0, adjNone);
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('INVALID', Kind, '締め日が負');
  // 毎日休み → 無限ループせず INVALID
  N := 365 + 1;
  SetLength(All, N);
  Dt := UniDate(2026, 1, 1);
  for I := 0 to 364 do
  begin
    All[I] := Dt;
    Dt := DatePlusDays(Dt, 1);
  end;
  All[365] := UniDate(2027, 1, 1);
  Kind := '';
  try
    TBusinessCalendar.FromFlags(0).WithClosedDays(All).AddBusinessDays(UniDate(2025, 12, 31), 1);
  except
    on E: EHikariKitDateError do
      Kind := KindName(E.Kind);
  end;
  CheckEq('INVALID', Kind, '毎日休み');
end;

initialization
  RegisterTest('日付: 和暦の書式', TestWarekiFormat);
  RegisterTest('日付: 和暦の読み取り', TestWarekiParse);
  RegisterTest('日付: 元号と年', TestWarekiMisc);
  RegisterTest('日付: 日付の基本（曜日・日数の往復）', TestDateBasics);
  RegisterTest('日付: 祝日が内閣府の表と全日一致', TestHolidaysAll);
  RegisterTest('日付: 祝日の範囲外は RANGE', TestHolidaysRange);
  RegisterTest('日付: 公表前の年の祝日の予測', TestHolidaysForecast);
  RegisterTest('日付: 満年齢', TestAges);
  RegisterTest('日付: 小学校の入学年', TestSchoolEntry);
  RegisterTest('日付: 営業日の判定', TestBdIs);
  RegisterTest('日付: n営業日後', TestBdAdd);
  RegisterTest('日付: 休みの日の寄せ', TestBdAdjust);
  RegisterTest('日付: 営業日数', TestBdCount);
  RegisterTest('日付: 締め日と支払日', TestPayment);
  RegisterTest('日付: 月のn番目の営業日', TestNth);
  RegisterTest('日付: カレンダーのエラー', TestCalendarErrors);

end.
