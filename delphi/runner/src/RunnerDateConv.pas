{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: 日付の型の変換（RunnerCore の TRunDate ⇔ HikariKit.Dates の TUniDate）。
  日付を引数・戻り値に使うモジュールの実行役（RunnerDates・RunnerTax など）が使う。 }
unit RunnerDateConv;

interface

uses
  HikariKit.Dates, RunnerCore;

{ 引数 K の日付（呼び出しの前に RunnerCore が検査済み） }
function UD(const A: TRunArgs; K: Integer): TUniDate;
{ 引数 K の日付の一覧 }
function UDates(const A: TRunArgs; K: Integer): TUniDateArray;
{ 日付の戻り値 }
function RvUDate(const D: TUniDate): TRunValue;
{ 日付の一覧の戻り値 }
function RvUDateList(const L: TUniDateArray): TRunValue;
{ 値が無いとき（年 0）は !NULL の日付の戻り値 }
function RvUDateN(const D: TUniDate): TRunValue;

implementation

function ToUni(const D: TRunDate): TUniDate;
begin
  Result := UniDate(D.Year, D.Month, D.Day);
end;

function UD(const A: TRunArgs; K: Integer): TUniDate;
begin
  Result := ToUni(ArgDate(A, K));
end;

function UDates(const A: TRunArgs; K: Integer): TUniDateArray;
var
  Src: TRunDateArray;
  I: Integer;
begin
  Src := ArgDates(A, K);
  Result := nil;
  SetLength(Result, Length(Src));
  for I := 0 to High(Src) do
    Result[I] := ToUni(Src[I]);
end;

function RvUDate(const D: TUniDate): TRunValue;
var
  R: TRunDate;
begin
  R.Year := D.Year;
  R.Month := D.Month;
  R.Day := D.Day;
  Result := RvDate(R);
end;

function RvUDateN(const D: TUniDate): TRunValue;
begin
  if D.Year = 0 then
    Result := RvNull
  else
    Result := RvUDate(D);
end;

function RvUDateList(const L: TUniDateArray): TRunValue;
var
  R: TRunDateArray;
  I: Integer;
begin
  R := nil;
  SetLength(R, Length(L));
  for I := 0 to High(L) do
  begin
    R[I].Year := L[I].Year;
    R[I].Month := L[I].Month;
    R[I].Day := L[I].Day;
  end;
  Result := RvDateList(R);
end;

end.
