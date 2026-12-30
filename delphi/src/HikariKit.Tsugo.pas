{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 突合モジュール（Java 版 com.mileagetechno.hikarikit.tsugo の Object Pascal 版）。
  2 つの表の突合（Reconcile・Summary）と、合算が合う組み合わせの探索（Find）。仕様は 説明書_突合モジュール.md。
  浮動小数点は使わない。表は「件の並び（件は文字列の並び）」で、列の番号・件の番号は 1 始まり。
  名寄せ（HikariKit.Nayose）の NormalizeText を norm の指定のときだけ使う。 }
unit HikariKit.Tsugo;

interface

uses
  SysUtils, HikariKit.Common;

type
  { spec・列の番号・金額が不正なとき。Kind は ukInvalid（正解表では !INVALID） }
  EHikariKitTsugoError = class(EHikariKitError);

  { 表：件の並び（件は列の並び） }
  TTsugoTable = array of TUniStringArray;
  TTsugoInt64Array = array of Int64;
  TTsugoIntArray = array of Integer;

  { 突合の結果の 1 行：状態（TSUGO_MATCH など）・左右の件番号（1 始まり。無い側は 0）・違った項目の番号（, でつなぐ。無ければ空） }
  TMatchRow = record
    Status: UnicodeString;
    Left: Integer;
    Right: Integer;
    Columns: UnicodeString;
  end;
  TMatchRowArray = array of TMatchRow;

const
  TSUGO_MATCH = 'MATCH';
  TSUGO_DIFF = 'DIFF';
  TSUGO_LEFT = 'LEFT';
  TSUGO_RIGHT = 'RIGHT';
  TSUGO_BAD = 'BAD';

type
  TMatch = class
  public
    { Left・Right を Spec に従って突き合わせる。Spec が不正、列の番号が表の幅を超えるときは EHikariKitTsugoError }
    class function Reconcile(const Left, Right: TTsugoTable; const Spec: UnicodeString): TMatchRowArray;
    { 結果を数えて 'MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数' にする。知らない状態があれば EHikariKitTsugoError }
    class function Summary(const Rows: TMatchRowArray): UnicodeString;
  end;

  TCombination = class
  public
    { Amounts（金額の並び）から、合計が Target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
      見つからなければ空。Spec は 'max=5;tol=0;limit=1000000'（どれも省略できる。空でもよい）。
      Spec が不正、金額が 0〜10^15 の外のときは EHikariKitTsugoError }
    class function Find(const Amounts: TTsugoInt64Array; Target: Int64; const Spec: UnicodeString): TTsugoIntArray;
  end;

{ 結果の 1 行を 4 つの文字列（状態・左・右・違った列）にする }
function MatchRowToStrings(const R: TMatchRow): TUniStringArray;

implementation

uses
  HikariKit.Nayose, HikariKit.Tsugo.ErrorCodes;

const
  AMOUNT_MAX = Int64(1000000000000000);

procedure Bad(const Msg, Code: UnicodeString);
begin
  raise EHikariKitTsugoError.CreateCoded(ukInvalid, Code, Msg);
end;

function MatchRowToStrings(const R: TMatchRow): TUniStringArray;
begin
  Result := nil;
  SetLength(Result, 4);
  Result[0] := R.Status;
  Result[1] := IntStr(R.Left);
  Result[2] := IntStr(R.Right);
  Result[3] := R.Columns;
end;

function IsDigit(C: WideChar): Boolean;
begin
  Result := (C >= '0') and (C <= '9');
end;

{ 先頭に 0 の無い 1〜MaxLen 桁の非負整数（0 だけは AllowZero のとき可）。ASCII の数字だけ }
function ParseNat(const S: UnicodeString; MaxLen: Integer; AllowZero: Boolean; out V: Int64): Boolean;
var
  I: Integer;
begin
  V := 0;
  Result := False;
  if (Length(S) < 1) or (Length(S) > MaxLen) then
    Exit;
  for I := 1 to Length(S) do
    if not IsDigit(S[I]) then
      Exit;
  if S[1] = '0' then
  begin
    if not (AllowZero and (Length(S) = 1)) then
      Exit;
  end;
  for I := 1 to Length(S) do
    V := V * 10 + (Ord(S[I]) - Ord('0'));
  Result := True;
end;

