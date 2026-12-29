{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 比率・伸び率モジュール（ratio。Python 版 hikarikit.ratio の Object Pascal 版）。 }
unit HikariKit.Ratio;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TRate = class
  public
    class function Percent(const Numer, Denom: UnicodeString; Unit_, Digits, Mode: Int64): UnicodeString;
    class function Share(const Values: TUniStringArray; Digits, Mode: Int64): TUniStringArray;
    class function ShareFit(const Values: TUniStringArray; Digits: Int64): TUniStringArray;
    class function Growth(const Current, Previous: UnicodeString; Digits, Mode: Int64): UnicodeString;
    class function Achievement(const Actual, Target, Cap: UnicodeString; Digits, Mode: Int64): UnicodeString;
    class function Contribution(const Current, Previous: TUniStringArray; Kind, Digits, Mode: Int64): TUniStringArray;
    class function SeriesChange(const Table: TBizTable; Lag, Digits, Mode: Int64): TBizTable;
  end;

  TSeries = class
  public
    class function MovingAverage(const Values: TUniStringArray; Window, Partial, Digits, Mode: Int64): TUniStringArray;
    class function Cumulative(const Values: TUniStringArray): TUniStringArray;
    class function CumulativeShare(const Values: TUniStringArray; Digits, Mode: Int64): TUniStringArray;
    class function Index(const Values: TUniStringArray; BasePos, Digits, Mode: Int64): TUniStringArray;
  end;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Ratio.ErrorCodes;

