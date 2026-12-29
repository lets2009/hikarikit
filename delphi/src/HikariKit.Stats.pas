{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 統計モジュール（stats。Python 版 hikarikit.stats の Object Pascal 版）。
  値の一覧は小数の文字列の配列（空の配列は 0 件）。小数は整数＋桁数で持ち、浮動小数点は使わない。
  答えが無いとき（空の一覧・最頻値なし）は NULL_STR を返す（実行役が !NULL にする）。 }
unit HikariKit.Stats;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TStats = class
  public
    class function Count(const Values: TUniStringArray): Int64;
    class function Sum(const Values: TUniStringArray): UnicodeString;
    class function Min(const Values: TUniStringArray): UnicodeString;
    class function Max(const Values: TUniStringArray): UnicodeString;
    class function Range(const Values: TUniStringArray): UnicodeString;
    class function Mean(const Values: TUniStringArray; Digits, Mode: Int64): UnicodeString;
    class function Median(const Values: TUniStringArray; Digits, Mode: Int64): UnicodeString;
    class function Mode(const Values: TUniStringArray; Tie: Int64): UnicodeString;
    { 最頻値の一覧。無ければ長さ 1 で NULL_STR }
    class function Modes(const Values: TUniStringArray): TUniStringArray;
    class function Quantile(const Values: TUniStringArray; const P: UnicodeString; Method, Digits, Mode: Int64): UnicodeString;
    class function Iqr(const Values: TUniStringArray; Method, Digits, Mode: Int64): UnicodeString;
    class function Variance(const Values: TUniStringArray; Kind, Digits, Mode: Int64): UnicodeString;
    class function Stddev(const Values: TUniStringArray; Kind, Digits, Mode: Int64): UnicodeString;
    class function Covariance(const Xs, Ys: TUniStringArray; Kind, Digits, Mode: Int64): UnicodeString;
    class function WeightedMean(const Values, Weights: TUniStringArray; Digits, Mode: Int64): UnicodeString;
    class function Sqrt(const Value: UnicodeString; Digits, Mode: Int64): UnicodeString;
    class function Round(const Value: UnicodeString; Digits, Mode: Int64): UnicodeString;
  end;

implementation

uses
  HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes, HikariKit.Stats.ErrorCodes;

function SumOf(const Xs: TI64Array): TBig;
var
  I: Integer;
begin
  Result := BigOf(0);
  for I := 0 to High(Xs) do
    Result := Result + BigOf(Xs[I]);
end;

function MinOf(const Xs: TI64Array): Int64;
var
  I: Integer;
begin
  Result := Xs[0];
  for I := 1 to High(Xs) do
    if Xs[I] < Result then
      Result := Xs[I];
end;

function MaxOf(const Xs: TI64Array): Int64;
var
  I: Integer;
begin
  Result := Xs[0];
  for I := 1 to High(Xs) do
    if Xs[I] > Result then
      Result := Xs[I];
end;

{ 昇順の ys の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996) }
procedure QuantileRat(const Ys: TI64Array; A, B: Int64; Method: Integer; out Num: TBig; out Den: Int64);
var
  N: Int64;
  Na, H, Dn, J, R: Int64;

  function X(K: Int64): Int64;
  begin
    if K < 1 then
      Result := Ys[0]
    else if K > N then
      Result := Ys[N - 1]
    else
      Result := Ys[K - 1];
  end;

begin
  N := Length(Ys);
  if Method = 1 then
  begin
    J := FloorDiv(N * A + B - 1, B);
    Num := BigOf(X(J));
    Den := 1;
    Exit;
  end;
  if Method = 2 then
  begin
    Na := N * A;
    if Na mod B = 0 then
    begin
      J := Na div B;
      Num := BigOf(X(J)) + BigOf(X(J + 1));
      Den := 2;
      Exit;
    end;
    Num := BigOf(X(FloorDiv(Na + B - 1, B)));
    Den := 1;
    Exit;
  end;
  if Method = 3 then
  begin
    H := 2 * N * A - B;
    Dn := 2 * B;
    J := FloorDiv(H, Dn);
    R := FloorMod(H, Dn);
    if (R = 0) and (FloorMod(J, 2) = 0) then
      Num := BigOf(X(J))
    else
      Num := BigOf(X(J + 1));
    Den := 1;
    Exit;
  end;
  Na := N * A;
  case Method of
    4: begin H := Na; Dn := B; end;
    5: begin H := 2 * Na + B; Dn := 2 * B; end;
    6: begin H := (N + 1) * A; Dn := B; end;
    7: begin H := (N - 1) * A + B; Dn := B; end;
    8: begin H := (3 * N + 1) * A + B; Dn := 3 * B; end;
  else
    begin H := (8 * N + 2) * A + 3 * B; Dn := 8 * B; end;
  end;
  J := FloorDiv(H, Dn);
  R := FloorMod(H, Dn);
  Num := BigOf(X(J)) * BigOf(Dn - R) + BigOf(X(J + 1)) * BigOf(R);
  Den := Dn;
