{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 同一判定モジュール（Java 版 com.mileagetechno.hikarikit.doitsu の Object Pascal 版）。
  2 件の点数（TScore.Pair）と、表の中の「同じ」の束ね（TCluster.Group・Pairs）。仕様は 説明書_同一判定モジュール.md。
  浮動小数点は使わない。列の番号・件の番号は 1 始まり。
  名寄せ（HikariKit.Nayose）の正規化を種類ごとに使う。 }
unit HikariKit.Doitsu;

interface

uses
  SysUtils, HikariKit.Common;

type
  { spec が不正・列が表の幅を超える・比べる組の数が max_pairs を超えるとき。Kind は ukInvalid（正解表では !INVALID） }
  EHikariKitDoitsuError = class(EHikariKitError);

  { 表：件の並び（件は列の並び） }
  TDoitsuTable = array of TUniStringArray;
  TDoitsuIntArray = array of Integer;

  { 2 件の点数。Points は spec の fields の順の項目ごとの点（比べなかった項目は DOITSU_NONE = -1） }
  TPairScore = record
    Score: Integer;
    Columns: TDoitsuIntArray;
    Points: TDoitsuIntArray;
  end;

  { 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。相手が無いときは Partner・PartnerScore とも 0 }
  TGroupRow = record
    Index: Integer;
    Cluster: Integer;
    Representative: Integer;
    RepresentativeScore: Integer;
    Partner: Integer;
    PartnerScore: Integer;
  end;
  TGroupRowArray = array of TGroupRow;

  { しきい値以上だった組。A < B（件番号）。Detail は 列:点 を , でつないだもの（比べなかった項目は 列:-） }
  TPairRow = record
    A: Integer;
    B: Integer;
    Score: Integer;
    Detail: UnicodeString;
  end;
  TPairRowArray = array of TPairRow;

const
  DOITSU_NONE = -1;

type
  TScore = class
  public
    { 1 件 A・B（文字列の並び）を spec（'fields=列:種類:重み,…'）で比べる。spec が不正なら EHikariKitDoitsuError }
    class function Pair(const A, B: TUniStringArray; const Spec: UnicodeString): TPairScore;
  end;

  TCluster = class
  public
    { 表 Rows の各件をまとまりに束ね、件番号の順に返す }
    class function Group(const Rows: TDoitsuTable; const Spec: UnicodeString): TGroupRowArray;
    { 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に返す }
    class function Pairs(const Rows: TDoitsuTable; const Spec: UnicodeString): TPairRowArray;
  end;

{ 項目ごとの点を 列:点 を , でつないだ文字列にする（比べなかった項目は 列:-） }
function PairScoreDetail(const S: TPairScore): UnicodeString;
{ '点数|項目ごとの点' }
function PairScoreToString(const S: TPairScore): UnicodeString;
{ 結果の 1 行を文字列の並びにする }
function GroupRowToStrings(const R: TGroupRow): TUniStringArray;
function PairRowToStrings(const R: TPairRow): TUniStringArray;

implementation

uses
  HikariKit.Nayose, HikariKit.Doitsu.ErrorCodes;

const
  K_EXACT = 0;
  K_COMPANY = 1;
  K_PERSON = 2;
  K_KANA = 3;
  K_ADDRESS = 4;
  K_PHONE = 5;
  K_POSTAL = 6;
  K_SIMILAR = 7;
  KIND_NAMES: array[0..7] of UnicodeString =
    ('exact', 'company', 'person', 'kana', 'address', 'phone', 'postal', 'similar');

  MAX_FIELDS = 100;
  MAX_BLOCKS = 10;
  MAX_WEIGHT = 1000;
  MAX_BLOCK_LEN = 20;
  MAX_PAIRS_LIMIT = 10000000;
  DEFAULT_THRESHOLD = 80;
  DEFAULT_MAX_PAIRS = 1000000;

