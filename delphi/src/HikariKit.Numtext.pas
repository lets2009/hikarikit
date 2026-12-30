{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 数値の読み書きモジュール（numtext。Python 版 hikarikit.numtext の Object Pascal 版）。
  数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読む・漢数字を読む・固定小数・単位（千円・万円）・
  負の金額の書き方。金額（円）は絶対値 10^15 未満、固定小数は 10^18 未満。途中の値は多倍長（TBig）で計算する。
  仕様は 説明書_数の書き方モジュール.md。 }
unit HikariKit.Numtext;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TNumParse = class
  public
    class function Fixed(const Text: UnicodeString; Scale, Rounding: Int64): Int64;
    class function Amount(const Text: UnicodeString; Rounding: Int64): Int64;
  end;

  TNumKanji = class
  public
    class function Parse(const Text: UnicodeString): Int64;
    class function ToPositional(Number: Int64): UnicodeString;
  end;

  TNumFormat = class
  public
    class function Fixed(Value, Scale: Int64; WithComma: Boolean): UnicodeString;
    class function Negative(Amount, Style: Int64): UnicodeString;
    class function ManOku(Amount, Style: Int64): UnicodeString;
    class function ToUnit(Amount, Unit_, Scale, Rounding: Int64): Int64;
    class function FromUnit(Value, Scale, Unit_, Rounding: Int64): Int64;
  end;

  TNumFixed = class
  public
    class function Rescale(Value, FromScale, ToScale, Rounding: Int64): Int64;
  end;

implementation

uses
  HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes, HikariKit.Numtext.ErrorCodes;

const
  AMOUNT_LIMIT = Int64(1000000000000000);
  FIXED_LIMIT = Int64(1000000000000000000);
  TEXT_MAX = 100;
  RUN_INT_MAX = 18;
  RUN_FRAC_AMOUNT = 6;
  RUN_FRAC_FIXED = 18;
  KANJI_MAX = 60;
  KANJI_VALUE_LIMIT = Int64(10000000000000000);

procedure CheckMode(Mode: Int64);
begin
  if (Mode < 0) or (Mode > 3) then
    RaiseInvalid('端数処理の番号が不正です', COM_E_BAD_ENUM);
end;

procedure CheckEnum(V, N: Int64);
begin
  if (V < 0) or (V >= N) then
    RaiseInvalid('番号が不正です', COM_E_BAD_ENUM);
end;