{ 列の番号：1 以上・先頭に 0 を付けない・9 桁まで }
function ParseCol(const S: UnicodeString; out C: Integer): Boolean;
var
  V: Int64;
begin
  Result := ParseNat(S, 9, False, V);
  if Result then
    C := Integer(V)
  else
    C := 0;
end;

{ 列の組（左の列・右の列）。どちらも列の番号として正しいとき True }
function ParseColPair(const A, B: UnicodeString; out L, R: Integer): Boolean;
begin
  Result := ParseCol(A, L) and ParseCol(B, R);
end;

type
  TKeyCol = record
    L: Integer;
    R: Integer;
  end;

  TCmpKind = (ckText, ckAmount, ckDate, ckNumber);

  TCmp = record
    L: Integer;
    R: Integer;
    Kind: TCmpKind;
    Tol: Int64;
  end;

  TSpec = record
    Keys: array of TKeyCol;
    Cmps: array of TCmp;
    Norm: Integer;
    Best: Boolean;
  end;

function ParseSpec(const SpecText: UnicodeString): TSpec;
var
  Parts, F, KP: TUniStringArray;
  I, K, P, NameIdx: Integer;
  Name, Val: UnicodeString;
  Names: array[0..3] of UnicodeString;
  Seen: array[0..3] of Boolean;
  Vals: array[0..3] of UnicodeString;
  V: Int64;
  Tol: Int64;
  CL, CR: Integer;
  MatchText: UnicodeString;
begin
  Names[0] := 'key';
  Names[1] := 'cmp';
  Names[2] := 'norm';
  Names[3] := 'match';
  for I := 0 to 3 do
  begin
    Seen[I] := False;
    Vals[I] := '';
  end;
  Parts := SplitChar(SpecText, ';');
  for I := 0 to High(Parts) do
  begin
    P := IndexOfChar(Parts[I], '=');
    if P = 0 then
      Bad('spec は 名前=値 を ; でつなぐ', TSUGO_E_SPEC_SYNTAX);
    Name := Copy(Parts[I], 1, P - 1);
    Val := Copy(Parts[I], P + 1, Length(Parts[I]));
    NameIdx := -1;
    for K := 0 to 3 do
      if Names[K] = Name then
        NameIdx := K;
    if (NameIdx < 0) or Seen[NameIdx] then
      Bad('spec の名前が不正です: ' + Name, TSUGO_E_BAD_SPEC_NAME);
    Seen[NameIdx] := True;
    Vals[NameIdx] := Val;
  end;
  if not Seen[0] then
    Bad('spec に key がありません', TSUGO_E_MISSING_KEY);
  Result.Keys := nil;
  Result.Cmps := nil;
  Result.Norm := 0;
  Result.Best := False;
  Parts := SplitChar(Vals[0], ',');
  SetLength(Result.Keys, Length(Parts));
  for I := 0 to High(Parts) do
  begin
    KP := SplitChar(Parts[I], ':');
    if (Length(KP) <> 2) or not ParseColPair(KP[0], KP[1], CL, CR) then
      Bad('key の列の組が不正です', TSUGO_E_BAD_KEY);
    Result.Keys[I].L := CL;
    Result.Keys[I].R := CR;
  end;
  if Seen[1] then
  begin
    Parts := SplitChar(Vals[1], ',');
    SetLength(Result.Cmps, Length(Parts));
    for I := 0 to High(Parts) do
    begin
      F := SplitChar(Parts[I], ':');
      if Length(F) <> 4 then
        Bad('cmp の項目が不正です', TSUGO_E_BAD_CMP);
      if F[2] = 'text' then
        Result.Cmps[I].Kind := ckText
      else if F[2] = 'amount' then
        Result.Cmps[I].Kind := ckAmount
      else if F[2] = 'date' then
        Result.Cmps[I].Kind := ckDate
      else if F[2] = 'number' then
        Result.Cmps[I].Kind := ckNumber
      else
        Bad('cmp の項目が不正です', TSUGO_E_BAD_CMP);
      if not ParseNat(F[3], 18, True, Tol) then
        Bad('cmp の項目が不正です', TSUGO_E_BAD_CMP);
      if not ParseColPair(F[0], F[1], CL, CR) then
        Bad('cmp の列の組が不正です', TSUGO_E_BAD_CMP);
      if (Result.Cmps[I].Kind in [ckText, ckNumber]) and (Tol <> 0) then
        Bad('text・number の許容は 0', TSUGO_E_BAD_CMP);
      Result.Cmps[I].L := CL;
      Result.Cmps[I].R := CR;
      Result.Cmps[I].Tol := Tol;
    end;
  end;
  if Seen[2] then
  begin
    if not ParseNat(Vals[2], 3, True, V) or (V > 255) then
      Bad('norm は 0〜255', TSUGO_E_BAD_NORM);
    Result.Norm := Integer(V);
  end;
  if Seen[3] then
    MatchText := Vals[3]
  else
    MatchText := 'order';
  if (MatchText <> 'order') and (MatchText <> 'best') then
    Bad('match は order か best', TSUGO_E_BAD_MATCH_MODE);
  Result.Best := MatchText = 'best';
