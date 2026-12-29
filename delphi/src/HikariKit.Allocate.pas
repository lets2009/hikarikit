{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 按分・単価・掛け率・加重平均の単価のモジュール（allocate。Python 版 hikarikit.allocate の Object Pascal 版）。
  比率の按分・均等割り・値引きの配分・消費税の明細への戻し・単価×数量・掛け率・値引き・利益率と値入率・原価から売価・
  加重平均・移動平均法・総平均法。途中の積は 64 ビットを超えるので多倍長（TBig）・muldiv で計算する。
  仕様は docs/allocate.md。 }
unit HikariKit.Allocate;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TSplit = class
  public
    class function ByRatio(Total: Int64; const Weights: array of Int64; Remainder: Int64): TI64Array;
    class function Equal(Total, N, Remainder: Int64): TI64Array;
    { 明細ごとの値引き額（内部用。tsuhan も使う）。範囲の上限は見ない }
    class function DiscountShares(const Amounts: array of Int64; Discount, Remainder: Int64): TI64Array;
    class function Discount(const Amounts: array of Int64; Discount, Remainder: Int64): TI64Array;
    class function TaxToLines(const Nets: array of Int64; Rate, Rounding, Remainder: Int64): TBizTable;
  end;

  TPrice = class
  public
    class function LineTotal(const UnitPrice, Quantity: UnicodeString; Rounding: Int64): Int64;
    class function ApplyRate(Amount: Int64; const Rate: UnicodeString; Rounding: Int64): Int64;
    class function Discount(Amount, Kind: Int64; const Value: UnicodeString; Rounding: Int64): Int64;
    class function MarginToMarkup(const Margin: UnicodeString; Scale, Rounding: Int64): UnicodeString;
    class function MarkupToMargin(const Markup: UnicodeString; Scale, Rounding: Int64): UnicodeString;
    class function PriceFromCost(Cost, Kind: Int64; const Percent: UnicodeString; Rounding: Int64): Int64;
  end;

  TAverage = class
  public
    class function Weighted(const Prices, Quantities: TUniStringArray; Scale, Rounding: Int64): UnicodeString;
    class function Moving(const Rows: TBizTable; PriceScale, Rounding: Int64): TBizTable;
    class function Total(const Rows: TBizTable; const IssueQty: UnicodeString; PriceScale, Rounding: Int64): TUniStringArray;
  end;

implementation

uses
  HikariKit.Allocate.ErrorCodes, HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes;

const
  AMOUNT_LIMIT = Int64(1000000000000000);
  FIXED_LIMIT = Int64(1000000000000000000);
  LIST_MAX = 1000;
  REMAINDER_MODES = 4;
  QTY_SCALE = 3;

procedure CheckEnum(V, N: Int64);
begin
  if (V < 0) or (V >= N) then
    RaiseInvalid('番号が不正です', COM_E_BAD_ENUM);
end;

procedure CheckLongs(const Xs: array of Int64);
var
  I: Integer;
begin
  for I := 0 to High(Xs) do
    CheckLongArg(Xs[I]);
end;

procedure NeedItems(N: Integer);
begin
  if N > LIST_MAX then
    RaiseRange('件数が多すぎます', BIZCORE_E_TOO_MANY_ITEMS);
end;

procedure AmountOk(A: Int64);
begin
  if Abs(A) >= AMOUNT_LIMIT then
    RaiseRange('金額が範囲の外です', ALLOCATE_E_AMOUNT_OUT_OF_RANGE);
end;

procedure AmountOkBig(const A: TBig);
begin
  if BigAbs(A) >= BigOf(AMOUNT_LIMIT) then
    RaiseRange('金額が範囲の外です', ALLOCATE_E_AMOUNT_OUT_OF_RANGE);
end;

{ 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは INVALID、桁数の上限超過は RANGE }
procedure ParseDec_(const S: UnicodeString; MaxDigits, MaxFrac: Integer; out V: Int64; out Sc: Integer);
var
  B: TBig;
  Digits, I: Integer;
