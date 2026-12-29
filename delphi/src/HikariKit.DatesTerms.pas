{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 締め・支払い・契約の期間のモジュール（dates_terms。Python 版 hikarikit.dates_terms の Object Pascal 版）。
  締めと支払いの書き方・締めの期間と月度・支払日・手形のサイト・契約の期間と更新と通知の期限・日割り・繰り返しの予定。
  日付は通日（0001-01-01 = 1）で計算する。仕様は docs/dates-terms.md。 }
unit HikariKit.DatesTerms;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, HikariKit.Dates, HikariKit.DatesCalc, HikariKit.DatesCalendar;

type
  { 締めと支払い（関数 id dates.terms.* のうち締め・支払日・サイト） }
  TTerms = class
  public
    class function Parse(const Text: UnicodeString): UnicodeString;
    class function Format(const Text: UnicodeString): UnicodeString;
    class function ClosingDate(const ADate: TUniDate; ClosingDay: Int64): TUniDate;
    class function ClosingPeriod(const ADate: TUniDate; ClosingDay: Int64): TUniDateArray;
    class function ClosingDates(const FromYm, ToYm: UnicodeString; ClosingDay: Int64): TUniDateArray;
    class function FiscalMonth(const ADate: TUniDate; ClosingDay, Naming: Int64): UnicodeString;
    class function FiscalMonthRange(const Ym: UnicodeString; ClosingDay, Naming: Int64): TUniDateArray;
    class function PaymentDate(const ADate: TUniDate; const Terms, Calendar: UnicodeString; Adjust: Int64): TUniDate;
    class function PaymentDates(const FromYm, ToYm, Terms, Calendar: UnicodeString; Adjust: Int64): TUniDateArray;
    class function BillDueDate(const ADate: TUniDate; const Site, Calendar: UnicodeString; Adjust: Int64): TUniDate;
  end;

  { 契約の期間・更新・通知（関数 id dates.terms.* のうち契約） }
  TContract = class
  public
    class function ContractEnd(const Start: TUniDate; const Term: UnicodeString; FirstDay: Int64): TUniDate;
    class function WarrantyEnd(const Delivery: TUniDate; const Term: UnicodeString): TUniDate;
    class function RenewalEnd(const Start: TUniDate; const Term: UnicodeString; N, FirstDay: Int64): TUniDate;
    class function CurrentTerm(const Start: TUniDate; const Term: UnicodeString; const On_: TUniDate;
      FirstDay: Int64): TUniDateArray;
    class function NoticeDeadline(const Base: TUniDate; const Notice: UnicodeString; EndMode: Int64;
      const Calendar: UnicodeString; Adjust: Int64): TUniDate;
  end;

  { 日割り }
  TProrate = class
  public
    class function Prorate(Amount: Int64; const FromDate, ToDate: TUniDate; Basis, Mode: Int64): Int64;
    class function ProrateBusiness(Amount: Int64; const FromDate, ToDate: TUniDate; const Calendar: UnicodeString;
      Mode: Int64): Int64;
  end;

  { 繰り返しの予定 }
  TRecur = class
  public
    class function RecurNext(const Rule: UnicodeString; const Anchor, FromDate: TUniDate; N: Int64;
      const Calendar: UnicodeString): TUniDateArray;
  end;

{ ---- 内部用（kintai が使う） ---- }
{ 起算日 Base（通日）から N か月（Kind='m'）・N 日（'d'）の期間が満了する日（通日） }
function DtPeriodEnd(Base: Int64; Kind: WideChar; N: Int64): Int64;

implementation

uses
  HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes, HikariKit.Dates.ErrorCodes, HikariKit.DatesCalc.ErrorCodes, HikariKit.DatesCalendar.ErrorCodes, HikariKit.DatesTerms.ErrorCodes;

const
  LIST_LIMIT = 3700;
  MONTH_LIMIT = 1200;
  RENEW_LIMIT = 10000;
  TERM_MONTHS_MAX = 12000;
  TERM_DAYS_MAX = 3660000;
  SITE_DAYS_MAX = 3650;
  SITE_MONTHS_MAX = 120;
  KA_CHARS = 'かヶケカヵ箇';
  AMOUNT_MAX = Int64(1000000000000);

{ ---- 内部の部品 ---- }

function Squash(const Text: UnicodeString): UnicodeString;
var
  S: UnicodeString;
  I, K: Integer;