end;

{ 整数に読める形（-? と ASCII の数字 1〜18 桁）なら True }
function ReadInt(const S: UnicodeString; out V: Int64): Boolean;
var
  I, Start: Integer;
  Neg: Boolean;
begin
  V := 0;
  Result := False;
  Start := 1;
  Neg := False;
  if (Length(S) > 0) and (S[1] = '-') then
  begin
    Neg := True;
    Start := 2;
  end;
  if (Length(S) - Start + 1 < 1) or (Length(S) - Start + 1 > 18) then
    Exit;
  for I := Start to Length(S) do
    if not IsDigit(S[I]) then
      Exit;
  for I := Start to Length(S) do
    V := V * 10 + (Ord(S[I]) - Ord('0'));
  if Neg then
    V := -V;
  Result := True;
end;

{ 暦の日付 → 通し日数（整数だけ。グレゴリオ暦） }
function DaysFromCivil(Year: Int64; M, D: Integer): Int64;
var
  Y, Era, Yoe, Doy, Doe: Int64;
  Mp: Integer;
begin
  Y := Year;
  if M <= 2 then
    Y := Y - 1;
  Era := Y div 400; // 年は 1 以上なので Y は 0 以上
  Yoe := Y - Era * 400;
  if M > 2 then
    Mp := M - 3
  else
    Mp := M + 9;
  Doy := (153 * Mp + 2) div 5 + D - 1;
  Doe := Yoe * 365 + Yoe div 4 - Yoe div 100 + Doy;
  Result := Era * 146097 + Doe - 719468;
end;

{ YYYY-MM-DD（暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ False }
function ReadDate(const S: UnicodeString; out Days: Int64): Boolean;
const
  DIM: array[1..12] of Integer = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31);
var
  I, Y, Mo, D, MaxD: Integer;
  Leap: Boolean;
begin
  Days := 0;
  Result := False;
  if Length(S) <> 10 then
    Exit;
  for I := 1 to 10 do
    if (I = 5) or (I = 8) then
    begin
      if S[I] <> '-' then
        Exit;
    end
    else if not IsDigit(S[I]) then
      Exit;
  Y := StrToInt(string(Copy(S, 1, 4)));
  Mo := StrToInt(string(Copy(S, 6, 2)));
  D := StrToInt(string(Copy(S, 9, 2)));
  if (Y < 1) or (Mo < 1) or (Mo > 12) then
    Exit;
  Leap := ((Y mod 4 = 0) and (Y mod 100 <> 0)) or (Y mod 400 = 0);
  MaxD := DIM[Mo];
  if (Mo = 2) and Leap then
    MaxD := 29;
  if (D < 1) or (D > MaxD) then
    Exit;
  Days := DaysFromCivil(Y, Mo, D);
  Result := True;
end;

function Cell(const Row: TUniStringArray; C: Integer): UnicodeString;
begin
  if C <= Length(Row) then
    Result := Row[C - 1]
  else
    Result := '';
end;

function Nz(const S: UnicodeString; Norm: Integer): UnicodeString;
begin
  if Norm <> 0 then
    Result := TNayose.NormalizeText(S, Norm)
  else
    Result := S;
end;

{ キー（各列を長さ付きでつないだ文字列）。どれかの列が空なら False }
function KeyOf(const Row: TUniStringArray; const Sp: TSpec; Side: Integer; out Key: UnicodeString): Boolean;
var
  I, C: Integer;
  V: UnicodeString;
