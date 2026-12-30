{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 会社のカレンダーのモジュール（dates_calendar。Python 版 hikarikit.dates_calendar の Object Pascal 版）。
  文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
  祝日を使う定義（holiday=jp・base が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
  全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
  定義の誤りは EHikariKitCalendarError（INVALID。Where に場所 `yearly:2` など。場所の無い誤りは HasWhere = False）。
  営業日でない（休みの理由が無い）ときの戻り値は、ClosedReason が False を返して表す。仕様は 説明書_日付の拡充モジュール.md。 }
unit HikariKit.DatesCalendar;

interface

uses
  SysUtils, SyncObjs, HikariKit.Common, HikariKit.DatesCalc;

type
  { カレンダーの定義の誤り（INVALID）。Where に場所（`weekly` や `yearly:2`）。無ければ HasWhere = False }
  EHikariKitCalendarError = class(ECalcDateError)
  private
    FWhere: UnicodeString;
    FHasWhere: Boolean;
  public
    constructor CreateAt(const AMessage: UnicodeString; AHasWhere: Boolean; const AWhere: UnicodeString;
      const ACode: UnicodeString = '');
    property Where: UnicodeString read FWhere;
    property HasWhere: Boolean read FHasWhere;
    function LookWhere(out AWhere: UnicodeString): Boolean; override;
  end;

  { 会社のカレンダー（関数 id dates.calendar.*）。最後の引数 ACalendar が定義の文字列。 }
  TCompanyCalendar = class
  public
    { Adjust の寄せ方 }
    const ADJUST_NONE = 0;
    const ADJUST_NEXT = 1;
    const ADJUST_PREV = 2;
    const ADJUST_NEXT_OR_PREV = 3;   // 翌営業日（月をまたぐなら前営業日）
    const ADJUST_PREV_OR_NEXT = 4;   // 前営業日（月をまたぐなら翌営業日）

    { 定義を検査して決まった形に並べ直す。誤りは EHikariKitCalendarError }
    class function Normalize(const ACalendar: UnicodeString): UnicodeString;
    class function IsBusinessDay(const ADate: TCalcDate; const ACalendar: UnicodeString): Boolean;
    { 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら False }
    class function ClosedReason(const ADate: TCalcDate; const ACalendar: UnicodeString;
      out Reason: UnicodeString): Boolean;
    class function NextBusinessDay(const ADate: TCalcDate; const ACalendar: UnicodeString): TCalcDate;
    class function PrevBusinessDay(const ADate: TCalcDate; const ACalendar: UnicodeString): TCalcDate;
    { N 営業日後（起点は数えない。N=0 は起点のまま、負なら前） }
    class function AddBusinessDays(const ADate: TCalcDate; N: Int64; const ACalendar: UnicodeString): TCalcDate;
    class function Adjust(const ADate: TCalcDate; Mode: Int64; const ACalendar: UnicodeString): TCalcDate;
    { 両端を含む営業日数。from が後なら負 }
    class function CountBusinessDays(const AFrom, ATo: TCalcDate; const ACalendar: UnicodeString): Int64;
    class function ListBusinessDays(const AFrom, ATo: TCalcDate; const ACalendar: UnicodeString): TCalcDateArray;
    { 休みの日と理由の表 [[YYYY-MM-DD, 理由], ...] }
    class function ListClosedDays(const AFrom, ATo: TCalcDate; const ACalendar: UnicodeString): TCalcTable;
    class function BusinessDaysInMonth(Year, Month: Int64; const ACalendar: UnicodeString): Int64;
    { 月の N 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID }
    class function NthBusinessDay(Year, Month, N: Int64; const ACalendar: UnicodeString): TCalcDate;
    class function LastBusinessDay(Year, Month: Int64; const ACalendar: UnicodeString): TCalcDate;
    { 営業時間だけを数えて Minutes 分後の日時（YYYY-MM-DD HH:MM）。AHours は 09:00-12:00,13:00-18:00 の形 }
    class function AddBusinessMinutes(const ADateTime: UnicodeString; Minutes: Int64; const AHours: UnicodeString;
      const ACalendar: UnicodeString): UnicodeString;
    { 2 つの日時の間の営業時間（分）。from が後なら負 }
    class function BusinessMinutesBetween(const AFromDateTime, AToDateTime: UnicodeString;
      const AHours: UnicodeString; const ACalendar: UnicodeString): Int64;
  end;

  { 祝日の一覧（関数 id dates.holidays.list_year ほか）。1955〜2099 年だけ（外は RANGE）。 }
  THolidayList = class
  public
    { その年の祝日の表 [[YYYY-MM-DD, 名前], ...]（振替休日・国民の休日を含む） }
    class function ListYear(Year: Int64): TCalcTable;
    class function ListRange(const AFrom, ATo: TCalcDate): TCalcTable;
    { その日より後の最初の祝日 [YYYY-MM-DD, 名前]。2099 年を超えるなら RANGE }
    class function NextHoliday(const ADate: TCalcDate): TUniStringArray;
  end;

{ ---- 内部用（dates_terms・kessai・tsuhan・yoyaku など、カレンダーの定義を直接引くユニットが使う） ---- }
type
  TCalRange = record
    A, B: Int64;
  end;
  TCalRanges = array of TCalRange;
  TCalNth = record
    N, W: Integer;
  end;
  TCalNths = array of TCalNth;
  TCalYearly = record
    Am, Ad, Bm, Bd: Integer;
  end;
  TCalYearlies = array of TCalYearly;

  { 読み込んだカレンダーの定義 }
  TCalDef = record
    BaseKind: Integer;       // 0 none・1 std・2 bank・3 gov
    Weekly: Integer;         // ISO の曜日 w をビット (w - 1) で持つ
    Nth: TCalNths;           // 曜日・n の順
    Yearly: TCalYearlies;
    HolJp: Boolean;
    Dates: TCalRanges;
    Work: TCalRanges;
    Text: UnicodeString;     // 決まった形
    UsesHoliday: Boolean;
  end;

  TPeriod = record
    S, E: Integer;
  end;
  TPeriods = array of TPeriod;

