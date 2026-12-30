{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 時刻モジュール（time。Python 版 hikarikit.time の Object Pascal 版）。
  時刻（HH:MM。00:00〜47:59）の読み書き・時間（分）の換算・日時の足し引き。仕様は 説明書_時刻モジュール.md。
  日付は通日（HikariKit.DatesCalc の DxToOrd）で計算し、言語の日時型は使わない。 }
unit HikariKit.Time;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  { 時刻の読み書きと計算（関数 id time.clock.*）。時刻は HH:MM の文字列 }
  TClock = class
  public
    class function Parse(const Text: UnicodeString): UnicodeString;
    class function Format(const Time: UnicodeString; Style: Int64): UnicodeString;
    class function ToMinutes(const Time: UnicodeString): Int64;
    class function FromMinutes(Minutes: Int64): UnicodeString;
    class function DiffMinutes(const FromTime, ToTime: UnicodeString; Overnight: Boolean): Int64;
    class function AddMinutes(const Time: UnicodeString; Minutes: Int64): UnicodeString;
    class function OverlapMinutes(const AFrom, ATo, BFrom, BTo: UnicodeString): Int64;
  end;

  { 時間（長さ）の読み書きと換算（関数 id time.duration.*）。時間は分の整数 }
  TDuration = class
  public
    class function Parse(const Text: UnicodeString): Int64;
    class function Format(Minutes, Style: Int64): UnicodeString;
    class function ToDecimal(Minutes, Digits, Mode: Int64): UnicodeString;
    class function FromDecimal(const Text: UnicodeString; Mode: Int64): Int64;
    class function HmsToSeconds(const Text: UnicodeString): Int64;
    class function SecondsToHms(Seconds: Int64): UnicodeString;
    class function RoundMinutes(Minutes, Unit_, Mode: Int64): Int64;
  end;

  { 日時の足し引き（関数 id time.datetime.*）。日時は YYYY-MM-DD HH:MM の文字列 }
  TDateTimeCalc = class
  public
    class function AddMinutes(const DateTimeText: UnicodeString; Minutes: Int64): UnicodeString;
    class function DiffMinutes(const FromDateTime, ToDateTime: UnicodeString): Int64;
  end;

{ ---- 内部用（kintai が使う） ---- }
const
  CLOCK_MAX = 2879;
  DUR_MAX = 5999999;

{ HH:MM（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は INVALID、時が 48 以上は RANGE }
function ClockMinutes(const Text: UnicodeString): Int64;
{ 0:00 からの分 → HH:MM }
function FmtClock(T: Int64): UnicodeString;

implementation

uses
  HikariKit.DatesCalc, HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes, HikariKit.Time.ErrorCodes;

const
  CLOCK_ADD_LIMIT = 10000000;
  SEC_MAX = (Int64(DUR_MAX) + 1) * 60 - 1;
  DT_ADD_LIMIT = Int64(10000000000);