end;

{ 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母) }
procedure ParseP(const P: UnicodeString; out Num, Den: Int64);
var
  D: TDec;
begin
  D := ParseDec(P);
  if (D.Sc > 4) or (D.M < 0) or (D.M > Pow10(D.Sc)) then
    RaiseInvalid('位置は 0〜1（小数点以下 4 桁まで）です', STATS_E_BAD_QUANTILE_POSITION);
  Num := D.M;
  Den := Pow10(D.Sc);
end;

function NeedMethod(Method: Int64): Integer;
begin
  if (Method < 1) or (Method > 9) then
    RaiseInvalid('方法は 1〜9 です', COM_E_BAD_ENUM);
  Result := Integer(Method);
end;

function NeedFlag(V: Int64): Integer;
begin
  if (V < 0) or (V > 1) then
    RaiseInvalid('0 か 1 です', COM_E_BAD_ENUM);
  Result := Integer(V);
end;

{ n·Σ(x−x0)² − (Σ(x−x0))²。n² × 分散（母集団）に等しい }
function SS(const Xs: TI64Array): TBig;
var
  N, I: Integer;
  T, Q, R: TBig;
begin
  N := Length(Xs);
  T := BigOf(0);
  Q := BigOf(0);
  for I := 0 to N - 1 do
  begin
    R := BigOf(Xs[I] - Xs[0]);
    T := T + R;
    Q := Q + R * R;
  end;
  Result := BigOf(N) * Q - T * T;
end;

function VarDen(N: Int64; Kind: Integer): Int64;
begin
  if Kind = 0 then
    Result := N * N
  else
    Result := N * (N - 1);
end;

class function TStats.Count(const Values: TUniStringArray): Int64;
var
  Xs: TI64Array;
  S: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    Result := Length(Xs);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_COUNT, [LkCount(Length(Values))]);
      raise;
    end;
  end;
end;

class function TStats.Sum(const Values: TUniStringArray): UnicodeString;
var
  Xs: TI64Array;
  S: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    Result := FmtAnsBig(SumOf(Xs), S);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_SUM, [LkCount(Length(Values))]);
      raise;
    end;
  end;
end;

class function TStats.Min(const Values: TUniStringArray): UnicodeString;
var
  Xs: TI64Array;
  S: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    if Length(Xs) = 0 then
      Result := NULL_STR
    else
      Result := FmtDec(MinOf(Xs), S);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_MIN, [LkCount(Length(Values))]);
      raise;
    end;
  end;
end;

class function TStats.Max(const Values: TUniStringArray): UnicodeString;
var
  Xs: TI64Array;
  S: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    if Length(Xs) = 0 then
      Result := NULL_STR
    else
      Result := FmtDec(MaxOf(Xs), S);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_MAX, [LkCount(Length(Values))]);
      raise;
    end;
  end;
end;

class function TStats.Range(const Values: TUniStringArray): UnicodeString;
var
  Xs: TI64Array;
  S: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    if Length(Xs) = 0 then
      Result := NULL_STR
    else
      Result := FmtDecBig(BigOf(MaxOf(Xs)) - BigOf(MinOf(Xs)), S);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_RANGE, [LkCount(Length(Values))]);
      raise;
    end;
  end;
end;