begin
  Key := '';
  Result := False;
  for I := 0 to High(Sp.Keys) do
  begin
    if Side = 0 then
      C := Sp.Keys[I].L
    else
      C := Sp.Keys[I].R;
    V := Nz(Cell(Row, C), Sp.Norm);
    if V = '' then
      Exit;
    Key := Key + IntStr(Length(V)) + ':' + V;
  end;
  Result := True;
end;

type
  { 組 1 つの評価結果 }
  TEval = record
    Status: UnicodeString;
    Cols: TTsugoIntArray;
    Cost: Integer;
    L: Integer;
    R: Integer;
  end;
  TEvalArray = array of TEval;

function Evaluate(const LRow, RRow: TUniStringArray; const Sp: TSpec; Li, Ri: Integer): TEval;
var
  BadCols, DiffCols: TTsugoIntArray;
  I, N: Integer;
  A, B: UnicodeString;
  X, Y, Delta: Int64;
  Okx, Oky: Boolean;
  C: TCmp;
begin
  BadCols := nil;
  DiffCols := nil;
  N := 0;
  for I := 0 to High(Sp.Cmps) do
  begin
    C := Sp.Cmps[I];
    Inc(N);
    A := Cell(LRow, C.L);
    B := Cell(RRow, C.R);
    if C.Kind = ckText then
    begin
      if Nz(A, Sp.Norm) <> Nz(B, Sp.Norm) then
      begin
        SetLength(DiffCols, Length(DiffCols) + 1);
        DiffCols[High(DiffCols)] := N;
      end;
      Continue;
    end;
    if C.Kind = ckDate then
    begin
      Okx := ReadDate(A, X);
      Oky := ReadDate(B, Y);
    end
    else
    begin
      Okx := ReadInt(A, X);
      Oky := ReadInt(B, Y);
    end;
    if not (Okx and Oky) then
    begin
      SetLength(BadCols, Length(BadCols) + 1);
      BadCols[High(BadCols)] := N;
    end
    else
    begin
      Delta := X - Y;
      if Delta < 0 then
        Delta := -Delta;
      if Delta > C.Tol then
      begin
        SetLength(DiffCols, Length(DiffCols) + 1);
        DiffCols[High(DiffCols)] := N;
      end;
    end;
  end;
  Result.L := Li;
  Result.R := Ri;
  if Length(BadCols) > 0 then
  begin
    Result.Status := TSUGO_BAD;
    Result.Cols := BadCols;
    Result.Cost := Length(BadCols) + Length(DiffCols);
  end
  else if Length(DiffCols) > 0 then
  begin
    Result.Status := TSUGO_DIFF;
    Result.Cols := DiffCols;
    Result.Cost := Length(DiffCols);
  end
  else
  begin
    Result.Status := TSUGO_MATCH;
    Result.Cols := nil;
    Result.Cost := 0;
  end;
end;

function JoinCols(const Cols: TTsugoIntArray): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Cols) do
  begin
    if I > 0 then
      Result := Result + ',';
    Result := Result + IntStr(Cols[I]);
  end;
end;

{ 評価結果の並び（違う項目の数 → 左の件番号 → 右の件番号） }
function EvalLess(const A, B: TEval): Boolean;
begin
  if A.Cost <> B.Cost then
    Result := A.Cost < B.Cost
  else if A.L <> B.L then
    Result := A.L < B.L
  else
    Result := A.R < B.R;
end;

procedure SortEvals(var A: TEvalArray);
var
  Tmp: TEvalArray;
  Width, Lo, Mid, Hi, I, J, K, N: Integer;
begin
  N := Length(A);
  Tmp := nil;
  SetLength(Tmp, N);
  Width := 1;
  while Width < N do
  begin
    Lo := 0;
    while Lo < N do
    begin
      Mid := Lo + Width;
      if Mid > N then
        Mid := N;
      Hi := Lo + 2 * Width;
      if Hi > N then
        Hi := N;
      I := Lo;
      J := Mid;
      K := Lo;
      while (I < Mid) and (J < Hi) do
      begin
        if EvalLess(A[J], A[I]) then
        begin
          Tmp[K] := A[J];
          Inc(J);
        end
        else
        begin
          Tmp[K] := A[I];
          Inc(I);
        end;
        Inc(K);
      end;
      while I < Mid do
      begin
        Tmp[K] := A[I];
        Inc(I);
        Inc(K);
      end;
      while J < Hi do
      begin
        Tmp[K] := A[J];
        Inc(J);
        Inc(K);
      end;
      Lo := Lo + 2 * Width;
    end;
    for I := 0 to N - 1 do
      A[I] := Tmp[I];
    Width := Width * 2;
  end;
