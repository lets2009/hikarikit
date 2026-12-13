{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: decimal_format モジュールの関数。python/runner/runner.py の _decimal_format() と同じ表。 }
unit RunnerDecimalFormat;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.DecimalFormat;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TBinary.Decode(ArgBytes(A, 0), ArgLong(A, 1), ArgBool(A, 2), ArgLong(A, 3), ArgLong(A, 4), ArgBool(A, 5)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TBinary.Encode(ArgLong(A, 0), ArgLong(A, 1), ArgBool(A, 2), ArgLong(A, 3), ArgLong(A, 4), ArgLong(A, 5)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TBinary.Size(ArgLong(A, 0), ArgLong(A, 1)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPacked.Decode(ArgBytes(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TPacked.Encode(ArgLong(A, 0), ArgLong(A, 1), ArgBool(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TPacked.IsValid(ArgBytes(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TZoned.Decode(ArgBytes(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TZoned.Encode(ArgLong(A, 0), ArgLong(A, 1), ArgBool(A, 2), ArgLong(A, 3), ArgLong(A, 4), ArgLong(A, 5)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TZoned.IsValid(ArgBytes(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

initialization
  RegisterFn('decimal_format.binary.decode', 'bytes int bool enum enum bool', 'long', F0);
  RegisterFn('decimal_format.binary.encode', 'long int bool enum enum enum', 'bytes', F1);
  RegisterFn('decimal_format.binary.size', 'int enum', 'int', F2);
  RegisterFn('decimal_format.packed.decode', 'bytes enum bool', 'long', F3);
  RegisterFn('decimal_format.packed.encode', 'long int bool enum enum', 'bytes', F4);
  RegisterFn('decimal_format.packed.is_valid', 'bytes enum bool', 'bool', F5);
  RegisterFn('decimal_format.zoned.decode', 'bytes enum bool', 'long', F6);
  RegisterFn('decimal_format.zoned.encode', 'long int bool enum enum enum', 'bytes', F7);
  RegisterFn('decimal_format.zoned.is_valid', 'bytes enum bool', 'bool', F8);

end.