begin
  S := FullwidthAsciiToHalf(Text);
  Result := '';
  SetLength(Result, Length(S));
  K := 0;
  for I := 1 to Length(S) do
    if not ((S[I] = ' ') or (S[I] = #9) or (S[I] = #13) or (S[I] = #10)) then
    begin
      Inc(K);
      Result[K] := S[I];
    end;
  SetLength(Result, K);
end;

function IsDig(C: WideChar): Boolean;
begin
  Result := (C >= '0') and (C <= '9');
end;

{ S の I（1 始まり）から ASCII の数字を読む。数字が無い・MaxLen 桁を超えるときは PARSE }
function DigitsAt(const S: UnicodeString; I: Integer; MaxLen: Integer; out Next: Integer): Int64;
var
  J: Integer;
begin
  J := I;
  while (J <= Length(S)) and IsDig(S[J]) do
    Inc(J);
  if (J = I) or (J - I > MaxLen) then
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
  Result := DigitsToInt(Copy(S, I, J - I));
  Next := J;
end;

{ S の I から P が始まるか }
function StartsAt(const S, P: UnicodeString; I: Integer): Boolean;
begin
  Result := (I >= 1) and (Length(S) - I + 1 >= Length(P)) and (Copy(S, I, Length(P)) = P);
end;

function CloseOf(Y: Int64; M: Integer; C: Int64): Int64;
var
  Dm: Integer;
begin
  Dm := DxDim(Y, M);
  if (C = 0) or (C >= Dm) then
    Result := DxToOrd(Y, M, Dm)
  else
    Result := DxToOrd(Y, M, Integer(C));
end;

function ClosingOrd(N, C: Int64): Int64;
var
  Y, Y2: Int64;
  M, D, M2: Integer;
  E: Int64;
begin
  DxFromOrd(N, Y, M, D);
  E := CloseOf(Y, M, C);
  if N <= E then
  begin
    Result := E;
    Exit;
  end;
  DxYmAdd(Y, M, 1, Y2, M2);
  Result := CloseOf(Y2, M2, C);
end;

procedure NeedEnum(Value: Int64; Max: Int64);
begin
  if (Value < 0) or (Value > Max) then
    RaiseInvalid('番号が不正です', COM_E_BAD_ENUM);
end;

function AdjustDay(const Cal: TCalDef; N, Mode: Int64): Int64;
var
  Y, Y2: Int64;
  M, D, M2, D2: Integer;
  F, P: Int64;
begin
  if (Mode = 0) or DcIsBd(Cal, N) then
  begin
    Result := N;
    Exit;
  end;
  if Mode = 1 then
  begin
    Result := DcStep(Cal, N, 1);
    Exit;
  end;
  if Mode = 2 then
  begin
    Result := DcStep(Cal, N, -1);
    Exit;
  end;
  DxFromOrd(N, Y, M, D);
  if Mode = 3 then
  begin
    F := DcStep(Cal, N, 1);
    DxFromOrd(F, Y2, M2, D2);
    if (Y2 = Y) and (M2 = M) then
      Result := F
    else
      Result := DcStep(Cal, N, -1);
    Exit;
  end;
  P := DcStep(Cal, N, -1);
  DxFromOrd(P, Y2, M2, D2);
  if (Y2 = Y) and (M2 = M) then
    Result := P
  else
    Result := DcStep(Cal, N, 1);
end;

{ ---- 締めと支払いの書き方 ---- }

type
  TTermsRec = record
    Close: Int64;
    After: Int64;
    Pay: Int64;
    Days: Int64;
    HasDays: Boolean;
  end;

function Day31(V: Int64): Int64;
begin
  if V = 31 then
    Result := 0
  else
    Result := V;
end;

function SpecOfTerms(const T: TTermsRec): UnicodeString;
begin
  if T.HasDays then
    Result := 'close=' + IntStr(T.Close) + ';days=' + IntStr(T.Days)
  else
    Result := 'close=' + IntStr(T.Close) + ';after=' + IntStr(T.After) + ';pay=' + IntStr(T.Pay);
end;

function JapaneseOfTerms(const T: TTermsRec): UnicodeString;
var
  C, P, A: UnicodeString;
begin
  if T.Close = 0 then
    C := '月末'
  else
    C := IntStr(T.Close) + '日';
  if T.HasDays then
  begin
    Result := C + '締め' + IntStr(T.Days) + '日後払い';
    Exit;
  end;
  if T.Pay = 0 then
    P := '末'
  else
    P := IntStr(T.Pay) + '日';
  if T.After <= 2 then
  begin
    case T.After of
      0: A := '当月';
      1: A := '翌月';
    else
      A := '翌々月';
    end;
  end
  else
    A := IntStr(T.After) + 'か月後の';
  Result := C + '締め' + A + P + '払い';
end;

function SpecTerms(const Text: UnicodeString): TTermsRec;
var
  Sp: TSpec;
  Close: Int64;
begin
  Sp := ParseSpec(Text, ['close', 'after', 'pay', 'days'], []);
  Close := SpecIntIn(Sp, 'close', 0, 31);
  Result.After := 0;
  Result.Pay := 0;
  Result.Days := 0;
  Result.HasDays := False;
  if SpecHas(Sp, 'days') then
  begin
    if SpecHas(Sp, 'after') then
      RaiseInvalidAt('after', '不正な値です', DATES_TERMS_E_SPEC_KEY_NOT_ALLOWED);
    if SpecHas(Sp, 'pay') then
      RaiseInvalidAt('pay', '不正な値です', DATES_TERMS_E_SPEC_KEY_NOT_ALLOWED);
    Result.Close := Day31(Close);
    Result.Days := SpecIntIn(Sp, 'days', 1, SITE_DAYS_MAX);
    Result.HasDays := True;
    Exit;
  end;
  Result.After := SpecIntIn(Sp, 'after', 0, 120);
  Result.Pay := SpecIntIn(Sp, 'pay', 0, 31);
  Result.Close := Day31(Close);
  Result.Pay := Day31(Result.Pay);
end;

function IsPaySuffix(const S: UnicodeString): Boolean;
begin
  Result := (S = '') or (S = 'お支払い') or (S = 'お支払') or (S = '支払い') or (S = '支払') or (S = '払い') or
    (S = '払') or (S = '振込み') or (S = '振込');
end;

{ 月末日・月末・末日・末・N日 を読む。読めれば True }
function DayAt(const S: UnicodeString; I: Integer; out Day: Int64; out Next: Integer): Boolean;
var
  N: Int64;
  J: Integer;
begin
  Result := False;
  Day := 0;
  Next := I;
  if StartsAt(S, '月末日', I) then begin Next := I + 3; Result := True; Exit; end;
  if StartsAt(S, '月末', I) then begin Next := I + 2; Result := True; Exit; end;
  if StartsAt(S, '末日', I) then begin Next := I + 2; Result := True; Exit; end;
  if StartsAt(S, '末', I) then begin Next := I + 1; Result := True; Exit; end;
  if (I <= Length(S)) and IsDig(S[I]) then
  begin
    N := DigitsAt(S, I, 3, J);
    if (J <= Length(S)) and (S[J] = '日') then
    begin
      if (N < 1) or (N > 31) then
        RaiseInvalid('日は 1〜31 です', DATES_TERMS_E_BAD_CLOSING_DAY);
      Day := Day31(N);
      Next := J + 1;
      Result := True;
    end;
  end;
end;

function PhrasePay(const S: UnicodeString; I: Integer; Close, After: Int64): TTermsRec;
var
  Pay: Int64;
  J: Integer;
begin
  if not DayAt(S, I, Pay, J) then
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
  if not IsPaySuffix(Copy(S, J, MaxInt)) then
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
  Result.Close := Close;
  Result.After := After;
  Result.Pay := Pay;
  Result.Days := 0;
  Result.HasDays := False;
end;

function PhraseTerms(const Text: UnicodeString): TTermsRec;
var
  S: UnicodeString;
  Close, N, After: Int64;
  I, J: Integer;
begin
  S := Squash(Text);
  // 〆 → 締め
  I := Pos('〆', S);
  while I > 0 do
  begin
    S := Copy(S, 1, I - 1) + '締め' + Copy(S, I + 1, MaxInt);
    I := Pos('〆', S);
  end;
  if StrStarts(S, '毎月') then
    S := Copy(S, 3, MaxInt);
  if not DayAt(S, 1, Close, I) then
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
  if StartsAt(S, '締め', I) then
    Inc(I, 2)
  else if StartsAt(S, '締', I) then
    Inc(I, 1)
  else
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
  if (I <= Length(S)) and IsDig(S[I]) then
  begin
    N := DigitsAt(S, I, 4, J);
    if (J <= Length(S)) and (S[J] = '日') and (StartsAt(S, '後', J + 1) or StartsAt(S, 'サイト', J + 1)) then
    begin
      if (N < 1) or (N > SITE_DAYS_MAX) then
        RaiseInvalid('日数は 1〜3650 です', DATES_TERMS_E_BAD_TERM_LENGTH);
      if StartsAt(S, '後', J + 1) then
        J := J + 2
      else
        J := J + 4;
      if not IsPaySuffix(Copy(S, J, MaxInt)) then
        RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
      Result.Close := Close;
      Result.After := 0;
      Result.Pay := 0;
      Result.Days := N;
      Result.HasDays := True;
      Exit;
    end;
    if (J <= Length(S)) and (Pos(S[J], KA_CHARS) > 0) and StartsAt(S, '月後', J + 1) then
    begin
      if (N < 1) or (N > 120) then
        RaiseInvalid('月数は 1〜120 です', DATES_TERMS_E_BAD_TERM_LENGTH);
      After := N;
      I := J + 3;
      if StartsAt(S, 'の', I) then
        Inc(I);
      Result := PhrasePay(S, I, Close, After);
      Exit;
    end;
  end;
  if StartsAt(S, '翌々月', I) then
    Result := PhrasePay(S, I + 3, Close, 2)
  else if StartsAt(S, '翌翌月', I) then
    Result := PhrasePay(S, I + 3, Close, 2)
  else if StartsAt(S, '翌月', I) then
    Result := PhrasePay(S, I + 2, Close, 1)
  else if StartsAt(S, '当月', I) then
    Result := PhrasePay(S, I + 2, Close, 0)
  else
  begin
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
    Result.Close := 0;
  end;
end;

function ReadTerms(const Text: UnicodeString): TTermsRec;
begin
  if Pos('=', Text) > 0 then
    Result := SpecTerms(Text)
  else
    Result := PhraseTerms(Text);
end;

procedure NeedClose(C: Int64);
begin
  if (C < 0) or (C > 31) then
    RaiseInvalid('締め日は 0〜31 です（0 と 31 は月末）', DATES_TERMS_E_BAD_CLOSING_DAY);
end;

function PrevCloseNextDay(Y: Int64; M: Integer; C: Int64): Int64;
var
  Py: Int64;
  Pm: Integer;
begin
  if (Y = 1) and (M = 1) then
  begin
    if (C = 0) or (C >= 31) then
    begin
      Result := 1;
      Exit;
    end;
    RaiseRange('0001-01 より前の締め日は扱えません', DATES_E_DATE_OUT_OF_RANGE);
  end;
  DxYmAdd(Y, M, -1, Py, Pm);
  Result := CloseOf(Py, Pm, C) + 1;
end;

function PayOrd(N: Int64; const T: TTermsRec): Int64;
var
  E, Y, Y2: Int64;
  M, D, M2: Integer;
begin
  E := ClosingOrd(N, T.Close);
  if T.HasDays then
  begin
    Result := DxChk(E + T.Days);
    Exit;
  end;
  DxFromOrd(E, Y, M, D);
  DxYmAdd(Y, M, T.After, Y2, M2);
  Result := CloseOf(Y2, M2, T.Pay);
end;

procedure NeedNaming(C, Naming: Int64);
begin
  if (Naming = 1) and (C > 28) then
    RaiseInvalid('期間の始まりの月で名づけるのは締め日 0〜28 だけです', DATES_TERMS_E_NAMING_CLOSING_DAY);
end;

{ ---- TTerms ---- }

class function TTerms.Parse(const Text: UnicodeString): UnicodeString;
begin
  try
    Result := SpecOfTerms(ReadTerms(Text));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_PARSE, [Text]);
      raise;
    end;
  end;
end;

class function TTerms.Format(const Text: UnicodeString): UnicodeString;
begin
  try
    Result := JapaneseOfTerms(ReadTerms(Text));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_FORMAT, [Text]);
      raise;
    end;
  end;
