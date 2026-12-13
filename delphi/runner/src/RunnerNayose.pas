{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: nayose モジュール（HikariKit.Nayose）の関数。 }
unit RunnerNayose;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Nayose, RunnerCore;

function FNormalizeText(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNayose.NormalizeText(ArgStr(A, 0), ArgInt(A, 1)));
end;

function FNormalizeCompany(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNayose.NormalizeCompany(ArgStr(A, 0), ArgInt(A, 1), ArgInt(A, 2)));
end;

function FCompanyParts(const A: TRunArgs): TRunValue;
var
  P: TCompanyParts;
  T: TRunTable;
begin
  P := TNayose.CompanyParts(ArgStr(A, 0));
  T := nil;
  SetLength(T, 1);
  SetLength(T[0], 3);
  T[0][0] := IntStr(P.CorpType);
  T[0][1] := IntStr(P.Position);
  T[0][2] := P.Body;
  Result := RvTable(T);
end;

function FNormalizePerson(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNayose.NormalizePerson(ArgStr(A, 0), ArgInt(A, 1)));
end;

function FNormalizeKana(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNayose.NormalizeKana(ArgStr(A, 0), ArgInt(A, 1)));
end;

function FNormalizeAddress(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNayose.NormalizeAddress(ArgStr(A, 0), ArgInt(A, 1)));
end;

function FStandardKanji(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TNayose.StandardKanji(ArgStr(A, 0)));
end;

initialization
  RegisterFn('nayose.nayose.normalize_text', 'string int', 'string', FNormalizeText);
  RegisterFn('nayose.nayose.normalize_company', 'string int enum', 'string', FNormalizeCompany);
  RegisterFn('nayose.nayose.company_parts', 'string', 'table', FCompanyParts);
  RegisterFn('nayose.nayose.normalize_person', 'string int', 'string', FNormalizePerson);
  RegisterFn('nayose.nayose.normalize_kana', 'string int', 'string', FNormalizeKana);
  RegisterFn('nayose.nayose.normalize_address', 'string int', 'string', FNormalizeAddress);
  RegisterFn('nayose.nayose.standard_kanji', 'string', 'string', FStandardKanji);

end.
