{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 日付の読み書きモジュール（dates_text）のテスト。全言語共通の正解表 tests/vectors の dates_ext_text_*.tsv を全関数・全件で照合する。
  見出しの fn 列で関数を選び、引数は a〜e の列を順に使い、答えは expected 列（Python 版のテストと同じ）。 }
unit TestDatesText;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.DatesCalc, HikariKit.DatesText, HikariKit.TestKit;

const
  TABLES: array[0..1] of UnicodeString = ('parse', 'format');
  FN_COUNT = 5;
  FNS: array[0..FN_COUNT - 1] of UnicodeString = (
    'dates.text.parse_date',
    'dates.text.format_date',
    'dates.text.format_range',
    'dates.text.parse_year_month',
    'dates.text.format_year_month'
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
  if E = '' then
    ;
  if F = 'dates.text.parse_date' then
    Result := WDate(TDateText.ParseDate(A))
  else if F = 'dates.text.format_date' then
    Result := TDateText.FormatDate(DateArg(A), B)
  else if F = 'dates.text.format_range' then
    Result := TDateText.FormatRange(DateArg(A), DateArg(B), ToI(C))
  else if F = 'dates.text.parse_year_month' then
    Result := TDateText.ParseYearMonth(A)
  else if F = 'dates.text.format_year_month' then
    Result := TDateText.FormatYearMonth(A, ToI(B))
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
  Total: Integer;
  Got: UnicodeString;
  Idx: Integer;
begin
  Check(Length(FNS) = 5, 'dates_text の関数は 5 個');
  for I := 0 to FN_COUNT - 1 do
    Counts[I] := 0;
  Total := 0;
  for T := 0 to High(TABLES) do
  begin
    Rows := ReadVectors('dates_ext_text_' + TABLES[T] + '.tsv', #9, False);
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
  Check(Total > 800, '正解表の行数');
end;

procedure TestApi;
var
  D: TCalcDate;
  Raised: Boolean;
  Kind: THikariKitErrorKind;
begin
  D := TDateText.ParseDate('令和8年1月5日（月）');
  CheckEq('2026-01-05', WDate(D), '曜日つきの和暦を読む');
  D := TDateText.ParseDate('令和元年5月1日');
  CheckEq('2019-05-01', WDate(D), '元年');
  Raised := False;
  Kind := ukRange;
  try
    TDateText.ParseDate('1/5');
  except
    on Ex: ECalcDateError do
    begin
      Raised := True;
      Kind := Ex.Kind;
    end;
  end;
  Check(Raised and (Kind = ukParse), '読めない形は PARSE');
  Raised := False;
  try
    TDateText.ParseDate('2026年1月5日(火)');
  except
    on Ex: ECalcDateError do
    begin
      Raised := True;
      Kind := Ex.Kind;
    end;
  end;
  Check(Raised and (Kind = ukInvalid), '曜日の食い違いは INVALID');
end;

initialization
  RegisterTest('dates_text 全関数の正解表', TestVectors);
  RegisterTest('dates_text 日付型で受け渡す・誤りの種類', TestApi);

end.