end;

class function TTerms.ClosingDate(const ADate: TUniDate; ClosingDay: Int64): TUniDate;
begin
  try
    NeedClose(ClosingDay);
    Result := DxDateOf(ClosingOrd(DxOrdOf(ADate), ClosingDay));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_CLOSING_DATE, [LkDate, ClosingDay]);
      raise;
    end;
  end;
end;

class function TTerms.ClosingPeriod(const ADate: TUniDate; ClosingDay: Int64): TUniDateArray;
var
  E, Y: Int64;
  M, D: Integer;
begin
  try
    NeedClose(ClosingDay);
    E := ClosingOrd(DxOrdOf(ADate), ClosingDay);
    DxFromOrd(E, Y, M, D);
    Result := nil;
    SetLength(Result, 2);
    Result[0] := DxDateOf(PrevCloseNextDay(Y, M, ClosingDay));
    Result[1] := DxDateOf(E);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_CLOSING_PERIOD, [LkDate, ClosingDay]);
      raise;
    end;
  end;
end;

class function TTerms.ClosingDates(const FromYm, ToYm: UnicodeString; ClosingDay: Int64): TUniDateArray;
var
  Ya, Yb, Y: Int64;
  Ma, Mb, M, K: Integer;
  Cnt: Int64;
begin
  try
    DxParseYm(FromYm, Ya, Ma);
    DxParseYm(ToYm, Yb, Mb);
    NeedClose(ClosingDay);
    Cnt := (Yb * 12 + Mb) - (Ya * 12 + Ma) + 1;
    if Cnt > MONTH_LIMIT then
      RaiseRange('月の一覧は 1200 か月までです', DATES_TERMS_E_TOO_MANY_MONTHS);
    Result := nil;
    if Cnt < 0 then
      Cnt := 0;
    SetLength(Result, Cnt);
    for K := 0 to Cnt - 1 do
    begin
      DxYmAdd(Ya, Ma, K, Y, M);
      Result[K] := DxDateOf(CloseOf(Y, M, ClosingDay));
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_CLOSING_DATES, [FromYm, ToYm, ClosingDay]);
      raise;
    end;
  end;
end;

class function TTerms.FiscalMonth(const ADate: TUniDate; ClosingDay, Naming: Int64): UnicodeString;
var
  Y, Y2: Int64;
  M, D, M2: Integer;
begin
  try
    NeedEnum(Naming, 1);
    NeedClose(ClosingDay);
    NeedNaming(ClosingDay, Naming);
    DxFromOrd(ClosingOrd(DxOrdOf(ADate), ClosingDay), Y, M, D);
    if (Naming = 1) and (ClosingDay <> 0) then
    begin
      DxYmAdd(Y, M, -1, Y2, M2);
      Y := Y2;
      M := M2;
    end;
    Result := DxFmtYm(Y, M);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_FISCAL_MONTH, [LkDate, ClosingDay, Naming]);
      raise;
    end;
  end;
end;

class function TTerms.FiscalMonthRange(const Ym: UnicodeString; ClosingDay, Naming: Int64): TUniDateArray;
var
  Y, Y2: Int64;
  M, M2: Integer;