{ 定義の文字列を読む（同じ文字列は読み込み済みのものを使い回す）。誤りは EHikariKitCalendarError }
function DcParseCalendar(const Text: UnicodeString): TCalDef;
{ 営業日か（通日 N） }
function DcIsBd(const Cal: TCalDef; N: Int64): Boolean;
{ N の次（Direction=1）か前（-1）の営業日。3,700 日探して無ければ RANGE }
function DcStep(const Cal: TCalDef; N: Int64; Direction: Integer): Int64;
{ 営業時間の定義（09:00-12:00,13:00-18:00）→ 時間帯 }
function DcParseHours(const Text: UnicodeString): TPeriods;
{ HH:MM → 0 時からの分（Allow24 なら 24:00 も可）。誤りは INVALID }
function DcHm(const T: UnicodeString; Allow24: Boolean; const Code: UnicodeString): Integer;
{ YYYY-MM-DD HH:MM → 通日と 0 時からの分 }
procedure DcParseDt(const S: UnicodeString; out N: Int64; out T: Integer);
{ 通日と分 → YYYY-MM-DD HH:MM（分が 1440 以上なら翌日） }
function DcFmtDt(N: Int64; T: Integer): UnicodeString;
{ 月の日（通日の最初と日数）。年・月の範囲を確かめる }
procedure DcMonthDays(Y, M: Int64; out First: Int64; out Count: Integer);

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.DatesCalendar.ErrorCodes, HikariKit.Dates.ErrorCodes, HikariKit.DatesCalc.ErrorCodes;

const
  WS_CHARS = ' ' + #9 + #13 + #10 + '　';
  CAL_WD: array[0..6] of UnicodeString = ('mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun');
  CAL_NAMES: array[0..6] of UnicodeString = ('base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work');
  CAL_BASES: array[0..3] of UnicodeString = ('none', 'std', 'bank', 'gov');
  NTH_HEADS: array[0..9] of UnicodeString = ('1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5');
  CACHE_MAX = 256;

type
  TCacheEntry = record
    Key: UnicodeString;
    Def: TCalDef;
  end;

var
  GCache: array of TCacheEntry;
  GCacheLock: TCriticalSection;

constructor EHikariKitCalendarError.CreateAt(const AMessage: UnicodeString; AHasWhere: Boolean;
  const AWhere: UnicodeString; const ACode: UnicodeString);
begin
  inherited CreateCoded(ukInvalid, ACode, AMessage);
  FHasWhere := AHasWhere;
  FWhere := AWhere;
end;

function EHikariKitCalendarError.LookWhere(out AWhere: UnicodeString): Boolean;
begin
  AWhere := FWhere;
  Result := FHasWhere;
end;

{ 場所つきの INVALID }
procedure InvalidAt(const Where: UnicodeString; const Code: UnicodeString = '');
var
  Msg: UnicodeString;
begin
  Msg := 'カレンダーの定義が不正です';
  if Where <> '' then
    Msg := Msg + '（' + Where + '）';
  raise EHikariKitCalendarError.CreateAt(Msg, True, Where, Code);
end;

{ 場所の無い INVALID }
procedure InvalidNoWhere(const Code: UnicodeString = '');
begin
  raise EHikariKitCalendarError.CreateAt('カレンダーの定義が不正です', False, '', Code);
end;

function IsWs(C: WideChar): Boolean;
begin
  Result := IndexOfChar(WS_CHARS, C) > 0;
end;

{ ".." で区切る（左から重ならずに） }
function SplitDots(const S: UnicodeString): TUniStringArray;
var
  I, Start, N: Integer;
begin
  Result := nil;
  N := 0;
  Start := 1;
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '.') and (I < Length(S)) and (S[I + 1] = '.') then
    begin
      SetLength(Result, N + 1);
      Result[N] := Copy(S, Start, I - Start);
      Inc(N);
      I := I + 2;
      Start := I;
    end
    else
      Inc(I);
  end;
  SetLength(Result, N + 1);
  Result[N] := Copy(S, Start, Length(S) - Start + 1);
end;

function Items(const Value: UnicodeString): TUniStringArray;
begin
  if Value = '' then
    Result := nil
  else
    Result := SplitChar(Value, ',');
end;

function WdIndex(const T: UnicodeString): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to 6 do
    if CAL_WD[I] = T then
    begin
      Result := I;
      Exit;
    end;
end;

function ParseInt(const S: UnicodeString): Integer;
begin
  if Copy(S, 1, 1) = '-' then
    Result := -Integer(DxDigitsToInt(Copy(S, 2, Length(S))))
  else
    Result := Integer(DxDigitsToInt(S));
end;

function ParseMd(const T, Name: UnicodeString; Idx: Integer; out M, D: Integer): Boolean;
begin
  Result := False;
  if (Length(T) <> 5) or (T[3] <> '-') or not DxIsDig(Copy(T, 1, 2)) or not DxIsDig(Copy(T, 4, 2)) then
    InvalidAt(Name + ':' + IntStr(Idx), DATES_CALENDAR_E_BAD_YEARLY_ITEM);
  M := Integer(DxDigitsToInt(Copy(T, 1, 2)));
  D := Integer(DxDigitsToInt(Copy(T, 4, 2)));
  if (M < 1) or (M > 12) or (D < 1) or (D > DxDim(2000, M)) then    // 2/29 は書いてよい（うるう年だけ休み）
    InvalidAt(Name + ':' + IntStr(Idx), DATES_CALENDAR_E_BAD_YEARLY_ITEM);
  Result := True;
end;

function ParseDateItem(const T, Name: UnicodeString; Idx: Integer): TCalRange;
var
  Parts: TUniStringArray;
  A, B: Int64;