begin
  ParseDecimalParts(S, W_NONE, B, Sc);
  Digits := Length(S);
  if (Length(S) > 0) and (S[1] = '-') then
    Dec(Digits);
  for I := 1 to Length(S) do
    if S[I] = '.' then
      Dec(Digits);
  if (Sc > MaxFrac) or (Digits > MaxDigits) then
    RaiseRange('桁数が多すぎます', BIZCORE_E_DECIMAL_TOO_LONG);
  V := BigToI64(B);
end;

function FmtDecChecked(const U: TBig; Scale: Integer): UnicodeString;
begin
  if BigAbs(U) >= BigOf(FIXED_LIMIT) then
    RaiseRange('結果が範囲の外です', ALLOCATE_E_RESULT_OUT_OF_RANGE);
  Result := FormatDecimal(BigToI64(U), Scale);
end;

function P10(N: Integer): TBig;
begin
  Result := BigOf(Pow10(N));
end;

function SatSum(const Xs: array of Int64): Int64;
var
  I: Integer;
  S: Int64;
begin
  Result := 0;
  for I := 0 to High(Xs) do
  begin
    if not AddFits(Result, Xs[I], S) then
    begin
      if Xs[I] > 0 then
        Result := High(Int64)
      else
        Result := Low(Int64) + 1;
    end
    else
      Result := S;
  end;
end;

function AnyNeg(const Xs: array of Int64): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(Xs) do
    if Xs[I] < 0 then
    begin
      Result := True;
      Exit;
    end;
end;

{ a×b mod m（0 以上の a・b・正の m） }
function MulMod(A, B, M: Int64): Int64;
begin
  Result := BigToI64(BModTrunc(BigOf(A) * BigOf(B), BigOf(M)));
end;

{ ---- TSplit ---- }

function SplitAbs(Total: Int64; const W: array of Int64; Mode: Integer): TI64Array;
var
  S, Rem, Sum: Int64;
  N, I, J, K, NPos: Integer;
  Pos_: array of Integer;
  Rems: array of Int64;
  Tmp: Integer;
begin
  N := Length(W);
  S := 0;
  for I := 0 to N - 1 do
    S := S + W[I];
  Pos_ := nil;
  for I := 0 to N - 1 do
    if W[I] > 0 then
    begin
      SetLength(Pos_, Length(Pos_) + 1);
      Pos_[High(Pos_)] := I;
    end;
  NPos := Length(Pos_);
  Result := nil;
  SetLength(Result, N);
  if Mode = 3 then
  begin
    Sum := 0;
    for I := 0 to N - 1 do
    begin
      Result[I] := MulDiv(Total, W[I], S, 1);
      Sum := Sum + Result[I];
    end;
    Result[Pos_[NPos - 1]] := Result[Pos_[NPos - 1]] + (Total - Sum);
    if Result[Pos_[NPos - 1]] < 0 then
      RaiseRange('調整した値が負になります', ALLOCATE_E_ADJUSTED_NEGATIVE);
    Exit;
  end;
  Sum := 0;
  for I := 0 to N - 1 do
  begin
    Result[I] := MulDiv(Total, W[I], S, 0);
    Sum := Sum + Result[I];
  end;
  Rem := Total - Sum;
  if Mode = 0 then
  begin
    // 余り（total×w mod s）の大きい順、同点は前の行
    SetLength(Rems, NPos);
    for I := 0 to NPos - 1 do
      Rems[I] := MulMod(Total, W[Pos_[I]], S);
    for I := 1 to NPos - 1 do
    begin
      Tmp := Pos_[I];
      Sum := Rems[I];
      J := I - 1;
      while (J >= 0) and (Rems[J] < Sum) do
      begin
        Pos_[J + 1] := Pos_[J];
        Rems[J + 1] := Rems[J];
        Dec(J);
      end;
      Pos_[J + 1] := Tmp;
      Rems[J + 1] := Sum;
    end;
    for K := 0 to Integer(Rem) - 1 do
      if K < NPos then
        Inc(Result[Pos_[K]]);
  end
  else if Mode = 1 then
    Result[Pos_[0]] := Result[Pos_[0]] + Rem
  else
    Result[Pos_[NPos - 1]] := Result[Pos_[NPos - 1]] + Rem;
end;

function ByRatioImpl(Total: Int64; const Weights: array of Int64; Mode: Int64): TI64Array;
var
  S: Int64;
  I: Integer;