{ 人が書いた文字を読む前の整形: 全角英数を半角にして、前後の空白（空白・タブ・CR・LF）を取る }
function ReadText(const Text: UnicodeString): UnicodeString;
var
  S: UnicodeString;
  A, B: Integer;

  function Ws(C: WideChar): Boolean;
  begin
    Result := (C = ' ') or (C = #9) or (C = #13) or (C = #10);
  end;

begin
  S := FullwidthAsciiToHalf(Text);
  A := 1;
  B := Length(S);
  while (A <= B) and Ws(S[A]) do
    Inc(A);
  while (B >= A) and Ws(S[B]) do
    Dec(B);
  Result := Copy(S, A, B - A + 1);
end;

function FmtClock(T: Int64): UnicodeString;
begin
  Result := PadInt(T div 60, 2) + ':' + PadInt(T mod 60, 2);
end;

function ClockMinutes(const Text: UnicodeString): Int64;
var
  H, M: Int64;
begin
  if (Length(Text) <> 5) or (Text[3] <> ':') or (not IsAsciiDigits(Copy(Text, 1, 2))) or
    (not IsAsciiDigits(Copy(Text, 4, 2))) then
    RaiseInvalid('HH:MM の形ではありません', TIME_E_CLOCK_FORMAT);
  H := DigitsToInt(Copy(Text, 1, 2));
  M := DigitsToInt(Copy(Text, 4, 2));
  if M > 59 then
    RaiseInvalid('分は 00〜59 です', TIME_E_MINUTE_OVER_59);
  if H > 47 then
    RaiseRange('時は 00〜47 です', TIME_E_CLOCK_HOUR_OUT_OF_RANGE);
  Result := H * 60 + M;
end;

{ ---- TClock ---- }

class function TClock.Parse(const Text: UnicodeString): UnicodeString;
var
  S, H, MM, Rest: UnicodeString;
  AmPm, P: Integer;
  HH, M: Int64;
begin
  try
    S := ReadText(Text);
    AmPm := -1;
    if StrStarts(S, '午前') then
    begin
      AmPm := 0;
      S := Copy(S, 3, MaxInt);
    end
    else if StrStarts(S, '午後') then
    begin
      AmPm := 1;
      S := Copy(S, 3, MaxInt);
    end;
    HH := 0;
    M := 0;
    P := Pos(':', S);
    if P > 0 then
    begin
      H := Copy(S, 1, P - 1);
      MM := Copy(S, P + 1, MaxInt);
      if not ((Length(H) >= 1) and (Length(H) <= 2) and IsAsciiDigits(H) and (Length(MM) = 2) and IsAsciiDigits(MM)) then
        RaiseParse('読み取れません', TIME_E_UNREADABLE);
      HH := DigitsToInt(H);
      M := DigitsToInt(MM);
    end
    else
    begin
      P := Pos('時', S);
      if P > 0 then
      begin
        H := Copy(S, 1, P - 1);
        Rest := Copy(S, P + 1, MaxInt);
        if not ((Length(H) >= 1) and (Length(H) <= 2) and IsAsciiDigits(H)) then
          RaiseParse('読み取れません', TIME_E_UNREADABLE);
        HH := DigitsToInt(H);
        if Rest = '' then
          M := 0
        else if Rest = '半' then
          M := 30
        else if StrEnds(Rest, '分') and (Length(Rest) - 1 >= 1) and (Length(Rest) - 1 <= 2) and
          IsAsciiDigits(Copy(Rest, 1, Length(Rest) - 1)) then
          M := DigitsToInt(Copy(Rest, 1, Length(Rest) - 1))
        else
          RaiseParse('読み取れません', TIME_E_UNREADABLE);
      end
      else if (Length(S) = 4) and IsAsciiDigits(S) and (AmPm < 0) then
      begin
        HH := DigitsToInt(Copy(S, 1, 2));
        M := DigitsToInt(Copy(S, 3, 2));
      end
      else
        RaiseParse('読み取れません', TIME_E_UNREADABLE);
    end;
    if M > 59 then
      RaiseInvalid('分は 00〜59 です', TIME_E_MINUTE_OVER_59);
    if AmPm >= 0 then
    begin
      if HH > 11 then
        RaiseInvalid('午前・午後は 0〜11 時です', TIME_E_BAD_AMPM_HOUR);
      HH := HH + 12 * AmPm;
    end
    else if HH > 47 then
      RaiseRange('時は 00〜47 です', TIME_E_CLOCK_HOUR_OUT_OF_RANGE);
    Result := FmtClock(HH * 60 + M);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLOCK_PARSE, [Text]);
      raise;
    end;
  end;
end;

class function TClock.Format(const Time: UnicodeString; Style: Int64): UnicodeString;
var
  T, H, M: Int64;