end;

type
  { キーでまとめるための 1 件（Side 0 は左、1 は右。Idx は 1 始まりの件番号） }
  TKeyItem = record
    Key: UnicodeString;
    Side: Integer;
    Idx: Integer;
  end;
  TKeyItemArray = array of TKeyItem;

function KeyLess(const A, B: TKeyItem): Boolean;
begin
  if A.Key <> B.Key then
    Result := A.Key < B.Key
  else if A.Side <> B.Side then
    Result := A.Side < B.Side
  else
    Result := A.Idx < B.Idx;
end;

procedure SortKeys(var A: TKeyItemArray);
var
  Tmp: TKeyItemArray;
  Width, Lo, Mid, Hi, I, J, K, N: Integer;
begin
  N := Length(A);
  Tmp := nil;
  SetLength(Tmp, N);
  Width := 1;
  while Width < N do
  begin
    Lo := 0;
    while Lo < N do
    begin
      Mid := Lo + Width;
      if Mid > N then
        Mid := N;
      Hi := Lo + 2 * Width;
      if Hi > N then
        Hi := N;
      I := Lo;
      J := Mid;
      K := Lo;
      while (I < Mid) and (J < Hi) do
      begin
        if KeyLess(A[J], A[I]) then
        begin
          Tmp[K] := A[J];
          Inc(J);
        end
        else
        begin
          Tmp[K] := A[I];
          Inc(I);
        end;
        Inc(K);
      end;
      while I < Mid do
      begin
        Tmp[K] := A[I];
        Inc(I);
        Inc(K);
      end;
      while J < Hi do
      begin
        Tmp[K] := A[J];
        Inc(J);
        Inc(K);
      end;
      Lo := Lo + 2 * Width;
    end;
    for I := 0 to N - 1 do
      A[I] := Tmp[I];
    Width := Width * 2;
  end;
end;

procedure AddRow(var Rows: TMatchRowArray; var Count: Integer; const Status: UnicodeString; L, R: Integer;
  const Columns: UnicodeString);
begin
  if Count >= Length(Rows) then
    SetLength(Rows, Length(Rows) * 2 + 16);
  Rows[Count].Status := Status;
  Rows[Count].Left := L;
  Rows[Count].Right := R;
  Rows[Count].Columns := Columns;
  Inc(Count);
end;

class function TMatch.Reconcile(const Left, Right: TTsugoTable; const Spec: UnicodeString): TMatchRowArray;
var
  Sp: TSpec;
  Side, I, J, K, T, Width, Cnt, NL, NR, A, B, NPairs: Integer;
  Tbl: TTsugoTable;
  LKeyOk, RKeyOk, HasPair, UsedRight: array of Boolean;
  Items: TKeyItemArray;
  Key: UnicodeString;
  Ls, Rs: TTsugoIntArray;
  PairEv: TEvalArray;
  All: TEvalArray;
  Ev: TEval;
  Count: Integer;
