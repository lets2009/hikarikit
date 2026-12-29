{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 日付モジュール（Java 版 com.mileagetechno.hikarikit.date の Object Pascal 版）。
  和暦（TWareki）・祝日（THolidays）・営業日（TBusinessCalendar）・年齢と学年（TAges）。
  日付は年月日だけの TUniDate で扱う（時刻・タイムゾーンに左右されない。浮動小数点は使わない）。
  対応範囲 1873-01-01（和暦）・1955〜2099 年（祝日）。 }
unit HikariKit.Dates;

interface

uses
  SysUtils, HikariKit.Common;

type
  { 日付の例外。Kind で原因の種類（RANGE / INVALID / PARSE）が分かる。 }
  EHikariKitDateError = class(EHikariKitError);

  { 年月日。Year は 1〜9999 を想定。UniDate で作ると存在しない日付を弾く。 }
  TUniDate = record
    Year: Integer;
    Month: Integer;
    Day: Integer;
  end;

  { 元号 }
  TEra = (eraMeiji, eraTaisho, eraShowa, eraHeisei, eraReiwa);

  { 和暦の書式 }
  TWarekiStyle = (
    wsKanji,      // 令和元年5月1日
    wsKanjiNum,   // 令和1年5月1日
    wsAlpha,      // R1.5.1
    wsAlphaPad    // R01.05.01
  );

  { 休みの日を営業日に寄せる方法 }
  TAdjust = (
    adjNone,               // 寄せない
    adjFollowing,          // 翌営業日
    adjPreceding,          // 前営業日
    adjModifiedFollowing,  // 翌営業日。ただし月をまたぐなら前営業日
    adjModifiedPreceding   // 前営業日。ただし月をまたぐなら翌営業日
  );

  TUniDateArray = array of TUniDate;
  TInt64Array = array of Int64;

const
  { 営業日カレンダーの休みの指定（組み合わせて使う） }
  OFF_SAT = $01;      // 土曜
  OFF_SUN = $02;      // 日曜
  OFF_HOLIDAY = $04;  // 祝日・休日
  OFF_YEAREND = $08;  // 12/29〜1/3（官公庁・多くの会社）
  OFF_BANK = $10;     // 12/31〜1/3（銀行）

  { 祝日の対応範囲 }
  HOLIDAY_MIN_YEAR = 1955;
  HOLIDAY_MAX_YEAR = 2099;

// ---- 日付の基本 ------------------------------------------------------------

{ 年月日から日付を作る。存在しない日付は INVALID（例外 EHikariKitDateError） }
function UniDate(Y, M, D: Integer): TUniDate;
function IsLeapYear(Y: Integer): Boolean;
function DaysInMonth(Y, M: Integer): Integer;
{ 1970-01-01 からの日数（それより前は負） }
function DateToDays(const D: TUniDate): Int64;
function DaysToDate(N: Int64): TUniDate;
{ N 日後（負なら前） }
function DatePlusDays(const D: TUniDate; N: Int64): TUniDate;
{ AFrom から ATo までの日数（ATo が後なら正） }
function DateDaysBetween(const AFrom, ATo: TUniDate): Int64;
{ 比較。A が前なら負、同じなら 0、後なら正 }
function DateCompare(const A, B: TUniDate): Integer;
function DateEquals(const A, B: TUniDate): Boolean;
{ 曜日。1=月曜 … 7=日曜（ISO 8601） }
function DateDayOfWeek(const D: TUniDate): Integer;
{ "2026-12-08" の形にする }
function DateToIso(const D: TUniDate): UnicodeString;
{ "2026-12-08" の形を読む。読めなければ PARSE、存在しない日付は INVALID }
function ParseIsoDate(const S: UnicodeString): TUniDate;
{ Delphi の TDateTime との橋渡し（日付の部分だけを使う。計算には使わない） }
function UniDateFromDateTime(const DT: TDateTime): TUniDate;
function UniDateToDateTime(const D: TUniDate): TDateTime;

// ---- 元号 ------------------------------------------------------------------

function EraKanji(E: TEra): UnicodeString;      // '令和'
function EraLetter(E: TEra): WideChar;          // 'R'
function EraStart(E: TEra): TUniDate;           // 元号の始まりの日
function EraCode(E: TEra): Integer;             // C 版の元号番号（明治=1 … 令和=5）

// ---- 営業日の寄せ方 ----------------------------------------------------------

{ C 版などの番号（0〜4）から。範囲外は INVALID }
function AdjustOfCode(Code: Integer): TAdjust;