{ (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0 }
function DecRatio(const Mn: TBig; Sn: Integer; const Md: TBig; Sd: Integer; Factor: Int64; D: Integer;
  Mode: Integer): Int64;
var
  Num, Den: TBig;
begin
  Num := Mn * BigOf(Factor);
  Den := Md;
  if Den.Neg then
  begin
    Num := -Num;
    Den := -Den;
  end;
  Result := DivRound(Num, Den, D + Sd - Sn, Mode);
end;

function DR(M: Int64; Sn: Integer; const Md: TBig; Sd: Integer; Factor: Int64; D: Integer; Mode: Integer): Int64;
begin
  Result := DecRatio(BigOf(M), Sn, Md, Sd, Factor, D, Mode);
end;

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
      RaiseInvalid('行の列が足りません', RATIO_E_ROW_TOO_SHORT);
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

procedure NeedFlag(V: Int64);
begin
  if (V < 0) or (V > 1) then
    RaiseInvalid('0 か 1 です', COM_E_BAD_ENUM);
end;

function SumOf(const Xs: TI64Array): TBig;
var
  I: Integer;
begin
  Result := BigOf(0);
  for I := 0 to High(Xs) do
    Result := Result + BigOf(Xs[I]);
end;

function IsDigs(const S: UnicodeString): Boolean;
begin
  Result := IsAsciiDigits(S);
end;

{ 期の書き方（YYYY または YYYY-MM）→ (種類, 通し番号) }
procedure SeriesKey(const S: UnicodeString; out Kind: Integer; out Idx: Int64);
var
  Y, Mo: Int64;
begin
  if (Length(S) = 4) and IsDigs(S) then
  begin
    Y := StrToInt64(string(S));
    if Y < 1 then
      RaiseRange('0000 年は扱えません', RATIO_E_YEAR_ZERO);
    Kind := 0;
    Idx := Y;
    Exit;
  end;
  if (Length(S) = 7) and (S[5] = '-') and IsDigs(Copy(S, 1, 4)) and IsDigs(Copy(S, 6, 2)) then
  begin
    Y := StrToInt64(string(Copy(S, 1, 4)));
    Mo := StrToInt64(string(Copy(S, 6, 2)));
    if (Mo < 1) or (Mo > 12) then
      RaiseInvalid('月が不正です', RATIO_E_BAD_PERIOD_MONTH);
    if Y < 1 then
      RaiseRange('0000 年は扱えません', RATIO_E_YEAR_ZERO);
    Kind := 1;
    Idx := Y * 12 + Mo - 1;
    Exit;
  end;
  RaiseInvalid('期の書き方が不正です', RATIO_E_BAD_PERIOD_TEXT);
end;

class function TRate.Percent(const Numer, Denom: UnicodeString; Unit_, Digits, Mode: Int64): UnicodeString;
const
  UNITS: array[0..2] of Int64 = (100, 1000, 1);
var
  N, Dn: TDec;
  D, M: Integer;
begin
  try
    N := ParseDec(Numer);
    Dn := ParseDec(Denom);
    if (Unit_ < 0) or (Unit_ > 2) then
      RaiseInvalid('単位は 0〜2 です', COM_E_BAD_ENUM);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Dn.M = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    Result := FmtDec(DR(N.M, N.Sc, BigOf(Dn.M), Dn.Sc, UNITS[Unit_], D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RATE_PERCENT, [Numer, Denom, Unit_, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TRate.Share(const Values: TUniStringArray; Digits, Mode: Int64): TUniStringArray;
var
  Xs: TI64Array;
  S, D, M, I: Integer;
  Total: TBig;
begin
  try
    ParseDList(Values, Xs, S);
    D := PDigits(Digits);
    M := PMode(Mode);
    Result := nil;
    if Length(Xs) = 0 then
      Exit;
    Total := SumOf(Xs);
    if BigIsZero(Total) then
    begin
      Result := NullList;
      Exit;
    end;
    SetLength(Result, Length(Xs));
    for I := 0 to High(Xs) do
      Result[I] := FmtDec(DR(Xs[I], S, Total, S, 100, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RATE_SHARE, [LkCount(Length(Values)), Digits, Mode]);
      raise;
    end;
  end;
end;

class function TRate.ShareFit(const Values: TUniStringArray; Digits: Int64): TUniStringArray;
var
  Xs: TI64Array;
  S, D, I, K: Integer;
  Total, U, Q, R, SumFl: TBig;
  Fl, Rem: TBigArray;
  Ord_: TIntArray;
  Left: Int64;
begin
  try
    ParseDList(Values, Xs, S);
    D := PDigits(Digits);
    for I := 0 to High(Xs) do
      if Xs[I] < 0 then
        RaiseInvalid('値が負です', RATIO_E_NEGATIVE_VALUE);
    Result := nil;
    if Length(Xs) = 0 then
      Exit;
    Total := SumOf(Xs);
    if BigIsZero(Total) then
    begin
      Result := NullList;
      Exit;
    end;
    U := BigOf(100) * PowTen(D);
    SetLength(Fl, Length(Xs));
    SetLength(Rem, Length(Xs));
    SumFl := BigOf(0);
    for I := 0 to High(Xs) do
    begin
      BigDivModFloor(BigOf(Xs[I]) * U, Total, Q, R);
      Fl[I] := Q;
      Rem[I] := R;
      SumFl := SumFl + Q;
    end;
    Left := BigToI64(U - SumFl);
    Ord_ := SortedIdxBig(Rem, True);
    K := 0;
    while (K < Left) and (K < Length(Ord_)) do
    begin
      Fl[Ord_[K]] := Fl[Ord_[K]] + BigOf(1);
      Inc(K);
    end;
    SetLength(Result, Length(Xs));
    for I := 0 to High(Xs) do
      Result[I] := FmtDecBig(Fl[I], D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RATE_SHARE_FIT, [LkCount(Length(Values)), Digits]);
      raise;
    end;
  end;
end;

class function TRate.Growth(const Current, Previous: UnicodeString; Digits, Mode: Int64): UnicodeString;
var
  C, P: TDec;
  D, M, S: Integer;
  Cv, Pv: Int64;
begin
  try
    C := ParseDec(Current);
    P := ParseDec(Previous);
    D := PDigits(Digits);
    M := PMode(Mode);
    S := C.Sc;
    if P.Sc > S then
      S := P.Sc;
    Cv := Rescale(C.M, C.Sc, S);
    Pv := Rescale(P.M, P.Sc, S);
    if Pv = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    Result := FmtDec(DR(Cv - Pv, S, BigOf(Abs(Pv)), S, 100, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RATE_GROWTH, [Current, Previous, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TRate.Achievement(const Actual, Target, Cap: UnicodeString; Digits, Mode: Int64): UnicodeString;
var
  A, T, C: TDec;
  D, M: Integer;
  CapV: TBig;
  HasCap: Boolean;
  V: Int64;
begin
  try
    A := ParseDec(Actual);
    T := ParseDec(Target);
    D := PDigits(Digits);
    M := PMode(Mode);
    HasCap := False;
    CapV := BigOf(0);
    if Cap <> '' then
    begin
      C := ParseDec(Cap);
      if C.M < 0 then
        RaiseInvalid('上限が負です', RATIO_E_NEGATIVE_VALUE);
      CapV := DivRoundNock(BigOf(C.M), BigOf(1), D - C.Sc, M);
      HasCap := True;
    end;
    if (A.M < 0) or (T.M < 0) then
      RaiseInvalid('実績・目標が負です', RATIO_E_NEGATIVE_VALUE);
    if T.M = 0 then
    begin
      Result := NULL_STR;
      Exit;
    end;
    V := DR(A.M, A.Sc, BigOf(T.M), T.Sc, 100, D, M);
    if HasCap and (BigOf(V) > CapV) then
      Result := FmtAnsBig(CapV, D)
    else
      Result := FmtAns(V, D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RATE_ACHIEVEMENT, [Actual, Target, Cap, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TRate.Contribution(const Current, Previous: TUniStringArray; Kind, Digits, Mode: Int64): TUniStringArray;
var
  Cs, Ps, Cs2, Ps2: TI64Array;
  Sc, Sp, S, D, M, K, I: Integer;
  CAll, PAll, Den: TBig;
begin
  try
    ParseDList(Current, Cs, Sc);
    ParseDList(Previous, Ps, Sp);
    NeedFlag(Kind);
    K := Integer(Kind);
    D := PDigits(Digits);
    M := PMode(Mode);
    if Length(Cs) <> Length(Ps) then
      RaiseInvalid('件数が違います', RATIO_E_COUNT_MISMATCH);
    Result := nil;
    if Length(Cs) = 0 then
      Exit;
    S := Sc;
    if Sp > S then
      S := Sp;
    Cs2 := Realign(Cs, Sc, S);
    Ps2 := Realign(Ps, Sp, S);
    CAll := SumOf(Cs2);
    PAll := SumOf(Ps2);
    if K = 0 then
      Den := PAll
    else
      Den := CAll - PAll;
    if BigIsZero(Den) then
    begin
      Result := NullList;
      Exit;
    end;
    SetLength(Result, Length(Cs2));
    for I := 0 to High(Cs2) do
      Result[I] := FmtDec(DR(Cs2[I] - Ps2[I], S, Den, S, 100, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RATE_CONTRIBUTION, [LkCount(Length(Current)), LkCount(Length(Previous)), Kind, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TRate.SeriesChange(const Table: TBizTable; Lag, Digits, Mode: Int64): TBizTable;
var
  D, M, S, I: Integer;
  Kinds: TIntArray;
  Idxs, Xs: TI64Array;
  Ord_: TIntArray;
  Base, Ratio, Growth: Int64;
  HasBase: Boolean;
  Lo, Hi, Mid: Integer;
  Target: Int64;
begin
  try
    NeedRows(Length(Table));
    if (Lag < 1) or (Lag > 1200) then
      RaiseInvalid('期数は 1〜1200 です', RATIO_E_BAD_LAG);
    D := PDigits(Digits);
    M := PMode(Mode);
    for I := 0 to High(Table) do
      if Length(Table[I]) < 2 then
        RaiseInvalid('行の列が足りません', RATIO_E_ROW_TOO_SHORT);
    SetLength(Kinds, Length(Table));
    SetLength(Idxs, Length(Table));
    for I := 0 to High(Table) do
      SeriesKey(Table[I][0], Kinds[I], Idxs[I]);
    ColDec(Table, 1, Xs, S);
    Result := nil;
    if Length(Table) = 0 then
      Exit;
    for I := 1 to High(Kinds) do
      if Kinds[I] <> Kinds[0] then
        RaiseInvalid('期の書き方がそろっていません', RATIO_E_PERIOD_STYLE_MIXED);
    Ord_ := SortedIdx(Idxs, False);
    for I := 1 to High(Ord_) do
      if Idxs[Ord_[I]] = Idxs[Ord_[I - 1]] then
        RaiseInvalid('同じ期が 2 回あります', RATIO_E_DUPLICATE_PERIOD);
    SetLength(Result, Length(Table));
    for I := 0 to High(Table) do
    begin
      Target := Idxs[I] - Lag;
      // 並べ替えた添字の中から二分探索
      HasBase := False;
      Base := 0;
      Lo := 0;
      Hi := High(Ord_);
      while Lo <= Hi do
      begin
        Mid := (Lo + Hi) div 2;
        if Idxs[Ord_[Mid]] = Target then
        begin
          HasBase := True;
          Base := Xs[Ord_[Mid]];
          Break;
        end;
        if Idxs[Ord_[Mid]] < Target then
          Lo := Mid + 1
        else
          Hi := Mid - 1;
      end;
      if not HasBase then
        Result[I] := Cells([Table[I][0], FmtDec(Xs[I], S), '', '', ''])
      else if Base = 0 then
        Result[I] := Cells([Table[I][0], FmtDec(Xs[I], S), FmtDec(Base, S), '', ''])
      else
      begin
        Ratio := DR(Xs[I], S, BigOf(Base), S, 100, D, M);
        Growth := DR(Xs[I] - Base, S, BigOf(Abs(Base)), S, 100, D, M);
        Result[I] := Cells([Table[I][0], FmtDec(Xs[I], S), FmtDec(Base, S), FmtDec(Ratio, D), FmtDec(Growth, D)]);
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RATE_SERIES_CHANGE, [LkCount(Length(Table)), Lag, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TSeries.MovingAverage(const Values: TUniStringArray; Window, Partial, Digits, Mode: Int64): TUniStringArray;
var
  Xs: TI64Array;
  S, D, M, I: Integer;
  Pre: TBigArray;
  Lo, Cnt: Int64;
begin
  try
    ParseDList(Values, Xs, S);
    if (Window < 1) or (Window > SC_N_MAX) then
      RaiseInvalid('窓は 1〜100000 です', RATIO_E_BAD_WINDOW);
    NeedFlag(Partial);
    D := PDigits(Digits);
    M := PMode(Mode);
    SetLength(Pre, Length(Xs) + 1);
    Pre[0] := BigOf(0);
    for I := 0 to High(Xs) do
      Pre[I + 1] := Pre[I] + BigOf(Xs[I]);
    Result := nil;
    SetLength(Result, Length(Xs));
    for I := 0 to High(Xs) do
    begin
      Lo := I - Window + 1;
      if Lo < 0 then
        Lo := 0;
      Cnt := I - Lo + 1;
      if (Cnt < Window) and (Partial = 0) then
        Result[I] := ''
      else
        Result[I] := FmtDec(DivRound(Pre[I + 1] - Pre[Lo], BigOf(Cnt), D - S, M), D);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SERIES_MOVING_AVERAGE, [LkCount(Length(Values)), Window, Partial, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TSeries.Cumulative(const Values: TUniStringArray): TUniStringArray;
var
  Xs: TI64Array;
  S, I: Integer;
  T: TBig;
begin
  try
    ParseDList(Values, Xs, S);
    Result := nil;
    SetLength(Result, Length(Xs));
    T := BigOf(0);
    for I := 0 to High(Xs) do
    begin
      T := T + BigOf(Xs[I]);
      Result[I] := FmtAnsBig(T, S);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SERIES_CUMULATIVE, [LkCount(Length(Values))]);
      raise;
    end;
  end;
end;

class function TSeries.CumulativeShare(const Values: TUniStringArray; Digits, Mode: Int64): TUniStringArray;
var
  Xs: TI64Array;
  S, D, M, I: Integer;
  Total, T: TBig;
begin
  try
    ParseDList(Values, Xs, S);
    D := PDigits(Digits);
    M := PMode(Mode);
    Result := nil;
    if Length(Xs) = 0 then
      Exit;
    Total := SumOf(Xs);
    if BigIsZero(Total) then
    begin
      Result := NullList;
      Exit;
    end;
    SetLength(Result, Length(Xs));
    T := BigOf(0);
    for I := 0 to High(Xs) do
    begin
      T := T + BigOf(Xs[I]);
      Result[I] := FmtDec(DecRatio(T, S, Total, S, 100, D, M), D);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SERIES_CUMULATIVE_SHARE, [LkCount(Length(Values)), Digits, Mode]);
      raise;
    end;
  end;
end;

class function TSeries.Index(const Values: TUniStringArray; BasePos, Digits, Mode: Int64): TUniStringArray;
var
  Xs: TI64Array;
  S, D, M, I: Integer;
  Base: Int64;
begin
  try
    ParseDList(Values, Xs, S);
    if BasePos < 1 then
      RaiseInvalid('基準の位置は 1 以上です', RATIO_E_BAD_BASE_POSITION);
    D := PDigits(Digits);
    M := PMode(Mode);
    if BasePos > Length(Xs) then
      RaiseInvalid('基準の位置が件数を超えています', RATIO_E_BAD_BASE_POSITION);
    Base := Xs[BasePos - 1];
    if Base = 0 then
    begin
      Result := NullList;
      Exit;
    end;
    Result := nil;
    SetLength(Result, Length(Xs));
    for I := 0 to High(Xs) do
      Result[I] := FmtDec(DR(Xs[I], S, BigOf(Base), S, 100, D, M), D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SERIES_INDEX, [LkCount(Length(Values)), BasePos, Digits, Mode]);
      raise;
    end;
  end;
end;

end.
