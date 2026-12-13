{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: codemap モジュールの関数。python/runner/runner.py の _codemap() と同じ表。 }
unit RunnerCodemap;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  RunnerMigrate, HikariKit.Codemap;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCodeMap.Apply(ArgStr(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStrList(TCodeMap.ApplyAll(ListStr(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCodeMap.ApplyColumn(ArgTable(A, 0), ArgLong(A, 1), ArgTable(A, 2), ArgStr(A, 3)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCodeMap.Check(ArgTable(A, 0), ArgStr(A, 1)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCodeMap.Compose(ArgTable(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCodeMap.FindCycles(ArgTable(A, 0), ArgStr(A, 1)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCodeMap.Invert(ArgTable(A, 0), ArgStr(A, 1)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCodeMap.ManyToOne(ArgTable(A, 0), ArgStr(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCodeMap.NormalizeKey(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCodeMap.OneToMany(ArgTable(A, 0), ArgStr(A, 1)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvStrList(TCodeMap.Unmapped(ListStr(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvStrList(TCodeMap.Unused(ListStr(A, 0), ArgTable(A, 1), ArgStr(A, 2)));
end;

initialization
  RegisterFn('codemap.map.apply', 'string table string', 'string', F0);
  RegisterFn('codemap.map.apply_all', 'list:string table string', 'list:string', F1);
  RegisterFn('codemap.map.apply_column', 'table int table string', 'table', F2);
  RegisterFn('codemap.map.check', 'table string', 'table', F3);
  RegisterFn('codemap.map.compose', 'table table string', 'table', F4);
  RegisterFn('codemap.map.find_cycles', 'table string', 'table', F5);
  RegisterFn('codemap.map.invert', 'table string', 'table', F6);
  RegisterFn('codemap.map.many_to_one', 'table string', 'table', F7);
  RegisterFn('codemap.map.normalize_key', 'string int', 'string', F8);
  RegisterFn('codemap.map.one_to_many', 'table string', 'table', F9);
  RegisterFn('codemap.map.unmapped', 'list:string table string', 'list:string', F10);
  RegisterFn('codemap.map.unused', 'list:string table string', 'list:string', F11);

end.