type
  TFld = record
    Col: Integer;
    Kind: Integer;
    Num: Integer;
  end;
  TFldArray = array of TFld;

  TSpec = record
    Fields: TFldArray;
    Block: TFldArray;
    Threshold: Integer;
    MaxPairs: Integer;
  end;

  { 1 件ぶんの正規化ずみの値（fields の順） }
  TNormRow = record
    S: TUniStringArray;
    CP: array of TUniCodePoints;
  end;
  TNormRowArray = array of TNormRow;

  TInt64Array = array of Int64;

  TEdge = record
    I: Integer;
    J: Integer;
    Score: Integer;
    Per: TDoitsuIntArray;
  end;
  TEdgeArray = array of TEdge;

procedure Bad(const Msg, Code: UnicodeString);
begin
  raise EHikariKitDoitsuError.CreateCoded(ukInvalid, Code, Msg);
end;

{ ---- spec の読み取り ---- }

{ 先頭が 1〜9 で、あとは 0〜9 の MaxLen 桁まで }
function IsNum(const S: UnicodeString; MaxLen: Integer): Boolean;
var
  I: Integer;
begin
  Result := (Length(S) >= 1) and (Length(S) <= MaxLen) and (S[1] >= '1') and (S[1] <= '9');
  if Result then
    for I := 2 to Length(S) do
      if (S[I] < '0') or (S[I] > '9') then
      begin
        Result := False;
        Exit;
      end;
end;

function ToInt(const S: UnicodeString): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Length(S) do
    Result := Result * 10 + (Ord(S[I]) - Ord('0'));
end;

function KindIndex(const S: UnicodeString): Integer;
var
  I: Integer;
begin
  for I := 0 to High(KIND_NAMES) do
    if KIND_NAMES[I] = S then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

{ 列:種類:数 を読む。LastMax はその数の最大の桁数、LastLimit は最大値 }
function ParseFld(const X: UnicodeString; LastDigits, LastLimit: Integer; const What, Code: UnicodeString): TFld;
var
  P: TUniStringArray;
begin
  P := SplitChar(X, ':');
  if (Length(P) <> 3) or not IsNum(P[0], 9) or (KindIndex(P[1]) < 0) or not IsNum(P[2], LastDigits)
    or (ToInt(P[2]) > LastLimit) then
    Bad(What, Code);
  Result.Col := ToInt(P[0]);
  Result.Kind := KindIndex(P[1]);
  Result.Num := ToInt(P[2]);
end;

function ParseSpec(const Spec: UnicodeString; const Allowed: array of UnicodeString): TSpec;
var
  Parts, Xs: TUniStringArray;
  Names, Vals: TUniStringArray;
  I, K, P: Integer;
  Name: UnicodeString;
  Ok: Boolean;

  function Seen(const N: UnicodeString): Integer;
  var
    Q: Integer;
  begin
    Result := -1;
    for Q := 0 to High(Names) do
      if Names[Q] = N then
      begin
        Result := Q;
        Exit;
      end;
  end;

