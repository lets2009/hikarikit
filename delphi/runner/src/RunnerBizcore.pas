{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: 業務計算の共通部品（HikariKit.Bizcore）の例外の書き方と、拡充の新しいモジュールの実行役が使う小さな部品。 }
unit RunnerBizcore;

interface

uses
  HikariKit.Common, RunnerCore;

{ list:string の引数 K（実行役は 1 行だけの表 Table[0] として持つ） }
function ListStr(const A: TRunArgs; K: Integer): TUniStringArray;

{ 戻り値（値が無いとき NULL_STR・NULL_INT は !NULL。日付は RunnerDateConv の RvUDateN） }
function RvIntN(N: Int64): TRunValue;
function RvStrN(const S: UnicodeString): TRunValue;
function RvStrListN(const L: TUniStringArray): TRunValue;
function RvTableN(const T: TRunTable): TRunValue;
function RvBoolN(N: Int64): TRunValue;

implementation

uses
  SysUtils, HikariKit.Bizcore;

function RvIntN(N: Int64): TRunValue;
begin
  if N = NULL_INT then
    Result := RvNull
  else
    Result := RvInt(N);
end;

function RvStrN(const S: UnicodeString): TRunValue;
begin
  if S = NULL_STR then
    Result := RvNull
  else
    Result := RvStr(S);
end;

function RvStrListN(const L: TUniStringArray): TRunValue;
begin
  if (Length(L) = 1) and (L[0] = NULL_STR) then
    Result := RvNull
  else
    Result := RvStrList(L);
end;

function RvBoolN(N: Int64): TRunValue;
begin
  if N = NULL_INT then
    Result := RvNull
  else
    Result := RvBool(N <> 0);
end;

function RvTableN(const T: TRunTable): TRunValue;
begin
  if (Length(T) = 1) and (Length(T[0]) = 1) and (T[0][0] = NULL_STR) then
    Result := RvNull
  else
    Result := RvTable(T);
end;

function ListStr(const A: TRunArgs; K: Integer): TUniStringArray;
begin
  if Length(A[K].Table) > 0 then
    Result := A[K].Table[0]
  else
    Result := nil;
end;

{ 拡充の新しいモジュールの例外 → !RANGE・!INVALID・!PARSE・!PROTOCOL と、場所つきの !INVALID@場所 }
function BizErrMap(E: Exception): UnicodeString;
begin
  if E is EBizError then
    Result := EBizError(E).Code
  else
    Result := '';
end;

initialization
  RegisterErrMap(BizErrMap);

end.