begin
  try
    NeedEnum(Naming, 1);
    DxParseYm(Ym, Y, M);
    NeedClose(ClosingDay);
    NeedNaming(ClosingDay, Naming);
    Result := nil;
    SetLength(Result, 2);
    if (Naming = 1) and (ClosingDay <> 0) then
    begin
      DxYmAdd(Y, M, 1, Y2, M2);
      Result[0] := DxDateOf(CloseOf(Y, M, ClosingDay) + 1);
      Result[1] := DxDateOf(CloseOf(Y2, M2, ClosingDay));
    end
    else
    begin
      Result[0] := DxDateOf(PrevCloseNextDay(Y, M, ClosingDay));
      Result[1] := DxDateOf(CloseOf(Y, M, ClosingDay));
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_FISCAL_MONTH_RANGE, [Ym, ClosingDay, Naming]);
      raise;
    end;
  end;
end;

class function TTerms.PaymentDate(const ADate: TUniDate; const Terms, Calendar: UnicodeString;
  Adjust: Int64): TUniDate;
var
  T: TTermsRec;
  Cal: TCalDef;
begin
  try
    NeedEnum(Adjust, 4);
    T := ReadTerms(Terms);
    Cal := DcParseCalendar(Calendar);
    Result := DxDateOf(AdjustDay(Cal, PayOrd(DxOrdOf(ADate), T), Adjust));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_PAYMENT_DATE, [LkDate, Terms, Calendar, Adjust]);
      raise;
    end;
  end;
end;

class function TTerms.PaymentDates(const FromYm, ToYm, Terms, Calendar: UnicodeString; Adjust: Int64): TUniDateArray;
var
  Ya, Yb, Y: Int64;
  Ma, Mb, M, K: Integer;
  T: TTermsRec;
  Cal: TCalDef;
  Cnt: Int64;
begin
  try
    NeedEnum(Adjust, 4);
    DxParseYm(FromYm, Ya, Ma);
    DxParseYm(ToYm, Yb, Mb);
    T := ReadTerms(Terms);
    Cal := DcParseCalendar(Calendar);
    Cnt := (Yb * 12 + Mb) - (Ya * 12 + Ma) + 1;
    if Cnt > MONTH_LIMIT then
      RaiseRange('月の一覧は 1200 か月までです', DATES_TERMS_E_TOO_MANY_MONTHS);
    if Cnt < 0 then
      Cnt := 0;
    Result := nil;
    SetLength(Result, Cnt);
    for K := 0 to Cnt - 1 do
    begin
      DxYmAdd(Ya, Ma, K, Y, M);
      Result[K] := DxDateOf(AdjustDay(Cal, PayOrd(CloseOf(Y, M, T.Close), T), Adjust));
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_PAYMENT_DATES, [FromYm, ToYm, Terms, Calendar, Adjust]);
      raise;
    end;
  end;
end;

class function TTerms.BillDueDate(const ADate: TUniDate; const Site, Calendar: UnicodeString;
  Adjust: Int64): TUniDate;
var
  S, Rest: UnicodeString;
  V: Int64;
  J: Integer;
  IsDays: Boolean;
  Cal: TCalDef;
  Base, D: Int64;
begin
  try
    NeedEnum(Adjust, 4);
    S := Squash(Site);
    if S = '' then
      RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
    V := DigitsAt(S, 1, 6, J);
    Rest := Copy(S, J, MaxInt);
    if (Rest = '日') or (Rest = 'd') or (Rest = '日間') then
      IsDays := True
    else if (Rest = 'm') or (Rest = 'か月') or (Rest = 'ヶ月') or (Rest = 'ケ月') or (Rest = 'カ月') or
      (Rest = 'ヵ月') or (Rest = '箇月') or (Rest = '月') then
      IsDays := False
    else
    begin
      RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
      IsDays := False;
    end;
    if V < 1 then
      RaiseInvalid('サイトは 1 以上です', DATES_TERMS_E_BAD_TERM_LENGTH);
    Cal := DcParseCalendar(Calendar);
    Base := DxOrdOf(ADate);
    if IsDays then
    begin
      if V > SITE_DAYS_MAX then
        RaiseRange('日数は 3650 までです', DATES_TERMS_E_TERM_TOO_LONG);
      D := DxChk(Base + V);
    end
    else
    begin
      if V > SITE_MONTHS_MAX then
        RaiseRange('月数は 120 までです', DATES_TERMS_E_TERM_TOO_LONG);
      D := DxAddMonthsOrd(Base, V, 0);
    end;
    Result := DxDateOf(AdjustDay(Cal, D, Adjust));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_BILL_DUE_DATE, [LkDate, Site, Calendar, Adjust]);
      raise;
    end;
  end;
end;

{ ---- 契約 ---- }

{ 期間の書き方 → 種類（'m' か 'd'）と数 }
procedure ParsePeriod(const Text: UnicodeString; out Kind: WideChar; out Num: Int64);
var
  S: UnicodeString;
  I, J: Integer;
  V, Months, Days, Mult: Int64;
  HasM, HasD: Boolean;
  LastM, LastD, Rank: Integer;
  Grp: WideChar;
  C: WideChar;
begin
  S := Squash(Text);
  if S = '' then
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
  I := 1;
  Months := 0;
  Days := 0;
  HasM := False;
  HasD := False;
  LastM := -1;
  LastD := -1;
  while I <= Length(S) do
  begin
    if not IsDig(S[I]) then
      RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
    V := DigitsAt(S, I, 7, J);
    if J > Length(S) then
      RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
    C := S[J];
    if (C = '年') or (C = 'y') then
    begin
      Grp := 'm'; Rank := 0; Mult := 12; Inc(J);
    end
    else if (Pos(C, KA_CHARS) > 0) and StartsAt(S, '月', J + 1) then
    begin
      Grp := 'm'; Rank := 1; Mult := 1; J := J + 2;
    end
    else if (C = '月') or (C = 'm') then
    begin
      Grp := 'm'; Rank := 1; Mult := 1; Inc(J);
    end
    else if StartsAt(S, '週間', J) then
    begin
      Grp := 'd'; Rank := 0; Mult := 7; J := J + 2;
    end
    else if (C = '週') or (C = 'w') then
    begin
      Grp := 'd'; Rank := 0; Mult := 7; Inc(J);
    end
    else if (C = '日') or (C = 'd') then
    begin
      Grp := 'd'; Rank := 1; Mult := 1; Inc(J);
    end
    else
    begin
      RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
      Grp := 'm'; Rank := 0; Mult := 1;
    end;
    if Grp = 'm' then
    begin
      if Rank <= LastM then
        RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
      LastM := Rank;
    end
    else
    begin
      if Rank <= LastD then
        RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
      LastD := Rank;
    end;
    if (J <= Length(S)) and (S[J] = '間') and not ((Rank = 0) and (Grp = 'd')) then
      Inc(J);
    if Grp = 'm' then
    begin
      Months := Months + V * Mult;
      HasM := True;
    end
    else
    begin
      Days := Days + V * Mult;
      HasD := True;
    end;
    I := J;
  end;
  if HasM and HasD then
    RaiseParse('読み取れません', DATES_TERMS_E_UNREADABLE);
  if HasM then
  begin
    if Months = 0 then
      RaiseInvalid('期間が 0 です', DATES_TERMS_E_BAD_TERM_LENGTH);
    if Months > TERM_MONTHS_MAX then
      RaiseRange('期間が長すぎます', DATES_TERMS_E_TERM_TOO_LONG);
    Kind := 'm';
    Num := Months;
    Exit;
  end;
  if Days = 0 then
    RaiseInvalid('期間が 0 です', DATES_TERMS_E_BAD_TERM_LENGTH);
  if Days > TERM_DAYS_MAX then
    RaiseRange('期間が長すぎます', DATES_TERMS_E_TERM_TOO_LONG);
  Kind := 'd';
  Num := Days;
