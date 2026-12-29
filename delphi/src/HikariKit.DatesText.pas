{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 日付の読み書きモジュール（dates_text。Python 版 hikarikit.dates_text の Object Pascal 版）。
  いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
  読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
  範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は docs/dates-ext.md。
  全角英数・記号（U+FF01〜U+FF5E）だけ半角にする（Unicode の正規化は使わない）。英字の判定・大文字小文字は ASCII だけ。 }
unit HikariKit.DatesText;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.DatesCalc;

type
  { 日付の読み書き（関数 id dates.text.*）。 }
  TDateText = class
  public
    { FormatRange の書式 }
    const RANGE_SEIREKI = 0;         // 2026年4月1日〜2027年3月31日
    const RANGE_SEIREKI_SHORT = 1;   // 2026年4月1日〜30日（同じ年・月を省く）
    const RANGE_WAREKI = 2;          // 令和8年4月1日〜令和9年3月31日
    const RANGE_WAREKI_SHORT = 3;
    { FormatYearMonth の書式 }
    const YM_SEIREKI = 0;            // 2026年12月
    const YM_WAREKI = 1;             // 令和8年12月
    const YM_ABBR = 2;               // R8.12
    const YM_ABBR_ZERO = 3;          // R08.12

    { 西暦・和暦・漢数字・曜日つきの日付を読んで TUniDate にする }
    class function ParseDate(const AText: UnicodeString): TCalcDate;
    { Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く }
    class function FormatDate(const ADate: TCalcDate; const APattern: UnicodeString): UnicodeString;
    { 期間を文字にする。from が後なら INVALID }
    class function FormatRange(const AFrom, ATo: TCalcDate; Style: Int64 = 0): UnicodeString;
    { 年月を読んで YYYY-MM にする }
    class function ParseYearMonth(const AText: UnicodeString): UnicodeString;
    { YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号） }
    class function FormatYearMonth(const YM: UnicodeString; Style: Int64 = 0): UnicodeString;
  end;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Dates.ErrorCodes, HikariKit.DatesCalc.ErrorCodes, HikariKit.DatesText.ErrorCodes;

const
  WS_CHARS = ' ' + #9 + #13 + #10 + '　';
  KPOS = '〇一二三四五六七八九';
  KALL = '〇一二三四五六七八九十百千';

function IsWs(C: WideChar): Boolean;
begin
  Result := IndexOfChar(WS_CHARS, C) > 0;
end;

function InSet(const SetStr: UnicodeString; C: WideChar): Boolean;
begin
  Result := IndexOfChar(SetStr, C) > 0;
end;

function IsAsciiDigit(C: WideChar): Boolean;
begin
  Result := (C >= '0') and (C <= '9');
end;

{ 全角の記号・英数（U+FF01〜U+FF5E）を半角にする }
function Norm(const Text: UnicodeString): UnicodeString;
var
  I: Integer;
  O: Integer;
begin
  Result := Text;
  for I := 1 to Length(Result) do
  begin
    O := Ord(Result[I]);
    if (O >= $FF01) and (O <= $FF5E) then
      Result[I] := WideChar(O - $FEE0);
  end;
end;

function StripWs(const S: UnicodeString): UnicodeString;
var
  I, J: Integer;
begin
  I := 1;
  J := Length(S);
  while (I <= J) and IsWs(S[I]) do
    Inc(I);
  while (J >= I) and IsWs(S[J]) do
    Dec(J);
  Result := Copy(S, I, J - I + 1);
end;

function StartsAt(const S: UnicodeString; I: Integer; const Sub: UnicodeString): Boolean;
begin
  Result := (I >= 1) and (I + Length(Sub) - 1 <= Length(S)) and (Copy(S, I, Length(Sub)) = Sub);
end;