begin
  CheckEnum(Mode, REMAINDER_MODES);
  S := SatSum(Weights);
  if (Length(Weights) = 0) or AnyNeg(Weights) or (S = 0) then
    RaiseInvalid('重みが不正です', ALLOCATE_E_WEIGHTS_INVALID);
  AmountOk(Total);
  if S >= AMOUNT_LIMIT then
    RaiseRange('重みの合計が範囲の外です', ALLOCATE_E_SUM_OUT_OF_RANGE);
  Result := SplitAbs(Abs(Total), Weights, Integer(Mode));
  if Total < 0 then
    for I := 0 to High(Result) do
      Result[I] := -Result[I];
end;

class function TSplit.ByRatio(Total: Int64; const Weights: array of Int64; Remainder: Int64): TI64Array;
begin
  try
    CheckEnum(Remainder, REMAINDER_MODES);
    CheckLongArg(Total);
    CheckLongs(Weights);
    NeedItems(Length(Weights));
    Result := ByRatioImpl(Total, Weights, Remainder);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SPLIT_BY_RATIO, [Total, LkCount(Length(Weights)), Remainder]);
      raise;
    end;
  end;
end;

class function TSplit.Equal(Total, N, Remainder: Int64): TI64Array;
var
  Q, R, A: Int64;
  I: Integer;
begin
  try
    CheckEnum(Remainder, 4);
    CheckLongArg(Total);
    if N < 1 then
      RaiseInvalid('人数が 1 未満です', ALLOCATE_E_PEOPLE_LESS_THAN_1);
    AmountOk(Total);
    if N > 1000 then
      RaiseRange('人数が多すぎます', ALLOCATE_E_PEOPLE_TOO_MANY);
    A := Abs(Total);
    Q := A div N;
    R := A mod N;
    Result := nil;
    SetLength(Result, N);
    for I := 0 to Integer(N) - 1 do
      Result[I] := Q;
    case Remainder of
      0: for I := 0 to Integer(R) - 1 do Inc(Result[I]);
      1: for I := 0 to Integer(R) - 1 do Inc(Result[N - 1 - I]);
      2: Result[0] := Result[0] + R;
    else
      Result[N - 1] := Result[N - 1] + R;
    end;
    if Total < 0 then
      for I := 0 to High(Result) do
        Result[I] := -Result[I];
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SPLIT_EQUAL, [Total, N, Remainder]);
      raise;
    end;
  end;
end;

function DiscountSharesImpl(const Amounts: array of Int64; Disc: Int64; Mode: Int64): TI64Array;
var
  N, I, J, K, Tmp: Integer;
  Total, Sum, Rem, V, Carry, Take: Int64;
  Idx: array of Integer;
  Rems: array of Int64;
  R: Int64;
begin
  N := Length(Amounts);
  Total := 0;
  for I := 0 to N - 1 do
    Total := Total + Amounts[I];
  Result := nil;
  SetLength(Result, N);
  if (Disc = 0) or (Total = 0) then
    Exit;
  if Mode = 3 then
  begin
    Sum := 0;
    for I := 0 to N - 1 do
    begin
      Result[I] := MulDiv(Disc, Amounts[I], Total, 1);
      Sum := Sum + Result[I];
    end;
    Carry := Disc - Sum;
    for I := N - 1 downto 0 do
    begin
      V := Result[I] + Carry;
      if V < 0 then
        Result[I] := 0
      else if V > Amounts[I] then
        Result[I] := Amounts[I]
      else
        Result[I] := V;
      Carry := V - Result[I];
    end;
    Exit;
  end;
  Sum := 0;
  for I := 0 to N - 1 do
  begin
    Result[I] := MulDiv(Disc, Amounts[I], Total, 0);
    Sum := Sum + Result[I];
  end;
  Rem := Disc - Sum;
  if Mode = 0 then
  begin
    Idx := nil;
    Rems := nil;
    for I := 0 to N - 1 do
      if Amounts[I] > 0 then
      begin
        SetLength(Idx, Length(Idx) + 1);
        SetLength(Rems, Length(Rems) + 1);
        Idx[High(Idx)] := I;
        Rems[High(Rems)] := MulMod(Disc, Amounts[I], Total);
      end;
    for I := 1 to High(Idx) do
    begin
      Tmp := Idx[I];
      R := Rems[I];
      J := I - 1;
      while (J >= 0) and (Rems[J] < R) do
      begin
        Idx[J + 1] := Idx[J];
        Rems[J + 1] := Rems[J];
        Dec(J);
      end;
      Idx[J + 1] := Tmp;
      Rems[J + 1] := R;
    end;
    for K := 0 to Integer(Rem) - 1 do
      if K < Length(Idx) then
        Inc(Result[Idx[K]]);
  end
  else
  begin
    if Mode = 1 then
    begin
      for I := 0 to N - 1 do
      begin
        Take := Amounts[I] - Result[I];
        if Rem < Take then
          Take := Rem;
        Result[I] := Result[I] + Take;
        Rem := Rem - Take;
      end;
    end
    else
      for I := N - 1 downto 0 do
      begin
        Take := Amounts[I] - Result[I];
        if Rem < Take then
          Take := Rem;
        Result[I] := Result[I] + Take;
        Rem := Rem - Take;
      end;
  end;
