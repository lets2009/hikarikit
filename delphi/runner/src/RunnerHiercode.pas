{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: hiercode モジュール（HikariKit.Hiercode）の関数。python/runner/runner.py の _hiercode() と同じ表。 }
unit RunnerHiercode;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Hiercode;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(THierCode.Validate(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvIntN(THierCode.Level(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(THierCode.Segments(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(THierCode.Join(ListStr(A, 0), ArgStr(A, 1)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(THierCode.Parent(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(THierCode.Ancestors(ArgStr(A, 0), ArgStr(A, 1)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(THierCode.IsAncestor(ArgStr(A, 0), ArgStr(A, 1), ArgStr(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(THierCode.Sort(ListStr(A, 0), ArgStr(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(THierCode.ToTable(ListStr(A, 0), ArgStr(A, 1))));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(THierCode.FromTable(TBizTable(ArgTable(A, 0)), ArgStr(A, 1))));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(THierCode.NextSibling(ListStr(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgLong(A, 3)));
end;

initialization
  RegisterFn('hiercode.code.validate', 'string string', 'bool', F0);
  RegisterFn('hiercode.code.level', 'string string', 'int', F1);
  RegisterFn('hiercode.code.segments', 'string string', 'list:string', F2);
  RegisterFn('hiercode.code.join', 'list:string string', 'string', F3);
  RegisterFn('hiercode.code.parent', 'string string', 'string', F4);
  RegisterFn('hiercode.code.ancestors', 'string string', 'list:string', F5);
  RegisterFn('hiercode.code.is_ancestor', 'string string string', 'bool', F6);
  RegisterFn('hiercode.code.sort', 'list:string string', 'list:string', F7);
  RegisterFn('hiercode.code.to_table', 'list:string string', 'table', F8);
  RegisterFn('hiercode.code.from_table', 'table string', 'table', F9);
  RegisterFn('hiercode.code.next_sibling', 'list:string string string enum', 'string', F10);

end.