function AsciiLower(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    if (Result[I] >= 'A') and (Result[I] <= 'Z') then
      Result[I] := WideChar(Ord(Result[I]) + 32);
end;

{ 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0 }
function WeekdayToken(const Tok: UnicodeString): Integer;
var
  I, P: Integer;
  Low: UnicodeString;
begin
  Result := 0;
  if (Length(Tok) = 1) then
  begin
    P := IndexOfChar(DX_WD_KANJI, Tok[1]);
    if P > 0 then
    begin
      Result := P;
      Exit;
    end;
  end;
  if (Length(Tok) = 3) and (Copy(Tok, 2, 2) = '曜日') then
  begin
    P := IndexOfChar(DX_WD_KANJI, Tok[1]);
    if P > 0 then
    begin
      Result := P;
      Exit;
    end;
  end;
  Low := AsciiLower(Tok);
  for I := 0 to 6 do
    if (Low = AsciiLower(DxWdEn3(I))) or (Low = AsciiLower(DxWdEn(I))) then
    begin
      Result := I + 1;
      Exit;
    end;
end;

{ 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE }
function SqueezeWs(const S: UnicodeString): UnicodeString;
var
  I, J: Integer;
  A, B: WideChar;
  AOk, BOk: Boolean;
  Len: Integer;
begin
  Result := '';
  Len := Length(S);
  for I := 1 to Len do
  begin
    if IsWs(S[I]) then
    begin
      if (I > 1) and (I < Len) then
      begin
        A := S[I - 1];
        J := I + 1;
        while (J <= Len) and IsWs(S[J]) do
          Inc(J);
        AOk := IsAsciiDigit(A) or InSet(KALL, A);
        if J <= Len then
        begin
          B := S[J];
          BOk := IsAsciiDigit(B) or InSet(KALL, B);
        end
        else
          BOk := True;
        if AOk and BOk then
          DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
      end;
    end
    else
      Result := Result + S[I];
  end;
end;

{ 末尾の曜日を取り除く。Wd に ISO の曜日（無ければ 0）。かっこつき `(月)` `(月曜日)` `(Mon)` `(Monday)` と、
  かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。英語は大文字小文字を区別しない }
function StripWeekday(const S: UnicodeString; out Wd: Integer): UnicodeString;
var
  P, W: Integer;
begin
  Wd := 0;
  Result := S;
  if (Length(S) > 0) and (S[Length(S)] = ')') then
  begin
    P := Length(S) - 1;
    while (P >= 1) and (S[P] <> '(') do
      Dec(P);
    if P >= 1 then
    begin
      W := WeekdayToken(Copy(S, P + 1, Length(S) - P - 1));
      if W > 0 then
      begin
        Wd := W;
        Result := StripWs(Copy(S, 1, P - 1));
        Exit;
      end;
    end;
  end;
  if (Length(S) >= 3) and (Copy(S, Length(S) - 1, 2) = '曜日') and InSet(DX_WD_KANJI, S[Length(S) - 2]) then
  begin
    Wd := IndexOfChar(DX_WD_KANJI, S[Length(S) - 2]);
    Result := StripWs(Copy(S, 1, Length(S) - 3));
  end;
end;

{ 漢数字の並びの値と形 }
type
  TKanjiForm = record
    Ok: Boolean;
    Value: Int64;
    IsPos: Boolean;      // 〇 の並べ書き（False なら位取り）
    PosLen: Integer;     // 並べ書きの文字数
    HasSen: Boolean;     // 位取りに千があるか
  end;

function KposIndex(C: WideChar): Integer;
begin
  Result := IndexOfChar(KPOS, C) - 1;   // 無ければ -1
end;

function Sat(V: Int64): Int64;
begin
  if V > Int64(1000000000000) then
    Result := Int64(1000000000000)
  else
    Result := V;
end;

function KanjiValue(const Tok: UnicodeString): TKanjiForm;
var
  AllPos: Boolean;
  I, Pos, K: Integer;
  V, Total: Int64;
  Unit1: WideChar;
  Mult: Integer;
const
  UNITS: array[0..2] of WideChar = ('千', '百', '十');
  MULTS: array[0..2] of Integer = (1000, 100, 10);
begin
  Result.Ok := False;
  Result.Value := 0;
  Result.IsPos := False;
  Result.PosLen := 0;
  Result.HasSen := False;
  AllPos := True;
  for I := 1 to Length(Tok) do
    if KposIndex(Tok[I]) < 0 then
    begin
      AllPos := False;
      Break;
    end;
  if AllPos then
  begin
    V := 0;
    for I := 1 to Length(Tok) do
      V := Sat(V * 10 + KposIndex(Tok[I]));
    Result.Ok := True;
    Result.Value := V;
    Result.IsPos := True;
    Result.PosLen := Length(Tok);
    Exit;
  end;
  Pos := 0;
  Total := 0;
  for K := 0 to 2 do
  begin
    Unit1 := UNITS[K];
    Mult := MULTS[K];
    if (Pos + 1 < Length(Tok)) and InSet('一二三四五六七八九', Tok[Pos + 1]) and (Tok[Pos + 2] = Unit1) then
    begin
      Total := Total + KposIndex(Tok[Pos + 1]) * Mult;
      Pos := Pos + 2;
      Result.HasSen := Result.HasSen or (Unit1 = '千');
    end
    else if (Pos < Length(Tok)) and (Tok[Pos + 1] = Unit1) then
    begin
      Total := Total + Mult;
      Pos := Pos + 1;
      Result.HasSen := Result.HasSen or (Unit1 = '千');
    end;
  end;
  if (Pos < Length(Tok)) and InSet('一二三四五六七八九', Tok[Pos + 1]) then
  begin
    Total := Total + KposIndex(Tok[Pos + 1]);
    Pos := Pos + 1;
  end;
  if Pos <> Length(Tok) then
    Exit;
  Result.Ok := True;
  Result.Value := Total;
  Result.IsPos := False;
end;

type
  { 数 1 つ。Kind は 'a'（半角の数字）か 'k'（漢数字）。Form は 'a' では桁数、'k' では漢数字の形 }
  TNum = record
    Found: Boolean;
    Kind: WideChar;
    Value: Int64;
    Digits: Integer;
    KForm: TKanjiForm;
    NextPos: Integer;    // 次の位置（1 始まり）
  end;

{ 位置 I（1 始まり）から数を読む。数でなければ Found = False。漢数字の文法違反は PARSE }
function ReadNum(const S: UnicodeString; I: Integer): TNum;
var
  J: Integer;
begin
  Result.Found := False;
  Result.Kind := 'a';
  Result.Value := 0;
  Result.Digits := 0;
  Result.NextPos := I;
  Result.KForm.Ok := False;
  if I > Length(S) then
    Exit;
  if IsAsciiDigit(S[I]) then
  begin
    J := I;
    while (J <= Length(S)) and IsAsciiDigit(S[J]) do
      Inc(J);
    Result.Found := True;
    Result.Kind := 'a';
    Result.Value := DxDigitsToInt(Copy(S, I, J - I));
    Result.Digits := J - I;
    Result.NextPos := J;
    Exit;
  end;
  if InSet(KALL, S[I]) then
  begin
    J := I;
    while (J <= Length(S)) and InSet(KALL, S[J]) do
      Inc(J);
    Result.KForm := KanjiValue(Copy(S, I, J - I));
    if not Result.KForm.Ok then
      DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
    Result.Found := True;
    Result.Kind := 'k';
    Result.Value := Result.KForm.Value;
    Result.NextPos := J;
  end;
end;

{ 元号の書き出し。元号の番号（無ければ -1）と読んだ長さ }
procedure ReadEraPrefix(const S: UnicodeString; out Idx: Integer; out Len: Integer);
var
  I: Integer;
  E: TDxEra;
  C: WideChar;
begin
  Idx := -1;
  Len := 0;
  for I := 0 to DX_ERA_COUNT - 1 do
    if StartsAt(S, 1, DxEra(I).Name) then
    begin
      Idx := I;
      Len := 2;
      Exit;
    end;
  for I := 0 to DX_ERA_COUNT - 1 do
    if StartsAt(S, 1, DxEra(I).Ch1) then
    begin
      Idx := I;
      Len := 1;
      Exit;
    end;
  if (Length(S) > 0) and (Ord(S[1]) < 128) then
  begin
    C := S[1];
    if (C >= 'a') and (C <= 'z') then
      C := WideChar(Ord(C) - 32);
    if (C >= 'A') and (C <= 'Z') then
      for I := 0 to DX_ERA_COUNT - 1 do
      begin
        E := DxEra(I);
        if UnicodeString(C) = E.Letter then
        begin
          Idx := I;
          Len := 1;
          Exit;
        end;
      end;
  end;
end;

{ 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE） }
function GregYearOk(const T: TNum): Boolean;
begin
  if T.Kind = 'a' then
    Result := T.Digits = 4
  else
    Result := (T.KForm.IsPos and (T.KForm.PosLen = 4)) or (not T.KForm.IsPos and T.KForm.HasSen);
end;

type
  TScan = record
    Era: Integer;       // -1 なら西暦
    Yv: Int64;
    Mv: Int64;
    Dv: Int64;
  end;

{ 日付（年月日）か年月の書き方を読む。意味の検査はしない }
function Scan(const S: UnicodeString; WithDay: Boolean): TScan;
var
  K, I: Integer;
  Gan, Marker: Boolean;
  YKind: WideChar;
  T: TNum;
  Sep: WideChar;
begin
  Result.Era := -1;
  Result.Yv := 0;
  Result.Mv := 0;
  Result.Dv := 0;
  if WithDay and (Length(S) = 8) and DxIsDig(S) then
  begin
    Result.Yv := DxDigitsToInt(Copy(S, 1, 4));
    Result.Mv := DxDigitsToInt(Copy(S, 5, 2));
    Result.Dv := DxDigitsToInt(Copy(S, 7, 2));
    Exit;
  end;
  if (not WithDay) and (Length(S) = 6) and DxIsDig(S) then
  begin
    Result.Yv := DxDigitsToInt(Copy(S, 1, 4));
    Result.Mv := DxDigitsToInt(Copy(S, 5, 2));
    Exit;
  end;
  ReadEraPrefix(S, Result.Era, K);
  I := K + 1;
  Gan := False;
  YKind := 'g';
  if Result.Era >= 0 then
  begin
    if StartsAt(S, I, '元') then
    begin
      Gan := True;
      Result.Yv := 1;
      YKind := 'g';
      Inc(I);
    end
    else
    begin
      T := ReadNum(S, I);
      if not T.Found then
        DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
      if (T.Kind = 'a') and (T.Digits > 3) then
        DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
      YKind := T.Kind;
      Result.Yv := T.Value;
      I := T.NextPos;
    end;
  end
  else
  begin
    T := ReadNum(S, I);
    if (not T.Found) or not GregYearOk(T) then
      DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
    YKind := T.Kind;
    Result.Yv := T.Value;
    I := T.NextPos;
  end;
  if I > Length(S) then
    DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
  Sep := S[I];
  if Sep = '年' then
    Marker := True
  else if InSet('./-', Sep) and (not Gan) and (YKind = 'a') then
    Marker := False                    // 記号の区切りは半角の数だけ
  else
  begin
    Marker := False;
    DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
  end;
  Inc(I);
  T := ReadNum(S, I);
  if (not T.Found) or ((T.Kind = 'a') and (T.Digits > 2)) or ((not Marker) and (T.Kind <> 'a')) then
    DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
  Result.Mv := T.Value;
  I := T.NextPos;
  if Marker then
  begin
    if not StartsAt(S, I, '月') then
      DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
    Inc(I);
    if WithDay then
    begin
      T := ReadNum(S, I);
      if (not T.Found) or ((T.Kind = 'a') and (T.Digits > 2)) then
        DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
      Result.Dv := T.Value;
      I := T.NextPos;
      if not StartsAt(S, I, '日') then
        DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
      Inc(I);
    end;
  end
  else if WithDay then
  begin
    if not StartsAt(S, I, Sep) then
      DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
    T := ReadNum(S, I + 1);
    if (not T.Found) or (T.Kind <> 'a') or (T.Digits > 2) then
      DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
    Result.Dv := T.Value;
    I := T.NextPos;
  end;
  if I <> Length(S) + 1 then
    DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
end;

function ResolveDate(const Sc: TScan): Int64;
var
  E: TDxEra;
  Gy, N: Int64;
begin
  if Sc.Era < 0 then
  begin
    if (Sc.Mv < 1) or (Sc.Mv > 12) or (Sc.Dv < 1) or (Sc.Dv > DxDim(Sc.Yv, Integer(Sc.Mv))) then
      DxRaiseInvalid('不正な値です', COM_E_NO_SUCH_DATE);
    if (Sc.Yv < 1) or (Sc.Yv > 9999) then
      DxRaiseRange('日付が範囲外です', DATES_E_YEAR_OUT_OF_RANGE);
    Result := DxToOrd(Sc.Yv, Integer(Sc.Mv), Integer(Sc.Dv));
    Exit;
  end;
  E := DxEra(Sc.Era);
  if Sc.Yv < 1 then
    DxRaiseInvalid('不正な値です', DATES_E_BAD_ERA_YEAR);
  Gy := DxYearOf(E.First) + Sc.Yv - 1;
  if (Sc.Mv < 1) or (Sc.Mv > 12) or (Sc.Dv < 1) or (Sc.Dv > DxDim(Gy, Integer(Sc.Mv))) then
    DxRaiseInvalid('不正な値です', COM_E_NO_SUCH_DATE);
  N := DxToOrd(Gy, Integer(Sc.Mv), Integer(Sc.Dv));
  if N < DxWarekiMinOrd then
    DxRaiseRange('日付が範囲外です', DATES_E_WAREKI_OUT_OF_RANGE);
  if (N < E.First) or (E.HasLast and (N > E.Last)) then
    DxRaiseInvalid('不正な値です', DATES_E_OUTSIDE_ERA);
  if N > DxWarekiMaxOrd then
    DxRaiseRange('日付が範囲外です', DATES_E_WAREKI_OUT_OF_RANGE);
  Result := N;
end;

function ParseDateOrd(const Text: UnicodeString): Int64;
var
  S: UnicodeString;
  Wd: Integer;
  Sc: TScan;
begin
  S := StripWs(Norm(Text));
  S := StripWeekday(S, Wd);
  if S = '' then
    DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
  S := SqueezeWs(S);
  Sc := Scan(S, True);
  Result := ResolveDate(Sc);
  if (Wd > 0) and (DxIsoWd(Result) <> Wd) then
    DxRaiseInvalid('不正な値です', DATES_TEXT_E_WEEKDAY_MISMATCH);                   // 曜日が日付と合わない
end;

function FmtEraYear(Ey: Int64; Gan: Boolean): UnicodeString;
begin
  if Gan and (Ey = 1) then
    Result := '元'
  else
    Result := IntStr(Ey);
end;

function FormatDateOrd(N: Int64; const Pattern: UnicodeString): UnicodeString;
const
  TOKENS: array[0..15] of UnicodeString = ('yyyy', 'dddd', 'aaaa', 'ddd', 'ggg', 'aaa', 'yy', 'mm', 'dd', 'gg',
    'ee', 'm', 'd', 'g', 'e', 'E');
var
  Y: Int64;
  M, D, Wd, I, J, T, EraIdx: Integer;
  Tok: UnicodeString;
  Found: Boolean;
  Ey: Int64;
  E: TDxEra;
begin
  DxFromOrd(N, Y, M, D);
  Wd := DxIsoWd(N) - 1;
  Result := '';
  I := 1;
  while I <= Length(Pattern) do
  begin
    if Pattern[I] = '"' then
    begin
      J := I + 1;
      while (J <= Length(Pattern)) and (Pattern[J] <> '"') do
        Inc(J);
      if J > Length(Pattern) then
        DxRaiseInvalid('不正な値です', DATES_TEXT_E_UNCLOSED_QUOTE);                // 決め: 閉じていない引用符は INVALID
      Result := Result + Copy(Pattern, I + 1, J - I - 1);
      I := J + 1;
      Continue;
    end;
    Tok := '';
    Found := False;
    for T := 0 to High(TOKENS) do
      if StartsAt(Pattern, I, TOKENS[T]) then
      begin
        Tok := TOKENS[T];
        Found := True;
        Break;
      end;
    if not Found then
    begin
      Result := Result + Pattern[I];
      Inc(I);
      Continue;
    end;
    Inc(I, Length(Tok));
    if Tok = 'yyyy' then
      Result := Result + PadInt(Y, 4)
    else if Tok = 'yy' then
      Result := Result + PadInt(Y mod 100, 2)
    else if Tok = 'm' then
      Result := Result + IntStr(M)
    else if Tok = 'mm' then
      Result := Result + PadInt(M, 2)
    else if Tok = 'd' then
      Result := Result + IntStr(D)
    else if Tok = 'dd' then
      Result := Result + PadInt(D, 2)
    else if Tok = 'dddd' then
      Result := Result + DxWdEn(Wd)
    else if Tok = 'ddd' then
      Result := Result + DxWdEn3(Wd)
    else if Tok = 'aaaa' then
      Result := Result + DxWdKanji(Wd) + '曜日'
    else if Tok = 'aaa' then
      Result := Result + DxWdKanji(Wd)
    else
    begin
      DxEraParts(N, EraIdx, Ey);
      E := DxEra(EraIdx);
      if Tok = 'ggg' then
        Result := Result + E.Name
      else if Tok = 'gg' then
        Result := Result + E.Ch1
      else if Tok = 'g' then
        Result := Result + E.Letter
      else if Tok = 'e' then
        Result := Result + IntStr(Ey)
      else if Tok = 'ee' then
        Result := Result + PadInt(Ey, 2)
      else
        Result := Result + FmtEraYear(Ey, True);
    end;
  end;
end;

function FormatRangeOrd(A, B: Int64; Style: Int64): UnicodeString;
var
  Ay, By, Eya, Eyb: Int64;
  Am, Ad, Bm, Bd, Ea, Eb: Integer;
  Left, Right: UnicodeString;
begin
  if (Style < 0) or (Style > 3) then
    DxRaiseInvalid('不正な値です', COM_E_BAD_ENUM);
  if A > B then
    DxRaiseInvalid('不正な値です', DATES_CALC_E_END_BEFORE_START);
  DxFromOrd(A, Ay, Am, Ad);
  DxFromOrd(B, By, Bm, Bd);
  if (Style = 0) or (Style = 1) then
  begin
    Left := IntStr(Ay) + '年' + IntStr(Am) + '月' + IntStr(Ad) + '日';
    if (Style = 1) and (A = B) then
    begin
      Result := Left;                  // 同じ日なら日付 1 つだけ
      Exit;
    end;
    if (Style = 0) or (Ay <> By) then
      Right := IntStr(By) + '年' + IntStr(Bm) + '月' + IntStr(Bd) + '日'
    else if Am <> Bm then
      Right := IntStr(Bm) + '月' + IntStr(Bd) + '日'
    else
      Right := IntStr(Bd) + '日';
    Result := Left + '〜' + Right;
    Exit;
  end;
  DxEraParts(A, Ea, Eya);
  DxEraParts(B, Eb, Eyb);
  Left := DxEra(Ea).Name + FmtEraYear(Eya, True) + '年' + IntStr(Am) + '月' + IntStr(Ad) + '日';
  if (Style = 3) and (A = B) then
  begin
    Result := Left;
    Exit;
  end;
  if (Style = 2) or (Ea <> Eb) or (Eya <> Eyb) then
    Right := DxEra(Eb).Name + FmtEraYear(Eyb, True) + '年' + IntStr(Bm) + '月' + IntStr(Bd) + '日'
  else if Am <> Bm then
    Right := IntStr(Bm) + '月' + IntStr(Bd) + '日'
  else
    Right := IntStr(Bd) + '日';
  Result := Left + '〜' + Right;
end;

function ParseYearMonthText(const Text: UnicodeString): UnicodeString;
var
  S: UnicodeString;
  Sc: TScan;
  E: TDxEra;
  Gy, First, Last: Int64;
begin
  S := StripWs(Norm(Text));
  S := SqueezeWs(S);
  if (Length(S) > 1) and InSet('分度', S[Length(S)]) then    // 決め: `分` `度` はどの書き方の後ろにもつけてよい
    S := Copy(S, 1, Length(S) - 1);
  if S = '' then
    DxRaiseParse('読み取れません', DATES_TEXT_E_UNREADABLE);
  Sc := Scan(S, False);
  if (Sc.Mv < 1) or (Sc.Mv > 12) then
    DxRaiseInvalid('不正な値です', DATES_CALC_E_BAD_MONTH);
  if Sc.Era < 0 then
  begin
    if (Sc.Yv < 1) or (Sc.Yv > 9999) then
      DxRaiseRange('日付が範囲外です', DATES_E_YEAR_OUT_OF_RANGE);
    Result := DxFmtYm(Sc.Yv, Integer(Sc.Mv));
    Exit;
  end;
  if Sc.Yv < 1 then
    DxRaiseInvalid('不正な値です', DATES_E_BAD_ERA_YEAR);
  E := DxEra(Sc.Era);
  Gy := DxYearOf(E.First) + Sc.Yv - 1;
  First := DxToOrd(Gy, Integer(Sc.Mv), 1);
  Last := DxToOrd(Gy, Integer(Sc.Mv), DxDim(Gy, Integer(Sc.Mv)));
  if Last < DxWarekiMinOrd then
    DxRaiseRange('日付が範囲外です', DATES_E_WAREKI_OUT_OF_RANGE);
  if (Last < E.First) or (E.HasLast and (First > E.Last)) then
    DxRaiseInvalid('不正な値です', DATES_E_OUTSIDE_ERA);                  // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
  if First > DxWarekiMaxOrd then
    DxRaiseRange('日付が範囲外です', DATES_E_WAREKI_OUT_OF_RANGE);
  Result := DxFmtYm(Gy, Integer(Sc.Mv));
end;

function FormatYearMonthText(const YM: UnicodeString; Style: Int64): UnicodeString;
var
  Y, Ey: Int64;
  M, EraIdx: Integer;
  Last: Int64;
  E: TDxEra;
begin
  DxParseYm(YM, Y, M);
  if Style = 0 then
  begin
    Result := IntStr(Y) + '年' + IntStr(M) + '月';
    Exit;
  end;
  if (Style < 1) or (Style > 3) then
    DxRaiseInvalid('不正な値です', COM_E_BAD_ENUM);
  Last := DxToOrd(Y, M, DxDim(Y, M));        // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
  DxEraParts(Last, EraIdx, Ey);
  E := DxEra(EraIdx);
  if Style = 1 then
    Result := E.Name + FmtEraYear(Ey, True) + '年' + IntStr(M) + '月'
  else if Style = 2 then
    Result := E.Letter + IntStr(Ey) + '.' + IntStr(M)
  else
    Result := E.Letter + PadInt(Ey, 2) + '.' + PadInt(M, 2);
end;

{ ---- TDateText ---- }

class function TDateText.ParseDate(const AText: UnicodeString): TCalcDate;
begin
  try
    Result := DxDateOf(ParseDateOrd(AText));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TEXT_PARSE_DATE, [AText]);
      raise;
    end;
  end;