end;

class function TSplit.DiscountShares(const Amounts: array of Int64; Discount, Remainder: Int64): TI64Array;
begin
  CheckEnum(Remainder, REMAINDER_MODES);
  CheckLongs(Amounts);
  CheckLongArg(Discount);
  if (Length(Amounts) = 0) or AnyNeg(Amounts) or (Discount < 0) or (Discount > SatSum(Amounts)) then
    RaiseInvalid('明細・値引きが不正です', ALLOCATE_E_LINES_DISCOUNT_INVALID);
  Result := DiscountSharesImpl(Amounts, Discount, Remainder);
end;

class function TSplit.Discount(const Amounts: array of Int64; Discount, Remainder: Int64): TI64Array;
var
  Sh: TI64Array;
  I: Integer;
  S: Int64;
begin
  try
    CheckEnum(Remainder, REMAINDER_MODES);
    CheckLongs(Amounts);
    CheckLongArg(Discount);
    NeedItems(Length(Amounts));
    S := SatSum(Amounts);
    if (Length(Amounts) = 0) or AnyNeg(Amounts) or (Discount < 0) or (Discount > S) then
      RaiseInvalid('明細・値引きが不正です', ALLOCATE_E_LINES_DISCOUNT_INVALID);
    Result := nil;
    SetLength(Result, Length(Amounts));
    if Discount = 0 then
    begin
      for I := 0 to High(Amounts) do
        Result[I] := Amounts[I];
      Exit;
    end;
    AmountOk(Discount);
    if S >= AMOUNT_LIMIT then
      RaiseRange('明細の合計が範囲の外です', ALLOCATE_E_SUM_OUT_OF_RANGE);
    Sh := DiscountSharesImpl(Amounts, Discount, Remainder);
    for I := 0 to High(Amounts) do
      Result[I] := Amounts[I] - Sh[I];
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SPLIT_DISCOUNT, [LkCount(Length(Amounts)), Discount, Remainder]);
      raise;
    end;
  end;
end;

class function TSplit.TaxToLines(const Nets: array of Int64; Rate, Rounding, Remainder: Int64): TBizTable;
var
  Total, Tax: Int64;
  Sh: TI64Array;
  I: Integer;
begin
  try
    CheckEnum(Rounding, 4);
    CheckEnum(Remainder, REMAINDER_MODES);
    CheckLongs(Nets);
    NeedItems(Length(Nets));
    if (Length(Nets) = 0) or AnyNeg(Nets) or (Rate < 0) or (Rate > 100) then
      RaiseInvalid('明細・税率が不正です', ALLOCATE_E_LINES_TAX_INVALID);
    Total := SatSum(Nets);
    AmountOk(Total);
    Tax := MulDiv(Total, Rate, 100, Integer(Rounding));
    if Total > 0 then
      Sh := ByRatioImpl(Tax, Nets, Remainder)
    else
    begin
      Sh := nil;
      SetLength(Sh, Length(Nets));
    end;
    Result := nil;
    SetLength(Result, Length(Nets));
    for I := 0 to High(Nets) do
    begin
      SetLength(Result[I], 3);
      Result[I][0] := IntStr(Nets[I]);
      Result[I][1] := IntStr(Sh[I]);
      Result[I][2] := IntStr(Nets[I] + Sh[I]);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SPLIT_TAX_TO_LINES, [LkCount(Length(Nets)), Rate, Rounding, Remainder]);
      raise;
    end;
  end;
