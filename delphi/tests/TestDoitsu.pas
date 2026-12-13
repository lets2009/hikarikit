{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 同一判定モジュールのテスト（Java 版 DoitsuVectorsTest と同じ内容）。
  全言語共通の正解表 tests/vectors の doitsu_*.tsv で照合する。 }
unit TestDoitsu;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Doitsu, HikariKit.TestKit;

const
  INV = '!INVALID';

{ 表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う }
function SplitEsc(const S: UnicodeString; Sep: WideChar): TUniStringArray;
var
  Cur: UnicodeString;
  I: Integer;
begin
  Result := nil;
  Cur := '';
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '\') and (I < Length(S)) then
    begin
      Cur := Cur + Copy(S, I, 2);
      Inc(I, 2);
    end
    else if S[I] = Sep then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Cur;
      Cur := '';
      Inc(I);
    end
    else
    begin
      Cur := Cur + S[I];
      Inc(I);
    end;
  end;
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := Cur;
end;

function Unesc(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '\') and (I < Length(S)) then
    begin
      Result := Result + S[I + 1];
      Inc(I, 2);
    end
    else
    begin
      Result := Result + S[I];
      Inc(I);
    end;
  end;
end;

function ParseList(const S: UnicodeString): TUniStringArray;
var
  Cs: TUniStringArray;
  C: Integer;
begin
  Result := nil;
  if S = '' then
    Exit;
  Cs := SplitEsc(S, '|');
  SetLength(Result, Length(Cs));
  for C := 0 to High(Cs) do
    Result[C] := Unesc(Cs[C]);
end;

function ParseTable(const S: UnicodeString): TDoitsuTable;
var
  Rs: TUniStringArray;
  R: Integer;
begin
  Result := nil;
  if S = '' then
    Exit;
  Rs := SplitEsc(S, ';');
  SetLength(Result, Length(Rs));
  for R := 0 to High(Rs) do
    Result[R] := ParseList(Rs[R]);
end;

function JoinBar(const P: TUniStringArray): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(P) do
  begin
    if I > 0 then
      Result := Result + '|';
    Result := Result + P[I];
  end;
end;

function RunPair(const A, B, Spec: UnicodeString): UnicodeString;
begin
  try
    Result := PairScoreToString(TScore.Pair(ParseList(A), ParseList(B), Spec));
  except
    on E: EHikariKitDoitsuError do
      Result := INV;
  end;
end;

function RunGroup(const Rows, Spec: UnicodeString): UnicodeString;
var
  G: TGroupRowArray;
  I: Integer;
begin
  Result := '';
  try
    G := TCluster.Group(ParseTable(Rows), Spec);
    for I := 0 to High(G) do
    begin
      if I > 0 then
        Result := Result + ';';
      Result := Result + JoinBar(GroupRowToStrings(G[I]));
    end;
  except
    on E: EHikariKitDoitsuError do
      Result := INV;
  end;
end;

function RunPairs(const Rows, Spec: UnicodeString): UnicodeString;
var
  P: TPairRowArray;
  I: Integer;
begin
  Result := '';
  try
    P := TCluster.Pairs(ParseTable(Rows), Spec);
    for I := 0 to High(P) do
    begin
      if I > 0 then
        Result := Result + ';';
      Result := Result + JoinBar(PairRowToStrings(P[I]));
    end;
  except
    on E: EHikariKitDoitsuError do
      Result := INV;
  end;
end;

procedure TestScorePair;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('doitsu_score_pair.tsv', #9, True);
  Check(Length(Rows) > 100, 'doitsu_score_pair.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][3], RunPair(Rows[R][0], Rows[R][1], Rows[R][2]), 'pair spec=' + Rows[R][2]);
end;

procedure TestGroup;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('doitsu_cluster_group.tsv', #9, True);
  Check(Length(Rows) > 50, 'doitsu_cluster_group.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][2], RunGroup(Rows[R][0], Rows[R][1]), 'group #' + IntStr(R + 1) + ' spec=' + Rows[R][1]);
end;

procedure TestPairs;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('doitsu_cluster_pairs.tsv', #9, True);
  Check(Length(Rows) > 50, 'doitsu_cluster_pairs.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][2], RunPairs(Rows[R][0], Rows[R][1]), 'pairs #' + IntStr(R + 1) + ' spec=' + Rows[R][1]);
end;

procedure TestShape;
var
  A, B: TUniStringArray;
  S: TPairScore;
begin
  A := nil;
  B := nil;
  SetLength(A, 2);
  A[0] := 'サンプル商事';
  A[1] := '03-0000-1234';
  SetLength(B, 2);
  B[0] := 'サンプル商事株式会社';
  B[1] := '';
  S := TScore.Pair(A, B, 'fields=1:company:1,2:phone:1');
  CheckEqInt(100, S.Score, '点数');
  CheckEqInt(100, S.Points[0], '1 項目目の点');
  CheckEqInt(DOITSU_NONE, S.Points[1], '比べなかった項目');
  CheckEq('1:100,2:-', PairScoreDetail(S), '項目ごとの点');
  CheckEq('100|1:100,2:-', PairScoreToString(S), '文字列');
  CheckEq('1|1|1|100|2|100;2|1|1|100|1|100;3|3|3|100|0|0', RunGroup('a;a;b', 'fields=1:exact:1'), '束ねの形');
  CheckEq('1|2|100|1:100', RunPairs('a;a;b', 'fields=1:exact:1'), '組の形');
end;

initialization
  RegisterTest('doitsu 二件の点数', TestScorePair);
  RegisterTest('doitsu 束ね', TestGroup);
  RegisterTest('doitsu 比べた組', TestPairs);
  RegisterTest('doitsu 結果の形', TestShape);

end.
