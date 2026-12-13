{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: tree モジュール（HikariKit.Tree）の関数。python/runner/runner.py の _tree() と同じ表。 }
unit RunnerTree;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Tree;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TTree.Check(TBizTable(ArgTable(A, 0)))));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TTree.HasCycle(TBizTable(ArgTable(A, 0))));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TTree.CycleMembers(TBizTable(ArgTable(A, 0))));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TTree.Roots(TBizTable(ArgTable(A, 0))));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TTree.Orphans(TBizTable(ArgTable(A, 0))));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TTree.Children(TBizTable(ArgTable(A, 0)), ArgStr(A, 1)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TTree.Descendants(TBizTable(ArgTable(A, 0)), ArgStr(A, 1), ArgBool(A, 2)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TTree.Ancestors(TBizTable(ArgTable(A, 0)), ArgStr(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TTree.Path(TBizTable(ArgTable(A, 0)), ArgStr(A, 1), ArgStr(A, 2)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvIntN(TTree.Depth(TBizTable(ArgTable(A, 0)), ArgStr(A, 1), ArgLong(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TTree.IsLeaf(TBizTable(ArgTable(A, 0)), ArgStr(A, 1)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvStrListN(TTree.Leaves(TBizTable(ArgTable(A, 0))));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvIntN(TTree.SubtreeSize(TBizTable(ArgTable(A, 0)), ArgStr(A, 1)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TTree.IsDescendant(TBizTable(ArgTable(A, 0)), ArgStr(A, 1), ArgStr(A, 2)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvStrN(TTree.LowestCommonAncestor(TBizTable(ArgTable(A, 0)), ArgStr(A, 1), ArgStr(A, 2)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TTree.WouldCycle(TBizTable(ArgTable(A, 0)), ArgStr(A, 1), ArgStr(A, 2)));
end;

function F16(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TTree.DfsOrder(TBizTable(ArgTable(A, 0)), ArgLong(A, 1))));
end;

function F17(const A: TRunArgs): TRunValue;
begin
  Result := RvTableN(TRunTable(TTree.Rollup(TBizTable(ArgTable(A, 0)), ArgLong(A, 1))));
end;

initialization
  RegisterFn('tree.tree.check', 'table', 'table', F0);
  RegisterFn('tree.tree.has_cycle', 'table', 'bool', F1);
  RegisterFn('tree.tree.cycle_members', 'table', 'list:string', F2);
  RegisterFn('tree.tree.roots', 'table', 'list:string', F3);
  RegisterFn('tree.tree.orphans', 'table', 'list:string', F4);
  RegisterFn('tree.tree.children', 'table string', 'list:string', F5);
  RegisterFn('tree.tree.descendants', 'table string bool', 'list:string', F6);
  RegisterFn('tree.tree.ancestors', 'table string', 'list:string', F7);
  RegisterFn('tree.tree.path', 'table string string', 'string', F8);
  RegisterFn('tree.tree.depth', 'table string enum', 'int', F9);
  RegisterFn('tree.tree.is_leaf', 'table string', 'bool', F10);
  RegisterFn('tree.tree.leaves', 'table', 'list:string', F11);
  RegisterFn('tree.tree.subtree_size', 'table string', 'int', F12);
  RegisterFn('tree.tree.is_descendant', 'table string string', 'bool', F13);
  RegisterFn('tree.tree.lowest_common_ancestor', 'table string string', 'string', F14);
  RegisterFn('tree.tree.would_cycle', 'table string string', 'bool', F15);
  RegisterFn('tree.tree.dfs_order', 'table enum', 'table', F16);
  RegisterFn('tree.tree.rollup', 'table enum', 'table', F17);

end.
