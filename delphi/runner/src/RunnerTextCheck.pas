{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: text_check モジュールの関数。python/runner/runner.py の _text_check() と同じ表。 }
unit RunnerTextCheck;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.TextCheck;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsZenkakuKana(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsHankakuKana(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsHiragana(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsAlnum(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsDigits(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TKind.FindPlatformDependent(ArgStr(A, 0)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TKind.JisLevel(ArgStr(A, 0)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsJisX0208(ArgStr(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TKind.FindNonbmp(ArgStr(A, 0)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TKind.CountNonbmp(ArgStr(A, 0)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TKind.FindControl(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsPostalCode(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKind.FormatPostalCode(ArgStr(A, 0), ArgBool(A, 1)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsEmail(ArgStr(A, 0), ArgBool(A, 1)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TKind.IsKanaName(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClean.Trim(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClean.SqueezeSpaces(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClean.NormalizeNewline(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F18(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TClean.HasBom(ArgStr(A, 0)));
end;

function F19(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClean.StripBom(ArgStr(A, 0)));
end;

function F20(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClean.AddBom(ArgStr(A, 0)));
end;

function F21(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClean.RemoveControl(ArgStr(A, 0), ArgLong(A, 1)));
end;

initialization
  RegisterFn('text_check.kind.is_zenkaku_kana', 'string int', 'bool', F0);
  RegisterFn('text_check.kind.is_hankaku_kana', 'string int', 'bool', F1);
  RegisterFn('text_check.kind.is_hiragana', 'string int', 'bool', F2);
  RegisterFn('text_check.kind.is_alnum', 'string enum', 'bool', F3);
  RegisterFn('text_check.kind.is_digits', 'string enum', 'bool', F4);
  RegisterFn('text_check.kind.find_platform_dependent', 'string', 'long', F5);
  RegisterFn('text_check.kind.jis_level', 'string', 'int', F6);
  RegisterFn('text_check.kind.is_jis_x0208', 'string int bool', 'bool', F7);
  RegisterFn('text_check.kind.find_nonbmp', 'string', 'long', F8);
  RegisterFn('text_check.kind.count_nonbmp', 'string', 'long', F9);
  RegisterFn('text_check.kind.find_control', 'string int', 'long', F10);
  RegisterFn('text_check.kind.is_postal_code', 'string enum', 'bool', F11);
  RegisterFn('text_check.kind.format_postal_code', 'string bool', 'string', F12);
  RegisterFn('text_check.kind.is_email', 'string bool', 'bool', F13);
  RegisterFn('text_check.kind.is_kana_name', 'string enum enum', 'bool', F14);
  RegisterFn('text_check.clean.trim', 'string enum enum', 'string', F15);
  RegisterFn('text_check.clean.squeeze_spaces', 'string enum enum', 'string', F16);
  RegisterFn('text_check.clean.normalize_newline', 'string enum', 'string', F17);
  RegisterFn('text_check.clean.has_bom', 'string', 'bool', F18);
  RegisterFn('text_check.clean.strip_bom', 'string', 'string', F19);
  RegisterFn('text_check.clean.add_bom', 'string', 'string', F20);
  RegisterFn('text_check.clean.remove_control', 'string int', 'string', F21);

end.