end;

function PeriodEnd(Base: Int64; Kind: WideChar; N: Int64): Int64;
var
  Y, Y2: Int64;
  M, D, M2: Integer;
begin
  if Kind = 'd' then
  begin
    Result := DxChk(Base + N - 1);
    Exit;
  end;
  DxFromOrd(Base, Y, M, D);
  DxYmAdd(Y, M, N, Y2, M2);
  if D <= DxDim(Y2, M2) then
    Result := DxToOrd(Y2, M2, D) - 1
  else
    Result := DxToOrd(Y2, M2, DxDim(Y2, M2));
end;

function DtPeriodEnd(Base: Int64; Kind: WideChar; N: Int64): Int64;
begin
  Result := PeriodEnd(Base, Kind, N);
end;

function FirstBase(Start, FirstDay: Int64): Int64;
begin
  if FirstDay = 0 then
    Result := Start
  else
    Result := DxChk(Start + 1);
end;

class function TContract.ContractEnd(const Start: TUniDate; const Term: UnicodeString; FirstDay: Int64): TUniDate;
var
  Kind: WideChar;
  N: Int64;
begin
  try
    NeedEnum(FirstDay, 1);
    ParsePeriod(Term, Kind, N);
    Result := DxDateOf(PeriodEnd(FirstBase(DxOrdOf(Start), FirstDay), Kind, N));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_CONTRACT_END, [LkDate, Term, FirstDay]);
      raise;
    end;
  end;
end;

class function TContract.WarrantyEnd(const Delivery: TUniDate; const Term: UnicodeString): TUniDate;
var
  Kind: WideChar;
  N: Int64;
begin
  try
    ParsePeriod(Term, Kind, N);
    Result := DxDateOf(PeriodEnd(DxChk(DxOrdOf(Delivery) + 1), Kind, N));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_WARRANTY_END, [LkDate, Term]);
      raise;
    end;
  end;
end;

class function TContract.RenewalEnd(const Start: TUniDate; const Term: UnicodeString; N, FirstDay: Int64): TUniDate;
var
  Kind: WideChar;
  K, E, I: Int64;
begin
  try
    NeedEnum(FirstDay, 1);
    ParsePeriod(Term, Kind, K);
    if N < 0 then
      RaiseInvalid('更新の回数が負です', DATES_TERMS_E_BAD_COUNT);
    if N > RENEW_LIMIT then
      RaiseRange('更新の回数は 10000 までです', DATES_TERMS_E_TOO_MANY_RENEWALS);
    E := PeriodEnd(FirstBase(DxOrdOf(Start), FirstDay), Kind, K);
    for I := 1 to N do
      E := PeriodEnd(DxChk(E + 1), Kind, K);
    Result := DxDateOf(E);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_RENEWAL_END, [LkDate, Term, N, FirstDay]);
      raise;
    end;
  end;
end;

class function TContract.CurrentTerm(const Start: TUniDate; const Term: UnicodeString; const On_: TUniDate;
  FirstDay: Int64): TUniDateArray;
var
  Kind: WideChar;
  K, S, O, Base, Frm, E, Cnt: Int64;
begin
  try
    NeedEnum(FirstDay, 1);
    ParsePeriod(Term, Kind, K);
    S := DxOrdOf(Start);
    O := DxOrdOf(On_);
    Base := FirstBase(S, FirstDay);
    if O < S then
      RaiseInvalid('調べる日が開始日より前です', DATES_TERMS_E_ON_BEFORE_START);
    Frm := S;
    E := PeriodEnd(Base, Kind, K);
    Cnt := 0;
    while E < O do
    begin
      Frm := DxChk(E + 1);
      E := PeriodEnd(Frm, Kind, K);
      Inc(Cnt);
      if Cnt > RENEW_LIMIT then
        RaiseRange('更新の回数が 10000 を超えます', DATES_TERMS_E_TOO_MANY_RENEWALS);
    end;
    Result := nil;
    SetLength(Result, 2);
    Result[0] := DxDateOf(Frm);
    Result[1] := DxDateOf(E);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_CURRENT_TERM, [LkDate, Term, LkDate, FirstDay]);
      raise;
    end;
  end;
end;

class function TContract.NoticeDeadline(const Base: TUniDate; const Notice: UnicodeString; EndMode: Int64;
  const Calendar: UnicodeString; Adjust: Int64): TUniDate;
var
  Kind: WideChar;
  N, B, D: Int64;
  Cal: TCalDef;
begin
  try
    NeedEnum(EndMode, 2);
    NeedEnum(Adjust, 4);
    ParsePeriod(Notice, Kind, N);
    Cal := DcParseCalendar(Calendar);
    B := DxOrdOf(Base);
    if Kind = 'd' then
      D := DxChk(B - N)
    else
      D := DxAddMonthsOrd(B, -N, EndMode);
    Result := DxDateOf(AdjustDay(Cal, D, Adjust));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_NOTICE_DEADLINE, [LkDate, Notice, EndMode, Calendar, Adjust]);
      raise;
    end;
  end;
end;

{ ---- 日割り ---- }

procedure ProrateArgs(Amount, A, B: Int64; out Y: Int64; out M: Integer; out Da, Db: Integer);
var
  Ya, Yb: Int64;
  Ma, Mb: Integer;
begin
  if Amount < 0 then
    RaiseInvalid('金額が負です', DATES_TERMS_E_NEGATIVE_AMOUNT);
  if Amount > AMOUNT_MAX then
    RaiseRange('金額は 10^12 までです', DATES_TERMS_E_AMOUNT_TOO_LARGE);
  if A > B then
    RaiseInvalid('開始が終了より後です', DATES_CALC_E_END_BEFORE_START);
  DxFromOrd(A, Ya, Ma, Da);
  DxFromOrd(B, Yb, Mb, Db);
  if (Ya <> Yb) or (Ma <> Mb) then
    RaiseInvalid('開始と終了は同じ月です', DATES_TERMS_E_NOT_SAME_MONTH);
  Y := Ya;
  M := Ma;
end;