type
  { 和暦（元号）の変換。対応範囲は 1873-01-01（明治6年）から。
    「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。 }
  TWareki = class
  public
    { 扱う最初の日（1873-01-01） }
    class function MinDate: TUniDate;
    { 日付の元号。範囲外は RANGE }
    class function EraOf(const D: TUniDate): TEra;
    { 和暦の年（元年は 1） }
    class function EraYear(const D: TUniDate): Integer;
    { 元号・和暦年・月・日 → 日付。その元号の期間に無い日付（平成31年5月1日 など）は INVALID }
    class function ToDate(E: TEra; AEraYear, Month, Day: Integer): TUniDate;
    { 和暦の文字列にする }
    class function Format(const D: TUniDate; Style: TWarekiStyle = wsKanji): UnicodeString;
    { 和暦の文字列を読む。令和元年5月1日 / R1.5.1 / r01/05/01 / 令1.5.1 / Ｒ１．５．１ など。
      読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。 }
    class function Parse(const Text: UnicodeString): TUniDate;
  end;

  { 日本の祝日・休日。1955-01-01〜2099-12-31。内閣府の公表済みの年まで全日照合済み。
    それより先は現行法と春分・秋分の近似式による予測。 }
  THolidays = class
  public
    { 祝日・休日の名称。祝日でなければ空文字列。範囲外は RANGE。
      名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。 }
    class function NameOf(const D: TUniDate): UnicodeString;
    { 祝日・休日なら True。範囲外は RANGE }
    class function IsHoliday(const D: TUniDate): Boolean;
  end;

  { 年齢・学年 }
  TAges = class
  public
    { 基準日時点の満年齢（年齢計算ニ関スル法律）。基準日が生年月日より前なら INVALID }
    class function Age(const Birth, OnDate: TUniDate): Integer;
    { 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる }
    class function SchoolEntryYear(const Birth: TUniDate): Integer;
  end;

  { 営業日のカレンダー。値として扱う（コピーしても元は変わらない）。
      Cal := TBusinessCalendar.Government.WithClosedDays(Days);
      D := Cal.AddBusinessDays(UniDate(2026, 12, 25), 3); }
  TBusinessCalendar = record
  private
    FFlags: Integer;
    FClosed: TInt64Array;  // 会社独自の休み（日数の昇順・重複なし）
    function Step(const D: TUniDate; Dir: Integer): TUniDate;
  public
    { OFF_* の組み合わせから作る }
    class function FromFlags(Flags: Integer): TBusinessCalendar; static;
    { 土日祝休み }
    class function Standard: TBusinessCalendar; static;
    { 土日祝と 12/29〜1/3 が休み }
    class function Government: TBusinessCalendar; static;
    { 土日祝と 12/31〜1/3 が休み（銀行） }
    class function Bank: TBusinessCalendar; static;
    { 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す }
    function WithClosedDays(const Days: TUniDateArray): TBusinessCalendar;
    property Flags: Integer read FFlags;
    { 営業日なら True。祝日を見る設定で範囲外の年は RANGE }
    function IsBusinessDay(const D: TUniDate): Boolean;
    { N 営業日後（負なら前）。起点は数えない。N=0 なら起点のまま（Excel の WORKDAY と同じ） }
    function AddBusinessDays(const D: TUniDate; N: Integer): TUniDate;
    { 休みの日を営業日に寄せる。営業日ならそのまま }
    function Adjust(const D: TUniDate; Mode: TAdjust): TUniDate;
    { AFrom〜ATo（両端を含む）の営業日数。AFrom が後なら負（Excel の NETWORKDAYS と同じ） }
    function CountBusinessDays(const AFrom, ATo: TUniDate): Int64;
    { 締め日・支払日の計算（例: 20日締め翌月10日払い）。
      ClosingDay: 締め日（0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末））
      MonthsAfter: 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
      PayDay: 支払日（0 なら月末）  Mode: 支払日が休みのときの寄せ方 }
    function PaymentDate(const D: TUniDate; ClosingDay, MonthsAfter, PayDay: Integer;
      Mode: TAdjust): TUniDate;
    { その月の N 番目の営業日（N=1 で月初の営業日、N=-1 で月末の営業日）。
      N=0 や、営業日の数を超える N は INVALID }
    function NthBusinessDayOfMonth(Year, Month, N: Integer): TUniDate;
    { その月の最初の営業日 }
    function FirstBusinessDayOfMonth(Year, Month: Integer): TUniDate;
    { その月の最後の営業日 }
    function LastBusinessDayOfMonth(Year, Month: Integer): TUniDate;
  end;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Dates.ErrorCodes;

const
  MAX_CONSECUTIVE_OFF = 366;
  MIN_YEAR_SUPPORTED = 1;
  MAX_YEAR_SUPPORTED = 9999;

procedure RaiseDate(Kind: THikariKitErrorKind; const Msg: UnicodeString; const Code: UnicodeString = '');
begin
  raise EHikariKitDateError.CreateCoded(Kind, Code, Msg);
end;

// ---- 日付の基本 ------------------------------------------------------------

function IsLeapYear(Y: Integer): Boolean;
begin
  Result := ((Y mod 4 = 0) and (Y mod 100 <> 0)) or (Y mod 400 = 0);
end;

function DaysInMonth(Y, M: Integer): Integer;
begin
  case M of
    2:
      if IsLeapYear(Y) then
        Result := 29
      else
        Result := 28;
    4, 6, 9, 11: Result := 30;
  else
    Result := 31;
  end;
end;

function RawDate(Y, M, D: Integer): TUniDate;
begin
  Result.Year := Y;
  Result.Month := M;
  Result.Day := D;
end;