end;

{ ---- TPrice ---- }

class function TPrice.LineTotal(const UnitPrice, Quantity: UnicodeString; Rounding: Int64): Int64;
var
  P, Q: Int64;
  Sp, Sq: Integer;
  V: TBig;
begin
  try
    CheckEnum(Rounding, 4);
    ParseDec_(UnitPrice, 18, 9, P, Sp);
    ParseDec_(Quantity, 18, 9, Q, Sq);
    V := RoundDivBig(BigOf(P) * BigOf(Q), P10(Sp + Sq), Integer(Rounding));
    AmountOkBig(V);
    Result := BigToI64(V);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PRICE_LINE_TOTAL, [UnitPrice, Quantity, Rounding]);
      raise;
    end;
  end;
end;

class function TPrice.ApplyRate(Amount: Int64; const Rate: UnicodeString; Rounding: Int64): Int64;
var
  R: Int64;
  S: Integer;
  V: TBig;
begin
  try
    CheckEnum(Rounding, 4);
    CheckLongArg(Amount);
    ParseDec_(Rate, 18, 9, R, S);
    if R < 0 then
      RaiseInvalid('掛け率が負です', ALLOCATE_E_NEGATIVE_VALUE);
    AmountOk(Amount);
    V := RoundDivBig(BigOf(Amount) * BigOf(R), BigOf(100) * P10(S), Integer(Rounding));
    AmountOkBig(V);
    Result := BigToI64(V);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PRICE_APPLY_RATE, [Amount, Rate, Rounding]);
      raise;
    end;
  end;
end;

class function TPrice.Discount(Amount, Kind: Int64; const Value: UnicodeString; Rounding: Int64): Int64;
var
  V: Int64;
  S: Integer;
  D: TBig;
begin
  try
    CheckEnum(Kind, 2);
    CheckEnum(Rounding, 4);
    CheckLongArg(Amount);
    ParseDec_(Value, 18, 9, V, S);
    if (Amount < 0) or (V < 0) then
      RaiseInvalid('金額・値が負です', ALLOCATE_E_NEGATIVE_VALUE);
    if Kind = 0 then
    begin
      if BigOf(V) > BigOf(100) * P10(S) then
        RaiseInvalid('率が 100 を超えています', ALLOCATE_E_DISCOUNT_RATE_OVER_100);
    end
    else if (S <> 0) or (V > Amount) then
      RaiseInvalid('値引きの額が不正です', ALLOCATE_E_DISCOUNT_AMOUNT_INVALID);
    AmountOk(Amount);
    if Kind = 0 then
    begin
      D := RoundDivBig(BigOf(Amount) * BigOf(V), BigOf(100) * P10(S), Integer(Rounding));
      Result := Amount - BigToI64(D);
    end
    else
      Result := Amount - V;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PRICE_DISCOUNT, [Amount, Kind, Value, Rounding]);
      raise;
    end;
  end;
end;

class function TPrice.MarginToMarkup(const Margin: UnicodeString; Scale, Rounding: Int64): UnicodeString;
var
  M: Int64;
  S: Integer;
  V: TBig;
begin
  try
    CheckEnum(Rounding, 4);
    ParseDec_(Margin, 18, 9, M, S);
    if (Scale < 0) or (Scale > 9) or (BigOf(M) >= BigOf(100) * P10(S)) then
      RaiseInvalid('桁数・利益率が不正です', ALLOCATE_E_MARGIN_INVALID);
    V := RoundDivBig(BigOf(100) * BigOf(M) * P10(Integer(Scale)), BigOf(100) * P10(S) - BigOf(M), Integer(Rounding));
    Result := FmtDecChecked(V, Integer(Scale));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PRICE_MARGIN_TO_MARKUP, [Margin, Scale, Rounding]);
      raise;
    end;
  end;
end;

class function TPrice.MarkupToMargin(const Markup: UnicodeString; Scale, Rounding: Int64): UnicodeString;
var
  U: Int64;
  S: Integer;
  V: TBig;