class function TStats.Mean(const Values: TUniStringArray; Digits, Mode: Int64): UnicodeString;
var
  Xs: TI64Array;
  S, D, M: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Length(Xs) = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    Result := FmtDec(ScaledDiv(SumOf(Xs), BigOf(Length(Xs)), S, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_MEAN, [LkCount(Length(Values)), Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.Median(const Values: TUniStringArray; Digits, Mode: Int64): UnicodeString;
var
  Xs: TI64Array;
  S, D, M, N: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Length(Xs) = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    SortI64(Xs);
    N := Length(Xs);
    if N mod 2 = 1 then
      Result := FmtDec(ScaledDiv(BigOf(Xs[N div 2]), BigOf(1), S, D, M), D)
    else
      Result := FmtDec(ScaledDiv(BigOf(Xs[N div 2 - 1]) + BigOf(Xs[N div 2]), BigOf(2), S, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_MEDIAN, [LkCount(Length(Values)), Digits, Mode]);
      raise;
    end;
  end;
end;

{ 最頻値の候補（昇順）と、その出現回数。MaxCount が 1 なら最頻値なし }
procedure ModeCandidates(var Xs: TI64Array; out Cands: TI64Array; out MaxCount: Integer);
var
  I, RunStart, N, Cnt: Integer;
begin
  SortI64(Xs);
  N := Length(Xs);
  MaxCount := 0;
  Cands := nil;
  I := 0;
  while I < N do
  begin
    RunStart := I;
    while (I < N) and (Xs[I] = Xs[RunStart]) do
      Inc(I);
    Cnt := I - RunStart;
    if Cnt > MaxCount then
    begin
      MaxCount := Cnt;
      SetLength(Cands, 1);
      Cands[0] := Xs[RunStart];
    end
    else if Cnt = MaxCount then
    begin
      SetLength(Cands, Length(Cands) + 1);
      Cands[High(Cands)] := Xs[RunStart];
    end;
  end;
end;

class function TStats.Mode(const Values: TUniStringArray; Tie: Int64): UnicodeString;
var
  Xs, Cands: TI64Array;
  S, T, Mx: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    T := NeedFlag(Tie);
    if Length(Xs) = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    ModeCandidates(Xs, Cands, Mx);
    if Mx = 1 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    if T = 0 then
      Result := FmtDec(Cands[0], S)
    else
      Result := FmtDec(Cands[High(Cands)], S);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_MODE, [LkCount(Length(Values)), Tie]);
      raise;
    end;
  end;
end;

class function TStats.Modes(const Values: TUniStringArray): TUniStringArray;
var
  Xs, Cands: TI64Array;
  S, Mx, I: Integer;
begin
  try
    ParseDList(Values, Xs, S);
    if Length(Xs) = 0 then
    begin
      Result := NullList;
      Exit;
    end;
    ModeCandidates(Xs, Cands, Mx);
    if Mx = 1 then
    begin
      Result := NullList;
      Exit;
    end;
    Result := nil;
    SetLength(Result, Length(Cands));
    for I := 0 to High(Cands) do
      Result[I] := FmtDec(Cands[I], S);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_MODES, [LkCount(Length(Values))]);
      raise;
    end;
  end;
end;

class function TStats.Quantile(const Values: TUniStringArray; const P: UnicodeString; Method, Digits, Mode: Int64): UnicodeString;
var
  Xs: TI64Array;
  S, D, M, Meth: Integer;
  Num, Den: Int64;
  N: TBig;
  Dn: Int64;
begin
  try
    ParseDList(Values, Xs, S);
    ParseP(P, Num, Den);
    Meth := NeedMethod(Method);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Length(Xs) = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    SortI64(Xs);
    QuantileRat(Xs, Num, Den, Meth, N, Dn);
    Result := FmtDec(ScaledDiv(N, BigOf(Dn), S, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_QUANTILE, [LkCount(Length(Values)), P, Method, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.Iqr(const Values: TUniStringArray; Method, Digits, Mode: Int64): UnicodeString;
var
  Xs: TI64Array;
  S, D, M, Meth: Integer;
  N1, N3: TBig;
  D1, D3: Int64;
begin
  try
    ParseDList(Values, Xs, S);
    Meth := NeedMethod(Method);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Length(Xs) = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    SortI64(Xs);
    QuantileRat(Xs, 1, 4, Meth, N1, D1);
    QuantileRat(Xs, 3, 4, Meth, N3, D3);
    Result := FmtDec(ScaledDiv(N3 * BigOf(D1) - N1 * BigOf(D3), BigOf(D1) * BigOf(D3), S, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_IQR, [LkCount(Length(Values)), Method, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.Variance(const Values: TUniStringArray; Kind, Digits, Mode: Int64): UnicodeString;
var
  Xs: TI64Array;
  S, D, M, K, N: Integer;
  W: TBig;
begin
  try
    ParseDList(Values, Xs, S);
    K := NeedFlag(Kind);
    D := PDigits(Digits);
    M := PMode(Mode);
    N := Length(Xs);
    if (N = 0) or ((K = 1) and (N < 2)) then
    begin
      Result := NULL_STR;
      Exit;
    end;
    W := SS(Xs);
    Result := FmtDec(ScaledDiv(W, BigOf(VarDen(N, K)), 2 * S, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_VARIANCE, [LkCount(Length(Values)), Kind, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.Stddev(const Values: TUniStringArray; Kind, Digits, Mode: Int64): UnicodeString;
var
  Xs: TI64Array;
  S, D, M, K, N: Integer;
  W: TBig;
begin
  try
    ParseDList(Values, Xs, S);
    K := NeedFlag(Kind);
    D := PDigits(Digits);
    M := PMode(Mode);
    N := Length(Xs);
    if (N = 0) or ((K = 1) and (N < 2)) then
    begin
      Result := NULL_STR;
      Exit;
    end;
    W := SS(Xs);
    Result := FmtDec(SqrtRatioRound(W, BigOf(VarDen(N, K)) * PowTen(2 * S), D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_STDDEV, [LkCount(Length(Values)), Kind, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.Covariance(const Xs, Ys: TUniStringArray; Kind, Digits, Mode: Int64): UnicodeString;
var
  X, Y: TI64Array;
  Sx, Sy, D, M, K, N, I: Integer;
  Tx, Ty, Q, Rx, Ry: TBig;
begin
  try
    ParseDList(Xs, X, Sx);
    ParseDList(Ys, Y, Sy);
    K := NeedFlag(Kind);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Length(X) <> Length(Y) then
      RaiseInvalid('件数が違います', STATS_E_COUNT_MISMATCH);
    N := Length(X);
    if (N = 0) or ((K = 1) and (N < 2)) then
    begin
      Result := NULL_STR;
      Exit;
    end;
    Tx := BigOf(0);
    Ty := BigOf(0);
    Q := BigOf(0);
    for I := 0 to N - 1 do
    begin
      Rx := BigOf(X[I] - X[0]);
      Ry := BigOf(Y[I] - Y[0]);
      Tx := Tx + Rx;
      Ty := Ty + Ry;
      Q := Q + Rx * Ry;
    end;
    Result := FmtDec(ScaledDiv(BigOf(N) * Q - Tx * Ty, BigOf(VarDen(N, K)), Sx + Sy, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_COVARIANCE, [LkCount(Length(Xs)), LkCount(Length(Ys)), Kind, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.WeightedMean(const Values, Weights: TUniStringArray; Digits, Mode: Int64): UnicodeString;
var
  X, W: TI64Array;
  Sx, Sw, D, M, I: Integer;
  Num, Tw: TBig;
begin
  try
    ParseDList(Values, X, Sx);
    ParseDList(Weights, W, Sw);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Length(X) <> Length(W) then
      RaiseInvalid('件数が違います', STATS_E_COUNT_MISMATCH);
    for I := 0 to High(W) do
      if W[I] < 0 then
        RaiseInvalid('重みが負です', STATS_E_NEGATIVE_WEIGHT);
    if Length(X) = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    Num := BigOf(0);
    Tw := BigOf(0);
    for I := 0 to High(X) do
    begin
      Num := Num + BigOf(X[I]) * BigOf(W[I]);
      Tw := Tw + BigOf(W[I]);
    end;
    if BigIsZero(Tw) then
    begin
      Result := NULL_STR;
      Exit;
    end;
    Result := FmtDec(ScaledDiv(Num, Tw, Sx, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_WEIGHTED_MEAN, [LkCount(Length(Values)), LkCount(Length(Weights)), Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.Sqrt(const Value: UnicodeString; Digits, Mode: Int64): UnicodeString;
var
  V: TDec;
  D, M: Integer;
begin
  try
    V := ParseDec(Value);
    D := PDigits(Digits);
    M := PMode(Mode);
    if V.M < 0 then
      RaiseInvalid('負の値の平方根です', BIZCORE_E_NEGATIVE_SQRT);
    Result := FmtDec(SqrtRatioRound(BigOf(V.M), PowTen(V.Sc), D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_SQRT, [Value, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TStats.Round(const Value: UnicodeString; Digits, Mode: Int64): UnicodeString;
var
  V: TDec;
  D, M: Integer;
begin
  try
    V := ParseDec(Value);
    D := PDigits(Digits);
    M := PMode(Mode);
    if D >= V.Sc then
      Result := FmtDec(Ck(BigOf(V.M) * PowTen(D - V.Sc)), D)
    else
      Result := FmtDec(RoundDiv(V.M, Pow10(V.Sc - D), M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BASIC_ROUND, [Value, Digits, Mode]);
      raise;
    end;
  end;
end;

end.
