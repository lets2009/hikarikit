{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: numtext モジュールの関数。python/runner/runner.py の _numtext() と同じ表。 }
unit RunnerNumtext;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.Numtext;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TNumFixed.Rescale(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNumFormat.Fixed(ArgLong(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TNumFormat.FromUnit(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNumFormat.ManOku(ArgLong(A, 0), ArgLong(A, 1)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNumFormat.Negative(ArgLong(A, 0), ArgLong(A, 1)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TNumFormat.ToUnit(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TNumKanji.Parse(ArgStr(A, 0)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNumKanji.ToPositional(ArgLong(A, 0)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TNumParse.Amount(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TNumParse.Fixed(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

initialization
  RegisterFn('numtext.fixed.rescale', 'long int int enum', 'long', F0);
  RegisterFn('numtext.format.fixed', 'long int bool', 'string', F1);
  RegisterFn('numtext.format.from_unit', 'long int enum enum', 'long', F2);
  RegisterFn('numtext.format.man_oku', 'long enum', 'string', F3);
  RegisterFn('numtext.format.negative', 'long enum', 'string', F4);
  RegisterFn('numtext.format.to_unit', 'long enum int enum', 'long', F5);
  RegisterFn('numtext.kanji.parse', 'string', 'long', F6);
  RegisterFn('numtext.kanji.to_positional', 'long', 'string', F7);
  RegisterFn('numtext.parse.amount', 'string enum', 'long', F8);
  RegisterFn('numtext.parse.fixed', 'string int enum', 'long', F9);

end.