class function TProrate.Prorate(Amount: Int64; const FromDate, ToDate: TUniDate; Basis, Mode: Int64): Int64;
var
  A, B, Y: Int64;
  M, Da, Db, Dm: Integer;
  Days: Int64;
begin
  try
    NeedEnum(Basis, 1);
    NeedEnum(Mode, 3);
    A := DxOrdOf(FromDate);
    B := DxOrdOf(ToDate);
    ProrateArgs(Amount, A, B, Y, M, Da, Db);
    Dm := DxDim(Y, M);
    if (Da = 1) and (Db = Dm) then
    begin
      Result := Amount;
      Exit;
    end;
    Days := B - A + 1;
    if Basis = 0 then
      Result := RoundDiv(Amount * Days, Dm, Integer(Mode))
    else
    begin
      if Days > 30 then
        Days := 30;
      Result := RoundDiv(Amount * Days, 30, Integer(Mode));
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_PRORATE, [Amount, LkDate, LkDate, Basis, Mode]);
      raise;
    end;
  end;
end;

class function TProrate.ProrateBusiness(Amount: Int64; const FromDate, ToDate: TUniDate; const Calendar: UnicodeString;
  Mode: Int64): Int64;
var
  A, B, Y, First, Last, N, Den, Num: Int64;
  M, Da, Db: Integer;
  Cal: TCalDef;
begin
  try
    NeedEnum(Mode, 3);
    A := DxOrdOf(FromDate);
    B := DxOrdOf(ToDate);
    ProrateArgs(Amount, A, B, Y, M, Da, Db);
    Cal := DcParseCalendar(Calendar);
    First := DxToOrd(Y, M, 1);
    Last := DxToOrd(Y, M, DxDim(Y, M));
    Den := 0;
    for N := First to Last do
      if DcIsBd(Cal, N) then
        Inc(Den);
    if Den = 0 then
      RaiseInvalid('その月に営業日がありません', DATES_TERMS_E_NO_BUSINESS_DAY_IN_MONTH);
    Num := 0;
    for N := A to B do
      if DcIsBd(Cal, N) then
        Inc(Num);
    Result := RoundDiv(Amount * Num, Den, Integer(Mode));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_PRORATE_BUSINESS, [Amount, LkDate, LkDate, Calendar, Mode]);
      raise;
    end;
  end;
end;

{ ---- 繰り返しの予定 ---- }

const
  REC_SCAN_LIMIT = 200000;
  REC_BACK = 62;
  REC_BD_BUDGET = 300000;
  WD_NAMES: array[0..6] of UnicodeString = ('mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun');

type
  TRecType = (rtDaily, rtWeekly, rtMonthlyDay, rtMonthlyEnd, rtMonthlyNth, rtMonthlyBd, rtYearly);

  TRecRule = record
    Typ: TRecType;
    Interval: Int64;
    Include: Int64;
    Adjust: Int64;
    ShortClip: Boolean;
    Weekdays: array of Integer;   // weekly: 1〜7 の昇順
    Weekday: Integer;             // monthly_nth
    Day: Int64;
    Nth: Int64;
    Month: Int64;
  end;

function WdIndex(const T: UnicodeString): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to 6 do
    if WD_NAMES[I] = T then
    begin
      Result := I;
      Exit;
    end;
end;

function ParseRule(const Rule: UnicodeString): TRecRule;
var
  Sp: TSpec;
  TypS, Sh, Wd: UnicodeString;
  I, K: Integer;
  Items: TUniStringArray;
  Seen: array[0..6] of Boolean;
  Mx: Int64;
  Allowed: Boolean;
begin
  Sp := ParseSpec(Rule, ['adjust', 'day', 'include', 'interval', 'month', 'nth', 'short', 'type', 'weekday'], []);
  if not SpecHas(Sp, 'type') then
    RaiseInvalidAt('type', '不正な値です', DATES_TERMS_E_BAD_RULE);
  TypS := SpecGet(Sp, 'type');
  if TypS = 'daily' then Result.Typ := rtDaily
  else if TypS = 'weekly' then Result.Typ := rtWeekly
  else if TypS = 'monthly_day' then Result.Typ := rtMonthlyDay
  else if TypS = 'monthly_end' then Result.Typ := rtMonthlyEnd
  else if TypS = 'monthly_nth' then Result.Typ := rtMonthlyNth
  else if TypS = 'monthly_bd' then Result.Typ := rtMonthlyBd
  else if TypS = 'yearly' then Result.Typ := rtYearly
  else
  begin
    RaiseInvalidAt('type', '不正な値です', DATES_TERMS_E_BAD_RULE);
    Result.Typ := rtDaily;
  end;
  // 種類ごとに使える名前
  for I := 0 to High(Sp.Names) do
  begin
    Allowed := (Sp.Names[I] = 'type') or (Sp.Names[I] = 'include') or (Sp.Names[I] = 'adjust') or
      (Sp.Names[I] = 'interval');
    if not Allowed then
      case Result.Typ of
        rtWeekly: Allowed := Sp.Names[I] = 'weekday';
        rtMonthlyDay: Allowed := (Sp.Names[I] = 'day') or (Sp.Names[I] = 'short');
        rtMonthlyNth: Allowed := (Sp.Names[I] = 'nth') or (Sp.Names[I] = 'weekday');
        rtMonthlyBd: Allowed := Sp.Names[I] = 'nth';
        rtYearly: Allowed := (Sp.Names[I] = 'month') or (Sp.Names[I] = 'day') or (Sp.Names[I] = 'short');
      end;
    if not Allowed then
      RaiseInvalidAt(Sp.Names[I], '不正な値です', DATES_TERMS_E_SPEC_KEY_NOT_ALLOWED);
  end;
  case Result.Typ of
    rtDaily: Mx := 3700;
    rtWeekly: Mx := 520;
    rtYearly: Mx := 100;
  else
    Mx := 120;
  end;
  Result.Interval := SpecIntDef(Sp, 'interval', 1, Mx, 1);
  Result.Include := SpecIntDef(Sp, 'include', 0, 1, 0);
  Result.Adjust := SpecIntDef(Sp, 'adjust', 0, 4, 0);
  Result.ShortClip := True;
  Result.Weekday := 0;
  Result.Day := 0;
  Result.Nth := 0;
  Result.Month := 0;
  Result.Weekdays := nil;
  if (Result.Typ = rtMonthlyDay) or (Result.Typ = rtYearly) then
  begin
    if SpecHas(Sp, 'short') then
      Sh := SpecGet(Sp, 'short')
    else
      Sh := 'clip';
    if (Sh <> 'clip') and (Sh <> 'skip') then
      RaiseInvalidAt('short', '不正な値です', DATES_TERMS_E_BAD_RULE);
    Result.ShortClip := Sh = 'clip';
  end;
  if Result.Typ = rtWeekly then
  begin
    if not SpecHas(Sp, 'weekday') then
      RaiseInvalidAt('weekday', '不正な値です', DATES_TERMS_E_BAD_RULE);
    Items := SplitChar(SpecGet(Sp, 'weekday'), ',');
    for I := 0 to 6 do
      Seen[I] := False;
    for I := 0 to High(Items) do
    begin
      K := WdIndex(Items[I]);
      if K < 0 then
        RaiseInvalidAt('weekday', '不正な値です', DATES_TERMS_E_BAD_RULE);
      Seen[K] := True;
    end;
    for I := 0 to 6 do
      if Seen[I] then
      begin
        SetLength(Result.Weekdays, Length(Result.Weekdays) + 1);
        Result.Weekdays[High(Result.Weekdays)] := I + 1;
      end;
  end;
  if Result.Typ = rtMonthlyDay then
    Result.Day := SpecIntIn(Sp, 'day', 1, 31);
  if Result.Typ = rtMonthlyNth then
  begin
    Result.Nth := SpecIntIn(Sp, 'nth', -5, 5);
    if Result.Nth = 0 then
      RaiseInvalidAt('nth', '不正な値です', DATES_TERMS_E_BAD_RULE);
    Wd := SpecGet(Sp, 'weekday');
    K := -1;
    if SpecHas(Sp, 'weekday') then
      K := WdIndex(Wd);
    if K < 0 then
      RaiseInvalidAt('weekday', '不正な値です', DATES_TERMS_E_BAD_RULE);
    Result.Weekday := K + 1;
  end;
  if Result.Typ = rtMonthlyBd then
  begin
    Result.Nth := SpecIntIn(Sp, 'nth', -23, 23);
    if Result.Nth = 0 then
      RaiseInvalidAt('nth', '不正な値です', DATES_TERMS_E_BAD_RULE);
  end;
  if Result.Typ = rtYearly then
  begin
    Result.Month := SpecIntIn(Sp, 'month', 1, 12);
    Result.Day := SpecIntIn(Sp, 'day', 1, 31);
    if Result.Day > DxDim(2000, Integer(Result.Month)) then
      RaiseInvalidAt('day', '不正な値です', DATES_TERMS_E_BAD_RULE);
  end;