begin
  try
    CheckEnum(Rounding, 4);
    ParseDec_(Markup, 18, 9, U, S);
    if (Scale < 0) or (Scale > 9) or (BigOf(100) * P10(S) + BigOf(U) <= BigOf(0)) then
      RaiseInvalid('桁数・値入率が不正です', ALLOCATE_E_MARKUP_INVALID);
    V := RoundDivBig(BigOf(100) * BigOf(U) * P10(Integer(Scale)), BigOf(100) * P10(S) + BigOf(U), Integer(Rounding));
    Result := FmtDecChecked(V, Integer(Scale));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PRICE_MARKUP_TO_MARGIN, [Markup, Scale, Rounding]);
      raise;
    end;
  end;
end;

class function TPrice.PriceFromCost(Cost, Kind: Int64; const Percent: UnicodeString; Rounding: Int64): Int64;
var
  P: Int64;
  S: Integer;
  One, V: TBig;
begin
  try
    CheckEnum(Kind, 2);
    CheckEnum(Rounding, 4);
    CheckLongArg(Cost);
    ParseDec_(Percent, 18, 9, P, S);
    One := BigOf(100) * P10(S);
    if Cost < 0 then
      RaiseInvalid('原価が負です', ALLOCATE_E_NEGATIVE_VALUE);
    if (Kind = 0) and (BigOf(P) >= One) then
      RaiseInvalid('利益率が 100 以上です', ALLOCATE_E_MARGIN_INVALID);
    if (Kind = 1) and (One + BigOf(P) <= BigOf(0)) then
      RaiseInvalid('値入率が −100 以下です', ALLOCATE_E_MARKUP_INVALID);
    AmountOk(Cost);
    if Kind = 0 then
      V := RoundDivBig(BigOf(Cost) * One, One - BigOf(P), Integer(Rounding))
    else
      V := RoundDivBig(BigOf(Cost) * (One + BigOf(P)), One, Integer(Rounding));
    AmountOkBig(V);
    Result := BigToI64(V);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PRICE_PRICE_FROM_COST, [Cost, Kind, Percent, Rounding]);
      raise;
    end;
  end;
end;

{ ---- TAverage ---- }

class function TAverage.Weighted(const Prices, Quantities: TUniStringArray; Scale, Rounding: Int64): UnicodeString;
var
  Pr, Qs: array of Int64;
  Ps, Qss: array of Integer;
  I, Sp, Sq: Integer;
  SumQ, Num, V: TBig;
begin
  try
    CheckEnum(Rounding, 4);
    NeedItems(Length(Prices));
    SetLength(Pr, Length(Prices));
    SetLength(Ps, Length(Prices));
    for I := 0 to High(Prices) do
      ParseDec_(Prices[I], 12, 6, Pr[I], Ps[I]);
    NeedItems(Length(Quantities));
    SetLength(Qs, Length(Quantities));
    SetLength(Qss, Length(Quantities));
    for I := 0 to High(Quantities) do
      ParseDec_(Quantities[I], 12, 6, Qs[I], Qss[I]);
    if (Length(Pr) = 0) or (Length(Pr) <> Length(Qs)) or (Scale < 0) or (Scale > 6) then
      RaiseInvalid('件数・桁数が不正です', ALLOCATE_E_WEIGHTED_ARGS_INVALID);
    for I := 0 to High(Pr) do
      if Pr[I] < 0 then
        RaiseInvalid('負の単価・数量です', ALLOCATE_E_NEGATIVE_VALUE);
    for I := 0 to High(Qs) do
      if Qs[I] < 0 then
        RaiseInvalid('負の単価・数量です', ALLOCATE_E_NEGATIVE_VALUE);
    Sp := 0;
    for I := 0 to High(Ps) do
      if Ps[I] > Sp then
        Sp := Ps[I];
    Sq := 0;
    for I := 0 to High(Qss) do
      if Qss[I] > Sq then
        Sq := Qss[I];
    SumQ := BigOf(0);
    Num := BigOf(0);
    for I := 0 to High(Pr) do
      SumQ := SumQ + BigOf(Qs[I]) * P10(Sq - Qss[I]);
    if BigIsZero(SumQ) then
      RaiseInvalid('数量の合計が 0 です', ALLOCATE_E_QTY_TOTAL_ZERO);
    for I := 0 to High(Pr) do
      Num := Num + (BigOf(Pr[I]) * P10(Sp - Ps[I])) * (BigOf(Qs[I]) * P10(Sq - Qss[I]));
    V := RoundDivBig(Num * P10(Integer(Scale)), SumQ * P10(Sp), Integer(Rounding));
    Result := FmtDecChecked(V, Integer(Scale));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AVERAGE_WEIGHTED, [LkCount(Length(Prices)), LkCount(Length(Quantities)), Scale, Rounding]);
      raise;
    end;
  end;