begin
  try
    if (Style < 0) or (Style > 4) then
      RaiseInvalid('書き方の番号が不正です', COM_E_BAD_ENUM);
    T := ClockMinutes(Time);
    H := T div 60;
    M := T mod 60;
    case Style of
      0: Result := PadInt(H, 2) + ':' + PadInt(M, 2);
      1: Result := IntStr(H) + ':' + PadInt(M, 2);
      2: Result := IntStr(H) + '時' + IntStr(M) + '分';
      3:
        if M = 0 then
          Result := IntStr(H) + '時'
        else if M = 30 then
          Result := IntStr(H) + '時半'
        else
          Result := IntStr(H) + '時' + IntStr(M) + '分';
    else
      begin
        if H >= 24 then
          RaiseRange('午前・午後は 24 時未満だけです', TIME_E_AMPM_NOT_ALLOWED);
        if H < 12 then
          Result := '午前'
        else
          Result := '午後';
        Result := Result + IntStr(H mod 12) + '時' + IntStr(M) + '分';
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLOCK_FORMAT, [Time, Style]);
      raise;
    end;
  end;
end;

class function TClock.ToMinutes(const Time: UnicodeString): Int64;
begin
  try
    Result := ClockMinutes(Time);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLOCK_TO_MINUTES, [Time]);
      raise;
    end;
  end;
end;

class function TClock.FromMinutes(Minutes: Int64): UnicodeString;
begin
  try
    if (Minutes < 0) or (Minutes > CLOCK_MAX) then
      RaiseRange('分は 0〜2879 です', TIME_E_CLOCK_RESULT_OUT_OF_RANGE);
    Result := FmtClock(Minutes);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLOCK_FROM_MINUTES, [Minutes]);
      raise;
    end;
  end;
end;

class function TClock.DiffMinutes(const FromTime, ToTime: UnicodeString; Overnight: Boolean): Int64;
var
  X, Y: Int64;
begin
  try
    X := ClockMinutes(FromTime);
    Y := ClockMinutes(ToTime);
    if Y < X then
    begin
      if not Overnight then
        RaiseInvalid('終了が開始より前です', TIME_E_TIME_PERIOD_REVERSED);
      Result := Y + 1440 - X;
    end
    else
      Result := Y - X;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLOCK_DIFF_MINUTES, [FromTime, ToTime, Overnight]);
      raise;
    end;
  end;
end;

class function TClock.AddMinutes(const Time: UnicodeString; Minutes: Int64): UnicodeString;
var
  T, R: Int64;
begin
  try
    T := ClockMinutes(Time);
    if (Minutes > CLOCK_ADD_LIMIT) or (Minutes < -CLOCK_ADD_LIMIT) then
      RaiseRange('分が大きすぎます', TIME_E_ADD_MINUTES_TOO_LARGE);
    R := T + Minutes;
    if (R < 0) or (R > CLOCK_MAX) then
      RaiseRange('結果が 00:00〜47:59 の外です', TIME_E_CLOCK_RESULT_OUT_OF_RANGE);
    Result := FmtClock(R);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLOCK_ADD_MINUTES, [Time, Minutes]);
      raise;
    end;
  end;
end;

class function TClock.OverlapMinutes(const AFrom, ATo, BFrom, BTo: UnicodeString): Int64;
var
  X1, X2, Y1, Y2, A, B: Int64;
begin
  try
    X1 := ClockMinutes(AFrom);
    X2 := ClockMinutes(ATo);
    Y1 := ClockMinutes(BFrom);
    Y2 := ClockMinutes(BTo);
    if (X1 > X2) or (Y1 > Y2) then
      RaiseInvalid('開始が終了より後です', TIME_E_TIME_PERIOD_REVERSED);
    if X2 < Y2 then
      A := X2
    else
      A := Y2;
    if X1 > Y1 then
      B := X1
    else
      B := Y1;
    Result := A - B;
    if Result < 0 then
      Result := 0;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLOCK_OVERLAP_MINUTES, [AFrom, ATo, BFrom, BTo]);
      raise;
    end;
  end;
end;

{ ---- TDuration ---- }

function DurationMinutes(const Text: UnicodeString): Int64;
var
  S, H, MM, HP, Rest, IP, FP, Num: UnicodeString;
  P, Q: Integer;
  D, Hh, Mi, V: Int64;