end;

type
  { カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める }
  TBudget = class
  private
    FCal: TCalDef;
    FCount: Int64;
  public
    constructor Create(const ACal: TCalDef);
    function Bd(D: Int64): Boolean;
    function Step(D: Int64; Direction: Integer): Int64;
    function Adjust(D, Mode: Int64): Int64;
    { 第 K 営業日（K<0 は後ろから）。無ければ False }
    function NthBd(Y: Int64; M: Integer; K: Int64; out Res: Int64): Boolean;
  end;

constructor TBudget.Create(const ACal: TCalDef);
begin
  inherited Create;
  FCal := ACal;
  FCount := 0;
end;

function TBudget.Bd(D: Int64): Boolean;
begin
  Inc(FCount);
  if FCount > REC_BD_BUDGET then
    RaiseRange('カレンダーを調べる回数が多すぎます', DATES_TERMS_E_SEARCH_TOO_WIDE);
  Result := DcIsBd(FCal, D);
end;

function TBudget.Step(D: Int64; Direction: Integer): Int64;
var
  C: Int64;
  I: Integer;
begin
  C := D;
  for I := 1 to DX_LIST_LIMIT do
  begin
    C := C + Direction;
    if (C < DX_MIN_ORD) or (C > DX_MAX_ORD) then
      RaiseRange('範囲の外です', DATES_E_DATE_OUT_OF_RANGE);
    if Bd(C) then
    begin
      Result := C;
      Exit;
    end;
  end;
  RaiseRange('範囲の外です', DATES_CALENDAR_E_NO_BUSINESS_DAY_IN_LIMIT);
  Result := 0;
end;

function TBudget.Adjust(D, Mode: Int64): Int64;
var
  Y, Y2: Int64;
  M, Dd, M2, D2: Integer;
  F, P: Int64;
begin
  if (Mode = 0) or Bd(D) then
  begin
    Result := D;
    Exit;
  end;
  if Mode = 1 then
  begin
    Result := Step(D, 1);
    Exit;
  end;
  if Mode = 2 then
  begin
    Result := Step(D, -1);
    Exit;
  end;
  DxFromOrd(D, Y, M, Dd);
  if Mode = 3 then
  begin
    F := Step(D, 1);
    DxFromOrd(F, Y2, M2, D2);
    if (Y2 = Y) and (M2 = M) then
      Result := F
    else
      Result := Step(D, -1);
    Exit;
  end;
  P := Step(D, -1);
  DxFromOrd(P, Y2, M2, D2);
  if (Y2 = Y) and (M2 = M) then
    Result := P
  else
    Result := Step(D, 1);
end;

function TBudget.NthBd(Y: Int64; M: Integer; K: Int64; out Res: Int64): Boolean;
var
  First: Int64;
  Cnt, I, C, Want: Integer;
  Dd: Int64;
begin
  Res := 0;
  DcMonthDays(Y, M, First, Cnt);
  C := 0;
  if K < 0 then
    Want := Integer(-K)
  else
    Want := Integer(K);
  for I := 0 to Cnt - 1 do
  begin
    if K < 0 then
      Dd := First + Cnt - 1 - I
    else
      Dd := First + I;
    if Bd(Dd) then
    begin
      Inc(C);
      if C = Want then
      begin
        Res := Dd;
        Result := True;
        Exit;
      end;
    end;
  end;
  Result := False;
end;

type
  { 元の予定（寄せる前）を昇順に出す（Python のジェネレーターに当たる） }
  TCands = class
  private
    FR: TRecRule;
    FBud: TBudget;
    FAnchor, FLo: Int64;
    FK: Int64;
    FStarted: Boolean;
    FScans: Int64;
    FW0, FStep: Int64;
    FWIdx: Integer;
    FBase: Int64;
    FInWeek: Boolean;
    FAy: Int64;
    FAm: Integer;
    FIdx0: Int64;
  public
    constructor Create(const R: TRecRule; Anchor, Lo: Int64; ABud: TBudget);
    function Next(out C: Int64): Boolean;
  end;

constructor TCands.Create(const R: TRecRule; Anchor, Lo: Int64; ABud: TBudget);
var
  Ay: Int64;
  Am, Ad: Integer;
begin
  inherited Create;
  FR := R;
  FBud := ABud;
  FAnchor := Anchor;
  FLo := Lo;
  FStarted := False;
  FScans := 0;
  FInWeek := False;
  FWIdx := 0;
  DxFromOrd(Anchor, Ay, Am, Ad);
  FAy := Ay;
  FAm := Am;
  FIdx0 := Ay * 12 + Am - 1;
end;

function TCands.Next(out C: Int64): Boolean;
var
  Itv, Wd, Y, Ly, Dm, Day, First, Last, Cc, Idx: Int64;
  Lm, Ld, M, Mo, D: Integer;
  Has, Found: Boolean;
  T: Int64;