function ToHalf(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := FullwidthAsciiToHalf(S);
  for I := 1 to Length(Result) do
    if Ord(Result[I]) = $2212 then
      Result[I] := '-'
    else if Ord(Result[I]) = $FFE5 then
      Result[I] := WideChar($A5);
end;

function IsSp(C: WideChar): Boolean;
begin
  Result := (C = ' ') or (Ord(C) = $3000);
end;

function StripSp(const S: UnicodeString; L, R: Boolean): UnicodeString;
var
  A, B: Integer;
begin
  A := 1;
  B := Length(S);
  if L then
    while (A <= B) and IsSp(S[A]) do
      Inc(A);
  if R then
    while (B >= A) and IsSp(S[B]) do
      Dec(B);
  Result := Copy(S, A, B - A + 1);
end;

function IsSign(C: WideChar): Boolean;
begin
  Result := (C = '-') or (C = '+') or (Ord(C) = $25B2) or (Ord(C) = $25B3);
end;

{ 符号・かっこ・通貨記号・円 を取り除いて (本体, 負か) を返す。読めなければ PARSE }
procedure StripWrappers(const Text: UnicodeString; out Body: UnicodeString; out Neg: Boolean);
var
  T: UnicodeString;
  Signs: array of WideChar;
  Cur: Boolean;
begin
  if CodePointCount(Text) > TEXT_MAX then
    RaiseParse('文字列が長すぎます', NUMTEXT_E_TEXT_TOO_LONG);
  T := StripSp(ToHalf(Text), True, True);
  Signs := nil;
  if (Length(T) >= 2) and (T[1] = '(') and (T[Length(T)] = ')') then
  begin
    SetLength(Signs, 1);
    Signs[0] := '(';
    T := StripSp(Copy(T, 2, Length(T) - 2), True, True);
  end;
  if (T <> '') and IsSign(T[1]) then
  begin
    SetLength(Signs, Length(Signs) + 1);
    Signs[High(Signs)] := T[1];
    T := StripSp(Copy(T, 2, MaxInt), True, False);
  end;
  Cur := False;
  if (T <> '') and (Ord(T[1]) = $A5) then
  begin
    Cur := True;
    T := StripSp(Copy(T, 2, MaxInt), True, False);
  end;
  if (T <> '') and IsSign(T[1]) then
  begin
    SetLength(Signs, Length(Signs) + 1);
    Signs[High(Signs)] := T[1];
    T := StripSp(Copy(T, 2, MaxInt), True, False);
  end;
  if (T <> '') and (Ord(T[Length(T)]) = $5186) then
  begin
    if Cur then
      RaiseParse('¥ と 円 が両方あります', NUMTEXT_E_CURRENCY_MARK_CONFLICT);
    T := StripSp(Copy(T, 1, Length(T) - 1), False, True);
  end;
  if Length(Signs) > 1 then
    RaiseParse('符号が 2 つあります', NUMTEXT_E_TOO_MANY_SIGNS);
  Neg := (Length(Signs) > 0) and ((Signs[0] = '(') or (Signs[0] = '-') or (Ord(Signs[0]) = $25B2) or
    (Ord(Signs[0]) = $25B3));
  Body := T;
end;

function IsD(const S: UnicodeString; I: Integer): Boolean;
begin
  Result := (I >= 1) and (I <= Length(S)) and (S[I] >= '0') and (S[I] <= '9');
end;

{ _NUM の前方一致（Pos から）。合えば End（次の位置）を返す。FullOnly なら文字列の最後まで合うときだけ }
function MatchNum(const S: UnicodeString; Pos_: Integer; FullOnly: Boolean; out E: Integer): Boolean;
var
  R, K, P, Q: Integer;
  Alt1Ok: Boolean;

  function Frac(From: Integer): Integer;
  var
    J: Integer;
  begin
    Result := From;
    if (From <= Length(S)) and (S[From] = '.') and IsD(S, From + 1) then
    begin
      J := From + 1;
      while IsD(S, J) do
        Inc(J);
      Result := J;
    end;
  end;

begin
  Result := False;
  E := Pos_;
  R := 0;
  while IsD(S, Pos_ + R) do
    Inc(R);
  if R = 0 then
    Exit;
  // 選択肢 1: 1〜3 桁 ＋ (,ddd)+
  Alt1Ok := False;
  if R <= 3 then
  begin
    P := Pos_ + R;
    K := 0;
    while (P <= Length(S)) and (S[P] = ',') and IsD(S, P + 1) and IsD(S, P + 2) and IsD(S, P + 3) do
    begin
      Inc(K);
      Inc(P, 4);
    end;
    if K > 0 then
    begin
      Q := Frac(P);
      if (not FullOnly) or (Q = Length(S) + 1) then
      begin
        E := Q;
        Alt1Ok := True;
      end
      else if FullOnly then
      begin
        // 反復を減らして合うことは無い（残りが , で始まる形になるため）
        Alt1Ok := False;
      end;
    end;
  end;
  if Alt1Ok then
  begin
    Result := True;
    Exit;
  end;
  // 選択肢 2: 数字の並び
  Q := Frac(Pos_ + R);
  if (not FullOnly) or (Q = Length(S) + 1) then
  begin
    E := Q;
    Result := True;
  end;
end;

{ 数字の並び（桁区切り・小数点あり）→ 整数部と小数部をつなげた数と小数部の桁数。上限超過は Over を立てて 0 }
function NumValue(const S: UnicodeString; From, To_: Integer; FracMax: Integer; var Over: Boolean; out F: Integer): TBig;
var
  T, Ip, Fp: UnicodeString;
  I, P: Integer;
begin
  T := '';
  for I := From to To_ - 1 do
    if S[I] <> ',' then
      T := T + S[I];
  P := Pos('.', T);
  if P > 0 then
  begin
    Ip := Copy(T, 1, P - 1);
    Fp := Copy(T, P + 1, MaxInt);
  end
  else
  begin
    Ip := T;
    Fp := '';
  end;
  if (Length(Ip) > RUN_INT_MAX) or (Length(Fp) > FracMax) then
  begin
    Over := True;
    F := 0;
    Result := BigOf(0);
    Exit;
  end;
  F := Length(Fp);
  Result := BigFromDigits(Ip + Fp);
end;

class function TNumParse.Fixed(const Text: UnicodeString; Scale, Rounding: Int64): Int64;
var
  Body: UnicodeString;
  Neg, Over: Boolean;
  E, F: Integer;
  U, V: TBig;
begin
  try
    CheckMode(Rounding);
    if (Scale < 0) or (Scale > 9) then
      RaiseInvalid('小数点以下の桁数が 0〜9 の外です', BIZCORE_E_BAD_DIGITS);
    StripWrappers(Text, Body, Neg);
    if (Body = '') or not MatchNum(Body, 1, True, E) then
      RaiseParse('数字として読めません', NUMTEXT_E_NOT_A_NUMBER);
    Over := False;
    U := NumValue(Body, 1, E, RUN_FRAC_FIXED, Over, F);
    if Over then
      RaiseRange('桁数が多すぎます', NUMTEXT_E_TOO_MANY_DIGITS);
    V := RoundDivBig(U * BigOf(Pow10(Integer(Scale))), BigOf(Pow10(F)), Integer(Rounding));
    if V >= BigOf(FIXED_LIMIT) then
      RaiseRange('範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    Result := BigToI64(V);
    if Neg then
      Result := -Result;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PARSE_FIXED, [Text, Scale, Rounding]);
      raise;
    end;
  end;
end;

class function TNumParse.Amount(const Text: UnicodeString; Rounding: Int64): Int64;
var
  Body: UnicodeString;
  Neg, Over, AnyTerm: Boolean;
  N, Pos_, LastBig, LastSmall, O, E, F: Integer;
  Total, Sec, Num, K: TBig;
  HasNum: Boolean;
  C: WideChar;

  function SmallOrd(Ch: WideChar): Integer;
  begin
    if Ord(Ch) = $5343 then Result := 3
    else if Ord(Ch) = $767E then Result := 2
    else if Ord(Ch) = $5341 then Result := 1
    else Result := -1;
  end;

  function BigOrd(Ch: WideChar): Integer;
  begin
    if Ord(Ch) = $5146 then Result := 3
    else if Ord(Ch) = $5104 then Result := 2
    else if Ord(Ch) = $4E07 then Result := 1
    else Result := -1;
  end;

begin
  try
    CheckMode(Rounding);
    StripWrappers(Text, Body, Neg);
    if Body = '' then
      RaiseParse('数字がありません', NUMTEXT_E_NOT_A_NUMBER);
    Over := False;
    K := BigOf(Pow10(RUN_FRAC_AMOUNT));
    Pos_ := 1;
    N := Length(Body);
    LastBig := 4;
    Total := BigOf(0);
    while True do
    begin
      Sec := BigOf(0);
      LastSmall := 4;
      AnyTerm := False;
      while True do
      begin
        HasNum := False;
        Num := BigOf(0);
        if MatchNum(Body, Pos_, False, E) then
        begin
          Num := NumValue(Body, Pos_, E, RUN_FRAC_AMOUNT, Over, F);
          Num := Num * BigOf(Pow10(RUN_FRAC_AMOUNT - F));
          HasNum := True;
          Pos_ := E;
        end;
        if (Pos_ <= N) and (SmallOrd(Body[Pos_]) > 0) then
        begin
          O := SmallOrd(Body[Pos_]);
          if O >= LastSmall then
            RaiseParse('単位の順序が不正です', NUMTEXT_E_BAD_UNIT_ORDER);
          if HasNum then
            Sec := Sec + Num * BigOf(Pow10(O))
          else
            Sec := Sec + K * BigOf(Pow10(O));
          LastSmall := O;
          Inc(Pos_);
          AnyTerm := True;
          Continue;
        end;
        if HasNum then
        begin
          Sec := Sec + Num;
          AnyTerm := True;
        end;
        Break;
      end;
      if not AnyTerm then
        RaiseParse('数字がありません', NUMTEXT_E_NOT_A_NUMBER);
      if (Pos_ <= N) and (BigOrd(Body[Pos_]) > 0) then
      begin
        O := BigOrd(Body[Pos_]);
        if O >= LastBig then
          RaiseParse('単位の順序が不正です', NUMTEXT_E_BAD_UNIT_ORDER);
        Total := Total + Sec * BigOf(Pow10(4 * O));
        LastBig := O;
        Inc(Pos_);
        if Pos_ > N then
          Break;
        Continue;
      end;
      Total := Total + Sec;
      if Pos_ <= N then
        RaiseParse('読めない文字があります', NUMTEXT_E_NOT_A_NUMBER);
      Break;
    end;
    C := ' ';
    if C = 'x' then;
    if Over then
      RaiseRange('桁数が多すぎます', NUMTEXT_E_TOO_MANY_DIGITS);
    Num := RoundDivBig(Total, K, Integer(Rounding));
    if Num >= BigOf(AMOUNT_LIMIT) then
      RaiseRange('範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    Result := BigToI64(Num);
    if Neg then
      Result := -Result;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PARSE_AMOUNT, [Text, Rounding]);
      raise;
    end;
  end;
end;

{ ---- 漢数字 ---- }

function KdOf(C: WideChar): Integer;
begin
  case Ord(C) of
    $3007: Result := 0;   // 〇
    $4E00: Result := 1;   // 一
    $4E8C: Result := 2;   // 二
    $4E09: Result := 3;   // 三
    $56DB: Result := 4;   // 四
    $4E94: Result := 5;   // 五
    $516D: Result := 6;   // 六
    $4E03: Result := 7;   // 七
    $516B: Result := 8;   // 八
    $4E5D: Result := 9;   // 九
    $58F1: Result := 1;   // 壱
    $5F10: Result := 2;   // 弐
    $53C2: Result := 3;   // 参
  else
    Result := -1;
  end;
end;

function KsOf(C: WideChar): Integer;
begin
  case Ord(C) of
    $5341, $62FE: Result := 1;   // 十 拾
    $767E: Result := 2;          // 百
    $5343: Result := 3;          // 千
  else
    Result := -1;
  end;
end;

function KbOf(C: WideChar): Integer;
begin
  case Ord(C) of
    $4E07: Result := 1;   // 万
    $5104: Result := 2;   // 億
    $5146: Result := 3;   // 兆
  else
    Result := -1;
  end;
end;

class function TNumKanji.Parse(const Text: UnicodeString): Int64;
var
  T: UnicodeString;
  Cps: TUniCodePoints;
  I, Pos_, N, LastBig, LastSmall, O, D: Integer;
  AllKd: Boolean;
  V, Total, Sec: Int64;
  AnyTerm: Boolean;
begin
  try
    if CodePointCount(Text) > KANJI_MAX then
      RaiseParse('文字列が長すぎます', NUMTEXT_E_TEXT_TOO_LONG);
    T := Text;
    if (T <> '') and (Ord(T[1]) = $91D1) then
      T := Copy(T, 2, MaxInt);
    if StrEnds(T, '円也') then
      T := Copy(T, 1, Length(T) - 2)
    else if StrEnds(T, '円') then
      T := Copy(T, 1, Length(T) - 1);
    if T = '' then
      RaiseParse('数字がありません', NUMTEXT_E_NOT_A_NUMBER);
    if (Length(T) = 1) and (Ord(T[1]) = $96F6) then
    begin
      Result := 0;
      Exit;
    end;
    Cps := ToCodePoints(T);
    AllKd := True;
    for I := 1 to Length(T) do
      if KdOf(T[I]) < 0 then
        AllKd := False;
    if AllKd then
    begin
      if Length(Cps) > 16 then
        RaiseRange('桁数が多すぎます', NUMTEXT_E_TOO_MANY_DIGITS);
      V := 0;
      for I := 1 to Length(T) do
        V := V * 10 + KdOf(T[I]);
      Result := V;
      Exit;
    end;
    Pos_ := 1;
    N := Length(T);
    LastBig := 4;
    Total := 0;
    while True do
    begin
      Sec := 0;
      LastSmall := 4;
      AnyTerm := False;
      while True do
      begin
        D := -1;
        if (Pos_ <= N) and (KdOf(T[Pos_]) >= 0) and (Ord(T[Pos_]) <> $3007) then
        begin
          D := KdOf(T[Pos_]);
          Inc(Pos_);
        end;
        if (Pos_ <= N) and (KsOf(T[Pos_]) > 0) then
        begin
          O := KsOf(T[Pos_]);
          if O >= LastSmall then
            RaiseParse('単位の順序が不正です', NUMTEXT_E_BAD_UNIT_ORDER);
          if D < 0 then
            Sec := Sec + Pow10(O)
          else
            Sec := Sec + D * Pow10(O);
          LastSmall := O;
          Inc(Pos_);
          AnyTerm := True;
          Continue;
        end;
        if D >= 0 then
        begin
          Sec := Sec + D;
          AnyTerm := True;
        end;
        Break;
      end;
      if not AnyTerm then
        RaiseParse('数字がありません', NUMTEXT_E_NOT_A_NUMBER);
      if (Pos_ <= N) and (KbOf(T[Pos_]) > 0) then
      begin
        O := KbOf(T[Pos_]);
        if O >= LastBig then
          RaiseParse('単位の順序が不正です', NUMTEXT_E_BAD_UNIT_ORDER);
        Total := Total + Sec * Pow10(4 * O);
        LastBig := O;
        Inc(Pos_);
        if Pos_ > N then
          Break;
        Continue;
      end;
      Total := Total + Sec;
      if Pos_ <= N then
        RaiseParse('読めない文字があります', NUMTEXT_E_NOT_A_NUMBER);
      Break;
    end;
    Result := Total;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KANJI_PARSE, [Text]);
      raise;
    end;
  end;