begin
  Names := nil;
  Vals := nil;
  Parts := SplitChar(Spec, ';');
  for I := 0 to High(Parts) do
  begin
    P := IndexOfChar(Parts[I], '=');
    if P < 1 then
      Bad('spec は 名前=値 を ; でつなぐ', DOITSU_E_SPEC_SYNTAX);
    Name := Copy(Parts[I], 1, P - 1);
    Ok := False;
    for K := 0 to High(Allowed) do
      if Allowed[K] = Name then
        Ok := True;
    if (not Ok) or (Seen(Name) >= 0) then
      Bad('spec の名前が不正です: ' + Name, DOITSU_E_BAD_SPEC_NAME);
    SetLength(Names, Length(Names) + 1);
    SetLength(Vals, Length(Vals) + 1);
    Names[High(Names)] := Name;
    Vals[High(Vals)] := Copy(Parts[I], P + 1, Length(Parts[I]) - P);
  end;
  K := Seen('fields');
  if K < 0 then
    Bad('spec に fields がありません', DOITSU_E_MISSING_FIELDS);
  Result.Fields := nil;
  Result.Block := nil;
  Result.Threshold := DEFAULT_THRESHOLD;
  Result.MaxPairs := DEFAULT_MAX_PAIRS;
  Xs := SplitChar(Vals[K], ',');
  SetLength(Result.Fields, Length(Xs));
  for I := 0 to High(Xs) do
    Result.Fields[I] := ParseFld(Xs[I], 4, MAX_WEIGHT, 'fields は 列:種類:重み を , でつなぐ', DOITSU_E_BAD_FIELDS);
  if Length(Result.Fields) > MAX_FIELDS then
    Bad('fields が多すぎます', DOITSU_E_TOO_MANY_FIELDS);
  K := Seen('threshold');
  if K >= 0 then
  begin
    if (not IsNum(Vals[K], 3)) or (ToInt(Vals[K]) > 100) then
      Bad('threshold は 1〜100', DOITSU_E_BAD_THRESHOLD);
    Result.Threshold := ToInt(Vals[K]);
  end;
  K := Seen('block');
  if K >= 0 then
  begin
    Xs := SplitChar(Vals[K], ',');
    SetLength(Result.Block, Length(Xs));
    for I := 0 to High(Xs) do
      Result.Block[I] := ParseFld(Xs[I], 2, MAX_BLOCK_LEN, 'block は 列:種類:長さ を , でつなぐ', DOITSU_E_BAD_BLOCK);
    if Length(Result.Block) > MAX_BLOCKS then
      Bad('block が多すぎます', DOITSU_E_TOO_MANY_BLOCKS);
  end;
  K := Seen('max_pairs');
  if K >= 0 then
  begin
    if (not IsNum(Vals[K], 8)) or (ToInt(Vals[K]) > MAX_PAIRS_LIMIT) then
      Bad('max_pairs は 1〜10000000', DOITSU_E_BAD_MAX_PAIRS);
    Result.MaxPairs := ToInt(Vals[K]);
  end;
end;

function Cell(const Row: TUniStringArray; Col: Integer): UnicodeString;
begin
  if Col <= Length(Row) then
    Result := Row[Col - 1]
  else
    Result := '';
end;

{ ---- 正規化 ---- }

