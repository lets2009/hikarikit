{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 日付の計算モジュール（dates_calc。Python 版 hikarikit.dates_calc の Object Pascal 版）。
  曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
  日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・TDateTime には頼らない）。
  公開の関数は TUniDate（HikariKit.Dates）で受け渡し、境目（DxOrdOf・DxDateOf）だけで通日と変換する。
  範囲は 0001-01-01〜9999-12-31（外は RANGE）。列挙の番号の誤りは INVALID。仕様は 説明書_日付の拡充モジュール.md。

  この下の「内部用」は、日付の拡充の他のユニット（DatesText・DatesCalendar・Koyomi）が使う共通の部品
  （それらは HikariKit.Dates を直接 uses せず、ここの別名の型を使う）。 }
unit HikariKit.DatesCalc;

interface

uses
  SysUtils, SyncObjs, HikariKit.Common, HikariKit.Dates;

type
  { 日付の拡充のユニットが使う、HikariKit.Dates の型の別名（同じ型。TUniDate をそのまま渡せる） }
  TCalcDate = TUniDate;
  TCalcDateArray = TUniDateArray;
  TCalcInt64Array = TInt64Array;
  ECalcDateError = EHikariKitDateError;
  { 表（行 × 文字列の列） }
  TCalcTable = array of TUniStringArray;

  { 元号 1 つ（内部用）。Last は HasLast が False のとき無い（令和） }
  TDxEra = record
    Name: UnicodeString;     // 令和
    Letter: UnicodeString;   // R
    Ch1: UnicodeString;      // 令
    First: Int64;            // 初日（通日）
    Last: Int64;             // 末日（通日）
    HasLast: Boolean;
  end;

const
  { 一覧の要素・営業日を探す日数の上限 }
  DX_LIST_LIMIT = 3700;
  { 祝日の範囲（年） }
  DX_HOL_MIN = 1955;
  DX_HOL_MAX = 2099;
  { 和暦の範囲（年） }
  DX_WAREKI_MIN_YEAR = 1873;
  DX_WAREKI_MAX_YEAR = 2099;
  DX_MIN_ORD = 1;
  { 9999-12-31 }
  DX_MAX_ORD = 3652059;
  DX_ERA_COUNT = 5;
  { 曜日の名前（月曜が先頭） }
  DX_WD_KANJI = '月火水木金土日';