begin
  try
    Sp := ParseSpec(Spec);
    for Side := 0 to 1 do
    begin
      if Side = 0 then
        Tbl := Left
      else
        Tbl := Right;
      if Length(Tbl) = 0 then
        Continue;
      Width := 0;
      for I := 0 to High(Tbl) do
        if Length(Tbl[I]) > Width then
          Width := Length(Tbl[I]);
      for K := 0 to High(Sp.Keys) do
      begin
        if Side = 0 then
          T := Sp.Keys[K].L
        else
          T := Sp.Keys[K].R;
        if T > Width then
          Bad('列の番号が表の幅を超えています', TSUGO_E_COLUMN_BEYOND_WIDTH);
      end;
      for K := 0 to High(Sp.Cmps) do
      begin
        if Side = 0 then
          T := Sp.Cmps[K].L
        else
          T := Sp.Cmps[K].R;
        if T > Width then
          Bad('列の番号が表の幅を超えています', TSUGO_E_COLUMN_BEYOND_WIDTH);
      end;
    end;
    NL := Length(Left);
    NR := Length(Right);
    LKeyOk := nil;
    RKeyOk := nil;
    HasPair := nil;
    UsedRight := nil;
    PairEv := nil;
    Items := nil;
    SetLength(LKeyOk, NL);
    SetLength(RKeyOk, NR);
    SetLength(HasPair, NL);
    SetLength(UsedRight, NR);
    SetLength(PairEv, NL);
    SetLength(Items, NL + NR);
    Cnt := 0;
    for I := 0 to NL - 1 do
    begin
      LKeyOk[I] := KeyOf(Left[I], Sp, 0, Key);
      HasPair[I] := False;
      if LKeyOk[I] then
      begin
        Items[Cnt].Key := Key;
        Items[Cnt].Side := 0;
        Items[Cnt].Idx := I + 1;
        Inc(Cnt);
      end;
    end;
    for J := 0 to NR - 1 do
    begin
      RKeyOk[J] := KeyOf(Right[J], Sp, 1, Key);
      UsedRight[J] := False;
      if RKeyOk[J] then
      begin
        Items[Cnt].Key := Key;
        Items[Cnt].Side := 1;
        Items[Cnt].Idx := J + 1;
        Inc(Cnt);
      end;
    end;
    SetLength(Items, Cnt);
    SortKeys(Items);
    I := 0;
    while I < Cnt do
    begin
      J := I;
      while (J < Cnt) and (Items[J].Key = Items[I].Key) do
        Inc(J);
      // Items[I..J-1] が同じキー。左の件番号順に続けて右の件番号順
      Ls := nil;
      Rs := nil;
      for K := I to J - 1 do
        if Items[K].Side = 0 then
        begin
          SetLength(Ls, Length(Ls) + 1);
          Ls[High(Ls)] := Items[K].Idx;
        end
        else
        begin
          SetLength(Rs, Length(Rs) + 1);
          Rs[High(Rs)] := Items[K].Idx;
        end;
      if (Length(Ls) > 0) and (Length(Rs) > 0) then
      begin
        if not Sp.Best then
        begin
          NPairs := Length(Ls);
          if Length(Rs) < NPairs then
            NPairs := Length(Rs);
          for T := 0 to NPairs - 1 do
          begin
            Ev := Evaluate(Left[Ls[T] - 1], Right[Rs[T] - 1], Sp, Ls[T], Rs[T]);
            PairEv[Ls[T] - 1] := Ev;
            HasPair[Ls[T] - 1] := True;
            UsedRight[Rs[T] - 1] := True;
          end;
        end
        else
        begin
          All := nil;
          SetLength(All, Length(Ls) * Length(Rs));
          T := 0;
          for A := 0 to High(Ls) do
            for B := 0 to High(Rs) do
            begin
              All[T] := Evaluate(Left[Ls[A] - 1], Right[Rs[B] - 1], Sp, Ls[A], Rs[B]);
              Inc(T);
            end;
          SortEvals(All);
          for T := 0 to High(All) do
          begin
            Ev := All[T];
            if (not HasPair[Ev.L - 1]) and (not UsedRight[Ev.R - 1]) then
            begin
              PairEv[Ev.L - 1] := Ev;
              HasPair[Ev.L - 1] := True;
              UsedRight[Ev.R - 1] := True;
            end;
          end;
        end;
      end;
      I := J;
    end;
    Result := nil;
    Count := 0;
    for I := 1 to NL do
    begin
      if not LKeyOk[I - 1] then
        AddRow(Result, Count, TSUGO_BAD, I, 0, '')
      else if HasPair[I - 1] then
        AddRow(Result, Count, PairEv[I - 1].Status, I, PairEv[I - 1].R, JoinCols(PairEv[I - 1].Cols))
      else
        AddRow(Result, Count, TSUGO_LEFT, I, 0, '');
    end;
    for J := 1 to NR do
    begin
      if not RKeyOk[J - 1] then
        AddRow(Result, Count, TSUGO_BAD, 0, J, '')
      else if not UsedRight[J - 1] then
        AddRow(Result, Count, TSUGO_RIGHT, 0, J, '');
    end;
    SetLength(Result, Count);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MATCH_RECONCILE, [LkCount(Length(Left)), LkCount(Length(Right)), Spec]);
      raise;
    end;
  end;
end;

class function TMatch.Summary(const Rows: TMatchRowArray): UnicodeString;
const
  NAMES: array[0..4] of UnicodeString = ('MATCH', 'DIFF', 'LEFT', 'RIGHT', 'BAD');
