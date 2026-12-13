{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: fixed モジュールの関数。python/runner/runner.py の _fixed() と同じ表。 }
unit RunnerFixed;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.Fixed;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TPad.Ljust(ArgStr(A, 0), ArgLong(A, 1), ArgStr(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TPad.Rjust(ArgStr(A, 0), ArgLong(A, 1), ArgStr(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TPad.ZeroPad(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TRecord.Join(ArgStr(A, 0), ArgTable(A, 1)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TRecord.JoinHex(ArgStr(A, 0), ArgTable(A, 1)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TRecord.RecordLength(ArgStr(A, 0)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TRecord.Split(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TRecord.SplitHex(ArgBytes(A, 0), ArgStr(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TWidth.ByteLength(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TWidth.Fits(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TWidth.Truncate(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

initialization
  RegisterFn('fixed.pad.ljust', 'string long string enum enum', 'string', F0);
  RegisterFn('fixed.pad.rjust', 'string long string enum enum', 'string', F1);
  RegisterFn('fixed.pad.zero_pad', 'long long enum', 'string', F2);
  RegisterFn('fixed.record.join', 'string table', 'string', F3);
  RegisterFn('fixed.record.join_hex', 'string table', 'bytes', F4);
  RegisterFn('fixed.record.record_length', 'string', 'long', F5);
  RegisterFn('fixed.record.split', 'string string', 'table', F6);
  RegisterFn('fixed.record.split_hex', 'bytes string', 'table', F7);
  RegisterFn('fixed.width.byte_length', 'string enum', 'long', F8);
  RegisterFn('fixed.width.fits', 'string long enum', 'bool', F9);
  RegisterFn('fixed.width.truncate', 'string long enum', 'string', F10);

end.