function UniDate(Y, M, D: Integer): TUniDate;
begin
  if (M < 1) or (M > 12) or (D < 1) or (D > DaysInMonth(Y, M)) then
    RaiseDate(ukInvalid, 'Invalid date: ' + IntStr(Y) + '-' + IntStr(M) + '-' + IntStr(D), COM_E_NO_SUCH_DATE);
  Result := RawDate(Y, M, D);
end;

function DateToDays(const D: TUniDate): Int64;
var
  Y, Era, Yoe, Doy, Doe: Int64;
  M: Integer;
begin
  Y := D.Year;
  M := D.Month;
  if M <= 2 then
    Y := Y - 1;
  if Y >= 0 then
    Era := Y div 400
  else
    Era := (Y - 399) div 400;
  Yoe := Y - Era * 400;
  if M > 2 then
    Doy := (153 * (M - 3) + 2) div 5 + D.Day - 1
  else
    Doy := (153 * (M + 9) + 2) div 5 + D.Day - 1;
  Doe := Yoe * 365 + Yoe div 4 - Yoe div 100 + Doy;
  Result := Era * 146097 + Doe - 719468;
end;

function DaysToDate(N: Int64): TUniDate;
var
  Z, Era, Doe, Yoe, Y, Doy, Mp: Int64;
  M, Dd: Integer;
begin
  Z := N + 719468;
  if Z >= 0 then
    Era := Z div 146097
  else
    Era := (Z - 146096) div 146097;
  Doe := Z - Era * 146097;
  Yoe := (Doe - Doe div 1460 + Doe div 36524 - Doe div 146096) div 365;
  Y := Yoe + Era * 400;
  Doy := Doe - (365 * Yoe + Yoe div 4 - Yoe div 100);
  Mp := (5 * Doy + 2) div 153;
  Dd := Integer(Doy - (153 * Mp + 2) div 5 + 1);
  if Mp < 10 then
    M := Integer(Mp + 3)
  else
    M := Integer(Mp - 9);
  if M <= 2 then
    Y := Y + 1;
  Result := RawDate(Integer(Y), M, Dd);
end;

function DatePlusDays(const D: TUniDate; N: Int64): TUniDate;
begin
  Result := DaysToDate(DateToDays(D) + N);
end;

function DateDaysBetween(const AFrom, ATo: TUniDate): Int64;
begin
  Result := DateToDays(ATo) - DateToDays(AFrom);
end;

function DateCompare(const A, B: TUniDate): Integer;
begin
  if A.Year <> B.Year then
    Result := A.Year - B.Year
  else if A.Month <> B.Month then
    Result := A.Month - B.Month
  else
    Result := A.Day - B.Day;
end;

function DateEquals(const A, B: TUniDate): Boolean;
begin
  Result := DateCompare(A, B) = 0;
end;

function DateDayOfWeek(const D: TUniDate): Integer;
var
  R: Int64;
begin
  R := (DateToDays(D) + 3) mod 7;
  if R < 0 then
    R := R + 7;
  Result := Integer(R) + 1;
end;

function DateToIso(const D: TUniDate): UnicodeString;
begin
  Result := PadInt(D.Year, 4) + '-' + PadInt(D.Month, 2) + '-' + PadInt(D.Day, 2);
end;

function ParseIsoDate(const S: UnicodeString): TUniDate;
var
  Y, M, D: Int64;
begin
  if (Length(S) <> 10) or (S[5] <> '-') or (S[8] <> '-')
    or not TryParseInt(Copy(S, 1, 4), Y) or not TryParseInt(Copy(S, 6, 2), M)
    or not TryParseInt(Copy(S, 9, 2), D) then
    RaiseDate(ukParse, 'Cannot parse date: ' + S);
  Result := UniDate(Integer(Y), Integer(M), Integer(D));
end;

function UniDateFromDateTime(const DT: TDateTime): TUniDate;
var
  Y, M, D: Word;
begin
  DecodeDate(DT, Y, M, D);
  Result := RawDate(Y, M, D);
end;

function UniDateToDateTime(const D: TUniDate): TDateTime;
begin
  Result := EncodeDate(D.Year, D.Month, D.Day);
end;

// ---- 元号 ------------------------------------------------------------------

function EraKanji(E: TEra): UnicodeString;
begin
  case E of
    eraMeiji: Result := '明治';
    eraTaisho: Result := '大正';
    eraShowa: Result := '昭和';
    eraHeisei: Result := '平成';
  else
    Result := '令和';
  end;
end;

function EraLetter(E: TEra): WideChar;
begin
  case E of
    eraMeiji: Result := 'M';
    eraTaisho: Result := 'T';
    eraShowa: Result := 'S';
    eraHeisei: Result := 'H';
  else
    Result := 'R';
  end;
end;

function EraStart(E: TEra): TUniDate;
begin
  case E of
    eraMeiji: Result := RawDate(1868, 1, 25);
    eraTaisho: Result := RawDate(1912, 7, 30);
    eraShowa: Result := RawDate(1926, 12, 25);
    eraHeisei: Result := RawDate(1989, 1, 8);
  else
    Result := RawDate(2019, 5, 1);
  end;
end;

function EraCode(E: TEra): Integer;
begin
  Result := Ord(E) + 1;
end;