var
  Counts: array[0..4] of Integer;
  I, K, Idx: Integer;
begin
  try
    for K := 0 to 4 do
      Counts[K] := 0;
    for I := 0 to High(Rows) do
    begin
      Idx := -1;
      for K := 0 to 4 do
        if NAMES[K] = Rows[I].Status then
          Idx := K;
      if Idx < 0 then
        Bad('状態が不正です', TSUGO_E_BAD_STATUS);
      Inc(Counts[Idx]);
    end;
    Result := '';
    for K := 0 to 4 do
    begin
      if K > 0 then
        Result := Result + '|';
      Result := Result + NAMES[K] + ' ' + IntStr(Counts[K]);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_MATCH_SUMMARY, [LkCount(Length(Rows))]);
      raise;
    end;
  end;
end;

class function TCombination.Find(const Amounts: TTsugoInt64Array; Target: Int64; const Spec: UnicodeString): TTsugoIntArray;
var
  Mx: Integer;
  Tol, Limit, Examined, Total, Delta, V: Int64;
  SeenMax, SeenTol, SeenLimit: Boolean;
  Parts: TUniStringArray;
  I, P, K, N, Q: Integer;
  Name, Val: UnicodeString;
  Idx: TTsugoIntArray;
begin
  try
    Mx := 5;
    Tol := 0;
    Limit := 1000000;
    Result := nil;
    if Spec <> '' then
    begin
      SeenMax := False;
      SeenTol := False;
      SeenLimit := False;
      Parts := SplitChar(Spec, ';');
      for I := 0 to High(Parts) do
      begin
        P := IndexOfChar(Parts[I], '=');
        if P = 0 then
          Bad('spec は 名前=値 を ; でつなぐ', TSUGO_E_SPEC_SYNTAX);
        Name := Copy(Parts[I], 1, P - 1);
        Val := Copy(Parts[I], P + 1, Length(Parts[I]));
        if (Name = 'max') and (not SeenMax) and ParseNat(Val, 3, False, V) then
        begin
          SeenMax := True;
          Mx := Integer(V);
        end
        else if (Name = 'tol') and (not SeenTol) and ParseNat(Val, 15, True, V) then
        begin
          SeenTol := True;
          Tol := V;
        end
        else if (Name = 'limit') and (not SeenLimit) and ParseNat(Val, 12, False, V) then
        begin
          SeenLimit := True;
          Limit := V;
        end
        else
          Bad('spec が不正です: ' + Parts[I], TSUGO_E_BAD_FIND_SPEC);
      end;
      if Mx > 100 then
        Bad('max は 1〜100', TSUGO_E_MAX_TOO_LARGE);
    end;
    if (Target < 0) or (Target > AMOUNT_MAX) then
      Bad('金額は 0〜10^15', TSUGO_E_AMOUNT_OUT_OF_RANGE);
    for I := 0 to High(Amounts) do
      if (Amounts[I] < 0) or (Amounts[I] > AMOUNT_MAX) then
        Bad('金額は 0〜10^15', TSUGO_E_AMOUNT_OUT_OF_RANGE);
    N := Length(Amounts);
    Examined := 0;
    Idx := nil;
    for K := 1 to N do
    begin
      if K > Mx then
        Break;
      SetLength(Idx, K);
      for I := 0 to K - 1 do
        Idx[I] := I;
      while True do
      begin
        Inc(Examined);
        Total := 0;
        for I := 0 to K - 1 do
          Total := Total + Amounts[Idx[I]];
        Delta := Total - Target;
        if Delta < 0 then
          Delta := -Delta;
        if Delta <= Tol then
        begin
          SetLength(Result, K);
          for I := 0 to K - 1 do
            Result[I] := Idx[I] + 1;
          Exit;
        end;
        if Examined >= Limit then
        begin
          Result := nil;
          Exit;
        end;
        P := K - 1;
        while (P >= 0) and (Idx[P] = N - K + P) do
          Dec(P);
        if P < 0 then
          Break;
        Inc(Idx[P]);
        for Q := P + 1 to K - 1 do
          Idx[Q] := Idx[Q - 1] + 1;
      end;
    end;
    Result := nil;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_COMBINATION_FIND, [LkCount(Length(Amounts)), Target, Spec]);
      raise;
    end;
  end;
end;

end.
