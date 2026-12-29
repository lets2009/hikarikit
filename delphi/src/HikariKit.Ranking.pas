{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 順位・ABC 分析モジュール（ranking。Python 版 hikarikit.ranking の Object Pascal 版）。 }
unit HikariKit.Ranking;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TRank = class
  public
    class function Rank(const Values: TUniStringArray; Order, Ties: Int64): TUniStringArray;
    class function RankTable(const Table: TBizTable; Order, Ties: Int64): TBizTable;
    class function TopN(const Table: TBizTable; N, Order: Int64; WithTies: Boolean): TBizTable;
    class function PercentRank(const Values: TUniStringArray; const Value: UnicodeString; Digits, Mode: Int64): UnicodeString;
    class function DeviationScore(const Values: TUniStringArray; Digits, Mode: Int64): TUniStringArray;
  end;

  TAbc = class
  public
    class function Classify(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
    class function Summary(const Res: TBizTable; Digits, Mode: Int64): TBizTable;
    class function ParetoCount(const Values: TUniStringArray; const Pct: UnicodeString): Int64;
  end;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Ranking.ErrorCodes;

{ 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID }
procedure ColDec(const Rows: TBizTable; C: Integer; out Xs: TI64Array; out S: Integer);
var
  Ps: array of TDec;
  I: Integer;
begin
  Xs := nil;
  S := 0;
  SetLength(Ps, Length(Rows));
  for I := 0 to High(Rows) do
  begin
    if Length(Rows[I]) <= C then
      RaiseInvalid('行の列が足りません', RANKING_E_ROW_TOO_SHORT);
    Ps[I] := ParseDec(Rows[I][C]);
  end;
  if Length(Ps) = 0 then
    Exit;
  for I := 0 to High(Ps) do
    if Ps[I].Sc > S then
      S := Ps[I].Sc;
  SetLength(Xs, Length(Ps));
  for I := 0 to High(Ps) do
    Xs[I] := Rescale(Ps[I].M, Ps[I].Sc, S);
end;

procedure Need01(V: Int64);
begin
  if (V < 0) or (V > 1) then
    RaiseInvalid('0 か 1 です', COM_E_BAD_ENUM);
end;

procedure NeedTies(V: Int64);
begin
  if (V < 0) or (V > 3) then
    RaiseInvalid('同順位の付け方は 0〜3 です', COM_E_BAD_ENUM);
end;

{ 各要素の順位（文字列）を入力の順に返す。Idx は順位づけの並び（順位 1 が先頭） }
function Ranks(const Xs: TI64Array; Order, Ties: Integer; out Idx: TIntArray): TUniStringArray;
var
  Pos, Q, Dense, K, T: Integer;
  V2: Int64;
  R: UnicodeString;
begin
  Idx := SortedIdx(Xs, Order = 0);
  Result := nil;
  SetLength(Result, Length(Xs));
  Pos := 0;
  Dense := 0;
  while Pos < Length(Idx) do
  begin
    Q := Pos;
    while (Q < Length(Idx)) and (Xs[Idx[Q]] = Xs[Idx[Pos]]) do
      Inc(Q);
    Inc(Dense);
    K := Q - Pos;
    for T := Pos to Q - 1 do
    begin
      if Ties = 0 then
        R := IntStr(Pos + 1)
      else if Ties = 1 then
        R := IntStr(Dense)
      else if Ties = 2 then
      begin
        V2 := 2 * (Pos + 1) + K - 1;
        if V2 mod 2 = 1 then
          R := IntStr(V2 div 2) + '.5'
        else
          R := IntStr(V2 div 2) + '.0';
      end
      else
        R := IntStr(T + 1);
      Result[Idx[T]] := R;
    end;
    Pos := Q;
  end;
end;

{ n·Σ(x−x0)² − (Σ(x−x0))² と Σ(x−x0) }
function SSum(const Xs: TI64Array; out T: TBig): TBig;
var
  I: Integer;
  Q, R: TBig;
begin
  T := BigOf(0);
  Q := BigOf(0);
  for I := 0 to High(Xs) do
  begin
    R := BigOf(Xs[I] - Xs[0]);
    T := T + R;
    Q := Q + R * R;
  end;
  Result := BigOf(Length(Xs)) * Q - T * T;
end;

class function TRank.Rank(const Values: TUniStringArray; Order, Ties: Int64): TUniStringArray;
var
  Xs: TI64Array;
  S: Integer;
  Idx: TIntArray;
begin
  try
    ParseDList(Values, Xs, S);
    Need01(Order);
    NeedTies(Ties);
    Result := Ranks(Xs, Integer(Order), Integer(Ties), Idx);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RANK_RANK, [LkCount(Length(Values)), Order, Ties]);
      raise;
    end;
  end;