end;

class function TNumKanji.ToPositional(Number: Int64): UnicodeString;
const
  DIG = '〇一二三四五六七八九';
var
  S: UnicodeString;
  I: Integer;
begin
  try
    CheckLongArg(Number);
    if (Number < 0) or (Number >= KANJI_VALUE_LIMIT) then
      RaiseRange('範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    S := IntStr(Number);
    Result := '';
    for I := 1 to Length(S) do
      Result := Result + DIG[Ord(S[I]) - 48 + 1];
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KANJI_TO_POSITIONAL, [Number]);
      raise;
    end;
  end;
end;

{ ---- 書き出し ---- }

{ 数字だけの文字列に 3 桁区切りを入れる }
function Commas(const D: UnicodeString): UnicodeString;
var
  I, N: Integer;
begin
  Result := '';
  N := Length(D);
  for I := 1 to N do
  begin
    Result := Result + D[I];
    if (N - I > 0) and ((N - I) mod 3 = 0) then
      Result := Result + ',';
  end;
end;

class function TNumFormat.Fixed(Value, Scale: Int64; WithComma: Boolean): UnicodeString;
var
  S, Ip, Fp: UnicodeString;
begin
  try
    CheckLongArg(Value);
    if (Scale < 0) or (Scale > 18) then
      RaiseInvalid('小数点以下の桁数が 0〜18 の外です', NUMTEXT_E_SCALE_OUT_OF_RANGE);
    S := IntStr(Abs(Value));
    while Length(S) < Scale + 1 do
      S := '0' + S;
    if Scale > 0 then
    begin
      Ip := Copy(S, 1, Length(S) - Integer(Scale));
      Fp := Copy(S, Length(S) - Integer(Scale) + 1, Scale);
    end
    else
    begin
      Ip := S;
      Fp := '';
    end;
    if WithComma then
      Ip := Commas(Ip);
    Result := Ip;
    if Scale > 0 then
      Result := Result + '.' + Fp;
    if Value < 0 then
      Result := '-' + Result;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_FIXED, [Value, Scale, WithComma]);
      raise;
    end;
  end;