end;

type
  TRow = record
    Kind: WideChar;
    Q: TBig;
    A: TBig;
  end;
  TRowArray = array of TRow;

function QtyOf(const Cell: UnicodeString): TBig;
var
  Q: Int64;
  S: Integer;
begin
  ParseDec_(Cell, 18, 9, Q, S);
  if S > QTY_SCALE then
    RaiseInvalid('数量は小数点以下 3 桁までです', ALLOCATE_E_QTY_TOO_MANY_DECIMALS);
  Result := BigOf(Q) * P10(QTY_SCALE - S);
  if Result.Neg then
    RaiseInvalid('数量が負です', ALLOCATE_E_NEGATIVE_VALUE);
end;

function AmtOf(const Cell: UnicodeString): TBig;
var
  A: Int64;
  S: Integer;
begin
  ParseDec_(Cell, 18, 9, A, S);
  if (S <> 0) or (A < 0) then
    RaiseInvalid('金額は 0 以上の整数です', ALLOCATE_E_AMOUNT_NOT_NONNEG_INTEGER);
  Result := BigOf(A);
end;

function RowsOf(const Rows: TBizTable; OnlyIn: Boolean): TRowArray;
var
  I: Integer;
  Q: TBig;
begin
  if Length(Rows) = 0 then
    RaiseInvalid('表が空です', ALLOCATE_E_TABLE_EMPTY);
  Result := nil;
  SetLength(Result, Length(Rows));
  for I := 0 to High(Rows) do
  begin
    if (Length(Rows[I]) = 3) and (Rows[I][0] = 'I') then
    begin
      Q := QtyOf(Rows[I][1]);
      Result[I].A := AmtOf(Rows[I][2]);
      if BigSign(Q) <= 0 then
        RaiseInvalid('数量が 0 以下です', ALLOCATE_E_QTY_NOT_POSITIVE);
      Result[I].Kind := 'I';
      Result[I].Q := Q;
    end
    else if (Length(Rows[I]) = 2) and (Rows[I][0] = 'O') and not OnlyIn then
    begin
      Q := QtyOf(Rows[I][1]);
      if BigSign(Q) <= 0 then
        RaiseInvalid('数量が 0 以下です', ALLOCATE_E_QTY_NOT_POSITIVE);
      Result[I].Kind := 'O';
      Result[I].Q := Q;
      Result[I].A := BigOf(0);
    end
    else
      RaiseInvalid('受払の行の形が不正です', ALLOCATE_E_BAD_LEDGER_ROW);
  end;
end;

function PriceOf(const A, Q: TBig; Ps: Integer; Mode: Integer): TBig;
begin
  if BigSign(Q) > 0 then
    Result := RoundDivBig(A * P10(Ps + QTY_SCALE), Q, Mode)
  else
    Result := BigOf(0);
end;

function PayOf(const QOut, QAll, AAll, Price: TBig; Ps: Integer; Mode: Integer): TBig;
var
  V: TBig;
begin
  if BigCmp(QOut, QAll) = 0 then
  begin
    Result := AAll;
    Exit;
  end;
  V := RoundDivBig(QOut * Price, P10(Ps + QTY_SCALE), Mode);
  if V < AAll then
    Result := V
  else
    Result := AAll;
end;

class function TAverage.Moving(const Rows: TBizTable; PriceScale, Rounding: Int64): TBizTable;
var
  Rs: TRowArray;
  I: Integer;
  Q, A, Price, Pay: TBig;
  Ps: Integer;