end;

class function TRank.RankTable(const Table: TBizTable; Order, Ties: Int64): TBizTable;
var
  Xs: TI64Array;
  S, I: Integer;
  Rk: TUniStringArray;
  Idx: TIntArray;
begin
  try
    NeedRows(Length(Table));
    Need01(Order);
    NeedTies(Ties);
    ColDec(Table, 1, Xs, S);
    Rk := Ranks(Xs, Integer(Order), Integer(Ties), Idx);
    Result := nil;
    SetLength(Result, Length(Idx));
    for I := 0 to High(Idx) do
      Result[I] := Cells([Table[Idx[I]][0], Table[Idx[I]][1], Rk[Idx[I]]]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RANK_RANK_TABLE, [LkCount(Length(Table)), Order, Ties]);
      raise;
    end;
  end;
end;

class function TRank.TopN(const Table: TBizTable; N, Order: Int64; WithTies: Boolean): TBizTable;
var
  Xs: TI64Array;
  S, I, Cut: Integer;
  Rk: TUniStringArray;
  Idx: TIntArray;
begin
  try
    NeedRows(Length(Table));
    if N < 0 then
      RaiseInvalid('件数が負です', RANKING_E_TOP_N_NEGATIVE);
    if N > SC_N_MAX then
      RaiseRange('件数が多すぎます', RANKING_E_TOP_N_TOO_LARGE);
    Need01(Order);
    ColDec(Table, 1, Xs, S);
    Rk := Ranks(Xs, Integer(Order), 0, Idx);
    Result := nil;
    if (N = 0) or (Length(Table) = 0) then
      Exit;
    Cut := Length(Idx);
    if N < Cut then
      Cut := Integer(N);
    if WithTies then
      while (Cut < Length(Idx)) and (Xs[Idx[Cut]] = Xs[Idx[Cut - 1]]) do
        Inc(Cut);
    SetLength(Result, Cut);
    for I := 0 to Cut - 1 do
      Result[I] := Cells([Rk[Idx[I]], Table[Idx[I]][0], Table[Idx[I]][1]]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RANK_TOP_N, [LkCount(Length(Table)), N, Order, WithTies]);
      raise;
    end;
  end;
end;

class function TRank.PercentRank(const Values: TUniStringArray; const Value: UnicodeString; Digits, Mode: Int64): UnicodeString;
var
  Xs, Xs2: TI64Array;
  S, S2, D, M, I, N: Integer;
  V: TDec;
  V2: Int64;
  Found: Boolean;
  Less: Int64;