function AdjustOfCode(Code: Integer): TAdjust;
begin
  if (Code < 0) or (Code > Ord(High(TAdjust))) then
    RaiseDate(ukInvalid, 'Invalid adjust code: ' + IntStr(Code), COM_E_BAD_ENUM);
  Result := TAdjust(Code);
end;

// ---- 和暦 ------------------------------------------------------------------

function ShortKanji(E: TEra): UnicodeString;
begin
  case E of
    eraMeiji: Result := '明';
    eraTaisho: Result := '大';
    eraShowa: Result := '昭';
    eraHeisei: Result := '平';
  else
    Result := '令';
  end;
end;

class function TWareki.MinDate: TUniDate;
begin
  Result := RawDate(1873, 1, 1);
end;

class function TWareki.EraOf(const D: TUniDate): TEra;
var
  E: TEra;
begin
  if DateCompare(D, MinDate) < 0 then
    RaiseDate(ukRange, 'Dates before 1873-01-01 are not supported', DATES_E_WAREKI_OUT_OF_RANGE);
  Result := eraMeiji;
  for E := High(TEra) downto Low(TEra) do
    if DateCompare(D, EraStart(E)) >= 0 then
    begin
      Result := E;
      Exit;
    end;
end;

class function TWareki.EraYear(const D: TUniDate): Integer;
begin
  Result := D.Year - EraStart(EraOf(D)).Year + 1;
end;

class function TWareki.ToDate(E: TEra; AEraYear, Month, Day: Integer): TUniDate;
var
  Y: Integer;
  Name: UnicodeString;
begin
  Name := EraKanji(E) + IntStr(AEraYear) + '年' + IntStr(Month) + '月' + IntStr(Day) + '日';
  if (AEraYear < 1) or (AEraYear > 9999 - EraStart(E).Year + 1) then
    RaiseDate(ukInvalid, 'Invalid era year', DATES_E_BAD_ERA_YEAR);
  Y := EraStart(E).Year + AEraYear - 1;
  if (Month < 1) or (Month > 12) or (Day < 1) or (Day > DaysInMonth(Y, Month)) then
    RaiseDate(ukInvalid, 'Nonexistent date', COM_E_NO_SUCH_DATE);
  Result := RawDate(Y, Month, Day);
  if DateCompare(Result, MinDate) < 0 then
    RaiseDate(ukRange, 'Dates before 1873-01-01 are not supported', DATES_E_WAREKI_OUT_OF_RANGE);
  if EraOf(Result) <> E then
    RaiseDate(ukInvalid, 'Outside the era', DATES_E_OUTSIDE_ERA);
end;

class function TWareki.Format(const D: TUniDate; Style: TWarekiStyle): UnicodeString;
var
  E: TEra;
  Ey: Integer;
begin
  try
    E := EraOf(D);
    Ey := EraYear(D);
    case Style of
      wsKanji:
        begin
          Result := EraKanji(E);
          if Ey = 1 then
            Result := Result + '元'
          else
            Result := Result + IntStr(Ey);
          Result := Result + '年' + IntStr(D.Month) + '月' + IntStr(D.Day) + '日';
        end;
      wsKanjiNum:
        Result := EraKanji(E) + IntStr(Ey) + '年' + IntStr(D.Month) + '月' + IntStr(D.Day) + '日';
      wsAlpha:
        Result := UnicodeString(EraLetter(E)) + IntStr(Ey) + '.' + IntStr(D.Month) + '.' + IntStr(D.Day);
    else
      Result := UnicodeString(EraLetter(E)) + PadInt(Ey, 2) + '.' + PadInt(D.Month, 2) + '.' + PadInt(D.Day, 2);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_FORMAT, [LkDate, Ord(Style)]);
      raise;
    end;
  end;
end;

{ 全角英数記号→半角、空白を除く }
function NormalizeWareki(const Text: UnicodeString): UnicodeString;
var
  I: Integer;
  C: WideChar;