begin
  Result := False;
  C := 0;
  Itv := FR.Interval;
  case FR.Typ of
    rtDaily:
      begin
        if not FStarted then
        begin
          FStarted := True;
          FK := -FloorDiv(FAnchor - FLo, Itv);
          if FK < 0 then
            FK := 0;
        end;
        T := FAnchor + FK * Itv;
        if T > DX_MAX_ORD then
          Exit;
        C := T;
        Inc(FK);
        Result := True;
      end;
    rtWeekly:
      begin
        if not FStarted then
        begin
          FStarted := True;
          FW0 := FAnchor - (DxIsoWd(FAnchor) - 1);
          FStep := 7 * Itv;
          FK := FloorDiv(FLo - FW0, FStep);
          if FK < 0 then
            FK := 0;
        end;
        while True do
        begin
          if not FInWeek then
          begin
            FBase := FW0 + FK * FStep;
            if FBase > DX_MAX_ORD then
              Exit;
            FWIdx := 0;
            FInWeek := True;
          end;
          while FWIdx < Length(FR.Weekdays) do
          begin
            Wd := FR.Weekdays[FWIdx];
            Inc(FWIdx);
            T := FBase + Wd - 1;
            if (T >= FAnchor) and (T >= FLo) then
            begin
              if T > DX_MAX_ORD then
                Exit;
              C := T;
              Result := True;
              Exit;
            end;
          end;
          Inc(FK);
          FInWeek := False;
        end;
      end;
    rtYearly:
      begin
        if not FStarted then
        begin
          FStarted := True;
          DxFromOrd(FLo, Ly, Lm, Ld);
          FK := FloorDiv(Ly - FAy, Itv);
          if FK < 0 then
            FK := 0;
        end;
        while True do
        begin
          Y := FAy + FK * Itv;
          if Y > 9999 then
            Exit;
          Inc(FScans);
          if FScans > REC_SCAN_LIMIT then
            RaiseRange('探す範囲が広すぎます', DATES_TERMS_E_SEARCH_TOO_WIDE);
          Mo := Integer(FR.Month);
          D := Integer(FR.Day);
          Has := True;
          Cc := 0;
          if D <= DxDim(Y, Mo) then
            Cc := DxToOrd(Y, Mo, D)
          else if FR.ShortClip then
            Cc := DxToOrd(Y, Mo, DxDim(Y, Mo))
          else
            Has := False;
          Inc(FK);
          if Has and (Cc >= FAnchor) and (Cc >= FLo) then
          begin
            C := Cc;
            Result := True;
            Exit;
          end;
        end;
      end;
  else
    begin
      if not FStarted then
      begin
        FStarted := True;
        DxFromOrd(FLo, Ly, Lm, Ld);
        FK := FloorDiv(Ly * 12 + Lm - 1 - FIdx0, Itv);
        if FK < 0 then
          FK := 0;
      end;
      while True do
      begin
        Idx := FIdx0 + FK * Itv;
        Y := Idx div 12;
        M := Integer(Idx mod 12) + 1;
        if Y > 9999 then
          Exit;
        Inc(FScans);
        if FScans > REC_SCAN_LIMIT then
          RaiseRange('探す範囲が広すぎます', DATES_TERMS_E_SEARCH_TOO_WIDE);
        Dm := DxDim(Y, M);
        Has := False;
        Cc := 0;
        case FR.Typ of
          rtMonthlyDay:
            if FR.Day <= Dm then
            begin
              Cc := DxToOrd(Y, M, Integer(FR.Day));
              Has := True;
            end
            else if FR.ShortClip then
            begin
              Cc := DxToOrd(Y, M, Integer(Dm));
              Has := True;
            end;
          rtMonthlyEnd:
            begin
              Cc := DxToOrd(Y, M, Integer(Dm));
              Has := True;
            end;
          rtMonthlyNth:
            begin
              if FR.Nth > 0 then
              begin
                First := DxToOrd(Y, M, 1);
                Day := 1 + FloorMod(FR.Weekday - DxIsoWd(First), 7) + (FR.Nth - 1) * 7;
              end
              else
              begin
                Last := DxToOrd(Y, M, Integer(Dm));
                Day := Dm - FloorMod(DxIsoWd(Last) - FR.Weekday, 7) - (-FR.Nth - 1) * 7;
              end;
              if (Day >= 1) and (Day <= Dm) then
              begin
                Cc := DxToOrd(Y, M, Integer(Day));
                Has := True;
              end;
            end;
        else
          begin
            Found := FBud.NthBd(Y, M, FR.Nth, Cc);
            Has := Found;
          end;
        end;
        Inc(FK);
        if Has and (Cc >= FAnchor) and (Cc >= FLo) then
        begin
          C := Cc;
          Result := True;
          Exit;
        end;
      end;
    end;
  end;
end;

class function TRecur.RecurNext(const Rule: UnicodeString; const Anchor, FromDate: TUniDate; N: Int64;
  const Calendar: UnicodeString): TUniDateArray;
var
  R: TRecRule;
  Bud: TBudget;
  Cands: TCands;
  A, F, Lo, RawLo, C, Adj, Last: Int64;
  Cnt: Integer;
begin
  try
    R := ParseRule(Rule);
    if N < 1 then
      RaiseInvalid('個数は 1 以上です', DATES_TERMS_E_BAD_COUNT);
    if N > LIST_LIMIT then
      RaiseRange('個数は 3700 までです', BIZCORE_E_TOO_MANY_ITEMS);
    Bud := TBudget.Create(DcParseCalendar(Calendar));
    try
      A := DxOrdOf(Anchor);
      F := DxOrdOf(FromDate);
      if R.Include <> 0 then
        Lo := F
      else
        Lo := F + 1;
      if A > Lo then
        Lo := A;
      RawLo := Lo - REC_BACK;
      if A > RawLo then
        RawLo := A;
      Result := nil;
      Cnt := 0;
      Last := 0;
      Cands := TCands.Create(R, A, RawLo, Bud);
      try
        while Cands.Next(C) do
        begin
          Adj := Bud.Adjust(C, R.Adjust);
          if Adj <= Last then
            Continue;
          Last := Adj;
          if Adj >= Lo then
          begin
            SetLength(Result, Cnt + 1);
            Result[Cnt] := DxDateOf(Adj);
            Inc(Cnt);
            if Cnt = N then
              Exit;
          end;
        end;
      finally
        Cands.Free;
      end;
      RaiseRange('予定が 9999-12-31 までに足りません', DATES_E_DATE_OUT_OF_RANGE);
    finally
      Bud.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TERMS_RECUR_NEXT, [Rule, LkDate, LkDate, N, Calendar]);
      raise;
    end;
  end;
end;

end.
