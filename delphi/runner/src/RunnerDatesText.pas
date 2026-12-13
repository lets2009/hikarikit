{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: dates_text モジュール（HikariKit.DatesText）の関数。 }
unit RunnerDatesText;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.DatesCalc, HikariKit.DatesText, RunnerDateConv, RunnerCore;


function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvUDate(TDateText.ParseDate(ArgStr(A, 0)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateText.FormatDate(UD(A, 0), ArgStr(A, 1)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateText.FormatRange(UD(A, 0), UD(A, 1), ArgLong(A, 2)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateText.ParseYearMonth(ArgStr(A, 0)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateText.FormatYearMonth(ArgStr(A, 0), ArgLong(A, 1)));
end;

initialization
  RegisterFn('dates.text.parse_date', 'string', 'date', F0);
  RegisterFn('dates.text.format_date', 'date string', 'string', F1);
  RegisterFn('dates.text.format_range', 'date date enum', 'string', F2);
  RegisterFn('dates.text.parse_year_month', 'string', 'string', F3);
  RegisterFn('dates.text.format_year_month', 'string enum', 'string', F4);

end.