begin
  Result := '';
  for I := 1 to Length(Text) do
  begin
    C := Text[I];
    if (C = ' ') or (C = #9) or (C = #13) or (C = #10) or (C = #$3000) then
      Continue;
    if (C >= #$FF01) and (C <= #$FF5E) then
      C := WideChar(Ord(C) - $FEE0);
    Result := Result + C;
  end;
end;

{ Pos0（0 始まり）から Sub で始まるか }
function StartsAt(const S, Sub: UnicodeString; Pos0: Integer): Boolean;
begin
  Result := (Length(S) - Pos0 >= Length(Sub)) and (Copy(S, Pos0 + 1, Length(Sub)) = Sub);
end;

procedure RaiseWarekiParse(const Text: UnicodeString);
begin
  RaiseDate(ukParse, 'Cannot read as a Japanese-era date', DATES_E_WAREKI_UNREADABLE);
end;

{ P は 0 始まりの位置。数字を最大 4 桁読む }
function ReadNumber(const S: UnicodeString; var P: Integer; const Original: UnicodeString): Integer;
var
  V, N: Integer;
begin
  V := 0;
  N := 0;
  while (P < Length(S)) and (S[P + 1] >= '0') and (S[P + 1] <= '9') do
  begin
    if N >= 4 then
      RaiseWarekiParse(Original);
    V := V * 10 + (Ord(S[P + 1]) - Ord('0'));
    Inc(P);
    Inc(N);
  end;
  if N = 0 then
    RaiseWarekiParse(Original);
  Result := V;
end;

{ 1=漢字, 2=記号, 0=なし }
function ReadSeparator(const S: UnicodeString; var P: Integer; Kanji: WideChar): Integer;
var
  C: WideChar;
begin
  Result := 0;
  if P >= Length(S) then
    Exit;
  C := S[P + 1];
  if C = Kanji then
  begin
    Inc(P);
    Result := 1;
  end
  else if (C = '.') or (C = '/') or (C = '-') then
  begin
    Inc(P);
    Result := 2;
  end;
end;

class function TWareki.Parse(const Text: UnicodeString): TUniDate;
var
  S: UnicodeString;
  P, Ey, M, D, Sep1, Sep2: Integer;
  Found: Boolean;
  E, EraFound: TEra;
  C: WideChar;
begin
  try
    S := NormalizeWareki(Text);
    { 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える }
    Found := (Length(S) = 7) and (S[1] >= '1') and (S[1] <= '5');
    for P := 2 to Length(S) do
      Found := Found and (S[P] >= '0') and (S[P] <= '9');
    if Found then
      S := EraLetter(TEra(Ord(Low(TEra)) + Ord(S[1]) - Ord('1'))) + Copy(S, 2, 2) + '.' + Copy(S, 4, 2) + '.' + Copy(S, 6, 2);
    P := 0;
    Found := False;
    EraFound := eraMeiji;
    for E := Low(TEra) to High(TEra) do
      if (not Found) and StartsAt(S, EraKanji(E), 0) then
      begin
        EraFound := E;
        Found := True;
        P := Length(EraKanji(E));
      end;
    if not Found then
      for E := Low(TEra) to High(TEra) do
        if (not Found) and StartsAt(S, ShortKanji(E), 0) then
        begin
          EraFound := E;
          Found := True;
          P := 1;
        end;
    if (not Found) and (Length(S) > 0) and (Ord(S[1]) < $80) then
    begin
      C := S[1];
      if (C >= 'a') and (C <= 'z') then
        C := WideChar(Ord(C) - 32);
      for E := Low(TEra) to High(TEra) do
        if (not Found) and (C = EraLetter(E)) then
        begin
          EraFound := E;
          Found := True;
          P := 1;
        end;
    end;
    if not Found then
      RaiseWarekiParse(Text);

    if StartsAt(S, '元', P) then
    begin
      Ey := 1;
      Inc(P);
    end
    else
      Ey := ReadNumber(S, P, Text);
    Sep1 := ReadSeparator(S, P, '年');
    if Sep1 = 0 then
      RaiseWarekiParse(Text);
    M := ReadNumber(S, P, Text);
    Sep2 := ReadSeparator(S, P, '月');
    if (Sep2 = 0) or (Sep1 <> Sep2) then
      RaiseWarekiParse(Text);
    D := ReadNumber(S, P, Text);
    if (Sep1 = 1) and StartsAt(S, '日', P) then
      Inc(P);
    if P <> Length(S) then
      RaiseWarekiParse(Text);
    Result := ToDate(EraFound, Ey, M, D);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WAREKI_PARSE, [Text]);
      raise;
    end;
  end;
end;

// ---- 祝日 ------------------------------------------------------------------

{ 第 N 月曜日の日 }
function NthMonday(Y, M, N: Integer): Integer;
var
  W1: Integer;
begin
  W1 := DateDayOfWeek(RawDate(Y, M, 1));
  Result := 1 + ((8 - W1) mod 7) + 7 * (N - 1);
end;

{ 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。
  元の式の小数を 100 万倍した整数で計算する（浮動小数点を使わない）。 }
function VernalEquinox(Y: Integer): Integer;
var
  V: Int64;
begin
  if Y <= 1979 then
    V := 20835700 + 242194 * Int64(Y - 1980) - 1000000 * Int64((Y - 1983) div 4)
  else
    V := 20843100 + 242194 * Int64(Y - 1980) - 1000000 * Int64((Y - 1980) div 4);
  Result := Integer(V div 1000000);
end;

{ 秋分日 }
function AutumnalEquinox(Y: Integer): Integer;
var
  V: Int64;
begin
  if Y <= 1979 then
    V := 23258800 + 242194 * Int64(Y - 1980) - 1000000 * Int64((Y - 1983) div 4)
  else
    V := 23248800 + 242194 * Int64(Y - 1980) - 1000000 * Int64((Y - 1980) div 4);
  Result := Integer(V div 1000000);
end;

{ 国民の祝日（振替休日・国民の休日を除く）。範囲外の年・祝日でない日は空文字列 }
function National(const Dt: TUniDate): UnicodeString;
var
  Y, D: Integer;
begin
  Result := '';
  Y := Dt.Year;
  if (Y < HOLIDAY_MIN_YEAR) or (Y > HOLIDAY_MAX_YEAR) then
    Exit;
  D := Dt.Day;
  case Dt.Month of
    1:
      begin
        if D = 1 then
          Result := '元日'
        else if ((Y <= 1999) and (D = 15)) or ((Y > 1999) and (D = NthMonday(Y, 1, 2))) then
          Result := '成人の日';
      end;
    2:
      begin
        if (D = 11) and (Y >= 1967) then
          Result := '建国記念の日'
        else if (D = 23) and (Y >= 2020) then
          Result := '天皇誕生日'
        else if (Y = 1989) and (D = 24) then
          Result := '大喪の礼';
      end;
    3:
      if D = VernalEquinox(Y) then
        Result := '春分の日';
    4:
      begin
        if D = 29 then
        begin
          if Y <= 1988 then
            Result := '天皇誕生日'
          else if Y <= 2006 then
            Result := 'みどりの日'
          else
            Result := '昭和の日';
        end
        else if (Y = 1959) and (D = 10) then
          Result := '結婚の儀';
      end;
    5:
      begin
        if D = 3 then
          Result := '憲法記念日'
        else if (D = 4) and (Y >= 2007) then
          Result := 'みどりの日'
        else if D = 5 then
          Result := 'こどもの日'
        else if (Y = 2019) and (D = 1) then
          Result := '休日（祝日扱い）';
      end;
    6:
      if (Y = 1993) and (D = 9) then
        Result := '結婚の儀';
    7:
      begin
        if Y = 2020 then
        begin
          if D = 23 then
            Result := '海の日'
          else if D = 24 then
            Result := 'スポーツの日';
        end
        else if Y = 2021 then
        begin
          if D = 22 then
            Result := '海の日'
          else if D = 23 then
            Result := 'スポーツの日';
        end
        else if (Y >= 1996) and (Y <= 2002) and (D = 20) then
          Result := '海の日'
        else if (Y >= 2003) and (D = NthMonday(Y, 7, 3)) then
          Result := '海の日';
      end;
    8:
      begin
        if Y = 2020 then
        begin
          if D = 10 then
            Result := '山の日';
        end
        else if Y = 2021 then
        begin
          if D = 8 then
            Result := '山の日';
        end
        else if (Y >= 2016) and (D = 11) then
          Result := '山の日';
      end;
    9:
      begin
        if D = AutumnalEquinox(Y) then
          Result := '秋分の日'
        else if (Y >= 1966) and (Y <= 2002) and (D = 15) then
          Result := '敬老の日'
        else if (Y >= 2003) and (D = NthMonday(Y, 9, 3)) then
          Result := '敬老の日';
      end;
    10:
      if (Y <> 2020) and (Y <> 2021) then // 五輪の年は 7 月へ移動
      begin
        if (Y >= 1966) and (Y <= 1999) and (D = 10) then
          Result := '体育の日'
        else if (Y >= 2000) and (D = NthMonday(Y, 10, 2)) then
        begin
          if Y <= 2018 then
            Result := '体育の日'
          else if Y = 2019 then
            Result := '体育の日（スポーツの日）'
          else
            Result := 'スポーツの日';
        end
        else if (Y = 2019) and (D = 22) then
          Result := '休日（祝日扱い）';
      end;
    11:
      begin
        if D = 3 then
          Result := '文化の日'
        else if D = 23 then
          Result := '勤労感謝の日'
        else if (Y = 1990) and (D = 12) then
          Result := '即位礼正殿の儀';
      end;
    12:
      if (D = 23) and (Y >= 1989) and (Y <= 2018) then
        Result := '天皇誕生日';
  end;
end;

class function THolidays.NameOf(const D: TUniDate): UnicodeString;
var
  Furikae, Kokumin, Law2007, Prev, K: TUniDate;
begin
  try
    if (D.Year < HOLIDAY_MIN_YEAR) or (D.Year > HOLIDAY_MAX_YEAR) then
      RaiseDate(ukRange, 'Holidays are supported for ' + IntStr(HOLIDAY_MIN_YEAR) + '-'
        + IntStr(HOLIDAY_MAX_YEAR) + ' only', DATES_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    Furikae := RawDate(1973, 4, 12);
    Kokumin := RawDate(1985, 12, 27);
    Law2007 := RawDate(2007, 1, 1);
    Result := National(D);
    if Result <> '' then
      Exit;
    // 振替休日
    if DateCompare(D, DatePlusDays(Law2007, 1)) >= 0 then
    begin
      K := DatePlusDays(D, -1);
      while National(K) <> '' do
      begin
        if (DateDayOfWeek(K) = 7) and (DateCompare(K, Law2007) >= 0) then
        begin
          Result := '休日';
          Exit;
        end;
        K := DatePlusDays(K, -1);
      end;
    end;
    Prev := DatePlusDays(D, -1);
    if (DateCompare(Prev, Furikae) >= 0) and (DateCompare(Prev, Law2007) < 0)
      and (DateDayOfWeek(Prev) = 7) and (National(Prev) <> '') then
    begin
      Result := '休日';
      Exit;
    end;
    // 国民の休日
    if (DateCompare(D, Kokumin) >= 0) and (National(Prev) <> '')
      and (National(DatePlusDays(D, 1)) <> '') then
      if (DateCompare(D, Law2007) >= 0) or (DateDayOfWeek(D) <> 7) then
      begin
        Result := '休日';
        Exit;
      end;
    Result := '';
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_HOLIDAYS_NAME_OF, [LkDate]);
      raise;
    end;
  end;
end;

class function THolidays.IsHoliday(const D: TUniDate): Boolean;
begin
  try
    Result := NameOf(D) <> '';
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_HOLIDAYS_IS_HOLIDAY, [LkDate]);
      raise;
    end;
  end;