begin
  try
    CheckEnum(Rounding, 4);
    NeedItems(Length(Rows));
    Ps := Integer(PriceScale);
    if (PriceScale < 0) or (PriceScale > 6) then
      RaiseInvalid('平均単価の桁数が不正です', ALLOCATE_E_PRICE_SCALE_OUT_OF_RANGE);
    Rs := RowsOf(Rows, False);
    Q := BigOf(0);
    A := BigOf(0);
    Price := BigOf(0);
    Result := nil;
    SetLength(Result, Length(Rs));
    for I := 0 to High(Rs) do
    begin
      Pay := BigOf(0);
      if Rs[I].Kind = 'I' then
      begin
        Q := Q + Rs[I].Q;
        A := A + Rs[I].A;
        Price := PriceOf(A, Q, Ps, Integer(Rounding));
      end
      else
      begin
        if Rs[I].Q > Q then
          RaiseInvalid('在庫より多い払出です', ALLOCATE_E_ISSUE_MORE_THAN_STOCK);
        Pay := PayOf(Rs[I].Q, Q, A, Price, Ps, Integer(Rounding));
        Q := Q - Rs[I].Q;
        A := A - Pay;
        if BigIsZero(Q) then
          Price := BigOf(0);
      end;
      if (Q >= BigOf(AMOUNT_LIMIT)) or (A >= BigOf(AMOUNT_LIMIT)) or (Price >= BigOf(FIXED_LIMIT)) then
        RaiseRange('在庫が範囲の外です', ALLOCATE_E_STOCK_OUT_OF_RANGE);
      SetLength(Result[I], 4);
      Result[I][0] := FormatDecimalBig(Q, QTY_SCALE);
      Result[I][1] := BigToStr(A);
      Result[I][2] := FormatDecimalBig(Price, Ps);
      Result[I][3] := BigToStr(Pay);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AVERAGE_MOVING, [LkCount(Length(Rows)), PriceScale, Rounding]);
      raise;
    end;
  end;
end;

class function TAverage.Total(const Rows: TBizTable; const IssueQty: UnicodeString; PriceScale, Rounding: Int64): TUniStringArray;
var
  Iq: Int64;
  Isc, Ps, I: Integer;
  Rs: TRowArray;
  Q, A, Price, Pay, IqB: TBig;
begin
  try
    CheckEnum(Rounding, 4);
    NeedItems(Length(Rows));
    ParseDec_(IssueQty, 18, 9, Iq, Isc);
    Ps := Integer(PriceScale);
    if (PriceScale < 0) or (PriceScale > 6) then
      RaiseInvalid('平均単価の桁数が不正です', ALLOCATE_E_PRICE_SCALE_OUT_OF_RANGE);
    Rs := RowsOf(Rows, True);
    if (Isc > QTY_SCALE) or (Iq < 0) then
      RaiseInvalid('払出数量が不正です', ALLOCATE_E_ISSUE_QTY_INVALID);
    IqB := BigOf(Iq) * P10(QTY_SCALE - Isc);
    Q := BigOf(0);
    A := BigOf(0);
    for I := 0 to High(Rs) do
    begin
      Q := Q + Rs[I].Q;
      A := A + Rs[I].A;
    end;
    if IqB > Q then
      RaiseInvalid('払出数量が在庫より多いです', ALLOCATE_E_ISSUE_MORE_THAN_STOCK);
    if (Q >= BigOf(AMOUNT_LIMIT)) or (A >= BigOf(AMOUNT_LIMIT)) then
      RaiseRange('在庫が範囲の外です', ALLOCATE_E_STOCK_OUT_OF_RANGE);
    Price := PriceOf(A, Q, Ps, Integer(Rounding));
    if BigSign(IqB) > 0 then
      Pay := PayOf(IqB, Q, A, Price, Ps, Integer(Rounding))
    else
      Pay := BigOf(0);
    Result := nil;
    SetLength(Result, 4);
    Result[0] := FmtDecChecked(Price, Ps);
    Result[1] := BigToStr(Pay);
    Result[2] := FormatDecimalBig(Q - IqB, QTY_SCALE);
    Result[3] := BigToStr(A - Pay);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AVERAGE_TOTAL, [LkCount(Length(Rows)), IssueQty, PriceScale, Rounding]);
      raise;
    end;
  end;
end;

end.
