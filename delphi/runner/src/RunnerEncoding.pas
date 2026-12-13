{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: encoding モジュールの関数。python/runner/runner.py の _encoding() と同じ表。 }
unit RunnerEncoding;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.Encoding;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TConvert.ApplyReplaceTable(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TUtf8.Encode(ArgStr(A, 0)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TUtf8.Decode(ArgBytes(A, 0)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TUtf8.IsValid(ArgBytes(A, 0)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TUtf16.Encode(ArgStr(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TUtf16.Decode(ArgBytes(A, 0), ArgLong(A, 1)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TBom.Detect(ArgBytes(A, 0)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TBom.Strip(ArgBytes(A, 0)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TEncCp932.Encode(ArgStr(A, 0), ArgLong(A, 1), ArgStr(A, 2)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TEncCp932.FindUnconvertible(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TEncCp932.Decode(ArgBytes(A, 0), ArgLong(A, 1)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TEbcdic.Encode(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TEbcdic.Decode(ArgBytes(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TEbcdic.FindUnconvertible(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TEbcdic.IsValid(ArgBytes(A, 0), ArgLong(A, 1)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCustom.CheckTable(ArgStr(A, 0)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TCustom.Encode(ArgStr(A, 0), ArgStr(A, 1), ArgLong(A, 2)));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCustom.Decode(ArgBytes(A, 0), ArgStr(A, 1), ArgLong(A, 2)));
end;

initialization
  RegisterFn('encoding.convert.apply_replace_table', 'string string', 'string', F0);
  RegisterFn('encoding.utf8.encode', 'string', 'bytes', F1);
  RegisterFn('encoding.utf8.decode', 'bytes', 'string', F2);
  RegisterFn('encoding.utf8.is_valid', 'bytes', 'bool', F3);
  RegisterFn('encoding.utf16.encode', 'string enum bool', 'bytes', F4);
  RegisterFn('encoding.utf16.decode', 'bytes enum', 'string', F5);
  RegisterFn('encoding.bom.detect', 'bytes', 'string', F6);
  RegisterFn('encoding.bom.strip', 'bytes', 'bytes', F7);
  RegisterFn('encoding.cp932.encode', 'string enum string', 'bytes', F8);
  RegisterFn('encoding.cp932.find_unconvertible', 'string string', 'long', F9);
  RegisterFn('encoding.cp932.decode', 'bytes enum', 'string', F10);
  RegisterFn('encoding.ebcdic.encode', 'string enum enum', 'bytes', F11);
  RegisterFn('encoding.ebcdic.decode', 'bytes enum enum', 'string', F12);
  RegisterFn('encoding.ebcdic.find_unconvertible', 'string enum', 'long', F13);
  RegisterFn('encoding.ebcdic.is_valid', 'bytes enum', 'bool', F14);
  RegisterFn('encoding.custom.check_table', 'string', 'long', F15);
  RegisterFn('encoding.custom.encode', 'string string enum', 'bytes', F16);
  RegisterFn('encoding.custom.decode', 'bytes string enum', 'string', F17);

end.