end;

// ---- 年齢・学年 --------------------------------------------------------------

class function TAges.Age(const Birth, OnDate: TUniDate): Integer;
begin
  try
    if DateCompare(OnDate, Birth) < 0 then
      RaiseDate(ukInvalid, 'The reference date is before the birth date', DATES_E_BASE_BEFORE_BIRTH);
    Result := OnDate.Year - Birth.Year;
    if OnDate.Month * 100 + OnDate.Day < Birth.Month * 100 + Birth.Day then
      Dec(Result);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AGES_AGE, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

class function TAges.SchoolEntryYear(const Birth: TUniDate): Integer;
begin
  try
    if Birth.Month * 100 + Birth.Day <= 401 then
      Result := Birth.Year + 6
    else
      Result := Birth.Year + 7;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AGES_SCHOOL_ENTRY_YEAR, [LkDate]);
      raise;
    end;
  end;
end;

// ---- 営業日カレンダー ----------------------------------------------------------

class function TBusinessCalendar.FromFlags(Flags: Integer): TBusinessCalendar;
begin
  Result.FFlags := Flags;
  SetLength(Result.FClosed, 0);
end;

class function TBusinessCalendar.Standard: TBusinessCalendar;
begin
  Result := FromFlags(OFF_SAT or OFF_SUN or OFF_HOLIDAY);