begin
  Parts := SplitDots(T);
  if Length(Parts) > 2 then
    InvalidAt(Name + ':' + IntStr(Idx), DATES_CALENDAR_E_BAD_DATE_ITEM);
  A := 0;
  B := 0;
  try
    A := DxParseIso(Parts[0]);
    if Length(Parts) = 1 then
      B := A
    else
      B := DxParseIso(Parts[1]);
  except
    on E: ECalcDateError do
      InvalidAt(Name + ':' + IntStr(Idx), DATES_CALENDAR_E_BAD_DATE_ITEM);
  end;
  if A > B then
    InvalidAt(Name + ':' + IntStr(Idx), DATES_CALENDAR_E_BAD_DATE_ITEM);
  Result.A := A;
  Result.B := B;
end;

function RangeLess(const X, Y: TCalRange): Boolean;
begin
  Result := (X.A < Y.A) or ((X.A = Y.A) and (X.B < Y.B));
end;

{ 重複を除いて昇順に足す }
procedure AddRange(var L: TCalRanges; const R: TCalRange);
var
  I, J: Integer;
begin
  for I := 0 to High(L) do
    if (L[I].A = R.A) and (L[I].B = R.B) then
      Exit;
  SetLength(L, Length(L) + 1);
  J := High(L);
  while (J > 0) and RangeLess(R, L[J - 1]) do
  begin
    L[J] := L[J - 1];
    Dec(J);
  end;
  L[J] := R;
end;

function YearlyKeyA(const Y: TCalYearly): Integer;
begin
  Result := Y.Am * 100 + Y.Ad;
end;

function YearlyKeyB(const Y: TCalYearly): Integer;
begin
  Result := Y.Bm * 100 + Y.Bd;
end;

procedure AddYearly(var L: TCalYearlies; const R: TCalYearly);
var
  I, J: Integer;
  Less: Boolean;
begin
  for I := 0 to High(L) do
    if (YearlyKeyA(L[I]) = YearlyKeyA(R)) and (YearlyKeyB(L[I]) = YearlyKeyB(R)) then
      Exit;
  SetLength(L, Length(L) + 1);
  J := High(L);
  while J > 0 do
  begin
    Less := (YearlyKeyA(R) < YearlyKeyA(L[J - 1])) or
      ((YearlyKeyA(R) = YearlyKeyA(L[J - 1])) and (YearlyKeyB(R) < YearlyKeyB(L[J - 1])));
    if not Less then
      Break;
    L[J] := L[J - 1];
    Dec(J);
  end;
  L[J] := R;
end;

procedure AddNth(var L: TCalNths; const R: TCalNth);
var
  I, J: Integer;
  Less: Boolean;
begin
  for I := 0 to High(L) do
    if (L[I].N = R.N) and (L[I].W = R.W) then
      Exit;
  SetLength(L, Length(L) + 1);
  J := High(L);
  while J > 0 do
  begin
    Less := (R.W < L[J - 1].W) or ((R.W = L[J - 1].W) and (R.N < L[J - 1].N));
    if not Less then
      Break;
    L[J] := L[J - 1];
    Dec(J);
  end;
  L[J] := R;
end;

function FmtMd(M, D: Integer): UnicodeString;
begin
  Result := PadInt(M, 2) + '-' + PadInt(D, 2);
end;

function FmtRanges(const L: TCalRanges): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(L) do
  begin
    if I > 0 then
      Result := Result + ',';
    if L[I].A = L[I].B then
      Result := Result + DxFmtDate(L[I].A)
    else
      Result := Result + DxFmtDate(L[I].A) + '..' + DxFmtDate(L[I].B);
  end;
end;

{ カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
  値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。 }
function ParseCalendarUncached(const Text: UnicodeString): TCalDef;
var
  S, Seg, Name, Value, Head, W, Part: UnicodeString;
  Segs, Its, Parts: TUniStringArray;
  I, K, P, M1, D1, M2, D2, T: Integer;
  Seen: array[0..6] of Boolean;
  Eq: Boolean;
  Nm: Integer;
  Yr: TCalYearly;
  Nt: TCalNth;
  Wi, J: Integer;
  OkHead: Boolean;
  R: TCalRange;
  HasBase, HasHoliday: Boolean;
  First: Boolean;