begin
  S := ReadText(Text);
  P := Pos(':', S);
  if P > 0 then
  begin
    H := Copy(S, 1, P - 1);
    MM := Copy(S, P + 1, MaxInt);
    if not ((Length(H) >= 1) and (Length(H) <= 5) and IsAsciiDigits(H) and (Length(MM) = 2) and IsAsciiDigits(MM)) then
      RaiseParse('読み取れません', TIME_E_UNREADABLE);
    if DigitsToInt(MM) > 59 then
      RaiseInvalid('分は 00〜59 です', TIME_E_MINUTE_OVER_59);
    Result := DigitsToInt(H) * 60 + DigitsToInt(MM);
    Exit;
  end;
  P := Pos('時間', S);
  if P > 0 then
  begin
    HP := Copy(S, 1, P - 1);
    Rest := Copy(S, P + 2, MaxInt);
    Q := Pos('.', HP);
    if Q > 0 then
    begin
      IP := Copy(HP, 1, Q - 1);
      FP := Copy(HP, Q + 1, MaxInt);
      if (Rest <> '') or (not IsAsciiDigits(IP)) or (Length(IP) > 5) or (not IsAsciiDigits(FP)) then
        RaiseParse('読み取れません', TIME_E_UNREADABLE);
      if Length(FP) > 4 then
        RaiseInvalid('小数点以下は 4 桁までです', BIZCORE_E_TOO_MANY_DECIMALS);
      D := Pow10(Length(FP));
      Mi := (DigitsToInt(IP) * D + DigitsToInt(FP)) * 60;
      if Mi mod D <> 0 then
        RaiseInvalid('分で割り切れません（丸めるなら from_decimal）', TIME_E_NOT_WHOLE_MINUTE);
      Result := Mi div D;
      Exit;
    end;
    if not (IsAsciiDigits(HP) and (Length(HP) <= 5)) then
      RaiseParse('読み取れません', TIME_E_UNREADABLE);
    Hh := DigitsToInt(HP);
    if Rest = '' then
    begin
      Result := Hh * 60;
      Exit;
    end;
    if Rest = '半' then
    begin
      Result := Hh * 60 + 30;
      Exit;
    end;
    if StrEnds(Rest, '分') and (Length(Rest) - 1 >= 1) and (Length(Rest) - 1 <= 2) and
      IsAsciiDigits(Copy(Rest, 1, Length(Rest) - 1)) then
    begin
      Mi := DigitsToInt(Copy(Rest, 1, Length(Rest) - 1));
      if Mi > 59 then
        RaiseInvalid('分は 0〜59 です', TIME_E_MINUTE_OVER_59);
      Result := Hh * 60 + Mi;
      Exit;
    end;
    RaiseParse('読み取れません', TIME_E_UNREADABLE);
  end;
  if StrEnds(S, '分') and (Length(S) - 1 >= 1) and (Length(S) - 1 <= 7) and
    IsAsciiDigits(Copy(S, 1, Length(S) - 1)) then
  begin
    V := DigitsToInt(Copy(S, 1, Length(S) - 1));
    if V > DUR_MAX then
      RaiseRange('時間が大きすぎます', TIME_E_DURATION_OUT_OF_RANGE);
    Result := V;
    Exit;
  end;
  Num := '';
  RaiseParse('読み取れません', TIME_E_UNREADABLE);
  Result := 0;
end;

class function TDuration.Parse(const Text: UnicodeString): Int64;
begin
  try
    Result := DurationMinutes(Text);
    if Result > DUR_MAX then
      RaiseRange('時間が大きすぎます', TIME_E_DURATION_OUT_OF_RANGE);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DURATION_PARSE, [Text]);
      raise;
    end;
  end;
end;

class function TDuration.Format(Minutes, Style: Int64): UnicodeString;
var
  H, M: Int64;
begin
  try
    if (Style < 0) or (Style > 3) then
      RaiseInvalid('書き方の番号が不正です', COM_E_BAD_ENUM);
    if (Minutes < 0) or (Minutes > DUR_MAX) then
      RaiseRange('分は 0〜5999999 です', TIME_E_DURATION_OUT_OF_RANGE);
    H := Minutes div 60;
    M := Minutes mod 60;
    case Style of
      0: Result := IntStr(H) + ':' + PadInt(M, 2);
      1: Result := PadInt(H, 2) + ':' + PadInt(M, 2);
      2: Result := IntStr(H) + '時間' + IntStr(M) + '分';
    else
      if H = 0 then
        Result := IntStr(M) + '分'
      else if M = 0 then
        Result := IntStr(H) + '時間'
      else
        Result := IntStr(H) + '時間' + IntStr(M) + '分';
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DURATION_FORMAT, [Minutes, Style]);
      raise;
    end;
  end;