type
  { 日付の計算（関数 id dates.calc.*・dates.wareki.era_*・dates.ages.school_grade）。 }
  TDateCalc = class
  public
    { 曜日の番号の付け方 }
    const WEEKDAY_ISO = 0;     // 1=月 … 7=日
    const WEEKDAY_SUN0 = 1;    // 0=日 … 6=土
    { 曜日の名前の書式 }
    const NAME_SHORT = 0;      // 月
    const NAME_LONG = 1;       // 月曜日
    const NAME_EN3 = 2;        // Mon
    const NAME_EN = 3;         // Monday
    { 月末の扱い }
    const END_CLAMP = 0;       // 丸める（1/31+1か月→2/28）
    const END_OVERFLOW = 1;    // あふれる（1/31+1か月→3/3）
    const END_KEEP = 2;        // 月末を保つ（2/28+1か月→3/31）
    { 2/29 の扱い }
    const LEAP_FEB28 = 0;
    const LEAP_MAR1 = 1;
    { 週の始まり }
    const WEEK_MON = 0;
    const WEEK_SUN = 1;

    // ---- 曜日
    { 曜日の番号。Style 0: ISO（1=月〜7=日）、1: 0=日〜6=土 }
    class function Weekday(const ADate: TUniDate; Style: Int64 = 0): Int64;
    { 曜日の名前。Style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday` }
    class function WeekdayName(const ADate: TUniDate; Style: Int64 = 0): UnicodeString;
    class function IsWeekend(const ADate: TUniDate): Boolean;
    { その日より後の最初の ○曜日（AWeekday は ISO の 1〜7）。AInclude なら当日も含める }
    class function NextWeekday(const ADate: TUniDate; AWeekday: Int64; AInclude: Boolean = False): TUniDate;
    class function PrevWeekday(const ADate: TUniDate; AWeekday: Int64; AInclude: Boolean = False): TUniDate;
    { 第 N ○曜日。N は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID }
    class function NthWeekday(Year, Month, N, AWeekday: Int64): TUniDate;

    // ---- 足し引き
    class function AddDays(const ADate: TUniDate; N: Int64): TUniDate;
    class function AddWeeks(const ADate: TUniDate; N: Int64): TUniDate;
    class function AddMonths(const ADate: TUniDate; N: Int64; EndMode: Int64 = 0): TUniDate;
    { 年を足す。2/29 だけ LeapMode（0: 2/28、1: 3/1）で扱う }
    class function AddYears(const ADate: TUniDate; N: Int64; LeapMode: Int64 = 0): TUniDate;
    class function AddYmd(const ADate: TUniDate; Years, Months, Days: Int64; EndMode: Int64 = 0): TUniDate;

    // ---- 差
    class function DiffDays(const AFrom, ATo: TUniDate): Int64;
    class function DiffWeeks(const AFrom, ATo: TUniDate): Int64;
    { 満の月数（AddMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする） }
    class function DiffMonths(const AFrom, ATo: TUniDate): Int64;
    class function DiffYears(const AFrom, ATo: TUniDate): Int64;
    { [年, 月, 日]。to が from より前なら INVALID }
    class function DiffYmd(const AFrom, ATo: TUniDate): TCalcInt64Array;

    // ---- 月・年
    class function FirstOfMonth(const ADate: TUniDate): TUniDate;
    class function EndOfMonth(const ADate: TUniDate): TUniDate;
    class function DaysInMonth(Year, Month: Int64): Int64;
    class function IsLeapYear(Year: Int64): Boolean;
    class function DayOfYear(const ADate: TUniDate): Int64;
    { 年月は YYYY-MM }
    class function AddYearMonth(const YM: UnicodeString; N: Int64): UnicodeString;
    class function DiffYearMonth(const FromYM, ToYM: UnicodeString): Int64;
    { 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE }
    class function ListYearMonths(const FromYM, ToYM: UnicodeString): TUniStringArray;

    // ---- 週
    class function WeekStart(const ADate: TUniDate; Start: Int64 = 0): TUniDate;
    class function WeekEnd(const ADate: TUniDate; Start: Int64 = 0): TUniDate;
    class function IsoWeek(const ADate: TUniDate): Int64;
    class function IsoWeekYear(const ADate: TUniDate): Int64;
    { 1 日を含む週を第 1 週として、何週目か }
    class function WeekOfMonth(const ADate: TUniDate; Start: Int64 = 0): Int64;

    // ---- 年度・期
    { 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度） }
    class function FiscalYear(const ADate: TUniDate; StartMonth: Int64 = 4): Int64;
    class function FiscalYearStart(AFiscalYear: Int64; StartMonth: Int64 = 4): TUniDate;
    class function FiscalYearEnd(AFiscalYear: Int64; StartMonth: Int64 = 4): TUniDate;
    class function FiscalQuarter(const ADate: TUniDate; StartMonth: Int64 = 4): Int64;
    class function QuarterStart(const ADate: TUniDate; StartMonth: Int64 = 4): TUniDate;
    class function QuarterEnd(const ADate: TUniDate; StartMonth: Int64 = 4): TUniDate;
    { 1 上期・2 下期 }
    class function FiscalHalf(const ADate: TUniDate; StartMonth: Int64 = 4): Int64;

    // ---- 期間
    class function Overlaps(const AFrom, ATo, BFrom, BTo: TUniDate): Boolean;
    class function OverlapDays(const AFrom, ATo, BFrom, BTo: TUniDate): Int64;
    { 期間の日付の一覧（Weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE }
    class function ListDays(const AFrom, ATo: TUniDate; Weekdays: Int64 = 127): TUniDateArray;
    { YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら True }
    class function IsValidDate(const AText: UnicodeString): Boolean;

    // ---- 暦の周辺
    { 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE }
    class function EraOf(const ADate: TUniDate): UnicodeString;
    { 元号の年（元年は 1） }
    class function EraYear(const ADate: TUniDate): Int64;
    { 元号の切り替わりのルール }
    const ERA_RULE_LAW = 0;      // 法律どおり、改元の日に切り替える
    const ERA_RULE_FISCAL = 1;   // 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま
    { 元号の番号つきの年 GYY（"504" = 令和 4 年）から西暦の年。番号は 1 明治〜5 令和。半角数字 3 けた以外は PARSE、
      番号が 1〜5 の外・年が 00・その元号に無い年・Rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE }
    class function YearFromCode(const Text: UnicodeString; Rule: Int64 = 0): Int64;
    { 元号の番号つきの日付 GYYMMDD（"5040401" = 令和 4 年 4 月 1 日）を日付にする。存在しない日・そのルールでその元号にならない日は INVALID }
    class function FromCode(const Text: UnicodeString; Rule: Int64 = 0): TUniDate;
    { 日付を元号の番号つきの 7 けた GYYMMDD にする。1873-01-01〜2099-12-31 の外は RANGE（Rule より先） }
    class function ToCode(const ADate: TUniDate; Rule: Int64 = 0): UnicodeString;
    { 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは FromCode と同じ }
    class function CodeToYmd(const Text: UnicodeString; Rule: Int64 = 0): UnicodeString;
    { 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
      半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（Rule より先） }
    class function YmdToCode(const Text: UnicodeString; Rule: Int64 = 0): UnicodeString;
    { ルールを選んで和暦の文字列にする。Style は 0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01。範囲外は INVALID }
    class function FormatWithRule(const ADate: TUniDate; Style, Rule: Int64): UnicodeString;
    { 元号の表 [[元号, 略記, 初日, 末日], ...]（末日の無い令和は空文字） }
    class function Eras: TCalcTable;
    { 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE }
    class function ToSeireki(const Era: UnicodeString; Year: Int64): Int64;
    { 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない） }
    class function EtoOfYear(Year: Int64): UnicodeString;
    { 日の干支（60 日の周期。2000-01-01 は戊午） }
    class function EtoOfDay(const ADate: TUniDate): UnicodeString;
    { 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる） }
    class function SchoolGrade(const Birth, OnDate: TUniDate): Int64;
  end;

// ---- 内部用（日付の拡充のユニットが使う） ------------------------------------

{ Code はエラー番号（省略すると番号なし。文面の先頭に '[番号] ' が付く） }
procedure DxRaiseRange(const Msg: UnicodeString = '日付が範囲外です'; const Code: UnicodeString = '');
procedure DxRaiseInvalid(const Msg: UnicodeString = '不正な値です'; const Code: UnicodeString = '');
procedure DxRaiseParse(const Msg: UnicodeString = '読み取れません'; const Code: UnicodeString = '');

{ 切り下げの割り算・余り（B は正） }
function DxFloorDiv(A, B: Int64): Int64;
function DxFloorMod(A, B: Int64): Int64;
{ 0 の方へ切り捨てる割り算 }
function DxTruncDiv(A, B: Int64): Int64;

function DxIsLeap(Y: Int64): Boolean;
function DxDim(Y: Int64; M: Integer): Integer;
{ 年月日 → 通日（0001-01-01 = 1） }
function DxToOrd(Y: Int64; M, D: Integer): Int64;
{ 通日 → 年月日 }
procedure DxFromOrd(N: Int64; out Y: Int64; out M, D: Integer);
function DxYearOf(N: Int64): Int64;
{ ISO の曜日（1=月 … 7=日） }
function DxIsoWd(N: Int64): Integer;
{ 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE） }
function DxChk(N: Int64): Int64;
{ TUniDate → 通日（年が 1〜9999 の外は RANGE、存在しない日は INVALID） }
function DxOrdOf(const D: TUniDate): Int64;
{ 通日 → TUniDate（範囲外は RANGE） }
function DxDateOf(N: Int64): TUniDate;
{ YYYY-MM-DD の文字列にする }
function DxFmtDate(N: Int64): UnicodeString;
{ 半角の数字だけの文字列か（空は False） }
function DxIsDig(const S: UnicodeString): Boolean;
{ 半角の数字だけの文字列 → 整数（長すぎるときは 10^15 でとめる） }
function DxDigitsToInt(const S: UnicodeString): Int64;
{ YYYY-MM-DD（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID }
function DxParseIso(const S: UnicodeString): Int64;
{ YYYY-MM → 年・月。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE }
procedure DxParseYm(const S: UnicodeString; out Y: Int64; out M: Integer);
function DxFmtYm(Y: Int64; M: Integer): UnicodeString;
procedure DxYmAdd(Y: Int64; M: Integer; K: Int64; out Y2: Int64; out M2: Integer);
procedure DxNeedYear(Y: Int64);
procedure DxNeedMonth(M: Int64);

{ 曜日の名前（0 = 月曜） }
function DxWdEn3(I: Integer): UnicodeString;
function DxWdEn(I: Integer): UnicodeString;
function DxWdKanji(I: Integer): UnicodeString;

{ 元号の表（I は 0〜4。明治・大正・昭和・平成・令和） }
function DxEra(I: Integer): TDxEra;
{ 通日の元号の番号（1873-01-01〜2099-12-31 の外は RANGE） }
function DxEraIndexOfOrd(N: Int64): Integer;
{ 通日の元号の番号と元号の年 }
procedure DxEraParts(N: Int64; out EraIdx: Integer; out EraYear: Int64);
function DxWarekiMinOrd: Int64;
function DxWarekiMaxOrd: Int64;

{ 祝日の名前。祝日でなければ False。1955〜2099 年の外は RANGE }
function DxHolidayName(N: Int64; out Name: UnicodeString): Boolean;

{ 範囲外のときの扱いが同じ、あふれない足し算（足す数が極端に大きいときは RANGE） }
function DxAddMonthsOrd(N, K: Int64; Mode: Int64): Int64;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Dates.ErrorCodes, HikariKit.DatesCalc.ErrorCodes;

const
  CUM: array[0..11] of Integer = (0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334);
  BIG = Int64(100000000000000000);  // 10^17。これより大きい足し算は必ず範囲外
  STEMS = '甲乙丙丁戊己庚辛壬癸';
  BRANCHES = '子丑寅卯辰巳午未申酉戌亥';

var
  GHolLock: TCriticalSection;
  GHolState: array of Byte;          // 0 未計算・1 祝日でない・2 祝日
  GHolName: array of UnicodeString;

procedure DxRaiseRange(const Msg: UnicodeString; const Code: UnicodeString);
begin
  raise EHikariKitDateError.CreateCoded(ukRange, Code, Msg);
end;

procedure DxRaiseInvalid(const Msg: UnicodeString; const Code: UnicodeString);
begin
  raise EHikariKitDateError.CreateCoded(ukInvalid, Code, Msg);
end;

procedure DxRaiseParse(const Msg: UnicodeString; const Code: UnicodeString);
begin
  raise EHikariKitDateError.CreateCoded(ukParse, Code, Msg);
end;

function DxFloorDiv(A, B: Int64): Int64;
begin
  Result := A div B;
  if (A mod B <> 0) and ((A < 0) <> (B < 0)) then
    Dec(Result);
end;

function DxFloorMod(A, B: Int64): Int64;
begin
  Result := A - DxFloorDiv(A, B) * B;
end;

function DxTruncDiv(A, B: Int64): Int64;
begin
  Result := A div B;
end;

function DxIsLeap(Y: Int64): Boolean;
begin
  Result := ((Y mod 4 = 0) and (Y mod 100 <> 0)) or (Y mod 400 = 0);
end;

function DxDim(Y: Int64; M: Integer): Integer;
begin
  if M = 2 then
  begin
    if DxIsLeap(Y) then
      Result := 29
    else
      Result := 28;
  end
  else if (M = 4) or (M = 6) or (M = 9) or (M = 11) then
    Result := 30
  else
    Result := 31;
end;

function DxToOrd(Y: Int64; M, D: Integer): Int64;
var
  Y1: Int64;
begin
  Y1 := Y - 1;
  Result := Y1 * 365 + DxFloorDiv(Y1, 4) - DxFloorDiv(Y1, 100) + DxFloorDiv(Y1, 400) + CUM[M - 1] + D;
  if (M > 2) and DxIsLeap(Y) then
    Inc(Result);
end;

procedure DxFromOrd(N: Int64; out Y: Int64; out M, D: Integer);
var
  N0, Q400, R, Q100, Q4, Q1: Int64;
  Dm: Integer;
begin
  N0 := N - 1;
  Q400 := DxFloorDiv(N0, 146097);
  R := N0 - Q400 * 146097;
  Q100 := R div 36524;
  if Q100 > 3 then
    Q100 := 3;
  R := R - Q100 * 36524;
  Q4 := R div 1461;
  R := R - Q4 * 1461;
  Q1 := R div 365;
  if Q1 > 3 then
    Q1 := 3;
  R := R - Q1 * 365;
  Y := Q400 * 400 + Q100 * 100 + Q4 * 4 + Q1 + 1;
  M := 1;
  Dm := DxDim(Y, M);
  while R >= Dm do
  begin
    R := R - Dm;
    Inc(M);
    Dm := DxDim(Y, M);
  end;
  D := Integer(R) + 1;
end;

function DxYearOf(N: Int64): Int64;
var
  M, D: Integer;
begin
  DxFromOrd(N, Result, M, D);
end;

function DxIsoWd(N: Int64): Integer;
begin
  Result := Integer(DxFloorMod(N - 1, 7)) + 1;
end;

function DxChk(N: Int64): Int64;
begin
  if (N < DX_MIN_ORD) or (N > DX_MAX_ORD) then
    DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
  Result := N;
end;

function DxOrdOf(const D: TUniDate): Int64;
begin
  if (D.Year < 1) or (D.Year > 9999) then
    DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
  if (D.Month < 1) or (D.Month > 12) or (D.Day < 1) or (D.Day > DxDim(D.Year, D.Month)) then
    DxRaiseInvalid('存在しない日付です', COM_E_NO_SUCH_DATE);
  Result := DxToOrd(D.Year, D.Month, D.Day);
end;

function DxDateOf(N: Int64): TUniDate;
var
  Y: Int64;
  M, D: Integer;
begin
  DxChk(N);
  DxFromOrd(N, Y, M, D);
  Result.Year := Integer(Y);
  Result.Month := M;
  Result.Day := D;
end;

function DxFmtDate(N: Int64): UnicodeString;
var
  Y: Int64;
  M, D: Integer;
begin
  DxFromOrd(N, Y, M, D);
  Result := PadInt(Y, 4) + '-' + PadInt(M, 2) + '-' + PadInt(D, 2);
end;

function DxIsDig(const S: UnicodeString): Boolean;
var
  I: Integer;
begin
  Result := Length(S) > 0;
  for I := 1 to Length(S) do
    if (S[I] < '0') or (S[I] > '9') then
    begin
      Result := False;
      Exit;
    end;
end;

function DxDigitsToInt(const S: UnicodeString): Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Length(S) do
    if Result < Int64(1000000000000000) then
      Result := Result * 10 + (Ord(S[I]) - Ord('0'));
end;

function DxParseIso(const S: UnicodeString): Int64;
var
  Y: Int64;
  M, D: Integer;
begin
  if (Length(S) <> 10) or (S[5] <> '-') or (S[8] <> '-') or not DxIsDig(Copy(S, 1, 4))
    or not DxIsDig(Copy(S, 6, 2)) or not DxIsDig(Copy(S, 9, 2)) then
    DxRaiseInvalid('YYYY-MM-DD の形ではありません', DATES_CALC_E_DATE_FORMAT);
  Y := DxDigitsToInt(Copy(S, 1, 4));
  M := Integer(DxDigitsToInt(Copy(S, 6, 2)));
  D := Integer(DxDigitsToInt(Copy(S, 9, 2)));
  if (Y < 1) or (M < 1) or (M > 12) or (D < 1) or (D > DxDim(Y, M)) then
    DxRaiseInvalid('存在しない日付です', COM_E_NO_SUCH_DATE);
  Result := DxToOrd(Y, M, D);
end;

procedure DxParseYm(const S: UnicodeString; out Y: Int64; out M: Integer);
begin
  if (Length(S) <> 7) or (S[5] <> '-') or not DxIsDig(Copy(S, 1, 4)) or not DxIsDig(Copy(S, 6, 2)) then
    DxRaiseInvalid('YYYY-MM の形ではありません', DATES_CALC_E_YEAR_MONTH_FORMAT);
  Y := DxDigitsToInt(Copy(S, 1, 4));
  M := Integer(DxDigitsToInt(Copy(S, 6, 2)));
  if (M < 1) or (M > 12) then
    DxRaiseInvalid('月は 1〜12 です', DATES_CALC_E_BAD_MONTH);
  if Y < 1 then
    DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
end;

function DxFmtYm(Y: Int64; M: Integer): UnicodeString;
begin
  Result := PadInt(Y, 4) + '-' + PadInt(M, 2);
end;

procedure DxYmAdd(Y: Int64; M: Integer; K: Int64; out Y2: Int64; out M2: Integer);
var
  T: Int64;
begin
  if (K > BIG) or (K < -BIG) then
    DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
  T := Y * 12 + (M - 1) + K;
  Y2 := DxFloorDiv(T, 12);
  M2 := Integer(DxFloorMod(T, 12)) + 1;
  if (Y2 < 1) or (Y2 > 9999) then
    DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
end;

procedure DxNeedYear(Y: Int64);
begin
  if (Y < 1) or (Y > 9999) then
    DxRaiseRange('年は 1〜9999 です', DATES_E_YEAR_OUT_OF_RANGE);
end;

procedure DxNeedMonth(M: Int64);
begin
  if (M < 1) or (M > 12) then
    DxRaiseInvalid('月は 1〜12 です', DATES_CALC_E_BAD_MONTH);
end;

function DxWdEn3(I: Integer): UnicodeString;
const
  A: array[0..6] of UnicodeString = ('Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun');
begin
  Result := A[I];
end;

function DxWdEn(I: Integer): UnicodeString;
const
  A: array[0..6] of UnicodeString = ('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday');
begin
  Result := A[I];
end;

function DxWdKanji(I: Integer): UnicodeString;
begin
  Result := Copy(DX_WD_KANJI, I + 1, 1);
end;

function DxEra(I: Integer): TDxEra;
begin
  Result.HasLast := True;
  case I of
    0:
      begin
        Result.Name := '明治'; Result.Letter := 'M'; Result.Ch1 := '明';
        Result.First := DxToOrd(1868, 1, 25); Result.Last := DxToOrd(1912, 7, 29);
      end;
    1:
      begin
        Result.Name := '大正'; Result.Letter := 'T'; Result.Ch1 := '大';
        Result.First := DxToOrd(1912, 7, 30); Result.Last := DxToOrd(1926, 12, 24);
      end;
    2:
      begin
        Result.Name := '昭和'; Result.Letter := 'S'; Result.Ch1 := '昭';
        Result.First := DxToOrd(1926, 12, 25); Result.Last := DxToOrd(1989, 1, 7);
      end;
    3:
      begin
        Result.Name := '平成'; Result.Letter := 'H'; Result.Ch1 := '平';
        Result.First := DxToOrd(1989, 1, 8); Result.Last := DxToOrd(2019, 4, 30);
      end;
  else
    begin
      Result.Name := '令和'; Result.Letter := 'R'; Result.Ch1 := '令';
      Result.First := DxToOrd(2019, 5, 1); Result.Last := 0;
      Result.HasLast := False;
    end;
  end;
end;

function DxWarekiMinOrd: Int64;
begin
  Result := DxToOrd(DX_WAREKI_MIN_YEAR, 1, 1);
end;

function DxWarekiMaxOrd: Int64;
begin
  Result := DxToOrd(DX_WAREKI_MAX_YEAR, 12, 31);
end;

function DxEraIndexOfOrd(N: Int64): Integer;
var
  I: Integer;
begin
  if (N < DxWarekiMinOrd) or (N > DxWarekiMaxOrd) then
    DxRaiseRange('和暦は 1873-01-01〜2099-12-31 だけです', DATES_E_WAREKI_OUT_OF_RANGE);
  for I := DX_ERA_COUNT - 1 downto 0 do
    if N >= DxEra(I).First then
    begin
      Result := I;
      Exit;
    end;
  Result := 0;
end;

procedure DxEraParts(N: Int64; out EraIdx: Integer; out EraYear: Int64);
begin
  EraIdx := DxEraIndexOfOrd(N);
  EraYear := DxYearOf(N) - DxYearOf(DxEra(EraIdx).First) + 1;
end;

function DxHolidayName(N: Int64; out Name: UnicodeString): Boolean;
var
  Y: Int64;
  M, D, Idx: Integer;
  Base: Int64;
  S: UnicodeString;
begin
  DxFromOrd(N, Y, M, D);
  if (Y < DX_HOL_MIN) or (Y > DX_HOL_MAX) then
    DxRaiseRange('祝日は 1955〜2099 年だけです', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
  Base := DxToOrd(DX_HOL_MIN, 1, 1);
  Idx := Integer(N - Base);
  GHolLock.Enter;
  try
    if Length(GHolState) = 0 then
    begin
      SetLength(GHolState, Integer(DxToOrd(DX_HOL_MAX, 12, 31) - Base) + 1);
      SetLength(GHolName, Length(GHolState));
    end;
    if GHolState[Idx] = 0 then
    begin
      S := THolidays.NameOf(DxDateOf(N));
      if S = '' then
        GHolState[Idx] := 1
      else
      begin
        GHolState[Idx] := 2;
        GHolName[Idx] := S;
      end;
    end;
    Result := GHolState[Idx] = 2;
    if Result then
      Name := GHolName[Idx]
    else
      Name := '';
  finally
    GHolLock.Leave;
  end;
end;

function DxAddMonthsOrd(N, K: Int64; Mode: Int64): Int64;
var
  Y, Y2: Int64;
  M, D, M2, Dm: Integer;
begin
  if (Mode < 0) or (Mode > 2) then
    DxRaiseInvalid('月末の扱いは 0・1・2 です', COM_E_BAD_ENUM);
  DxFromOrd(N, Y, M, D);
  DxYmAdd(Y, M, K, Y2, M2);
  Dm := DxDim(Y2, M2);
  if (Mode = 1) and (D > Dm) then
  begin
    Result := DxToOrd(Y2, M2, Dm) + (D - Dm);        // あふれた日数を翌月へ（9999-12 では起きない）
    Exit;
  end;
  if (Mode = 2) and (D = DxDim(Y, M)) then
  begin
    Result := DxToOrd(Y2, M2, Dm);
    Exit;
  end;
  if D < Dm then
    Result := DxToOrd(Y2, M2, D)
  else
    Result := DxToOrd(Y2, M2, Dm);
end;

{ ---- 内部の補助 ---- }

{ 通日に日数を足す（極端に大きい数は範囲外） }
function AddOrd(N, K: Int64): Int64;
begin
  if (K > BIG) or (K < -BIG) then
    DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
  Result := N + K;
end;

function DiffMonthsOrd(A, B: Int64): Int64;
var
  Fy, Ty: Int64;
  Fm, Tm, D: Integer;
  M0: Int64;
begin
  if B < A then
  begin
    Result := -DiffMonthsOrd(B, A);
    Exit;
  end;
  DxFromOrd(A, Fy, Fm, D);
  DxFromOrd(B, Ty, Tm, D);
  M0 := (Ty * 12 + Tm) - (Fy * 12 + Fm);
  if DxAddMonthsOrd(A, M0, 0) <= B then
    Result := M0
  else
    Result := M0 - 1;
end;

{ 週の始まりから何日たっているか（Start 0=月曜始まり、1=日曜始まり） }
function WeekOffset(N, Start: Int64): Int64;
begin
  if Start = 0 then
    Result := DxIsoWd(N) - 1
  else if Start = 1 then
    Result := DxIsoWd(N) mod 7
  else
  begin
    Result := 0;
    DxRaiseInvalid('週の始まりは 0（月曜）か 1（日曜）です', COM_E_BAD_ENUM);
  end;
end;

procedure NeedStart(Sm: Int64);
begin
  if (Sm < 1) or (Sm > 12) then
    DxRaiseInvalid('年度の始まりの月は 1〜12 です', DATES_CALC_E_BAD_FISCAL_START_MONTH);
end;

{ 年度の最初の月から何か月目か（0〜11） }
procedure FiscalK(N, Sm: Int64; out Y: Int64; out M: Integer; out K: Integer);
var
  D: Integer;
begin
  DxFromOrd(N, Y, M, D);
  K := Integer(DxFloorMod(M - Sm, 12));
end;

function EraByName(const Tok: UnicodeString): Integer;
var
  I: Integer;
  E: TDxEra;
  U: WideChar;
begin
  Result := -1;
  for I := 0 to DX_ERA_COUNT - 1 do
  begin
    E := DxEra(I);
    if (Tok = E.Name) or (Tok = E.Ch1) then
    begin
      Result := I;
      Exit;
    end;
    if (Length(Tok) = 1) and (Ord(Tok[1]) < 128) then
    begin
      U := Tok[1];
      if (U >= 'a') and (U <= 'z') then
        U := WideChar(Ord(U) - 32);
      if (U >= 'A') and (U <= 'Z') and (UnicodeString(U) = E.Letter) then
      begin
        Result := I;
        Exit;
      end;
    end;
  end;
end;

{ ---- TDateCalc ---- }

class function TDateCalc.Weekday(const ADate: TUniDate; Style: Int64): Int64;
var
  W: Integer;
begin
  try
    W := DxIsoWd(DxOrdOf(ADate));
    if Style = 0 then
      Result := W
    else if Style = 1 then
      Result := W mod 7
    else
    begin
      Result := 0;
      DxRaiseInvalid('style は 0 か 1 です', COM_E_BAD_ENUM);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_WEEKDAY, [LkDate, Style]);
      raise;
    end;
  end;
end;

class function TDateCalc.WeekdayName(const ADate: TUniDate; Style: Int64): UnicodeString;
var
  W: Integer;
begin
  try
    W := DxIsoWd(DxOrdOf(ADate)) - 1;
    case Style of
      0: Result := DxWdKanji(W);
      1: Result := DxWdKanji(W) + '曜日';
      2: Result := DxWdEn3(W);
      3: Result := DxWdEn(W);
    else
      Result := '';
      DxRaiseInvalid('style は 0〜3 です', COM_E_BAD_ENUM);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_WEEKDAY_NAME, [LkDate, Style]);
      raise;
    end;
  end;
end;

class function TDateCalc.IsWeekend(const ADate: TUniDate): Boolean;
begin
  try
    Result := DxIsoWd(DxOrdOf(ADate)) >= 6;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_IS_WEEKEND, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.NextWeekday(const ADate: TUniDate; AWeekday: Int64; AInclude: Boolean): TUniDate;
var
  N, Delta: Int64;
begin
  try
    N := DxOrdOf(ADate);
    if (AWeekday < 1) or (AWeekday > 7) then
      DxRaiseInvalid('曜日は 1〜7 です', COM_E_BAD_ENUM);
    Delta := DxFloorMod(AWeekday - DxIsoWd(N), 7);
    if (Delta = 0) and not AInclude then
      Delta := 7;
    Result := DxDateOf(N + Delta);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_NEXT_WEEKDAY, [LkDate, AWeekday, AInclude]);
      raise;
    end;
  end;
end;

class function TDateCalc.PrevWeekday(const ADate: TUniDate; AWeekday: Int64; AInclude: Boolean): TUniDate;
var
  N, Delta: Int64;
begin
  try
    N := DxOrdOf(ADate);
    if (AWeekday < 1) or (AWeekday > 7) then
      DxRaiseInvalid('曜日は 1〜7 です', COM_E_BAD_ENUM);
    Delta := DxFloorMod(DxIsoWd(N) - AWeekday, 7);
    if (Delta = 0) and not AInclude then
      Delta := 7;
    Result := DxDateOf(N - Delta);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_PREV_WEEKDAY, [LkDate, AWeekday, AInclude]);
      raise;
    end;
  end;
end;

class function TDateCalc.NthWeekday(Year, Month, N, AWeekday: Int64): TUniDate;
var
  First, Day: Int64;
  Dm: Integer;
begin
  try
    DxNeedMonth(Month);
    if (AWeekday < 1) or (AWeekday > 7) or (N = 0) or (N > 5) or (N < -5) then
      DxRaiseInvalid('n か曜日が範囲外です', DATES_CALC_E_BAD_NTH_OR_WEEKDAY);
    DxNeedYear(Year);
    First := DxToOrd(Year, Integer(Month), 1);
    Dm := DxDim(Year, Integer(Month));
    if N > 0 then
      Day := 1 + DxFloorMod(AWeekday - DxIsoWd(First), 7) + 7 * (N - 1)
    else
      Day := Dm - DxFloorMod(DxIsoWd(First + Dm - 1) - AWeekday, 7) - 7 * (-N - 1);
    if (Day < 1) or (Day > Dm) then
      DxRaiseInvalid('その月に該当の日がありません', DATES_CALC_E_NO_SUCH_WEEKDAY_IN_MONTH);
    Result := DxDateOf(First + Day - 1);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_NTH_WEEKDAY, [Year, Month, N, AWeekday]);
      raise;
    end;
  end;
end;

class function TDateCalc.AddDays(const ADate: TUniDate; N: Int64): TUniDate;
begin
  try
    Result := DxDateOf(AddOrd(DxOrdOf(ADate), N));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ADD_DAYS, [LkDate, N]);
      raise;
    end;
  end;
end;

class function TDateCalc.AddWeeks(const ADate: TUniDate; N: Int64): TUniDate;
var
  O: Int64;
begin
  try
    O := DxOrdOf(ADate);
    if (N > BIG div 7) or (N < -(BIG div 7)) then
      DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
    Result := DxDateOf(O + 7 * N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ADD_WEEKS, [LkDate, N]);
      raise;
    end;
  end;
end;

class function TDateCalc.AddMonths(const ADate: TUniDate; N: Int64; EndMode: Int64): TUniDate;
begin
  try
    Result := DxDateOf(DxAddMonthsOrd(DxOrdOf(ADate), N, EndMode));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ADD_MONTHS, [LkDate, N, EndMode]);
      raise;
    end;
  end;
end;

class function TDateCalc.AddYears(const ADate: TUniDate; N: Int64; LeapMode: Int64): TUniDate;
var
  Y, Y2: Int64;
  M, D: Integer;
begin
  try
    if (LeapMode < 0) or (LeapMode > 1) then
      DxRaiseInvalid('leap_mode は 0 か 1 です', COM_E_BAD_ENUM);
    DxFromOrd(DxOrdOf(ADate), Y, M, D);
    if (N > BIG) or (N < -BIG) then
      DxRaiseRange('年は 1〜9999 です', DATES_E_YEAR_OUT_OF_RANGE);
    Y2 := Y + N;
    DxNeedYear(Y2);
    if (M = 2) and (D = 29) and not DxIsLeap(Y2) then
    begin
      if LeapMode = 0 then
        Result := DxDateOf(DxToOrd(Y2, 2, 28))
      else
        Result := DxDateOf(DxToOrd(Y2, 3, 1));
      Exit;
    end;
    Result := DxDateOf(DxToOrd(Y2, M, D));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ADD_YEARS, [LkDate, N, LeapMode]);
      raise;
    end;
  end;
end;

class function TDateCalc.AddYmd(const ADate: TUniDate; Years, Months, Days: Int64; EndMode: Int64): TUniDate;
var
  O, R: Int64;
begin
  try
    O := DxOrdOf(ADate);
    if (Years > BIG div 100) or (Years < -(BIG div 100)) or (Months > BIG div 2) or (Months < -(BIG div 2)) then
      DxRaiseRange('日付が範囲外です', DATES_E_DATE_OUT_OF_RANGE);
    R := DxAddMonthsOrd(O, Years * 12 + Months, EndMode);
    Result := DxDateOf(AddOrd(R, Days));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ADD_YMD, [LkDate, Years, Months, Days, EndMode]);
      raise;
    end;
  end;
end;

class function TDateCalc.DiffDays(const AFrom, ATo: TUniDate): Int64;
var
  A, B: Int64;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Result := B - A;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DIFF_DAYS, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.DiffWeeks(const AFrom, ATo: TUniDate): Int64;
var
  A, B: Int64;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Result := DxTruncDiv(B - A, 7);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DIFF_WEEKS, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.DiffMonths(const AFrom, ATo: TUniDate): Int64;
var
  A, B: Int64;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Result := DiffMonthsOrd(A, B);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DIFF_MONTHS, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.DiffYears(const AFrom, ATo: TUniDate): Int64;
var
  A, B: Int64;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Result := DxTruncDiv(DiffMonthsOrd(A, B), 12);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DIFF_YEARS, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.DiffYmd(const AFrom, ATo: TUniDate): TCalcInt64Array;
var
  A, B, M, Base: Int64;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    if B < A then
      DxRaiseInvalid('終了日が開始日より前です', DATES_CALC_E_END_BEFORE_START);
    M := DiffMonthsOrd(A, B);
    Base := DxAddMonthsOrd(A, M, 0);
    Result := nil;
    SetLength(Result, 3);
    Result[0] := M div 12;
    Result[1] := M mod 12;
    Result[2] := B - Base;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DIFF_YMD, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.FirstOfMonth(const ADate: TUniDate): TUniDate;
var
  Y: Int64;
  M, D: Integer;
begin
  try
    DxFromOrd(DxOrdOf(ADate), Y, M, D);
    Result := DxDateOf(DxToOrd(Y, M, 1));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_FIRST_OF_MONTH, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.EndOfMonth(const ADate: TUniDate): TUniDate;
var
  Y: Int64;
  M, D: Integer;
begin
  try
    DxFromOrd(DxOrdOf(ADate), Y, M, D);
    Result := DxDateOf(DxToOrd(Y, M, DxDim(Y, M)));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_END_OF_MONTH, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.DaysInMonth(Year, Month: Int64): Int64;
begin
  try
    DxNeedMonth(Month);
    DxNeedYear(Year);
    Result := DxDim(Year, Integer(Month));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DAYS_IN_MONTH, [Year, Month]);
      raise;
    end;
  end;
end;

class function TDateCalc.IsLeapYear(Year: Int64): Boolean;
begin
  try
    DxNeedYear(Year);
    Result := DxIsLeap(Year);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_IS_LEAP_YEAR, [Year]);
      raise;
    end;
  end;
end;

class function TDateCalc.DayOfYear(const ADate: TUniDate): Int64;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := N - DxToOrd(DxYearOf(N), 1, 1) + 1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DAY_OF_YEAR, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.AddYearMonth(const YM: UnicodeString; N: Int64): UnicodeString;
var
  Y, Y2: Int64;
  M, M2: Integer;
begin
  try
    DxParseYm(YM, Y, M);
    DxYmAdd(Y, M, N, Y2, M2);
    Result := DxFmtYm(Y2, M2);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ADD_YEAR_MONTH, [YM, N]);
      raise;
    end;
  end;
end;

class function TDateCalc.DiffYearMonth(const FromYM, ToYM: UnicodeString): Int64;
var
  Fy, Ty: Int64;
  Fm, Tm: Integer;
begin
  try
    DxParseYm(FromYM, Fy, Fm);
    DxParseYm(ToYM, Ty, Tm);
    Result := (Ty * 12 + Tm) - (Fy * 12 + Fm);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_DIFF_YEAR_MONTH, [FromYM, ToYM]);
      raise;
    end;
  end;
end;

class function TDateCalc.ListYearMonths(const FromYM, ToYM: UnicodeString): TUniStringArray;
var
  Fy, Ty, Y2: Int64;
  Fm, Tm, M2: Integer;
  Cnt, I: Int64;
begin
  try
    DxParseYm(FromYM, Fy, Fm);
    DxParseYm(ToYM, Ty, Tm);
    Cnt := (Ty * 12 + Tm) - (Fy * 12 + Fm) + 1;
    Result := nil;
    if Cnt <= 0 then
      Exit;
    if Cnt > DX_LIST_LIMIT then
      DxRaiseRange('一覧が 3,700 個を超えます', DATES_CALC_E_LIST_TOO_LONG);
    SetLength(Result, Integer(Cnt));
    for I := 0 to Cnt - 1 do
    begin
      DxYmAdd(Fy, Fm, I, Y2, M2);
      Result[Integer(I)] := DxFmtYm(Y2, M2);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_LIST_YEAR_MONTHS, [FromYM, ToYM]);
      raise;
    end;
  end;
end;

class function TDateCalc.WeekStart(const ADate: TUniDate; Start: Int64): TUniDate;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := DxDateOf(N - WeekOffset(N, Start));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_WEEK_START, [LkDate, Start]);
      raise;
    end;
  end;
end;

class function TDateCalc.WeekEnd(const ADate: TUniDate; Start: Int64): TUniDate;
var
  N: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Result := DxDateOf(N - WeekOffset(N, Start) + 6);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_WEEK_END, [LkDate, Start]);
      raise;
    end;
  end;
end;

class function TDateCalc.IsoWeek(const ADate: TUniDate): Int64;
var
  N, Th: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Th := N - DxIsoWd(N) + 4;          // その週の木曜日
    Result := DxFloorDiv(Th - DxToOrd(DxYearOf(Th), 1, 1), 7) + 1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ISO_WEEK, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.IsoWeekYear(const ADate: TUniDate): Int64;
var
  N, Th: Int64;
begin
  try
    N := DxOrdOf(ADate);
    Th := N - DxIsoWd(N) + 4;
    Result := DxYearOf(Th);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ISO_WEEK_YEAR, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.WeekOfMonth(const ADate: TUniDate; Start: Int64): Int64;
var
  Y: Int64;
  M, D: Integer;
  Off: Int64;
begin
  try
    DxFromOrd(DxOrdOf(ADate), Y, M, D);
    Off := WeekOffset(DxToOrd(Y, M, 1), Start);
    Result := (Off + D - 1) div 7 + 1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_WEEK_OF_MONTH, [LkDate, Start]);
      raise;
    end;
  end;
end;

class function TDateCalc.FiscalYear(const ADate: TUniDate; StartMonth: Int64): Int64;
var
  Y: Int64;
  M, D: Integer;
begin
  try
    NeedStart(StartMonth);
    DxFromOrd(DxOrdOf(ADate), Y, M, D);
    if M >= StartMonth then
      Result := Y
    else
      Result := Y - 1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_FISCAL_YEAR, [LkDate, StartMonth]);
      raise;
    end;
  end;
end;

class function TDateCalc.FiscalYearStart(AFiscalYear: Int64; StartMonth: Int64): TUniDate;
begin
  try
    NeedStart(StartMonth);
    DxNeedYear(AFiscalYear);
    Result := DxDateOf(DxToOrd(AFiscalYear, Integer(StartMonth), 1));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_FISCAL_YEAR_START, [AFiscalYear, StartMonth]);
      raise;
    end;
  end;
end;

class function TDateCalc.FiscalYearEnd(AFiscalYear: Int64; StartMonth: Int64): TUniDate;
begin
  try
    NeedStart(StartMonth);
    DxNeedYear(AFiscalYear);
    if StartMonth = 1 then
    begin
      Result := DxDateOf(DxToOrd(AFiscalYear, 12, 31));
      Exit;
    end;
    DxNeedYear(AFiscalYear + 1);
    Result := DxDateOf(DxToOrd(AFiscalYear + 1, Integer(StartMonth), 1) - 1);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_FISCAL_YEAR_END, [AFiscalYear, StartMonth]);
      raise;
    end;
  end;
end;

class function TDateCalc.FiscalQuarter(const ADate: TUniDate; StartMonth: Int64): Int64;
var
  Y: Int64;
  M, K: Integer;
begin
  try
    NeedStart(StartMonth);
    FiscalK(DxOrdOf(ADate), StartMonth, Y, M, K);
    Result := K div 3 + 1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_FISCAL_QUARTER, [LkDate, StartMonth]);
      raise;
    end;
  end;
end;

class function TDateCalc.QuarterStart(const ADate: TUniDate; StartMonth: Int64): TUniDate;
var
  Y, Y2: Int64;
  M, K, M2: Integer;
begin
  try
    NeedStart(StartMonth);
    FiscalK(DxOrdOf(ADate), StartMonth, Y, M, K);
    DxYmAdd(Y, M, -(K mod 3), Y2, M2);
    Result := DxDateOf(DxToOrd(Y2, M2, 1));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_QUARTER_START, [LkDate, StartMonth]);
      raise;
    end;
  end;
end;

class function TDateCalc.QuarterEnd(const ADate: TUniDate; StartMonth: Int64): TUniDate;
var
  Y, Y2: Int64;
  M, K, M2: Integer;
begin
  try
    NeedStart(StartMonth);
    FiscalK(DxOrdOf(ADate), StartMonth, Y, M, K);
    DxYmAdd(Y, M, 3 - (K mod 3), Y2, M2);          // 次の四半期の最初の月
    Result := DxDateOf(DxToOrd(Y2, M2, 1) - 1);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_QUARTER_END, [LkDate, StartMonth]);
      raise;
    end;
  end;
end;

class function TDateCalc.FiscalHalf(const ADate: TUniDate; StartMonth: Int64): Int64;
var
  Y: Int64;
  M, K: Integer;
begin
  try
    NeedStart(StartMonth);
    FiscalK(DxOrdOf(ADate), StartMonth, Y, M, K);
    if K < 6 then
      Result := 1
    else
      Result := 2;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_FISCAL_HALF, [LkDate, StartMonth]);
      raise;
    end;
  end;
end;

class function TDateCalc.Overlaps(const AFrom, ATo, BFrom, BTo: TUniDate): Boolean;
var
  Af, At, Bf, Bt, Lo, Hi: Int64;
begin
  try
    Af := DxOrdOf(AFrom);
    At := DxOrdOf(ATo);
    Bf := DxOrdOf(BFrom);
    Bt := DxOrdOf(BTo);
    if (Af > At) or (Bf > Bt) then
      DxRaiseInvalid('期間の始めが終わりより後です', DATES_CALC_E_PERIOD_REVERSED);
    if Af > Bf then
      Lo := Af
    else
      Lo := Bf;
    if At < Bt then
      Hi := At
    else
      Hi := Bt;
    Result := Lo <= Hi;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_OVERLAPS, [LkDate, LkDate, LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.OverlapDays(const AFrom, ATo, BFrom, BTo: TUniDate): Int64;
var
  Af, At, Bf, Bt, Lo, Hi: Int64;
begin
  try
    Af := DxOrdOf(AFrom);
    At := DxOrdOf(ATo);
    Bf := DxOrdOf(BFrom);
    Bt := DxOrdOf(BTo);
    if (Af > At) or (Bf > Bt) then
      DxRaiseInvalid('期間の始めが終わりより後です', DATES_CALC_E_PERIOD_REVERSED);
    if Af > Bf then
      Lo := Af
    else
      Lo := Bf;
    if At < Bt then
      Hi := At
    else
      Hi := Bt;
    Result := Hi - Lo + 1;
    if Result < 0 then
      Result := 0;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_OVERLAP_DAYS, [LkDate, LkDate, LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.ListDays(const AFrom, ATo: TUniDate; Weekdays: Int64): TUniDateArray;
var
  F, T, N: Int64;
  Cnt: Integer;
begin
  try
    F := DxOrdOf(AFrom);
    T := DxOrdOf(ATo);
    if (Weekdays < 1) or (Weekdays > 127) then
      DxRaiseInvalid('weekdays は 1〜127 です', DATES_CALC_E_BAD_WEEKDAY_MASK);
    Result := nil;
    Cnt := 0;
    N := F;
    while N <= T do
    begin
      if (Weekdays and (Int64(1) shl (DxIsoWd(N) - 1))) <> 0 then
      begin
        if Cnt >= Length(Result) then
          SetLength(Result, Cnt * 2 + 16);
        Result[Cnt] := DxDateOf(N);
        Inc(Cnt);
        if Cnt > DX_LIST_LIMIT then
          DxRaiseRange('一覧が 3,700 個を超えます', DATES_CALC_E_LIST_TOO_LONG);
      end;
      Inc(N);
    end;
    SetLength(Result, Cnt);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_LIST_DAYS, [LkDate, LkDate, Weekdays]);
      raise;
    end;
  end;
end;

class function TDateCalc.IsValidDate(const AText: UnicodeString): Boolean;
begin
  try
    DxParseIso(AText);
    Result := True;
  except
    on E: EHikariKitDateError do
      Result := False;
  end;
end;

{ 元号の番号つきの文字列（半角数字 Width けた）を確かめ、元号の番号（1〜5）と年を返す }
procedure SplitCode(const Text: UnicodeString; Width: Integer; out G: Integer; out YY: Integer);
begin
  if (Length(Text) <> Width) or not DxIsDig(Text) then
    DxRaiseParse('半角数字 ' + IntStr(Width) + ' けたで書いてください', DATES_CALC_E_CODE_DIGITS);
  G := Ord(Text[1]) - Ord('0');
  YY := (Ord(Text[2]) - Ord('0')) * 10 + (Ord(Text[3]) - Ord('0'));
  if (G < 1) or (G > 5) or (YY < 1) then
    DxRaiseInvalid('元号の番号（1〜5）か年が不正です', DATES_CALC_E_BAD_ERA_NUMBER_OR_YEAR);
end;

procedure NeedRule(Rule: Int64);
begin
  if (Rule <> 0) and (Rule <> 1) then
    DxRaiseInvalid('rule は 0（法律どおり）か 1（年度で切り替え）です', COM_E_BAD_ENUM);
end;

{ 改元の日 Start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年） }
function FiscalFirstYear(Start: Int64): Int64;
var
  Y: Int64;
  M, D: Integer;
begin
  DxFromOrd(Start, Y, M, D);
  if (M < 4) or ((M = 4) and (D <= 1)) then
    Result := Y
  else
    Result := Y + 1;
end;

{ 元号 G（1〜5）の、ルールでの西暦の年 YY 年 }
function CodeYear(G, YY: Integer; Rule: Int64): Int64;
var
  First, Last: Int64;
  HasLast: Boolean;
  E: TDxEra;
begin
  E := DxEra(G - 1);
  if Rule = 0 then
  begin
    First := DxYearOf(E.First);
    HasLast := E.HasLast;
    if HasLast then
      Last := DxYearOf(E.Last)
    else
      Last := 0;
  end
  else
  begin
    First := FiscalFirstYear(E.First);
    HasLast := G < DX_ERA_COUNT;
    if HasLast then
      Last := FiscalFirstYear(DxEra(G).First)
    else
      Last := 0;
  end;
  Result := DxYearOf(E.First) + YY - 1;
  if (Result < First) or (HasLast and (Result > Last)) then
    DxRaiseInvalid('その元号にない年です', DATES_CALC_E_NO_SUCH_ERA_YEAR);
  if (Result < DX_WAREKI_MIN_YEAR) or (Result > DX_WAREKI_MAX_YEAR) then
    DxRaiseRange('和暦は 1873〜2099 年だけです', DATES_E_WAREKI_OUT_OF_RANGE);
end;

{ 通日 N の元号の番号（0〜4）。1873-01-01〜2099-12-31 の外は RANGE。ルール 1 は年度の初日の元号 }
function CodeEraIndex(N: Int64; Rule: Int64): Integer;
var
  Y: Int64;
  M, D, I: Integer;
begin
  DxEraIndexOfOrd(N);                              // 範囲の確かめ
  if Rule = 1 then
  begin
    DxFromOrd(N, Y, M, D);
    if M < 4 then
      Dec(Y);
    N := DxToOrd(Y, 4, 1);                         // 年度の初日（1872 年になっても明治）
  end;
  Result := 0;
  for I := 0 to DX_ERA_COUNT - 1 do
    if N >= DxEra(I).First then
      Result := I;
end;

class function TDateCalc.EraOf(const ADate: TUniDate): UnicodeString;
begin
  try
    Result := DxEra(DxEraIndexOfOrd(DxOrdOf(ADate))).Name;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_ERA_OF, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.EraYear(const ADate: TUniDate): Int64;
var
  Idx: Integer;
begin
  try
    DxEraParts(DxOrdOf(ADate), Idx, Result);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_ERA_YEAR, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.YearFromCode(const Text: UnicodeString; Rule: Int64): Int64;
var
  G, YY: Integer;
begin
  try
    SplitCode(Text, 3, G, YY);
    NeedRule(Rule);
    Result := CodeYear(G, YY, Rule);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_YEAR_FROM_CODE, [Text, Rule]);
      raise;
    end;
  end;
end;

class function TDateCalc.FromCode(const Text: UnicodeString; Rule: Int64): TUniDate;
var
  G, YY, M, D: Integer;
  Y, N: Int64;
begin
  try
    SplitCode(Text, 7, G, YY);
    NeedRule(Rule);
    Y := CodeYear(G, YY, Rule);
    M := (Ord(Text[4]) - Ord('0')) * 10 + (Ord(Text[5]) - Ord('0'));
    D := (Ord(Text[6]) - Ord('0')) * 10 + (Ord(Text[7]) - Ord('0'));
    if (M < 1) or (M > 12) or (D < 1) or (D > DxDim(Y, M)) then
      DxRaiseInvalid('存在しない日です', COM_E_NO_SUCH_DATE);
    N := DxToOrd(Y, M, D);
    if CodeEraIndex(N, Rule) <> G - 1 then
      DxRaiseInvalid('その元号の期間にない日です', DATES_E_OUTSIDE_ERA);
    Result := DxDateOf(N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_FROM_CODE, [Text, Rule]);
      raise;
    end;
  end;
end;

class function TDateCalc.ToCode(const ADate: TUniDate; Rule: Int64): UnicodeString;
var
  N, Y: Int64;
  G, M, D: Integer;
begin
  try
    N := DxOrdOf(ADate);
    DxEraIndexOfOrd(N);                              // 1873〜2099 年の外は RANGE（Rule より先）
    NeedRule(Rule);
    G := CodeEraIndex(N, Rule);
    DxFromOrd(N, Y, M, D);
    Result := IntStr(G + 1) + PadInt(Y - DxYearOf(DxEra(G).First) + 1, 2) + PadInt(M, 2) + PadInt(D, 2);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_TO_CODE, [LkDate, Rule]);
      raise;
    end;
  end;
end;

class function TDateCalc.CodeToYmd(const Text: UnicodeString; Rule: Int64): UnicodeString;
var
  Y: Int64;
  M, D: Integer;
begin
  try
    DxFromOrd(DxOrdOf(FromCode(Text, Rule)), Y, M, D);
    Result := PadInt(Y, 4) + PadInt(M, 2) + PadInt(D, 2);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_CODE_TO_YMD, [Text, Rule]);
      raise;
    end;
  end;
end;

class function TDateCalc.YmdToCode(const Text: UnicodeString; Rule: Int64): UnicodeString;
var
  Y, M, D, I: Integer;
begin
  try
    if (Length(Text) <> 8) or not DxIsDig(Text) then
      DxRaiseParse('半角数字 8 けたで書いてください', DATES_CALC_E_CODE_DIGITS);
    Y := 0;
    for I := 1 to 4 do
      Y := Y * 10 + (Ord(Text[I]) - Ord('0'));
    M := (Ord(Text[5]) - Ord('0')) * 10 + (Ord(Text[6]) - Ord('0'));
    D := (Ord(Text[7]) - Ord('0')) * 10 + (Ord(Text[8]) - Ord('0'));
    if (Y < 1) or (M < 1) or (M > 12) or (D < 1) or (D > DxDim(Y, M)) then
      DxRaiseInvalid('存在しない日です', COM_E_NO_SUCH_DATE);
    Result := ToCode(DxDateOf(DxToOrd(Y, M, D)), Rule);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_YMD_TO_CODE, [Text, Rule]);
      raise;
    end;
  end;
end;

class function TDateCalc.FormatWithRule(const ADate: TUniDate; Style, Rule: Int64): UnicodeString;
var
  N, Y, EY: Int64;
  G, M, D: Integer;
  E: TDxEra;
begin
  try
    N := DxOrdOf(ADate);
    DxEraIndexOfOrd(N);                              // 1873〜2099 年の外は RANGE（Style・Rule より先）
    if (Style < 0) or (Style > 3) then
      DxRaiseInvalid('style は 0〜3 です', COM_E_BAD_ENUM);
    NeedRule(Rule);
    G := CodeEraIndex(N, Rule);
    E := DxEra(G);
    DxFromOrd(N, Y, M, D);
    EY := Y - DxYearOf(E.First) + 1;
    case Style of
      0:
        if EY = 1 then
          Result := E.Name + '元年' + IntStr(M) + '月' + IntStr(D) + '日'
        else
          Result := E.Name + IntStr(EY) + '年' + IntStr(M) + '月' + IntStr(D) + '日';
      1: Result := E.Name + IntStr(EY) + '年' + IntStr(M) + '月' + IntStr(D) + '日';
      2: Result := E.Letter + IntStr(EY) + '.' + IntStr(M) + '.' + IntStr(D);
    else
      Result := E.Letter + PadInt(EY, 2) + '.' + PadInt(M, 2) + '.' + PadInt(D, 2);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_FORMAT_WITH_RULE, [LkDate, Style, Rule]);
      raise;
    end;
  end;
end;

class function TDateCalc.Eras: TCalcTable;
var
  I: Integer;
  E: TDxEra;
begin
  Result := nil;
  SetLength(Result, DX_ERA_COUNT);
  for I := 0 to DX_ERA_COUNT - 1 do
  begin
    E := DxEra(I);
    SetLength(Result[I], 4);
    Result[I][0] := E.Name;
    Result[I][1] := E.Letter;
    Result[I][2] := DxFmtDate(E.First);
    if E.HasLast then
      Result[I][3] := DxFmtDate(E.Last)
    else
      Result[I][3] := '';
  end;
end;

class function TDateCalc.ToSeireki(const Era: UnicodeString; Year: Int64): Int64;
var
  Idx: Integer;
  E: TDxEra;
begin
  try
    Idx := EraByName(Era);
    if (Idx < 0) or (Year < 1) then
      DxRaiseInvalid('元号か年が不正です', DATES_CALC_E_BAD_ERA_NAME_OR_YEAR);
    E := DxEra(Idx);
    if Year > BIG then
      DxRaiseRange('和暦は 1873〜2099 年だけです', DATES_E_WAREKI_OUT_OF_RANGE);
    Result := DxYearOf(E.First) + Year - 1;
    if E.HasLast and (Result > DxYearOf(E.Last)) then
      DxRaiseInvalid('その元号にない年です', DATES_CALC_E_NO_SUCH_ERA_YEAR);
    if (Result < DX_WAREKI_MIN_YEAR) or (Result > DX_WAREKI_MAX_YEAR) then
      DxRaiseRange('和暦は 1873〜2099 年だけです', DATES_E_WAREKI_OUT_OF_RANGE);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_TO_SEIREKI, [Era, Year]);
      raise;
    end;
  end;
end;

class function TDateCalc.EtoOfYear(Year: Int64): UnicodeString;
var
  I: Integer;
begin
  try
    DxNeedYear(Year);
    I := Integer(DxFloorMod(Year - 4, 60));          // 4 年が甲子
    Result := Copy(STEMS, I mod 10 + 1, 1) + Copy(BRANCHES, I mod 12 + 1, 1);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ETO_OF_YEAR, [Year]);
      raise;
    end;
  end;
end;

class function TDateCalc.EtoOfDay(const ADate: TUniDate): UnicodeString;
var
  I: Integer;
begin
  try
    // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
    I := Integer((DxOrdOf(ADate) + 1721425 + 49) mod 60);
    Result := Copy(STEMS, I mod 10 + 1, 1) + Copy(BRANCHES, I mod 12 + 1, 1);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CALC_ETO_OF_DAY, [LkDate]);
      raise;
    end;
  end;
end;

class function TDateCalc.SchoolGrade(const Birth, OnDate: TUniDate): Int64;
var
  B, O, SchoolYear, Entry, G, By, Oy: Int64;
  Bm, Bd, Om, Od: Integer;
begin
  try
    B := DxOrdOf(Birth);
    O := DxOrdOf(OnDate);
    if O < B then
      DxRaiseInvalid('基準日が生年月日より前です', DATES_E_BASE_BEFORE_BIRTH);
    DxFromOrd(B, By, Bm, Bd);
    DxFromOrd(O, Oy, Om, Od);
    if Om >= 4 then
      SchoolYear := Oy
    else
      SchoolYear := Oy - 1;
    if (Bm < 4) or ((Bm = 4) and (Bd <= 1)) then
      Entry := By + 6
    else
      Entry := By + 7;
    G := SchoolYear - Entry + 1;
    if G < 1 then
      Result := 0
    else if G > 12 then
      Result := 13
    else
      Result := G;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AGES_SCHOOL_GRADE, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

initialization
  GHolLock := TCriticalSection.Create;

finalization
  GHolLock.Free;

end.