end;

class function TNumFormat.Negative(Amount, Style: Int64): UnicodeString;
var
  S: UnicodeString;
begin
  try
    CheckEnum(Style, 4);
    CheckLongArg(Amount);
    S := Commas(IntStr(Abs(Amount)));
    if Amount >= 0 then
    begin
      Result := S;
      Exit;
    end;
    case Style of
      0: Result := '-' + S;
      1: Result := WideChar($25B2) + S;
      2: Result := WideChar($25B3) + S;
    else
      Result := '(' + S + ')';
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_NEGATIVE, [Amount, Style]);
      raise;
    end;
  end;
end;

class function TNumFormat.ManOku(Amount, Style: Int64): UnicodeString;
var
  A: Int64;
  Parts: array[0..3] of Int64;
  Units: array[0..3] of UnicodeString;
  I: Integer;
begin
  try
    CheckEnum(Style, 2);
    CheckLongArg(Amount);
    A := Abs(Amount);
    if A >= KANJI_VALUE_LIMIT then
      RaiseRange('範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    Parts[0] := A div Pow10(12);
    Parts[1] := (A div Pow10(8)) mod Pow10(4);
    Parts[2] := (A div Pow10(4)) mod Pow10(4);
    Parts[3] := A mod Pow10(4);
    Units[0] := '兆';
    Units[1] := '億';
    Units[2] := '万';
    Units[3] := '';
    Result := '';
    for I := 0 to 3 do
      if Parts[I] <> 0 then
        Result := Result + Commas(IntStr(Parts[I])) + Units[I];
    if Result = '' then
      Result := '0';
    if Style = 1 then
      Result := Result + '円';
    if Amount < 0 then
      Result := '-' + Result;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_MAN_OKU, [Amount, Style]);
      raise;
    end;
  end;