begin
  try
    ParseDList(Values, Xs, S);
    V := ParseDec(Value);
    D := PDigits(Digits);
    M := PMode(Mode);
    S2 := S;
    if V.Sc > S2 then
      S2 := V.Sc;
    Xs2 := Realign(Xs, S, S2);
    V2 := Rescale(V.M, V.Sc, S2);
    N := Length(Xs2);
    Found := False;
    for I := 0 to N - 1 do
      if Xs2[I] = V2 then
        Found := True;
    if (N < 2) or not Found then
    begin
      Result := NULL_STR;
      Exit;
    end;
    Less := 0;
    for I := 0 to N - 1 do
      if Xs2[I] < V2 then
        Inc(Less);
    Result := FmtDec(ScaledDiv(BigOf(Less * 100), BigOf(N - 1), 0, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RANK_PERCENT_RANK, [LkCount(Length(Values)), Value, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TRank.DeviationScore(const Values: TUniStringArray; Digits, Mode: Int64): TUniStringArray;
var
  Xs: TI64Array;
  S, D, M, N, I: Integer;
  W, Tt, Dev, V, Base: TBig;
  VR: Int64;
begin
  try
    ParseDList(Values, Xs, S);
    D := PDigits(Digits);
    M := PMode(Mode);
    N := Length(Xs);
    Result := nil;
    if N = 0 then
      Exit;
    W := SSum(Xs, Tt);
    SetLength(Result, N);
    Base := BigOf(50) * PowTen(D);
    for I := 0 to N - 1 do
    begin
      if BigIsZero(W) then
      begin
        Result[I] := FmtDecBig(Base, D);
        Continue;
      end;
      Dev := BigOf(N) * BigOf(Xs[I] - Xs[0]) - Tt;
      VR := SqrtRatioRound(Dev * Dev, W, D + 1, M);
      V := BigOf(VR);
      if Dev.Neg then
        V := -V;
      Result[I] := FmtAnsBig(Base + V, D);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RANK_DEVIATION_SCORE, [LkCount(Length(Values)), Digits, Mode]);
      raise;
    end;
  end;
end;

{ spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数 }
function Pct2(const Sp: TSpec; const Name: UnicodeString): Int64;
var
  D: TDec;
begin
  D := SDec(Sp, Name);
  if D.Sc > 2 then
    RaiseInvalidAt(Name, '小数点以下は 2 桁までです', RANKING_E_PERCENT_TOO_MANY_DECIMALS);
  Result := D.M * Pow10(2 - D.Sc);
end;

function Pct2Arg(const S: UnicodeString): Int64;
var
  D: TDec;
begin
  D := ParseDec(S);
  if D.Sc > 2 then
    RaiseInvalid('小数点以下は 2 桁までです', RANKING_E_PERCENT_TOO_MANY_DECIMALS);
  Result := D.M * Pow10(2 - D.Sc);
end;

class function TAbc.Classify(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Sp: TSpec;
  A100, B100, Edge, D, M: Int64;
  Xs: TI64Array;
  S, I, K: Integer;
  Total, Cum, Before, Ref, Lhs: TBig;
  Idx: TIntArray;
  Share, Cs: Int64;
  Cls: UnicodeString;
  Buf: TRowBuf;
begin
  try
    NeedRows(Length(Table));
    Sp := ParseSpec(Spec, ['a', 'b', 'edge', 'digits', 'mode'], ['a', 'b']);
    A100 := Pct2(Sp, 'a');
    B100 := Pct2(Sp, 'b');
    if not ((0 < A100) and (A100 < B100) and (B100 <= 10000)) then
      RaiseInvalidAt('b', '境目は 0 < a < b <= 100 です', RANKING_E_BAD_ABC_BOUNDARY);
    Edge := SpecIntDef(Sp, 'edge', 0, 1, 0);
    D := SpecIntDef(Sp, 'digits', 0, SC_DIG_FRAC, 2);
    M := SpecIntDef(Sp, 'mode', 0, 3, 1);
    ColDec(Table, 1, Xs, S);
    for I := 0 to High(Xs) do
      if Xs[I] < 0 then
        RaiseInvalid('金額が負です', RANKING_E_NEGATIVE_AMOUNT);
    Result := nil;
    if Length(Table) = 0 then
      Exit;
    Total := BigOf(0);
    for I := 0 to High(Xs) do
      Total := Total + BigOf(Xs[I]);
    if BigIsZero(Total) then
      RaiseInvalid('合計が 0 です', RANKING_E_TOTAL_ZERO);
    Idx := SortedIdx(Xs, True);
    Buf.N := 0;
    Buf.A := nil;
    Cum := BigOf(0);
    for K := 0 to High(Idx) do
    begin
      I := Idx[K];
      Before := Cum;
      Cum := Cum + BigOf(Xs[I]);
      if Edge = 0 then
        Ref := Cum
      else
        Ref := Before;
      Lhs := Ref * BigOf(10000);
      if Edge = 0 then
      begin
        if Lhs <= BigOf(A100) * Total then
          Cls := 'A'
        else if Lhs <= BigOf(B100) * Total then
          Cls := 'B'
        else
          Cls := 'C';
      end
      else
      begin
        if Lhs < BigOf(A100) * Total then
          Cls := 'A'
        else if Lhs < BigOf(B100) * Total then
          Cls := 'B'
        else
          Cls := 'C';
      end;
      Share := ScaledDiv(BigOf(Xs[I]) * BigOf(100), Total, 0, Integer(D), Integer(M));
      Cs := ScaledDiv(Cum * BigOf(100), Total, 0, Integer(D), Integer(M));
      RowAdd(Buf, Cells([IntStr(K + 1), Table[I][0], FmtDec(Xs[I], S), FmtDec(Share, Integer(D)), FmtDec(Cs, Integer(D)), Cls]));
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ABC_CLASSIFY, [LkCount(Length(Table)), Spec]);
      raise;
    end;
  end;
end;

class function TAbc.Summary(const Res: TBizTable; Digits, Mode: Int64): TBizTable;
var
  D, M: Integer;
  Xs: TI64Array;
  S, I, C: Integer;
  Cnt: array[0..2] of Integer;
  Amt: array[0..2] of TBig;
  Total: TBig;
  Cl: Char;
  Share: Int64;
begin
  try
    NeedRows(Length(Res));
    D := PDigits(Digits);
    M := PMode(Mode);
    ColDec(Res, 2, Xs, S);
    for I := 0 to High(Res) do
      if (Length(Res[I]) < 6) or ((Res[I][5] <> 'A') and (Res[I][5] <> 'B') and (Res[I][5] <> 'C')) then
        RaiseInvalid('classify の結果の形ではありません', RANKING_E_BAD_CLASSIFY_RESULT);
    for C := 0 to 2 do
    begin
      Cnt[C] := 0;
      Amt[C] := BigOf(0);
    end;
    Total := BigOf(0);
    for I := 0 to High(Res) do
    begin
      C := Ord(Res[I][5][1]) - Ord('A');
      Inc(Cnt[C]);
      Amt[C] := Amt[C] + BigOf(Xs[I]);
      Total := Total + BigOf(Xs[I]);
    end;
    if BigIsZero(Total) then
    begin
      Result := NullTable;
      Exit;
    end;
    Result := nil;
    SetLength(Result, 3);
    for C := 0 to 2 do
    begin
      Cl := Chr(Ord('A') + C);
      Share := ScaledDiv(Amt[C] * BigOf(100), Total, 0, D, M);
      Result[C] := Cells([UnicodeString(Cl), IntStr(Cnt[C]), FmtAnsBig(Amt[C], S), FmtDec(Share, D)]);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ABC_SUMMARY, [LkCount(Length(Res)), Digits, Mode]);
      raise;
    end;
  end;
end;

class function TAbc.ParetoCount(const Values: TUniStringArray; const Pct: UnicodeString): Int64;
var
  Xs: TI64Array;
  S, I, K: Integer;
  P: Int64;
  Total, Cum: TBig;
  Idx: TIntArray;
begin
  try
    ParseDList(Values, Xs, S);
    P := Pct2Arg(Pct);
    if not ((0 < P) and (P <= 10000)) then
      RaiseInvalid('累積構成比は 0 より大きく 100 以下です', RANKING_E_BAD_PARETO_PERCENT);
    for I := 0 to High(Xs) do
      if Xs[I] < 0 then
        RaiseInvalid('金額が負です', RANKING_E_NEGATIVE_AMOUNT);
    Total := BigOf(0);
    for I := 0 to High(Xs) do
      Total := Total + BigOf(Xs[I]);
    if BigIsZero(Total) then
    begin
      Result := NULL_INT;
      Exit;
    end;
    Idx := SortedIdx(Xs, True);
    Cum := BigOf(0);
    for K := 0 to High(Idx) do
    begin
      Cum := Cum + BigOf(Xs[Idx[K]]);
      if Cum * BigOf(10000) >= BigOf(P) * Total then
      begin
        Result := K + 1;
        Exit;
      end;
    end;
    Result := Length(Xs);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ABC_PARETO_COUNT, [LkCount(Length(Values)), Pct]);
      raise;
    end;
  end;
end;

end.
