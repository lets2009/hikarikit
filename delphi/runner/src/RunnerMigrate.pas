{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: migrate モジュールの関数。python/runner/runner.py の _migrate() と同じ表。 }
unit RunnerMigrate;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.Migrate;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TMigrateConvert.Apply(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TMigrateConvert.ApplyColumn(ArgTable(A, 0), ArgLong(A, 1), ArgStr(A, 2), ListStr(A, 3), ArgStr(A, 4)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TMigrateConvert.CheckDefs(ArgTable(A, 0), ArgLong(A, 1)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TMigrateConvert.Errors(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TMigrateConvert.FindOverflow(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStrList(TMigrateConvert.Kinds());
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateConvert.Value(ArgStr(A, 0), ArgStr(A, 1), ListStr(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.FitDecimal(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.FitInt(ArgStr(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.FitText(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TMigrateValue.IsBlank(ArgStr(A, 0)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TMigrateValue.Length(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.Pad(ArgStr(A, 0), ArgLong(A, 1), ArgStr(A, 2), ArgLong(A, 3)));
end;

function F13(const A: TRunArgs): TRunValue;
var
  B: Integer;
begin
  B := TMigrateValue.ParseBool(ArgStr(A, 0));
  if B < 0 then
    Result := RvNull
  else
    Result := RvBool(B = 1);
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.ParseNumber(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.SetScale(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.SplitPart(ArgStr(A, 0), ArgStr(A, 1), ArgLong(A, 2)));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TMigrateValue.Substr(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

initialization
  RegisterFn('migrate.convert.apply', 'table table string', 'table', F0);
  RegisterFn('migrate.convert.apply_column', 'table int string list:string string', 'table', F1);
  RegisterFn('migrate.convert.check_defs', 'table int', 'int', F2);
  RegisterFn('migrate.convert.errors', 'table table string', 'table', F3);
  RegisterFn('migrate.convert.find_overflow', 'table table string', 'table', F4);
  RegisterFn('migrate.convert.kinds', '', 'list:string', F5);
  RegisterFn('migrate.convert.value', 'string string list:string', 'string', F6);
  RegisterFn('migrate.value.fit_decimal', 'string int int enum', 'string', F7);
  RegisterFn('migrate.value.fit_int', 'string int bool', 'string', F8);
  RegisterFn('migrate.value.fit_text', 'string int enum enum', 'string', F9);
  RegisterFn('migrate.value.is_blank', 'string', 'bool', F10);
  RegisterFn('migrate.value.length', 'string enum', 'int', F11);
  RegisterFn('migrate.value.pad', 'string int string enum', 'string', F12);
  RegisterFn('migrate.value.parse_bool', 'string', 'bool', F13);
  RegisterFn('migrate.value.parse_number', 'string enum', 'string', F14);
  RegisterFn('migrate.value.set_scale', 'string int enum', 'string', F15);
  RegisterFn('migrate.value.split_part', 'string string int', 'string', F16);
  RegisterFn('migrate.value.substr', 'string int int', 'string', F17);

end.
