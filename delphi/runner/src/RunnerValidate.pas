{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: validate モジュールの関数。python/runner/runner.py の _validate() と同じ表。 }
unit RunnerValidate;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  RunnerMigrate, RunnerNumber, RunnerDatesText, HikariKit.Validate;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TRuleCheck.CheckRules(ArgTable(A, 0)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TRuleCheck.CheckValue(ArgStr(A, 0), ArgStr(A, 1), ListStr(A, 2)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TRuleCheck.Reasons());
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTableCheck.Check(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTableCheck.CheckRef(ArgTable(A, 0), ListStr(A, 1), ArgTable(A, 2), ListStr(A, 3), ArgStr(A, 4)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTableCheck.CheckRows(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTableCheck.CheckSum(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTableCheck.FindDuplicates(ArgTable(A, 0), ListStr(A, 1), ArgStr(A, 2)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TTableCheck.Summary(ArgTable(A, 0)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TValueCheck.CompareDecimal(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsCharset(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsDate(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsDecimal(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsEmail(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsInteger(ArgStr(A, 0)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsPostal(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsTime(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.IsYearMonth(ArgStr(A, 0)));
end;

function F18(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TValueCheck.MatchesMask(ArgStr(A, 0), ArgStr(A, 1)));
end;

initialization
  RegisterFn('validate.rule.check_rules', 'table', 'int', F0);
  RegisterFn('validate.rule.check_value', 'string string list:string', 'int', F1);
  RegisterFn('validate.rule.reasons', '', 'table', F2);
  RegisterFn('validate.table.check', 'table table string', 'table', F3);
  RegisterFn('validate.table.check_ref', 'table list:string table list:string string', 'table', F4);
  RegisterFn('validate.table.check_rows', 'table table string', 'table', F5);
  RegisterFn('validate.table.check_sum', 'table table string', 'table', F6);
  RegisterFn('validate.table.find_duplicates', 'table list:string string', 'table', F7);
  RegisterFn('validate.table.summary', 'table', 'table', F8);
  RegisterFn('validate.value.compare_decimal', 'string string', 'int', F9);
  RegisterFn('validate.value.is_charset', 'string int', 'bool', F10);
  RegisterFn('validate.value.is_date', 'string enum', 'bool', F11);
  RegisterFn('validate.value.is_decimal', 'string int int', 'bool', F12);
  RegisterFn('validate.value.is_email', 'string enum', 'bool', F13);
  RegisterFn('validate.value.is_integer', 'string', 'bool', F14);
  RegisterFn('validate.value.is_postal', 'string enum', 'bool', F15);
  RegisterFn('validate.value.is_time', 'string enum', 'bool', F16);
  RegisterFn('validate.value.is_year_month', 'string', 'bool', F17);
  RegisterFn('validate.value.matches_mask', 'string string', 'bool', F18);

end.
