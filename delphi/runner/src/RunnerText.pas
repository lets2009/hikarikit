{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: text モジュール（HikariKit.Text）の関数。 }
unit RunnerText;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Text, RunnerCore;

function TextErrMap(E: Exception): UnicodeString;
begin
  if E is EHikariKitTextError then
    Result := '!INVALID@' + IntStr(EHikariKitTextError(E).Index)
  else
    Result := '';
end;

function FToHankaku(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKana.ToHankaku(ArgStr(A, 0), ArgInt(A, 1)));
end;

function FToZenkaku(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKana.ToZenkaku(ArgStr(A, 0), ArgInt(A, 1)));
end;

function FHiraToKata(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKana.HiraganaToKatakana(ArgStr(A, 0)));
end;

function FKataToHira(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TKana.KatakanaToHiragana(ArgStr(A, 0)));
end;

function FToZengin(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TZengin.ToZengin(ArgStr(A, 0), ArgBool(A, 1)));
end;

function FToZenginBytes(const A: TRunArgs): TRunValue;
begin
  Result := RvBytes(TZengin.ToZenginBytes(ArgStr(A, 0), ArgBool(A, 1)));
end;

function FAccountName(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TZengin.AccountName(ArgStr(A, 0), ArgBool(A, 1)));
end;

function FFindNonCp932(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCp932.FindNonCp932(ArgStr(A, 0)));
end;

function FIsCp932(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TCp932.IsCp932(ArgStr(A, 0)));
end;

function FToCp932Safe(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCp932.ToCp932Safe(ArgStr(A, 0)));
end;

initialization
  RegisterErrMap(TextErrMap);
  RegisterFn('text.kana.to_hankaku', 'string int', 'string', FToHankaku);
  RegisterFn('text.kana.to_zenkaku', 'string int', 'string', FToZenkaku);
  RegisterFn('text.kana.hiragana_to_katakana', 'string', 'string', FHiraToKata);
  RegisterFn('text.kana.katakana_to_hiragana', 'string', 'string', FKataToHira);
  RegisterFn('text.zengin.to_zengin', 'string bool', 'string', FToZengin);
  RegisterFn('text.zengin.to_zengin_bytes', 'string bool', 'bytes', FToZenginBytes);
  RegisterFn('text.zengin.account_name', 'string bool', 'string', FAccountName);
  RegisterFn('text.cp932.find_non_cp932', 'string', 'int', FFindNonCp932);
  RegisterFn('text.cp932.is_cp932', 'string', 'bool', FIsCp932);
  RegisterFn('text.cp932.to_cp932_safe', 'string', 'string', FToCp932Safe);

end.