end;

class function TDuration.ToDecimal(Minutes, Digits, Mode: Int64): UnicodeString;
var
  D, V: Int64;
begin
  try
    CheckRoundMode(Mode);
    if (Digits < 0) or (Digits > 4) then
      RaiseInvalid('桁数は 0〜4 です', TIME_E_BAD_DECIMAL_DIGITS);
    if (Minutes < 0) or (Minutes > DUR_MAX) then
      RaiseRange('分は 0〜5999999 です', TIME_E_DURATION_OUT_OF_RANGE);
    D := Pow10(Integer(Digits));
    V := RoundDiv(Minutes * D, 60, Integer(Mode));
    if Digits = 0 then
      Result := IntStr(V)
    else
      Result := IntStr(V div D) + '.' + PadInt(V mod D, Integer(Digits));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DURATION_TO_DECIMAL, [Minutes, Digits, Mode]);
      raise;
    end;
  end;
end;

class function TDuration.FromDecimal(const Text: UnicodeString; Mode: Int64): Int64;
var
  S, IP, FP: UnicodeString;
  P: Integer;
  HasDot: Boolean;
  D, FV: Int64;
begin
  try
    CheckRoundMode(Mode);
    S := ReadText(Text);
    P := Pos('.', S);
    HasDot := P > 0;
    if HasDot then
    begin
      IP := Copy(S, 1, P - 1);
      FP := Copy(S, P + 1, MaxInt);
    end
    else
    begin
      IP := S;
      FP := '';
    end;
    if (not IsAsciiDigits(IP)) or (HasDot and (not IsAsciiDigits(FP))) then
      RaiseParse('読み取れません', TIME_E_UNREADABLE);
    if Length(FP) > 4 then
      RaiseInvalid('小数点以下は 4 桁までです', BIZCORE_E_TOO_MANY_DECIMALS);
    if Length(IP) > 5 then
      RaiseRange('時間が大きすぎます', TIME_E_DURATION_OUT_OF_RANGE);
    D := Pow10(Length(FP));
    FV := 0;
    if HasDot then
      FV := DigitsToInt(FP);
    Result := RoundDiv((DigitsToInt(IP) * D + FV) * 60, D, Integer(Mode));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DURATION_FROM_DECIMAL, [Text, Mode]);
      raise;
    end;
  end;
end;

class function TDuration.HmsToSeconds(const Text: UnicodeString): Int64;
var
  S, H, M, Sec, Rest: UnicodeString;
  P: Integer;
begin
  try
    S := ReadText(Text);
    P := Pos(':', S);
    if P = 0 then
      RaiseParse('読み取れません', TIME_E_UNREADABLE);
    H := Copy(S, 1, P - 1);
    Rest := Copy(S, P + 1, MaxInt);
    P := Pos(':', Rest);
    if P = 0 then
      RaiseParse('読み取れません', TIME_E_UNREADABLE);
    M := Copy(Rest, 1, P - 1);
    Sec := Copy(Rest, P + 1, MaxInt);
    if Pos(':', Sec) > 0 then
      RaiseParse('読み取れません', TIME_E_UNREADABLE);
    if not ((Length(H) >= 1) and (Length(H) <= 5) and IsAsciiDigits(H) and (Length(M) = 2) and IsAsciiDigits(M) and
      (Length(Sec) = 2) and IsAsciiDigits(Sec)) then
      RaiseParse('読み取れません', TIME_E_UNREADABLE);
    if (DigitsToInt(M) > 59) or (DigitsToInt(Sec) > 59) then
      RaiseInvalid('分・秒は 00〜59 です', TIME_E_MINUTE_OVER_59);
    Result := DigitsToInt(H) * 3600 + DigitsToInt(M) * 60 + DigitsToInt(Sec);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DURATION_HMS_TO_SECONDS, [Text]);
      raise;
    end;
  end;