function DigitsOnly(const S: UnicodeString): UnicodeString;
var
  I: Integer;
  C: WideChar;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if (C >= #$FF10) and (C <= #$FF19) then
      C := WideChar(Ord(C) - $FEE0);
    if (C >= '0') and (C <= '9') then
      Result := Result + C;
  end;
end;

function Normalize(Kind: Integer; const V: UnicodeString): UnicodeString;
var
  D: UnicodeString;
  K: Integer;
begin
  case Kind of
    K_EXACT: Result := V;
    K_COMPANY: Result := TNayose.NormalizeCompany(V, NAYOSE_STANDARD, NAYOSE_CORP_REMOVE);
    K_PERSON: Result := TNayose.NormalizePerson(V, NAYOSE_STANDARD);
    K_KANA: Result := TNayose.NormalizeKana(V, NAYOSE_LOOSE);
    K_ADDRESS: Result := TNayose.NormalizeAddress(V, NAYOSE_STANDARD);
    K_SIMILAR: Result := TNayose.NormalizeText(V, NAYOSE_STANDARD);
  else
    begin
      D := DigitsOnly(V);
      if Kind = K_PHONE then
      begin
        K := 1;
        while (K <= Length(V)) and ((V[K] = ' ') or (V[K] = #$3000)) do
          Inc(K);
        if (K <= Length(V)) and ((V[K] = '+') or (V[K] = #$FF0B)) and (Copy(D, 1, 2) = '81') then
          D := '0' + Copy(D, 3, Length(D) - 2);
        Result := D;
      end
      else if Length(D) = 7 then
        Result := D
      else
        Result := '';
    end;
  end;
end;

function PrepareRow(const Row: TUniStringArray; const Fields: TFldArray): TNormRow;
var
  I: Integer;
begin
  Result.S := nil;
  Result.CP := nil;
  SetLength(Result.S, Length(Fields));
  SetLength(Result.CP, Length(Fields));
  for I := 0 to High(Fields) do
  begin
    Result.S[I] := Normalize(Fields[I].Kind, Cell(Row, Fields[I].Col));
    Result.CP[I] := ToCodePoints(Result.S[I]);
  end;
end;

{ ---- 点数 ---- }

{ レーベンシュタイン距離（コードポイント単位・O(n·m) の時間・O(min(n, m)) の領域） }
function Lev(const A0, B0: TUniCodePoints): Integer;
var
  A, B, T: TUniCodePoints;
  Prev, Cur, Tmp: TDoitsuIntArray;
  I, J, Cost, V: Integer;
begin
  A := A0;
  B := B0;
  if Length(A) < Length(B) then
  begin
    T := A;
    A := B;
    B := T;
  end;
  Prev := nil;
  Cur := nil;
  SetLength(Prev, Length(B) + 1);
  SetLength(Cur, Length(B) + 1);
  for J := 0 to Length(B) do
    Prev[J] := J;
  for I := 1 to Length(A) do
  begin
    Cur[0] := I;
    for J := 1 to Length(B) do
    begin
      if A[I - 1] = B[J - 1] then
        Cost := 0
      else
        Cost := 1;
      V := Prev[J] + 1;
      if Cur[J - 1] + 1 < V then
        V := Cur[J - 1] + 1;
      if Prev[J - 1] + Cost < V then
        V := Prev[J - 1] + Cost;
      Cur[J] := V;
    end;
    Tmp := Prev;
    Prev := Cur;
    Cur := Tmp;
  end;
  Result := Prev[Length(B)];
end;

function Similar(const A, B: TUniCodePoints): Integer;
var
  N: Integer;
begin
  N := Length(A);
  if Length(B) > N then
    N := Length(B);
  Result := 100 * (N - Lev(A, B)) div N;
end;

function FirstDigit(const S: TUniCodePoints): Integer;
var
  I: Integer;
begin
  for I := 0 to High(S) do
    if (S[I] >= Ord('0')) and (S[I] <= Ord('9')) then
    begin
      Result := I;
      Exit;
    end;
  Result := Length(S);
end;

function SameCps(const A: TUniCodePoints; AFrom, ATo: Integer; const B: TUniCodePoints; BFrom, BTo: Integer): Boolean;
var
  I: Integer;
begin
  Result := (ATo - AFrom) = (BTo - BFrom);
  if Result then
    for I := 0 to ATo - AFrom - 1 do
      if A[AFrom + I] <> B[BFrom + I] then
      begin
        Result := False;
        Exit;
      end;
end;

{ 正規化ずみの空でない 2 つの値の点（0〜100） }
function Points(Kind: Integer; const SA, SB: UnicodeString; const A, B: TUniCodePoints): Integer;
var
  DA, DB: Integer;
begin
  case Kind of
    K_EXACT:
      if SA = SB then
        Result := 100
      else
        Result := 0;
    K_PHONE:
      if SA = SB then
        Result := 100
      else if (Length(SA) >= 4) and (Length(SB) >= 4) and (Copy(SA, Length(SA) - 3, 4) = Copy(SB, Length(SB) - 3, 4)) then
        Result := 30
      else
        Result := 0;
    K_POSTAL:
      if SA = SB then
        Result := 100
      else if Copy(SA, 1, 3) = Copy(SB, 1, 3) then
        Result := 30
      else
        Result := 0;
    K_ADDRESS:
      if SA = SB then
        Result := 100
      else
      begin
        DA := FirstDigit(A);
        DB := FirstDigit(B);
        if ((DA = Length(A)) and (DB = Length(B))) or SameCps(A, DA, Length(A), B, DB, Length(B)) then
          Result := Similar(A, B)
        else if SameCps(A, 0, DA, B, 0, DB) then
          Result := 50
        else
          Result := 0;
      end;
  else
    Result := Similar(A, B);
  end;
end;

{ 点数を返し、項目ごとの点を Per に入れる（比べなかった項目は DOITSU_NONE） }
function ScoreRows(const A, B: TNormRow; const Fields: TFldArray; var Per: TDoitsuIntArray): Integer;
var
  I, P: Integer;
  Total, WSum: Int64;
begin
  Total := 0;
  WSum := 0;
  for I := 0 to High(Per) do
  begin
    if (A.S[I] = '') or (B.S[I] = '') then
    begin
      Per[I] := DOITSU_NONE;
      Continue;
    end;
    P := Points(Fields[I].Kind, A.S[I], B.S[I], A.CP[I], B.CP[I]);
    Per[I] := P;
    Total := Total + Int64(P) * Fields[I].Num;
    WSum := WSum + Fields[I].Num;
  end;
  if WSum = 0 then
    Result := 0
  else
    Result := Integer(Total div WSum);
end;

function DetailOf(const Cols, Pts: TDoitsuIntArray): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Cols) do
  begin
    if I > 0 then
      Result := Result + ',';
    Result := Result + IntStr(Cols[I]) + ':';
    if Pts[I] < 0 then
      Result := Result + '-'
    else
      Result := Result + IntStr(Pts[I]);
  end;
end;

function FieldCols(const Fields: TFldArray): TDoitsuIntArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Fields));
  for I := 0 to High(Fields) do
    Result[I] := Fields[I].Col;
end;

function PairScoreDetail(const S: TPairScore): UnicodeString;
begin
  Result := DetailOf(S.Columns, S.Points);
end;

function PairScoreToString(const S: TPairScore): UnicodeString;
begin
  Result := IntStr(S.Score) + '|' + PairScoreDetail(S);
end;

function GroupRowToStrings(const R: TGroupRow): TUniStringArray;
begin
  Result := nil;
  SetLength(Result, 6);
  Result[0] := IntStr(R.Index);
  Result[1] := IntStr(R.Cluster);
  Result[2] := IntStr(R.Representative);
  Result[3] := IntStr(R.RepresentativeScore);
  Result[4] := IntStr(R.Partner);
  Result[5] := IntStr(R.PartnerScore);
end;

function PairRowToStrings(const R: TPairRow): TUniStringArray;
begin
  Result := nil;
  SetLength(Result, 4);
  Result[0] := IntStr(R.A);
  Result[1] := IntStr(R.B);
  Result[2] := IntStr(R.Score);
  Result[3] := R.Detail;
end;

class function TScore.Pair(const A, B: TUniStringArray; const Spec: UnicodeString): TPairScore;
var
  Sp: TSpec;
begin
  try
    Sp := ParseSpec(Spec, ['fields']);
    Result.Points := nil;
    SetLength(Result.Points, Length(Sp.Fields));
    Result.Score := ScoreRows(PrepareRow(A, Sp.Fields), PrepareRow(B, Sp.Fields), Sp.Fields, Result.Points);
    Result.Columns := FieldCols(Sp.Fields);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SCORE_PAIR, [LkCount(Length(A)), LkCount(Length(B)), Spec]);
      raise;
    end;
  end;
end;

{ ---- 束ね ---- }

function BlockKey(Kind: Integer; const V: UnicodeString; N: Integer; out Key: UnicodeString): Boolean;
var
  NV: UnicodeString;
  Cps: TUniCodePoints;
begin
  NV := Normalize(Kind, V);
  Result := NV <> '';
  if not Result then
    Exit;
  if Kind = K_PHONE then
  begin
    if Length(NV) > N then
      Key := Copy(NV, Length(NV) - N + 1, N)
    else
      Key := NV;
  end
  else
  begin
    Cps := ToCodePoints(NV);
    if Length(Cps) > N then
      Key := FromCodePoints(Cps, 0, N)
    else
      Key := NV;
  end;
end;

{ Int64 の並びを昇順にする（マージソート） }
procedure SortInt64(var A: TInt64Array);
var
  Tmp: TInt64Array;

  procedure Sort(Lo, Hi: Integer);
  var
    Mid, I, J, K: Integer;
  begin
    if Hi - Lo < 1 then
      Exit;
    Mid := (Lo + Hi) div 2;
    Sort(Lo, Mid);
    Sort(Mid + 1, Hi);
    I := Lo;
    J := Mid + 1;
    K := Lo;
    while (I <= Mid) and (J <= Hi) do
    begin
      if A[I] <= A[J] then
      begin
        Tmp[K] := A[I];
        Inc(I);
      end
      else
      begin
        Tmp[K] := A[J];
        Inc(J);
      end;
      Inc(K);
    end;
    while I <= Mid do
    begin
      Tmp[K] := A[I];
      Inc(I);
      Inc(K);
    end;
    while J <= Hi do
    begin
      Tmp[K] := A[J];
      Inc(J);
      Inc(K);
    end;
    for K := Lo to Hi do
      A[K] := Tmp[K];
  end;

begin
  Tmp := nil;
  SetLength(Tmp, Length(A));
  Sort(0, High(A));
end;

{ 2 つの昇順の並びを重なりなしでまとめる }
function MergeUnique(const X, Y: TInt64Array): TInt64Array;
var
  I, J, N: Integer;
  V: Int64;
begin
  Result := nil;
  SetLength(Result, Length(X) + Length(Y));
  I := 0;
  J := 0;
  N := 0;
  while (I < Length(X)) or (J < Length(Y)) do
  begin
    if J >= Length(Y) then
    begin
      V := X[I];
      Inc(I);
    end
    else if I >= Length(X) then
    begin
      V := Y[J];
      Inc(J);
    end
    else if X[I] <= Y[J] then
    begin
      V := X[I];
      Inc(I);
    end
    else
    begin
      V := Y[J];
      Inc(J);
    end;
    if (N = 0) or (Result[N - 1] <> V) then
    begin
      Result[N] := V;
      Inc(N);
    end;
  end;
  SetLength(Result, N);
end;

{ UTF-16 の並びとしての大小（ロケールや文字コード変換に頼らない） }
function CompareOrd(const X, Y: UnicodeString): Integer;
var
  I, N: Integer;
begin
  N := Length(X);
  if Length(Y) < N then
    N := Length(Y);
  for I := 1 to N do
    if X[I] <> Y[I] then
    begin
      if X[I] < Y[I] then
        Result := -1
      else
        Result := 1;
      Exit;
    end;
  if Length(X) < Length(Y) then
    Result := -1
  else if Length(X) > Length(Y) then
    Result := 1
  else
    Result := 0;
end;

{ 1 つのブロックの指定で比べる組（i < j、0 始まり。i を上位 32 ビットにした Int64）を昇順で返す }
function BlockPairs(const Rows: TDoitsuTable; const B: TFld; MaxPairs: Integer): TInt64Array;
var
  N, I, K, RunStart, RunEnd, X, Y: Integer;
  Keys: TUniStringArray;
  Has: array of Boolean;
  Order, Tmp: TDoitsuIntArray;
  Total: Int64;
  Cnt: Integer;

  function Less(P, Q: Integer): Boolean;
  var
    C: Integer;
  begin
    C := CompareOrd(Keys[P], Keys[Q]);
    Result := (C < 0) or ((C = 0) and (P < Q));
  end;

  procedure Sort(Lo, Hi: Integer);
  var
    Mid, A, Bb, Kk: Integer;
  begin
    if Hi - Lo < 1 then
      Exit;
    Mid := (Lo + Hi) div 2;
    Sort(Lo, Mid);
    Sort(Mid + 1, Hi);
    A := Lo;
    Bb := Mid + 1;
    Kk := Lo;
    while (A <= Mid) and (Bb <= Hi) do
    begin
      if Less(Order[A], Order[Bb]) then
      begin
        Tmp[Kk] := Order[A];
        Inc(A);
      end
      else
      begin
        Tmp[Kk] := Order[Bb];
        Inc(Bb);
      end;
      Inc(Kk);
    end;
    while A <= Mid do
    begin
      Tmp[Kk] := Order[A];
      Inc(A);
      Inc(Kk);
    end;
    while Bb <= Hi do
    begin
      Tmp[Kk] := Order[Bb];
      Inc(Bb);
      Inc(Kk);
    end;
    for Kk := Lo to Hi do
      Order[Kk] := Tmp[Kk];
  end;

begin
  Result := nil;
  N := Length(Rows);
  Keys := nil;
  Has := nil;
  Order := nil;
  Tmp := nil;
  SetLength(Keys, N);
  SetLength(Has, N);
  SetLength(Order, N);
  SetLength(Tmp, N);
  Cnt := 0;
  for I := 0 to N - 1 do
  begin
    Has[I] := BlockKey(B.Kind, Cell(Rows[I], B.Col), B.Num, Keys[I]);
    if Has[I] then
    begin
      Order[Cnt] := I;
      Inc(Cnt);
    end;
  end;
  SetLength(Order, Cnt);
  SetLength(Tmp, Cnt);
  Sort(0, Cnt - 1);
  { 先に組の数を数える（max_pairs を超えたらすぐ不正） }
  Total := 0;
  RunStart := 0;
  while RunStart < Cnt do
  begin
    RunEnd := RunStart;
    while (RunEnd + 1 < Cnt) and (Keys[Order[RunEnd + 1]] = Keys[Order[RunStart]]) do
      Inc(RunEnd);
    K := RunEnd - RunStart + 1;
    Total := Total + Int64(K) * (K - 1) div 2;
    if Total > MaxPairs then
      Bad('比べる組の数が max_pairs を超えています', DOITSU_E_TOO_MANY_PAIRS);
    RunStart := RunEnd + 1;
  end;
  SetLength(Result, Integer(Total));
  K := 0;
  RunStart := 0;
  while RunStart < Cnt do
  begin
    RunEnd := RunStart;
    while (RunEnd + 1 < Cnt) and (Keys[Order[RunEnd + 1]] = Keys[Order[RunStart]]) do
      Inc(RunEnd);
    for X := RunStart to RunEnd do
      for Y := X + 1 to RunEnd do
      begin
        Result[K] := (Int64(Order[X]) shl 32) or Int64(Order[Y]);
        Inc(K);
      end;
    RunStart := RunEnd + 1;
  end;
  SortInt64(Result);
end;

{ 比べる組（i < j、0 始まり）を (i, j) の昇順の Int64（i を上位 32 ビット）で返す }
function Candidates(const Rows: TDoitsuTable; const Sp: TSpec): TInt64Array;
var
  N, I, J, K: Integer;
  Total: Int64;
begin
  Result := nil;
  N := Length(Rows);
  if Length(Sp.Block) = 0 then
  begin
    Total := Int64(N) * (N - 1) div 2;
    if Total > Sp.MaxPairs then
      Bad('比べる組の数が max_pairs を超えています', DOITSU_E_TOO_MANY_PAIRS);
    SetLength(Result, Integer(Total));
    K := 0;
    for I := 0 to N - 1 do
      for J := I + 1 to N - 1 do
      begin
        Result[K] := (Int64(I) shl 32) or Int64(J);
        Inc(K);
      end;
    Exit;
  end;
  for K := 0 to High(Sp.Block) do
  begin
    Result := MergeUnique(Result, BlockPairs(Rows, Sp.Block[K], Sp.MaxPairs));
    if Length(Result) > Sp.MaxPairs then
      Bad('比べる組の数が max_pairs を超えています', DOITSU_E_TOO_MANY_PAIRS);
  end;
end;

procedure Prepare(const Rows: TDoitsuTable; const Spec: UnicodeString; out Sp: TSpec;
  out Norms: TNormRowArray; out Edges: TEdgeArray);
var
  W, I, J, K, C, S: Integer;
  Cand: TInt64Array;
  Per: TDoitsuIntArray;
begin
  Sp := ParseSpec(Spec, ['fields', 'threshold', 'block', 'max_pairs']);
  if Length(Rows) > 0 then
  begin
    W := 0;
    for I := 0 to High(Rows) do
      if Length(Rows[I]) > W then
        W := Length(Rows[I]);
    for I := 0 to High(Sp.Fields) do
      if Sp.Fields[I].Col > W then
        Bad('列の番号が表の幅を超えています', DOITSU_E_COLUMN_BEYOND_WIDTH);
    for I := 0 to High(Sp.Block) do
      if Sp.Block[I].Col > W then
        Bad('列の番号が表の幅を超えています', DOITSU_E_COLUMN_BEYOND_WIDTH);
  end;
  Norms := nil;
  SetLength(Norms, Length(Rows));
  for I := 0 to High(Rows) do
    Norms[I] := PrepareRow(Rows[I], Sp.Fields);
  Edges := nil;
  C := 0;
  Cand := Candidates(Rows, Sp);
  for K := 0 to High(Cand) do
  begin
    I := Integer(Cand[K] shr 32);
    J := Integer(Cand[K] and $FFFFFFFF);
    Per := nil;
    SetLength(Per, Length(Sp.Fields));
    S := ScoreRows(Norms[I], Norms[J], Sp.Fields, Per);
    if S >= Sp.Threshold then
    begin
      if C = Length(Edges) then
        SetLength(Edges, C * 2 + 16);
      Edges[C].I := I;
      Edges[C].J := J;
      Edges[C].Score := S;
      Edges[C].Per := Per;
      Inc(C);
    end;
  end;
  SetLength(Edges, C);
end;

function FindRoot(var Parent: TDoitsuIntArray; X: Integer): Integer;
begin
  while Parent[X] <> X do
  begin
    Parent[X] := Parent[Parent[X]];
    X := Parent[X];
  end;
  Result := X;
end;

class function TCluster.Group(const Rows: TDoitsuTable; const Spec: UnicodeString): TGroupRowArray;
var
  Sp: TSpec;
  Norms: TNormRowArray;
  Edges: TEdgeArray;
  N, I, E, K, A, B, RI, RJ, Rep, RS: Integer;
  Parent, BestScore, BestWith, Per: TDoitsuIntArray;
begin
  try
    Prepare(Rows, Spec, Sp, Norms, Edges);
    N := Length(Rows);
    Parent := nil;
    BestScore := nil;
    BestWith := nil;
    Per := nil;
    SetLength(Parent, N);
    SetLength(BestScore, N);
    SetLength(BestWith, N);
    for I := 0 to N - 1 do
    begin
      Parent[I] := I;
      BestScore[I] := 0;
      BestWith[I] := -1;
    end;
    for E := 0 to High(Edges) do
    begin
      RI := FindRoot(Parent, Edges[E].I);
      RJ := FindRoot(Parent, Edges[E].J);
      if RI <> RJ then
      begin
        if RI < RJ then
          Parent[RJ] := RI
        else
          Parent[RI] := RJ;
      end;
      for K := 0 to 1 do
      begin
        if K = 0 then
        begin
          A := Edges[E].I;
          B := Edges[E].J;
        end
        else
        begin
          A := Edges[E].J;
          B := Edges[E].I;
        end;
        if (BestWith[A] < 0) or (Edges[E].Score > BestScore[A])
          or ((Edges[E].Score = BestScore[A]) and (B < BestWith[A])) then
        begin
          BestScore[A] := Edges[E].Score;
          BestWith[A] := B;
        end;
      end;
    end;
    Result := nil;
    SetLength(Result, N);
    SetLength(Per, Length(Sp.Fields));
    for I := 0 to N - 1 do
    begin
      Rep := FindRoot(Parent, I);
      if Rep = I then
        RS := 100
      else
        RS := ScoreRows(Norms[I], Norms[Rep], Sp.Fields, Per);
      Result[I].Index := I + 1;
      Result[I].Cluster := Rep + 1;
      Result[I].Representative := Rep + 1;
      Result[I].RepresentativeScore := RS;
      if BestWith[I] < 0 then
      begin
        Result[I].Partner := 0;
        Result[I].PartnerScore := 0;
      end
      else
      begin
        Result[I].Partner := BestWith[I] + 1;
        Result[I].PartnerScore := BestScore[I];
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLUSTER_GROUP, [LkCount(Length(Rows)), Spec]);
      raise;
    end;
  end;
end;

class function TCluster.Pairs(const Rows: TDoitsuTable; const Spec: UnicodeString): TPairRowArray;
var
  Sp: TSpec;
  Norms: TNormRowArray;
  Edges: TEdgeArray;
  E: Integer;
  Cols: TDoitsuIntArray;
begin
  try
    Prepare(Rows, Spec, Sp, Norms, Edges);
    Cols := FieldCols(Sp.Fields);
    Result := nil;
    SetLength(Result, Length(Edges));
    for E := 0 to High(Edges) do
    begin
      Result[E].A := Edges[E].I + 1;
      Result[E].B := Edges[E].J + 1;
      Result[E].Score := Edges[E].Score;
      Result[E].Detail := DetailOf(Cols, Edges[E].Per);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLUSTER_PAIRS, [LkCount(Length(Rows)), Spec]);
      raise;
    end;
  end;
end;

end.