begin
  Result.BaseKind := 0;
  Result.Weekly := 0;
  Result.Nth := nil;
  Result.Yearly := nil;
  Result.HolJp := False;
  Result.Dates := nil;
  Result.Work := nil;
  Result.Text := '';
  Result.UsesHoliday := False;
  S := '';
  for I := 1 to Length(Text) do
    if not IsWs(Text[I]) then
      S := S + Text[I];
  for I := 0 to 6 do
    Seen[I] := False;
  Segs := SplitChar(S, ';');
  for K := 0 to High(Segs) do
  begin
    Seg := Segs[K];
    if Seg = '' then
      Continue;
    P := IndexOfChar(Seg, '=');
    Eq := P > 0;
    if Eq then
    begin
      Name := Copy(Seg, 1, P - 1);
      Value := Copy(Seg, P + 1, Length(Seg));
    end
    else
    begin
      Name := Seg;
      Value := '';
    end;
    Nm := -1;
    for I := 0 to 6 do
      if CAL_NAMES[I] = Name then
        Nm := I;
    if Nm < 0 then
      InvalidAt(Name, DATES_CALENDAR_E_UNKNOWN_OR_DUPLICATE_NAME);
    if Seen[Nm] then
      InvalidAt(Name, DATES_CALENDAR_E_UNKNOWN_OR_DUPLICATE_NAME);
    Seen[Nm] := True;
    if not Eq then
      InvalidAt(Name, DATES_CALENDAR_E_MISSING_EQUALS);
    case Nm of
      0:  // base
        begin
          T := -1;
          for I := 0 to 3 do
            if CAL_BASES[I] = Value then
              T := I;
          if T < 0 then
            InvalidAt(Name, DATES_CALENDAR_E_BAD_BASE_OR_HOLIDAY);
          Result.BaseKind := T;
        end;
      4:  // holiday
        begin
          if (Value <> 'jp') and (Value <> 'none') then
            InvalidAt(Name, DATES_CALENDAR_E_BAD_BASE_OR_HOLIDAY);
          Result.HolJp := Value = 'jp';
        end;
      1:  // weekly
        begin
          Its := Items(Value);
          for I := 0 to High(Its) do
          begin
            Wi := WdIndex(Its[I]);
            if Wi < 0 then
              InvalidAt('weekly:' + IntStr(I + 1), DATES_CALENDAR_E_BAD_WEEKLY_OR_NTH);
            Result.Weekly := Result.Weekly or (1 shl Wi);
          end;
        end;
      2:  // nth
        begin
          Its := Items(Value);
          for I := 0 to High(Its) do
          begin
            Part := Its[I];
            if Length(Part) >= 3 then
            begin
              W := Copy(Part, Length(Part) - 2, 3);
              Head := Copy(Part, 1, Length(Part) - 3);
            end
            else
            begin
              W := Part;
              Head := '';
            end;
            Wi := WdIndex(W);
            OkHead := False;
            for J := 0 to 9 do
              if NTH_HEADS[J] = Head then
                OkHead := True;
            if (Wi < 0) or not OkHead then
              InvalidAt('nth:' + IntStr(I + 1), DATES_CALENDAR_E_BAD_WEEKLY_OR_NTH);
            Nt.N := ParseInt(Head);
            Nt.W := Wi + 1;
            AddNth(Result.Nth, Nt);
          end;
        end;
      3:  // yearly
        begin
          Its := Items(Value);
          for I := 0 to High(Its) do
          begin
            Parts := SplitDots(Its[I]);
            if Length(Parts) > 2 then
              InvalidAt('yearly:' + IntStr(I + 1), DATES_CALENDAR_E_BAD_YEARLY_ITEM);
            ParseMd(Parts[0], 'yearly', I + 1, M1, D1);
            if Length(Parts) = 1 then
            begin
              M2 := M1;
              D2 := D1;
            end
            else
              ParseMd(Parts[1], 'yearly', I + 1, M2, D2);
            Yr.Am := M1;
            Yr.Ad := D1;
            Yr.Bm := M2;
            Yr.Bd := D2;
            AddYearly(Result.Yearly, Yr);
          end;
        end;
    else  // dates / work
      begin
        Its := Items(Value);
        for I := 0 to High(Its) do
        begin
          R := ParseDateItem(Its[I], Name, I + 1);
          if Nm = 5 then
            AddRange(Result.Dates, R)
          else
            AddRange(Result.Work, R);
        end;
      end;
    end;
  end;
  Result.UsesHoliday := (Result.BaseKind <> 0) or Result.HolJp;
  // 決まった形
  HasBase := Seen[0];
  HasHoliday := Seen[4];
  Result.Text := '';
  First := True;
  if HasBase then
  begin
    Result.Text := 'base=' + CAL_BASES[Result.BaseKind];
    First := False;
  end;
  if Result.Weekly <> 0 then
  begin
    if not First then
      Result.Text := Result.Text + ';';
    Result.Text := Result.Text + 'weekly=';
    P := 0;
    for I := 1 to 7 do
      if (Result.Weekly and (1 shl (I - 1))) <> 0 then
      begin
        if P > 0 then
          Result.Text := Result.Text + ',';
        Result.Text := Result.Text + CAL_WD[I - 1];
        Inc(P);
      end;
    First := False;
  end;
  if Length(Result.Nth) > 0 then
  begin
    if not First then
      Result.Text := Result.Text + ';';
    Result.Text := Result.Text + 'nth=';
    for I := 0 to High(Result.Nth) do
    begin
      if I > 0 then
        Result.Text := Result.Text + ',';
      Result.Text := Result.Text + IntStr(Result.Nth[I].N) + CAL_WD[Result.Nth[I].W - 1];
    end;
    First := False;
  end;
  if Length(Result.Yearly) > 0 then
  begin
    if not First then
      Result.Text := Result.Text + ';';
    Result.Text := Result.Text + 'yearly=';
    for I := 0 to High(Result.Yearly) do
    begin
      if I > 0 then
        Result.Text := Result.Text + ',';
      Yr := Result.Yearly[I];
      if (YearlyKeyA(Yr) = YearlyKeyB(Yr)) then
        Result.Text := Result.Text + FmtMd(Yr.Am, Yr.Ad)
      else
        Result.Text := Result.Text + FmtMd(Yr.Am, Yr.Ad) + '..' + FmtMd(Yr.Bm, Yr.Bd);
    end;
    First := False;
  end;
  if HasHoliday then
  begin
    if not First then
      Result.Text := Result.Text + ';';
    if Result.HolJp then
      Result.Text := Result.Text + 'holiday=jp'
    else
      Result.Text := Result.Text + 'holiday=none';
    First := False;
  end;
  if Length(Result.Dates) > 0 then
  begin
    if not First then
      Result.Text := Result.Text + ';';
    Result.Text := Result.Text + 'dates=' + FmtRanges(Result.Dates);
    First := False;
  end;
  if Length(Result.Work) > 0 then
  begin
    if not First then
      Result.Text := Result.Text + ';';
    Result.Text := Result.Text + 'work=' + FmtRanges(Result.Work);
  end;
end;

{ 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき） }
function ParseCalendar(const Text: UnicodeString): TCalDef;
var
  I: Integer;
  Found: Boolean;