end;

function UnitFactor(U: Int64): Int64;
begin
  case U of
    0: Result := 1;
    1: Result := Pow10(3);
    2: Result := Pow10(4);
    3: Result := Pow10(6);
    4: Result := Pow10(7);
  else
    Result := Pow10(8);
  end;
end;

class function TNumFormat.ToUnit(Amount, Unit_, Scale, Rounding: Int64): Int64;
begin
  try
    CheckEnum(Unit_, 6);
    CheckMode(Rounding);
    CheckLongArg(Amount);
    if (Scale < 0) or (Scale > 9) then
      RaiseInvalid('小数点以下の桁数が 0〜9 の外です', BIZCORE_E_BAD_DIGITS);
    if Abs(Amount) >= AMOUNT_LIMIT then
      RaiseRange('金額が範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    try
      Result := MulDiv(Amount, Pow10(Integer(Scale)), UnitFactor(Unit_), Integer(Rounding), FIXED_LIMIT - 1);
    except
      on E: EBizError do
        if E.BizKind = bkRange then
          RaiseRange('結果が範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE)
        else
          raise;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_TO_UNIT, [Amount, Unit_, Scale, Rounding]);
      raise;
    end;
  end;
end;

class function TNumFormat.FromUnit(Value, Scale, Unit_, Rounding: Int64): Int64;
begin
  try
    CheckEnum(Unit_, 6);
    CheckMode(Rounding);
    CheckLongArg(Value);
    if (Scale < 0) or (Scale > 9) then
      RaiseInvalid('小数点以下の桁数が 0〜9 の外です', BIZCORE_E_BAD_DIGITS);
    if Abs(Value) >= FIXED_LIMIT then
      RaiseRange('値が範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    try
      Result := MulDiv(Value, UnitFactor(Unit_), Pow10(Integer(Scale)), Integer(Rounding), AMOUNT_LIMIT - 1);
    except
      on E: EBizError do
        if E.BizKind = bkRange then
          RaiseRange('結果が範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE)
        else
          raise;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_FROM_UNIT, [Value, Scale, Unit_, Rounding]);
      raise;
    end;
  end;
end;

class function TNumFixed.Rescale(Value, FromScale, ToScale, Rounding: Int64): Int64;
var
  V: TBig;
begin
  try
    CheckMode(Rounding);
    CheckLongArg(Value);
    if (FromScale < 0) or (FromScale > 18) or (ToScale < 0) or (ToScale > 18) then
      RaiseInvalid('小数点以下の桁数が 0〜18 の外です', NUMTEXT_E_SCALE_OUT_OF_RANGE);
    if Abs(Value) >= FIXED_LIMIT then
      RaiseRange('値が範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    if ToScale >= FromScale then
    begin
      V := BigOf(Value) * BigOf(Pow10(Integer(ToScale - FromScale)));
      if BigAbs(V) >= BigOf(FIXED_LIMIT) then
        RaiseRange('結果が範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
      Result := BigToI64(V);
    end
    else
    begin
      Result := RoundDiv(Value, Pow10(Integer(FromScale - ToScale)), Integer(Rounding));
      if Abs(Result) >= FIXED_LIMIT then
        RaiseRange('結果が範囲の外です', NUMTEXT_E_VALUE_OUT_OF_RANGE);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FIXED_RESCALE, [Value, FromScale, ToScale, Rounding]);
      raise;
    end;
  end;
end;

end.