end;

class function TDateText.FormatDate(const ADate: TCalcDate; const APattern: UnicodeString): UnicodeString;
begin
  try
    Result := FormatDateOrd(DxOrdOf(ADate), APattern);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TEXT_FORMAT_DATE, [LkDate, APattern]);
      raise;
    end;
  end;
end;

class function TDateText.FormatRange(const AFrom, ATo: TCalcDate; Style: Int64): UnicodeString;
var
  A, B: Int64;
begin
  try
    A := DxOrdOf(AFrom);
    B := DxOrdOf(ATo);
    Result := FormatRangeOrd(A, B, Style);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TEXT_FORMAT_RANGE, [LkDate, LkDate, Style]);
      raise;
    end;
  end;
end;

class function TDateText.ParseYearMonth(const AText: UnicodeString): UnicodeString;
begin
  try
    Result := ParseYearMonthText(AText);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TEXT_PARSE_YEAR_MONTH, [AText]);
      raise;
    end;
  end;
end;

class function TDateText.FormatYearMonth(const YM: UnicodeString; Style: Int64): UnicodeString;
begin
  try
    Result := FormatYearMonthText(YM, Style);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TEXT_FORMAT_YEAR_MONTH, [YM, Style]);
      raise;
    end;
  end;
end;

end.