end;

class function TDuration.SecondsToHms(Seconds: Int64): UnicodeString;
begin
  try
    if (Seconds < 0) or (Seconds > SEC_MAX) then
      RaiseRange('秒は 0〜359999999 です', TIME_E_DURATION_OUT_OF_RANGE);
    Result := IntStr(Seconds div 3600) + ':' + PadInt((Seconds div 60) mod 60, 2) + ':' + PadInt(Seconds mod 60, 2);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DURATION_SECONDS_TO_HMS, [Seconds]);
      raise;
    end;
  end;
end;

class function TDuration.RoundMinutes(Minutes, Unit_, Mode: Int64): Int64;
begin
  try
    CheckRoundMode(Mode);
    if (Unit_ < 1) or (Unit_ > 1440) then
      RaiseInvalid('単位は 1〜1440 分です', TIME_E_BAD_ROUND_UNIT);
    if (Minutes < 0) or (Minutes > DUR_MAX) then
      RaiseRange('分は 0〜5999999 です', TIME_E_DURATION_OUT_OF_RANGE);
    Result := RoundDiv(Minutes, Unit_, Integer(Mode)) * Unit_;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DURATION_ROUND_MINUTES, [Minutes, Unit_, Mode]);
      raise;
    end;
  end;
end;

{ ---- TDateTimeCalc ---- }

{ YYYY-MM-DD HH:MM（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは INVALID }
function ParseDt(const S: UnicodeString): Int64;
var
  N, H, M: Int64;
  Cps: TUniCodePoints;
begin
  Cps := ToCodePoints(S);   // 長さはコードポイントで数える（手本と同じ）
  if (Length(Cps) <> 16) or (Cps[10] <> 32) or (Cps[13] <> 58) or (not IsAsciiDigits(FromCodePoints(Cps, 11, 13))) or
    (not IsAsciiDigits(FromCodePoints(Cps, 14, 16))) then
    RaiseInvalid('YYYY-MM-DD HH:MM の形ではありません', TIME_E_DATETIME_FORMAT);
  N := DxParseIso(FromCodePoints(Cps, 0, 10));
  H := DigitsToInt(FromCodePoints(Cps, 11, 13));
  M := DigitsToInt(FromCodePoints(Cps, 14, 16));
  if (H > 23) or (M > 59) then
    RaiseInvalid('時刻が不正です', TIME_E_BAD_DATETIME_TIME);
  Result := N * 1440 + H * 60 + M;
end;

class function TDateTimeCalc.AddMinutes(const DateTimeText: UnicodeString; Minutes: Int64): UnicodeString;
var
  T, N, HM: Int64;
begin
  try
    T := ParseDt(DateTimeText);
    if (Minutes > DT_ADD_LIMIT) or (Minutes < -DT_ADD_LIMIT) then
      RaiseRange('分が大きすぎます', TIME_E_ADD_MINUTES_TOO_LARGE);
    T := T + Minutes;
    N := FloorDiv(T, 1440);
    HM := FloorMod(T, 1440);
    if (N < DX_MIN_ORD) or (N > DX_MAX_ORD) then
      RaiseRange('日時が範囲の外です', TIME_E_DATETIME_OUT_OF_RANGE);
    Result := DxFmtDate(N) + ' ' + PadInt(HM div 60, 2) + ':' + PadInt(HM mod 60, 2);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DATETIME_ADD_MINUTES, [DateTimeText, Minutes]);
      raise;
    end;
  end;
end;

class function TDateTimeCalc.DiffMinutes(const FromDateTime, ToDateTime: UnicodeString): Int64;
var
  A, B: Int64;
begin
  try
    A := ParseDt(FromDateTime);   // 先に開始を読む（誤りがどちらにもあるとき、開始の番号を返す）
    B := ParseDt(ToDateTime);
    Result := B - A;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_DATETIME_DIFF_MINUTES, [FromDateTime, ToDateTime]);
      raise;
    end;
  end;
end;

end.