end;

class function TBusinessCalendar.Government: TBusinessCalendar;
begin
  Result := FromFlags(OFF_SAT or OFF_SUN or OFF_HOLIDAY or OFF_YEAREND);
end;

class function TBusinessCalendar.Bank: TBusinessCalendar;
begin
  Result := FromFlags(OFF_SAT or OFF_SUN or OFF_HOLIDAY or OFF_BANK);
end;

function TBusinessCalendar.WithClosedDays(const Days: TUniDateArray): TBusinessCalendar;
var
  All: TInt64Array;
  I, J, N: Integer;
  T: Int64;
begin
  SetLength(All, Length(FClosed) + Length(Days));
  N := 0;
  for I := 0 to High(FClosed) do
  begin
    All[N] := FClosed[I];
    Inc(N);
  end;
  for I := 0 to High(Days) do
  begin
    All[N] := DateToDays(Days[I]);
    Inc(N);
  end;
  // 昇順に並べて重複を除く（挿入ソート）
  for I := 1 to N - 1 do
  begin
    T := All[I];
    J := I - 1;
    while (J >= 0) and (All[J] > T) do
    begin
      All[J + 1] := All[J];
      Dec(J);
    end;
    All[J + 1] := T;
  end;
  Result.FFlags := FFlags;
  SetLength(Result.FClosed, N);
  J := 0;
  for I := 0 to N - 1 do
    if (I = 0) or (All[I] <> All[I - 1]) then
    begin
      Result.FClosed[J] := All[I];
      Inc(J);
    end;
  SetLength(Result.FClosed, J);
end;

function TBusinessCalendar.IsBusinessDay(const D: TUniDate): Boolean;
var
  W, Lo, Hi, Mid: Integer;
  Key: Int64;
begin
  try
    Result := False;
    W := DateDayOfWeek(D);
    if ((FFlags and OFF_SAT) <> 0) and (W = 6) then
      Exit;
    if ((FFlags and OFF_SUN) <> 0) and (W = 7) then
      Exit;
    if ((FFlags and OFF_YEAREND) <> 0)
      and (((D.Month = 12) and (D.Day >= 29)) or ((D.Month = 1) and (D.Day <= 3))) then
      Exit;
    if ((FFlags and OFF_BANK) <> 0)
      and (((D.Month = 12) and (D.Day = 31)) or ((D.Month = 1) and (D.Day <= 3))) then
      Exit;
    if ((FFlags and OFF_HOLIDAY) <> 0) and THolidays.IsHoliday(D) then
      Exit;
    Key := DateToDays(D);
    Lo := 0;
    Hi := High(FClosed);
    while Lo <= Hi do
    begin
      Mid := (Lo + Hi) div 2;
      if FClosed[Mid] = Key then
        Exit;
      if FClosed[Mid] < Key then
        Lo := Mid + 1
      else
        Hi := Mid - 1;
    end;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, [LkDate]);
      raise;
    end;
  end;
end;

function TBusinessCalendar.Step(const D: TUniDate; Dir: Integer): TUniDate;
var
  I: Integer;
begin
  Result := D;
  for I := 1 to MAX_CONSECUTIVE_OFF do
  begin
    Result := DatePlusDays(Result, Dir);
    if (Result.Year < MIN_YEAR_SUPPORTED) or (Result.Year > MAX_YEAR_SUPPORTED) then
      RaiseDate(ukRange, 'The date is out of range', DATES_E_DATE_OUT_OF_RANGE);
    if IsBusinessDay(Result) then
      Exit;
  end;
  RaiseDate(ukInvalid, 'No business day found (too many consecutive days off)', DATES_E_NO_BUSINESS_DAY);