begin
  Found := False;
  GCacheLock.Enter;
  try
    for I := 0 to High(GCache) do
      if GCache[I].Key = Text then
      begin
        Result := GCache[I].Def;
        Found := True;
        Break;
      end;
  finally
    GCacheLock.Leave;
  end;
  if Found then
    Exit;
  Result := ParseCalendarUncached(Text);
  GCacheLock.Enter;
  try
    if Length(GCache) >= CACHE_MAX then
      SetLength(GCache, 0);
    SetLength(GCache, Length(GCache) + 1);
    GCache[High(GCache)].Key := Text;
    GCache[High(GCache)].Def := Result;
  finally
    GCacheLock.Leave;
  end;
end;

function InRanges(N: Int64; const Rs: TCalRanges): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(Rs) do
    if (Rs[I].A <= N) and (N <= Rs[I].B) then
    begin
      Result := True;
      Exit;
    end;
end;

{ 休みなら True（理由を Reason に）。営業日なら False }
function ClosedReasonOf(const Cal: TCalDef; N: Int64; out Reason: UnicodeString): Boolean;
var
  Y: Int64;
  M, D, W, K, Back, I, Md: Integer;
  H: UnicodeString;
  Inside: Boolean;
begin
  Reason := '';
  Result := False;
  if InRanges(N, Cal.Work) then
    Exit;                            // 決め: work に当たれば祝日の範囲も見ずに営業日
  DxFromOrd(N, Y, M, D);
  if Cal.UsesHoliday and ((Y < DX_HOL_MIN) or (Y > DX_HOL_MAX)) then
    DxRaiseRange('日付が範囲外です', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
  W := DxIsoWd(N);
  if Cal.BaseKind <> 0 then
  begin
    if W = 6 then
    begin
      Reason := '土曜';
      Result := True;
      Exit;
    end;
    if W = 7 then
    begin
      Reason := '日曜';
      Result := True;
      Exit;
    end;
  end;
  if Cal.UsesHoliday then
    if DxHolidayName(N, H) then
    begin
      Reason := H;
      Result := True;
      Exit;
    end;
  if (Cal.BaseKind = 2) and (((M = 12) and (D = 31)) or ((M = 1) and (D <= 3))) then
  begin
    Reason := '年末年始';
    Result := True;
    Exit;
  end;
  if (Cal.BaseKind = 3) and (((M = 12) and (D >= 29)) or ((M = 1) and (D <= 3))) then
  begin
    Reason := '年末年始';
    Result := True;
    Exit;
  end;
  if (Cal.Weekly and (1 shl (W - 1))) <> 0 then
  begin
    Reason := '毎週';
    Result := True;
    Exit;
  end;
  if Length(Cal.Nth) > 0 then
  begin
    K := (D - 1) div 7 + 1;
    Back := (DxDim(Y, M) - D) div 7 + 1;
    for I := 0 to High(Cal.Nth) do
      if (Cal.Nth[I].W = W) and ((K = Cal.Nth[I].N) or (Back = -Cal.Nth[I].N)) then
      begin
        if Cal.Nth[I].N > 0 then
          Reason := '第' + IntStr(Cal.Nth[I].N) + DxWdKanji(W - 1) + '曜'
        else if Cal.Nth[I].N = -1 then
          Reason := '最終' + DxWdKanji(W - 1) + '曜'
        else
          Reason := '後ろから第' + IntStr(-Cal.Nth[I].N) + DxWdKanji(W - 1) + '曜';
        Result := True;
        Exit;
      end;
  end;
  Md := M * 100 + D;
  for I := 0 to High(Cal.Yearly) do
  begin
    if YearlyKeyA(Cal.Yearly[I]) <= YearlyKeyB(Cal.Yearly[I]) then
      Inside := (YearlyKeyA(Cal.Yearly[I]) <= Md) and (Md <= YearlyKeyB(Cal.Yearly[I]))
    else
      Inside := (Md >= YearlyKeyA(Cal.Yearly[I])) or (Md <= YearlyKeyB(Cal.Yearly[I]));
    if Inside then
    begin
      Reason := '毎年';
      Result := True;
      Exit;
    end;
  end;
  if InRanges(N, Cal.Dates) then
  begin
    Reason := '指定日';
    Result := True;
    Exit;
  end;
end;

function IsBd(const Cal: TCalDef; N: Int64): Boolean;
var
  R: UnicodeString;
begin
  Result := not ClosedReasonOf(Cal, N, R);
end;

{ N の次（Direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE }
function Step(const Cal: TCalDef; N: Int64; Direction: Integer): Int64;
var
  C: Int64;
  I: Integer;
begin
  C := N;
  for I := 1 to DX_LIST_LIMIT do
  begin
    C := C + Direction;
    if (C < DX_MIN_ORD) or (C > DX_MAX_ORD) then
      DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
    if IsBd(Cal, C) then
    begin
      Result := C;
      Exit;
    end;
  end;
  DxRaiseRange('日付が範囲外です', DATES_CALENDAR_E_NO_BUSINESS_DAY_IN_LIMIT);
  Result := 0;
end;

function AdjustOrd(N, Mode: Int64; const Text: UnicodeString): Int64;
var
  Cal: TCalDef;
  F, P, Y1, Y2: Int64;
  M1, M2, D1: Integer;
begin
  if (Mode < 0) or (Mode > 4) then
    InvalidNoWhere(COM_E_BAD_ENUM);                  // 列挙の番号の誤りは、定義の誤りより先
  Cal := ParseCalendar(Text);
  if (Mode = 0) or IsBd(Cal, N) then
  begin
    Result := N;
    Exit;
  end;
  if Mode = 1 then
  begin
    Result := Step(Cal, N, 1);
    Exit;
  end;
  if Mode = 2 then
  begin
    Result := Step(Cal, N, -1);
    Exit;
  end;
  DxFromOrd(N, Y1, M1, D1);
  if Mode = 3 then
  begin
    F := Step(Cal, N, 1);
    DxFromOrd(F, Y2, M2, D1);
    if (Y2 = Y1) and (M2 = M1) then
      Result := F
    else
      Result := Step(Cal, N, -1);
    Exit;
  end;
  P := Step(Cal, N, -1);
  DxFromOrd(P, Y2, M2, D1);
  if (Y2 = Y1) and (M2 = M1) then
    Result := P
  else
    Result := Step(Cal, N, 1);
end;

procedure NeedMonthDays(Y, M: Int64);
begin
  DxNeedMonth(M);
  DxNeedYear(Y);
end;

function NthBd(const Cal: TCalDef; Y, M, K: Int64): Int64;
var
  Dm, I, C: Integer;
  First: Int64;
  Want: Int64;
begin
  if K = 0 then
    InvalidNoWhere(DATES_E_BAD_NTH_OR_MONTH);
  NeedMonthDays(Y, M);
  First := DxToOrd(Y, Integer(M), 1);
  Dm := DxDim(Y, Integer(M));
  C := 0;
  if K < 0 then
    Want := -K
  else
    Want := K;
  if K > 0 then
  begin
    for I := 0 to Dm - 1 do
      if IsBd(Cal, First + I) then
      begin
        Inc(C);
        if C = Want then
        begin
          Result := First + I;
          Exit;
        end;
      end;
  end
  else
  begin
    for I := Dm - 1 downto 0 do
      if IsBd(Cal, First + I) then
      begin
        Inc(C);
        if C = Want then
        begin
          Result := First + I;
          Exit;
        end;
      end;
  end;
  Result := 0;
  InvalidNoWhere(DATES_E_NOT_ENOUGH_BUSINESS_DAYS);
end;

{ ---- 営業時間 ---- }

function Hm(const T: UnicodeString; Allow24: Boolean; const Code: UnicodeString): Integer;
var
  H, Mi: Integer;
begin
  if (Length(T) <> 5) or (T[3] <> ':') or not DxIsDig(Copy(T, 1, 2)) or not DxIsDig(Copy(T, 4, 2)) then
    InvalidNoWhere(Code);
  H := Integer(DxDigitsToInt(Copy(T, 1, 2)));
  Mi := Integer(DxDigitsToInt(Copy(T, 4, 2)));
  if (Mi > 59) or (H > 24) or ((H = 24) and ((Mi <> 0) or not Allow24)) then
    InvalidNoWhere(Code);
  Result := H * 60 + Mi;
end;

{ 営業時間の定義 `09:00-12:00,13:00-18:00` → 時間帯の並び。誤りは INVALID（場所なし）。
  決め: 空白は許さない（空白があれば INVALID）。時間帯が接している（09:00-12:00,12:00-13:00）のは可。 }
function ParseHours(const Text: UnicodeString): TPeriods;
var
  Parts: TUniStringArray;
  I, A, B: Integer;
begin
  if Text = '' then
    InvalidNoWhere(DATES_CALENDAR_E_BAD_HOURS);
  Result := nil;
  Parts := SplitChar(Text, ',');
  for I := 0 to High(Parts) do
  begin
    if (Length(Parts[I]) <> 11) or (Parts[I][6] <> '-') then
      InvalidNoWhere(DATES_CALENDAR_E_BAD_HOURS);
    A := Hm(Copy(Parts[I], 1, 5), False, DATES_CALENDAR_E_BAD_HOURS);
    B := Hm(Copy(Parts[I], 7, 5), True, DATES_CALENDAR_E_BAD_HOURS);
    if (A >= B) or ((I > 0) and (A < Result[I - 1].E)) then
      InvalidNoWhere(DATES_CALENDAR_E_BAD_HOURS);
    SetLength(Result, I + 1);
    Result[I].S := A;
    Result[I].E := B;
  end;
end;

{ YYYY-MM-DD HH:MM → 通日・0 時からの分。形の誤りは INVALID }
procedure ParseDt(const S: UnicodeString; out N: Int64; out T: Integer);
var
  Cps: TUniCodePoints;
begin
  Cps := ToCodePoints(S);   // 長さはコードポイントで数える（手本と同じ）
  if (Length(Cps) <> 16) or (Cps[10] <> 32) then
    InvalidNoWhere(DATES_CALENDAR_E_BAD_DATETIME);
  N := DxParseIso(FromCodePoints(Cps, 0, 10));
  T := Hm(FromCodePoints(Cps, 11, 16), False, DATES_CALENDAR_E_BAD_DATETIME);
end;

function FmtDt(N: Int64; T: Integer): UnicodeString;
begin
  if T >= 1440 then
  begin
    N := N + 1;
    T := T - 1440;
    DxChk(N);
  end;
  Result := DxFmtDate(N) + ' ' + PadInt(T div 60, 2) + ':' + PadInt(T mod 60, 2);
end;

{ ---- TCompanyCalendar ---- }

function DcParseCalendar(const Text: UnicodeString): TCalDef;
begin
  Result := ParseCalendar(Text);
end;

function DcIsBd(const Cal: TCalDef; N: Int64): Boolean;
begin
  Result := IsBd(Cal, N);
end;

function DcStep(const Cal: TCalDef; N: Int64; Direction: Integer): Int64;
begin
  Result := Step(Cal, N, Direction);
end;

function DcParseHours(const Text: UnicodeString): TPeriods;
begin
  Result := ParseHours(Text);
end;

function DcHm(const T: UnicodeString; Allow24: Boolean; const Code: UnicodeString): Integer;
begin
  Result := Hm(T, Allow24, Code);
end;

procedure DcParseDt(const S: UnicodeString; out N: Int64; out T: Integer);
begin
  ParseDt(S, N, T);
end;

function DcFmtDt(N: Int64; T: Integer): UnicodeString;
begin
  Result := FmtDt(N, T);
end;

procedure DcMonthDays(Y, M: Int64; out First: Int64; out Count: Integer);
begin
  NeedMonthDays(Y, M);
  First := DxToOrd(Y, Integer(M), 1);
  Count := DxDim(Y, Integer(M));
end;

class function TCompanyCalendar.Normalize(const ACalendar: UnicodeString): UnicodeString;
begin
  try
    Result := ParseCalendar(ACalendar).Text;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_NORMALIZE, [ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.IsBusinessDay(const ADate: TCalcDate; const ACalendar: UnicodeString): Boolean;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := IsBd(ParseCalendar(ACalendar), N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_IS_BUSINESS_DAY, [LkDate, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.ClosedReason(const ADate: TCalcDate; const ACalendar: UnicodeString;
  out Reason: UnicodeString): Boolean;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := ClosedReasonOf(ParseCalendar(ACalendar), N, Reason);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_CLOSED_REASON, [LkDate, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.NextBusinessDay(const ADate: TCalcDate; const ACalendar: UnicodeString): TCalcDate;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := DxDateOf(Step(ParseCalendar(ACalendar), N, 1));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_NEXT_BUSINESS_DAY, [LkDate, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.PrevBusinessDay(const ADate: TCalcDate; const ACalendar: UnicodeString): TCalcDate;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := DxDateOf(Step(ParseCalendar(ACalendar), N, -1));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_PREV_BUSINESS_DAY, [LkDate, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.AddBusinessDays(const ADate: TCalcDate; N: Int64;
  const ACalendar: UnicodeString): TCalcDate;
var
  O, I, Cnt: Int64;
  Cal: TCalDef;
  S: Integer;
begin
  try
    O := DxOrdOf(ADate);
    Cal := ParseCalendar(ACalendar);
    if N >= 0 then
    begin
      S := 1;
      Cnt := N;
    end
    else
    begin
      S := -1;
      Cnt := -N;
    end;
    I := 0;
    while I < Cnt do
    begin
      O := Step(Cal, O, S);
      Inc(I);
    end;
    Result := DxDateOf(O);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_ADD_BUSINESS_DAYS, [LkDate, N, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.Adjust(const ADate: TCalcDate; Mode: Int64; const ACalendar: UnicodeString): TCalcDate;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := DxDateOf(AdjustOrd(N, Mode, ACalendar));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_ADJUST, [LkDate, Mode, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.CountBusinessDays(const AFrom, ATo: TCalcDate;
  const ACalendar: UnicodeString): Int64;
var
  A, B, N, C: Int64;
  Sign: Integer;
  Cal: TCalDef;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Cal := ParseCalendar(ACalendar);
    Sign := 1;
    if A > B then
    begin
      N := A;
      A := B;
      B := N;
      Sign := -1;
    end;
    C := 0;
    N := A;
    while N <= B do
    begin
      if IsBd(Cal, N) then
        Inc(C);
      Inc(N);
    end;
    Result := C * Sign;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_COUNT_BUSINESS_DAYS, [LkDate, LkDate, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.ListBusinessDays(const AFrom, ATo: TCalcDate;
  const ACalendar: UnicodeString): TCalcDateArray;
var
  A, B, N: Int64;
  Cal: TCalDef;
  Cnt: Integer;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Cal := ParseCalendar(ACalendar);
    Result := nil;
    Cnt := 0;
    N := A;
    while N <= B do
    begin
      if IsBd(Cal, N) then
      begin
        if Cnt >= Length(Result) then
          SetLength(Result, Cnt * 2 + 16);
        Result[Cnt] := DxDateOf(N);
        Inc(Cnt);
        if Cnt > DX_LIST_LIMIT then
          DxRaiseRange('日付が範囲外です', DATES_CALC_E_LIST_TOO_LONG);
      end;
      Inc(N);
    end;
    SetLength(Result, Cnt);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_LIST_BUSINESS_DAYS, [LkDate, LkDate, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.ListClosedDays(const AFrom, ATo: TCalcDate;
  const ACalendar: UnicodeString): TCalcTable;
var
  A, B, N: Int64;
  Cal: TCalDef;
  Cnt: Integer;
  R: UnicodeString;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Cal := ParseCalendar(ACalendar);
    Result := nil;
    Cnt := 0;
    N := A;
    while N <= B do
    begin
      if ClosedReasonOf(Cal, N, R) then
      begin
        if Cnt >= Length(Result) then
          SetLength(Result, Cnt * 2 + 16);
        SetLength(Result[Cnt], 2);
        Result[Cnt][0] := DxFmtDate(N);
        Result[Cnt][1] := R;
        Inc(Cnt);
        if Cnt > DX_LIST_LIMIT then
          DxRaiseRange('日付が範囲外です', DATES_CALC_E_LIST_TOO_LONG);
      end;
      Inc(N);
    end;
    SetLength(Result, Cnt);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_LIST_CLOSED_DAYS, [LkDate, LkDate, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.BusinessDaysInMonth(Year, Month: Int64; const ACalendar: UnicodeString): Int64;
var
  Cal: TCalDef;
  First: Int64;
  I, Dm: Integer;
begin
  try
    Cal := ParseCalendar(ACalendar);
    NeedMonthDays(Year, Month);
    First := DxToOrd(Year, Integer(Month), 1);
    Dm := DxDim(Year, Integer(Month));
    Result := 0;
    for I := 0 to Dm - 1 do
      if IsBd(Cal, First + I) then
        Inc(Result);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, [Year, Month, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.NthBusinessDay(Year, Month, N: Int64; const ACalendar: UnicodeString): TCalcDate;
begin
  try
    Result := DxDateOf(NthBd(ParseCalendar(ACalendar), Year, Month, N));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_NTH_BUSINESS_DAY, [Year, Month, N, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.LastBusinessDay(Year, Month: Int64; const ACalendar: UnicodeString): TCalcDate;
begin
  try
    Result := DxDateOf(NthBd(ParseCalendar(ACalendar), Year, Month, -1));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_LAST_BUSINESS_DAY, [Year, Month, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.AddBusinessMinutes(const ADateTime: UnicodeString; Minutes: Int64;
  const AHours: UnicodeString; const ACalendar: UnicodeString): UnicodeString;
var
  Day, Remaining: Int64;
  T, I, Start: Integer;
  Periods: TPeriods;
  Cal: TCalDef;
begin
  try
    ParseDt(ADateTime, Day, T);
    if Minutes < 0 then
      InvalidNoWhere(DATES_CALENDAR_E_NEGATIVE_MINUTES);
    Periods := ParseHours(AHours);
    Cal := ParseCalendar(ACalendar);
    if not IsBd(Cal, Day) then
    begin
      Day := Step(Cal, Day, 1);
      T := 0;
    end;
    Remaining := Minutes;
    while True do
    begin
      for I := 0 to High(Periods) do
      begin
        if Periods[I].E <= T then
          Continue;                    // もう終わった時間帯
        if Periods[I].S > T then
          Start := Periods[I].S
        else
          Start := T;
        if Remaining <= Periods[I].E - Start then
        begin
          Result := FmtDt(Day, Start + Integer(Remaining));
          Exit;
        end;
        Remaining := Remaining - (Periods[I].E - Start);
      end;
      Day := Step(Cal, Day, 1);
      T := 0;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_ADD_BUSINESS_MINUTES, [ADateTime, Minutes, AHours, ACalendar]);
      raise;
    end;
  end;
end;

class function TCompanyCalendar.BusinessMinutesBetween(const AFromDateTime, AToDateTime: UnicodeString;
  const AHours: UnicodeString; const ACalendar: UnicodeString): Int64;
var
  An, Bn, N, Tmp, Total: Int64;
  At, Bt, TmpT, Lo, Hi, I, V: Integer;
  Periods: TPeriods;
  Cal: TCalDef;
  Sign: Integer;
begin
  try
    ParseDt(AFromDateTime, An, At);
    ParseDt(AToDateTime, Bn, Bt);
    Periods := ParseHours(AHours);
    Cal := ParseCalendar(ACalendar);
    Sign := 1;
    if (An > Bn) or ((An = Bn) and (At > Bt)) then
    begin
      Tmp := An;
      An := Bn;
      Bn := Tmp;
      TmpT := At;
      At := Bt;
      Bt := TmpT;
      Sign := -1;
    end;
    Total := 0;
    N := An;
    while N <= Bn do
    begin
      if IsBd(Cal, N) then
      begin
        if N = An then
          Lo := At
        else
          Lo := 0;
        if N = Bn then
          Hi := Bt
        else
          Hi := 1440;
        for I := 0 to High(Periods) do
        begin
          if Periods[I].E < Hi then
            V := Periods[I].E
          else
            V := Hi;
          if Periods[I].S > Lo then
            V := V - Periods[I].S
          else
            V := V - Lo;
          if V > 0 then
            Total := Total + V;
        end;
      end;
      Inc(N);
    end;
    Result := Total * Sign;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, [AFromDateTime, AToDateTime, AHours, ACalendar]);
      raise;
    end;
  end;
end;

{ ---- THolidayList ---- }

function HolRows(A, B: Int64): TCalcTable;
var
  N: Int64;
  Cnt: Integer;
  H: UnicodeString;
begin
  Result := nil;
  Cnt := 0;
  N := A;
  while N <= B do
  begin
    if DxHolidayName(N, H) then
    begin
      if Cnt >= Length(Result) then
        SetLength(Result, Cnt * 2 + 16);
      SetLength(Result[Cnt], 2);
      Result[Cnt][0] := DxFmtDate(N);
      Result[Cnt][1] := H;
      Inc(Cnt);
      if Cnt > DX_LIST_LIMIT then
        DxRaiseRange('日付が範囲外です', DATES_CALC_E_LIST_TOO_LONG);
    end;
    Inc(N);
  end;
  SetLength(Result, Cnt);
end;

class function THolidayList.ListYear(Year: Int64): TCalcTable;
begin
  try
    if (Year < DX_HOL_MIN) or (Year > DX_HOL_MAX) then
      DxRaiseRange('日付が範囲外です', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    Result := HolRows(DxToOrd(Year, 1, 1), DxToOrd(Year, 12, 31));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_HOLIDAYS_LIST_YEAR, [Year]);
      raise;
    end;
  end;
end;

class function THolidayList.ListRange(const AFrom, ATo: TCalcDate): TCalcTable;
var
  A, B: Int64;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    if (DxYearOf(A) < DX_HOL_MIN) or (DxYearOf(A) > DX_HOL_MAX) then
      DxRaiseRange('日付が範囲外です', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    if (DxYearOf(B) < DX_HOL_MIN) or (DxYearOf(B) > DX_HOL_MAX) then
      DxRaiseRange('日付が範囲外です', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    Result := HolRows(A, B);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_HOLIDAYS_LIST_RANGE, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function THolidayList.NextHoliday(const ADate: TCalcDate): TUniStringArray;
var
  N, C, Last: Int64;
  H: UnicodeString;
  Y: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Y := DxYearOf(N);
    if (Y < DX_HOL_MIN) or (Y > DX_HOL_MAX) then
      DxRaiseRange('日付が範囲外です', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    Last := DxToOrd(DX_HOL_MAX, 12, 31);
    C := N + 1;
    while C <= Last do
    begin
      if DxHolidayName(C, H) then
      begin
        Result := nil;
        SetLength(Result, 2);
        Result[0] := DxFmtDate(C);
        Result[1] := H;
        Exit;
      end;
      Inc(C);
    end;
    Result := nil;
    DxRaiseRange('日付が範囲外です', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_HOLIDAYS_NEXT_HOLIDAY, [LkDate]);
      raise;
    end;
  end;
end;

initialization
  GCacheLock := TCriticalSection.Create;

finalization
  GCacheLock.Free;

end.