end;

function TBusinessCalendar.AddBusinessDays(const D: TUniDate; N: Integer): TUniDate;
var
  Dir: Integer;
  Cnt, I: Int64;
begin
  try
    if N >= 0 then
      Dir := 1
    else
      Dir := -1;
    Cnt := N;
    if Cnt < 0 then
      Cnt := -Cnt;
    Result := D;
    I := 0;
    while I < Cnt do
    begin
      Result := Step(Result, Dir);
      Inc(I);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, [LkDate, N]);
      raise;
    end;
  end;
end;

function TBusinessCalendar.Adjust(const D: TUniDate; Mode: TAdjust): TUniDate;
var
  F, P: TUniDate;
begin
  try
    if (Mode = adjNone) or IsBusinessDay(D) then
    begin
      Result := D;
      Exit;
    end;
    case Mode of
      adjFollowing: Result := Step(D, 1);
      adjPreceding: Result := Step(D, -1);
      adjModifiedFollowing:
        begin
          F := Step(D, 1);
          if F.Month = D.Month then
            Result := F
          else
            Result := Step(D, -1);
        end;
    else
      begin
        P := Step(D, -1);
        if P.Month = D.Month then
          Result := P
        else
          Result := Step(D, 1);
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BUSINESS_CALENDAR_ADJUST, [LkDate, Ord(Mode)]);
      raise;
    end;
  end;
end;

function TBusinessCalendar.CountBusinessDays(const AFrom, ATo: TUniDate): Int64;
var
  A, B, N, Sign, C: Int64;
begin
  try
    A := DateToDays(AFrom);
    B := DateToDays(ATo);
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
      if IsBusinessDay(DaysToDate(N)) then
        Inc(C);
      Inc(N);
    end;
    Result := C * Sign;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, [LkDate, LkDate]);
      raise;
    end;
  end;
end;

function TBusinessCalendar.PaymentDate(const D: TUniDate; ClosingDay, MonthsAfter, PayDay: Integer;
  Mode: TAdjust): TUniDate;
var
  Y, M, Len, Close, Pd, Total: Integer;
begin
  try
    if (ClosingDay < 0) or ((ClosingDay > 31) and (ClosingDay <> 99)) or (PayDay < 0) or ((PayDay > 31) and (PayDay <> 99)) or (MonthsAfter < 0) or (MonthsAfter > 120) then
      RaiseDate(ukInvalid, 'Invalid closing day or payment day', DATES_E_BAD_PAYMENT_TERMS);
    Len := DaysInMonth(D.Year, D.Month);
    if (ClosingDay = 0) or (ClosingDay > Len) then
      Close := Len
    else
      Close := ClosingDay;
    Total := D.Year * 12 + (D.Month - 1);
    if D.Day > Close then
      Inc(Total);
    Total := Total + MonthsAfter;
    Y := Total div 12;
    M := (Total mod 12) + 1;
    if Y > 9999 then
      RaiseDate(ukRange, 'The date is out of range', DATES_E_DATE_OUT_OF_RANGE);
    Len := DaysInMonth(Y, M);
    if (PayDay = 0) or (PayDay > Len) then
      Pd := Len
    else
      Pd := PayDay;
    Result := Adjust(RawDate(Y, M, Pd), Mode);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, [LkDate, ClosingDay, MonthsAfter, PayDay, Ord(Mode)]);
      raise;
    end;
  end;
end;

function TBusinessCalendar.NthBusinessDayOfMonth(Year, Month, N: Integer): TUniDate;
var
  Len, Count, Target, I, Day: Integer;
  Dt: TUniDate;
begin
  try
    if (N = 0) or (Month < 1) or (Month > 12) then
      RaiseDate(ukInvalid, 'Invalid n or month', DATES_E_BAD_NTH_OR_MONTH);
    if (Year < 1) or (Year > 9999) then
      RaiseDate(ukRange, 'The year is out of range', DATES_E_YEAR_OUT_OF_RANGE);
    Len := DaysInMonth(Year, Month);
    Count := 0;
    Target := Abs(N);
    Result := RawDate(Year, Month, 1);
    for I := 1 to Len do
    begin
      if N > 0 then
        Day := I
      else
        Day := Len + 1 - I;
      Dt := RawDate(Year, Month, Day);
      if IsBusinessDay(Dt) then
      begin
        Inc(Count);
        if Count = Target then
        begin
          Result := Dt;
          Exit;
        end;
      end;
    end;
    RaiseDate(ukInvalid, 'Only ' + IntStr(Count) + ' business days in ' + IntStr(Year) + '-' + IntStr(Month), DATES_E_NOT_ENOUGH_BUSINESS_DAYS);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, [Year, Month, N]);
      raise;
    end;
  end;
end;

function TBusinessCalendar.FirstBusinessDayOfMonth(Year, Month: Integer): TUniDate;
begin
  Result := NthBusinessDayOfMonth(Year, Month, 1);
end;

function TBusinessCalendar.LastBusinessDayOfMonth(Year, Month: Integer): TUniDate;
begin
  Result := NthBusinessDayOfMonth(Year, Month, -1);
end;

end.
