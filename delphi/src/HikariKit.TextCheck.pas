{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 文字の検査・文字の整えのモジュール（text_check。Python 版 hikarikit.text_check の Object Pascal 版）。
  既存の HikariKit.Text とは別のモジュール。文字の位置は「文字（コードポイント）の 0 始まり」。
  依存: HikariKit.Encoding（CP932 の表。検査の 3 関数だけ）。仕様は docs/text-check.md。 }
unit HikariKit.TextCheck;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  { 文字の検査（関数 id text_check.kind.*） }
  TKind = class
  public
    class function IsZenkakuKana(const S: UnicodeString; Flags: Int64): Boolean;
    class function IsHankakuKana(const S: UnicodeString; Flags: Int64): Boolean;
    class function IsHiragana(const S: UnicodeString; Flags: Int64): Boolean;
    class function IsAlnum(const S: UnicodeString; Width: Int64): Boolean;
    class function IsDigits(const S: UnicodeString; Width: Int64): Boolean;
    class function FindPlatformDependent(const S: UnicodeString): Int64;
    class function JisLevel(const Ch: UnicodeString): Int64;
    class function IsJisX0208(const S: UnicodeString; MaxLevel: Int64; SingleByte: Boolean): Boolean;
    class function FindNonBmp(const S: UnicodeString): Int64;
    class function CountNonBmp(const S: UnicodeString): Int64;
    class function FindControl(const S: UnicodeString; Flags: Int64): Int64;
    class function IsPostalCode(const S: UnicodeString; Style: Int64): Boolean;
    class function FormatPostalCode(const S: UnicodeString; Hyphen: Boolean): UnicodeString;
    class function IsEmail(const S: UnicodeString; Legacy: Boolean): Boolean;
    class function IsKanaName(const S: UnicodeString; Kind, Sep: Int64): Boolean;
  end;

  { 文字の整え（関数 id text_check.clean.*） }
  TClean = class
  public
    class function Trim(const S: UnicodeString; Scope, Mode: Int64): UnicodeString;
    class function SqueezeSpaces(const S: UnicodeString; Scope, Keep: Int64): UnicodeString;
    class function NormalizeNewline(const S: UnicodeString; Style: Int64): UnicodeString;
    class function HasBom(const S: UnicodeString): Boolean;
    class function StripBom(const S: UnicodeString): UnicodeString;
    class function AddBom(const S: UnicodeString): UnicodeString;
    class function RemoveControl(const S: UnicodeString; Flags: Int64): UnicodeString;
  end;

implementation

uses
  HikariKit.Encoding, HikariKit.ComErrorCodes, HikariKit.TextCheck.ErrorCodes;

const
  SPACE_FULL = $3000;
  SPACE_HALF = $20;

function IsWsSpaces(O: Integer): Boolean;
begin
  Result := (O = $20) or (O = $3000) or (O = $A0) or (O = $09);
end;

function IsWsAll(O: Integer): Boolean;
begin
  Result := ((O >= 9) and (O <= 13)) or (O = $20) or (O = $85) or (O = $A0) or (O = $1680) or (O = $2028) or
    (O = $2029) or (O = $202F) or (O = $205F) or (O = $3000) or ((O >= $2000) and (O <= $200A));
end;

function IsInvisible(O: Integer): Boolean;
begin
  Result := (O = $AD) or (O = $061C) or (O = $180E) or (O = $FEFF) or ((O >= $200B) and (O <= $200F)) or
    ((O >= $202A) and (O <= $202E)) or ((O >= $2060) and (O <= $2064)) or ((O >= $2066) and (O <= $206F));
end;

function ZKana(O: Integer): Boolean;
begin
  Result := ((O >= $30A1) and (O <= $30FA)) or ((O >= $30FC) and (O <= $30FE));
end;

function HKana(O: Integer): Boolean;
begin
  Result := (O >= $FF66) and (O <= $FF9F);
end;

function Hira(O: Integer): Boolean;
begin
  Result := ((O >= $3041) and (O <= $3096)) or (O = $309D) or (O = $309E) or (O = $30FC);
end;

procedure FlagsOk(Flags, Mx: Int64);
begin
  if (Flags < 0) or (Flags > Mx) then
    RaiseInvalid('flags が不正です', TEXT_CHECK_E_BAD_FLAGS);
end;

function AlnumCh(O: Integer; Width: Int64; Letters: Boolean): Boolean;
var
  Half, Full: Boolean;
begin
  Half := ((O >= $30) and (O <= $39)) or (Letters and (((O >= $41) and (O <= $5A)) or ((O >= $61) and (O <= $7A))));
  Full := ((O >= $FF10) and (O <= $FF19)) or (Letters and (((O >= $FF21) and (O <= $FF3A)) or
    ((O >= $FF41) and (O <= $FF5A))));
  if Width = 0 then
    Result := Half
  else if Width = 1 then
    Result := Full
  else
    Result := Half or Full;
end;

{ CP932 の 2 バイトのコード。無い・1 バイト文字は -1 }
function Code2(CP: Integer): Integer;
var
  B1, B2: Integer;
begin
  if Cp932EncodeChar(CP, B1, B2) = 2 then
    Result := (B1 shl 8) or B2
  else
    Result := -1;
end;

function Level(CP: Integer): Integer;
var
  Code, Lead, Trail, Row: Integer;
begin
  if (CP < $80) or ((CP >= $FF61) and (CP <= $FF9F)) then
  begin
    Result := 0;
    Exit;
  end;
  Code := Code2(CP);
  if Code < 0 then
  begin
    Result := -1;
    Exit;
  end;
  Lead := Code shr 8;
  Trail := Code and $FF;
  if Lead <= $9F then
    Row := (Lead - $81) * 2 + 1
  else
    Row := (Lead - $C1) * 2 + 1;
  if Trail >= $9F then
    Inc(Row);
  if (Row >= 1) and (Row <= 8) then
    Result := 1
  else if (Row >= 16) and (Row <= 47) then
    Result := 2
  else if (Row >= 48) and (Row <= 84) then
    Result := 3
  else
    Result := 4;
end;

function IsCtl(O: Integer; Flags: Int64): Boolean;
begin
  Result := False;
  if ((Flags and 1) <> 0) and ((((O >= 0) and (O <= $1F)) and (O <> 9) and (O <> 10) and (O <> 13)) or (O = $7F) or
    ((O >= $80) and (O <= $9F))) then
    Result := True
  else if ((Flags and 2) <> 0) and ((O = 9) or (O = 10) or (O = 13)) then
    Result := True
  else if ((Flags and 4) <> 0) and IsInvisible(O) then
    Result := True
  else if ((Flags and 8) <> 0) and (((O >= $E000) and (O <= $F8FF)) or ((O >= $F0000) and (O <= $FFFFD)) or
    ((O >= $100000) and (O <= $10FFFD))) then
    Result := True;
end;

{ 郵便番号の数字 7 桁。形が合わなければ '' }
function PostalDigits(const S: UnicodeString; Style: Int64): UnicodeString;
var
  I: Integer;
begin
  if (Style < 0) or (Style > 2) then
    RaiseInvalid('形の番号が不正です', COM_E_BAD_ENUM);
  Result := '';
  if (Length(S) = 8) and (S[4] = '-') and ((Style = 0) or (Style = 2)) then
    Result := Copy(S, 1, 3) + Copy(S, 5, 4)
  else if (Length(S) = 7) and ((Style = 1) or (Style = 2)) then
    Result := S
  else
    Exit;
  for I := 1 to Length(Result) do
    if (Result[I] < '0') or (Result[I] > '9') then
    begin
      Result := '';
      Exit;
    end;
end;

{ ---- TKind ---- }

class function TKind.IsZenkakuKana(const S: UnicodeString; Flags: Int64): Boolean;
var
  Cps: TUniCodePoints;
  I, O: Integer;
begin
  try
    FlagsOk(Flags, 3);
    Result := False;
    if S = '' then
      Exit;
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
    begin
      O := Cps[I];
      if ZKana(O) then
        Continue;
      if ((Flags and 1) <> 0) and ((O = SPACE_FULL) or (O = SPACE_HALF)) then
        Continue;
      if ((Flags and 2) <> 0) and (O = $30FB) then
        Continue;
      Exit;
    end;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_ZENKAKU_KANA, [S, Flags]);
      raise;
    end;
  end;
end;

class function TKind.IsHankakuKana(const S: UnicodeString; Flags: Int64): Boolean;
var
  Cps: TUniCodePoints;
  I, O: Integer;
begin
  try
    FlagsOk(Flags, 7);
    Result := False;
    if S = '' then
      Exit;
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
    begin
      O := Cps[I];
      if HKana(O) then
        Continue;
      if ((Flags and 1) <> 0) and (O = SPACE_HALF) then
        Continue;
      if ((Flags and 2) <> 0) and (O = $FF65) then
        Continue;
      if ((Flags and 4) <> 0) and (O >= $FF61) and (O <= $FF64) then
        Continue;
      Exit;
    end;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_HANKAKU_KANA, [S, Flags]);
      raise;
    end;
  end;
end;

class function TKind.IsHiragana(const S: UnicodeString; Flags: Int64): Boolean;
var
  Cps: TUniCodePoints;
  I, O: Integer;
begin
  try
    FlagsOk(Flags, 3);
    Result := False;
    if S = '' then
      Exit;
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
    begin
      O := Cps[I];
      if Hira(O) then
        Continue;
      if ((Flags and 1) <> 0) and ((O = SPACE_FULL) or (O = SPACE_HALF)) then
        Continue;
      if ((Flags and 2) <> 0) and (O = $30FB) then
        Continue;
      Exit;
    end;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_HIRAGANA, [S, Flags]);
      raise;
    end;
  end;
end;

class function TKind.IsAlnum(const S: UnicodeString; Width: Int64): Boolean;
var
  Cps: TUniCodePoints;
  I: Integer;
begin
  try
    if (Width < 0) or (Width > 2) then
      RaiseInvalid('幅の番号が不正です', COM_E_BAD_ENUM);
    Result := False;
    if S = '' then
      Exit;
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
      if not AlnumCh(Cps[I], Width, True) then
        Exit;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_ALNUM, [S, Width]);
      raise;
    end;
  end;
end;

class function TKind.IsDigits(const S: UnicodeString; Width: Int64): Boolean;
var
  Cps: TUniCodePoints;
  I: Integer;
begin
  try
    if (Width < 0) or (Width > 2) then
      RaiseInvalid('幅の番号が不正です', COM_E_BAD_ENUM);
    Result := False;
    if S = '' then
      Exit;
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
      if not AlnumCh(Cps[I], Width, False) then
        Exit;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_DIGITS, [S, Width]);
      raise;
    end;
  end;
end;

class function TKind.FindPlatformDependent(const S: UnicodeString): Int64;
var
  Cps: TUniCodePoints;
  I, C, L: Integer;
begin
  Cps := ToCodePoints(S);
  for I := 0 to High(Cps) do
  begin
    C := Code2(Cps[I]);
    if C >= 0 then
    begin
      L := C shr 8;
      if (L = $87) or (L = $FA) or (L = $FB) or (L = $FC) then
      begin
        Result := I;
        Exit;
      end;
    end;
  end;
  Result := -1;
end;

class function TKind.JisLevel(const Ch: UnicodeString): Int64;
var
  Cps: TUniCodePoints;
begin
  try
    Cps := ToCodePoints(Ch);
    if Length(Cps) <> 1 then
      RaiseInvalid('1 文字ではありません', TEXT_CHECK_E_NOT_ONE_CHAR);
    Result := Level(Cps[0]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_JIS_LEVEL, [Ch]);
      raise;
    end;
  end;
end;

class function TKind.IsJisX0208(const S: UnicodeString; MaxLevel: Int64; SingleByte: Boolean): Boolean;
var
  Cps: TUniCodePoints;
  I, Lv: Integer;
begin
  try
    if (MaxLevel <> 1) and (MaxLevel <> 2) then
      RaiseInvalid('水準が不正です', TEXT_CHECK_E_BAD_LEVEL);
    Result := False;
    if S = '' then
      Exit;
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
    begin
      Lv := Level(Cps[I]);
      if Lv = 0 then
      begin
        if not SingleByte then
          Exit;
      end
      else if (Lv = 1) or (Lv = 2) then
      else if Lv = 3 then
      begin
        if MaxLevel < 2 then
          Exit;
      end
      else
        Exit;
    end;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_JIS_X0208, [S, MaxLevel, SingleByte]);
      raise;
    end;
  end;
end;

class function TKind.FindNonBmp(const S: UnicodeString): Int64;
var
  Cps: TUniCodePoints;
  I: Integer;
begin
  Cps := ToCodePoints(S);
  for I := 0 to High(Cps) do
    if Cps[I] >= $10000 then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

class function TKind.CountNonBmp(const S: UnicodeString): Int64;
var
  Cps: TUniCodePoints;
  I: Integer;
begin
  Cps := ToCodePoints(S);
  Result := 0;
  for I := 0 to High(Cps) do
    if Cps[I] >= $10000 then
      Inc(Result);
end;

class function TKind.FindControl(const S: UnicodeString; Flags: Int64): Int64;
var
  Cps: TUniCodePoints;
  I: Integer;
begin
  try
    FlagsOk(Flags, 15);
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
      if IsCtl(Cps[I], Flags) then
      begin
        Result := I;
        Exit;
      end;
    Result := -1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_FIND_CONTROL, [S, Flags]);
      raise;
    end;
  end;
end;

class function TKind.IsPostalCode(const S: UnicodeString; Style: Int64): Boolean;
begin
  try
    Result := PostalDigits(S, Style) <> '';
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_POSTAL_CODE, [S, Style]);
      raise;
    end;
  end;
end;

class function TKind.FormatPostalCode(const S: UnicodeString; Hyphen: Boolean): UnicodeString;
var
  D: UnicodeString;
begin
  try
    D := PostalDigits(S, 2);
    if D = '' then
      RaiseInvalid('郵便番号の形ではありません', TEXT_CHECK_E_BAD_POSTAL_FORMAT);
    if Hyphen then
      Result := Copy(D, 1, 3) + '-' + Copy(D, 4, 4)
    else
      Result := D;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_FORMAT_POSTAL_CODE, [S, Hyphen]);
      raise;
    end;
  end;
end;

function IsAtext(C: WideChar): Boolean;
begin
  Result := ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or ((C >= '0') and (C <= '9')) or
    (Pos(C, '!#$%&''*+-/=?^_`{|}~') > 0);
end;

function IsLabelCh(C: WideChar): Boolean;
begin
  Result := ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or ((C >= '0') and (C <= '9')) or (C = '-');
end;

class function TKind.IsEmail(const S: UnicodeString; Legacy: Boolean): Boolean;
var
  Cps: TUniCodePoints;
  At, I, J, Start, Cnt, NLabels: Integer;
  Local, Domain, Lb, Last: UnicodeString;
  Labels: TUniStringArray;
  AllDig: Boolean;
begin
  Result := False;
  Cps := ToCodePoints(S);
  Cnt := 0;
  At := 0;
  for I := 1 to Length(S) do
    if S[I] = '@' then
    begin
      Inc(Cnt);
      At := I;
    end;
  if (Cnt <> 1) or (Length(Cps) > 254) then
    Exit;
  Local := Copy(S, 1, At - 1);
  Domain := Copy(S, At + 1, MaxInt);
  if (CodePointCount(Local) < 1) or (CodePointCount(Local) > 64) or (CodePointCount(Domain) < 1) or
    (CodePointCount(Domain) > 253) then
    Exit;
  for I := 1 to Length(Local) do
    if (Local[I] <> '.') and not IsAtext(Local[I]) then
      Exit;
  if not Legacy then
    if (Local[1] = '.') or (Local[Length(Local)] = '.') or (Pos('..', Local) > 0) then
      Exit;
  Labels := SplitChar(Domain, '.');
  NLabels := Length(Labels);
  if NLabels < 2 then
    Exit;
  for J := 0 to NLabels - 1 do
  begin
    Lb := Labels[J];
    if (Length(Lb) < 1) or (Length(Lb) > 63) or (Lb[1] = '-') or (Lb[Length(Lb)] = '-') then
      Exit;
    for I := 1 to Length(Lb) do
      if not IsLabelCh(Lb[I]) then
        Exit;
  end;
  Last := Labels[NLabels - 1];
  AllDig := True;
  for I := 1 to Length(Last) do
    if (Last[I] < '0') or (Last[I] > '9') then
      AllDig := False;
  Start := 0;
  if Start = 1 then;
  Result := not AllDig;
end;

class function TKind.IsKanaName(const S: UnicodeString; Kind, Sep: Int64): Boolean;
var
  Cps: TUniCodePoints;
  Spaces: array of Integer;
  I, Idx: Integer;

  function Ok(O: Integer): Boolean;
  begin
    case Kind of
      0: Result := ZKana(O);
      1: Result := HKana(O);
    else
      Result := Hira(O);
    end;
  end;

  function Part(From, To_: Integer): Boolean;
  var
    K: Integer;
  begin
    Result := To_ > From;
    for K := From to To_ - 1 do
      if not Ok(Cps[K]) then
      begin
        Result := False;
        Exit;
      end;
  end;

begin
  try
    if (Kind < 0) or (Kind > 2) or (Sep < 0) or (Sep > 2) then
      RaiseInvalid('種類・区切りの番号が不正です', COM_E_BAD_ENUM);
    Cps := ToCodePoints(S);
    Spaces := nil;
    for I := 0 to High(Cps) do
      if (Cps[I] = SPACE_HALF) or (Cps[I] = SPACE_FULL) then
      begin
        SetLength(Spaces, Length(Spaces) + 1);
        Spaces[High(Spaces)] := I;
      end;
    if Length(Spaces) = 0 then
    begin
      Result := ((Sep = 1) or (Sep = 2)) and Part(0, Length(Cps));
      Exit;
    end;
    if (Length(Spaces) <> 1) or (Sep = 1) then
    begin
      Result := False;
      Exit;
    end;
    Idx := Spaces[0];
    Result := Part(0, Idx) and Part(Idx + 1, Length(Cps));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_KIND_IS_KANA_NAME, [S, Kind, Sep]);
      raise;
    end;
  end;
end;

{ ---- TClean ---- }

function IsWs(O: Integer; Scope: Int64): Boolean;
begin
  if Scope = 0 then
    Result := IsWsSpaces(O)
  else
    Result := IsWsAll(O);
end;

procedure NeedScope(Scope: Int64);
begin
  if (Scope <> 0) and (Scope <> 1) then
    RaiseInvalid('空白の範囲の番号が不正です', COM_E_BAD_ENUM);
end;

class function TClean.Trim(const S: UnicodeString; Scope, Mode: Int64): UnicodeString;
var
  A, B: Integer;
begin
  try
    NeedScope(Scope);
    if (Mode < 0) or (Mode > 2) then
      RaiseInvalid('取り除く側の番号が不正です', COM_E_BAD_ENUM);
    A := 1;
    B := Length(S);
    if (Mode = 0) or (Mode = 1) then
      while (A <= B) and IsWs(Ord(S[A]), Scope) do
        Inc(A);
    if (Mode = 0) or (Mode = 2) then
      while (B >= A) and IsWs(Ord(S[B]), Scope) do
        Dec(B);
    Result := Copy(S, A, B - A + 1);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLEAN_TRIM, [S, Scope, Mode]);
      raise;
    end;
  end;
end;

class function TClean.SqueezeSpaces(const S: UnicodeString; Scope, Keep: Int64): UnicodeString;
var
  I, J, K: Integer;
  R: UnicodeString;
begin
  try
    NeedScope(Scope);
    if (Keep <> 0) and (Keep <> 1) then
      RaiseInvalid('残し方の番号が不正です', COM_E_BAD_ENUM);
    R := '';
    SetLength(R, Length(S));
    K := 0;
    I := 1;
    while I <= Length(S) do
    begin
      if IsWs(Ord(S[I]), Scope) then
      begin
        J := I;
        while (J <= Length(S)) and IsWs(Ord(S[J]), Scope) do
          Inc(J);
        Inc(K);
        if Keep = 0 then
          R[K] := ' '
        else
          R[K] := S[I];
        I := J;
      end
      else
      begin
        Inc(K);
        R[K] := S[I];
        Inc(I);
      end;
    end;
    SetLength(R, K);
    Result := R;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLEAN_SQUEEZE_SPACES, [S, Scope, Keep]);
      raise;
    end;
  end;
end;

class function TClean.NormalizeNewline(const S: UnicodeString; Style: Int64): UnicodeString;
var
  Nl, R: UnicodeString;
  I, K, L: Integer;
begin
  try
    if (Style < 0) or (Style > 2) then
      RaiseInvalid('改行の番号が不正です', COM_E_BAD_ENUM);
    case Style of
      0: Nl := #13#10;
      1: Nl := #10;
    else
      Nl := #13;
    end;
    L := Length(Nl);
    R := '';
    SetLength(R, Length(S) * 2 + 1);
    K := 0;
    I := 1;
    while I <= Length(S) do
    begin
      if S[I] = #13 then
      begin
        Move(Nl[1], R[K + 1], L * SizeOf(WideChar));
        Inc(K, L);
        if (I < Length(S)) and (S[I + 1] = #10) then
          Inc(I, 2)
        else
          Inc(I);
      end
      else if S[I] = #10 then
      begin
        Move(Nl[1], R[K + 1], L * SizeOf(WideChar));
        Inc(K, L);
        Inc(I);
      end
      else
      begin
        Inc(K);
        R[K] := S[I];
        Inc(I);
      end;
    end;
    SetLength(R, K);
    Result := R;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLEAN_NORMALIZE_NEWLINE, [S, Style]);
      raise;
    end;
  end;
end;

class function TClean.HasBom(const S: UnicodeString): Boolean;
begin
  Result := (Length(S) > 0) and (Ord(S[1]) = $FEFF);
end;

class function TClean.StripBom(const S: UnicodeString): UnicodeString;
begin
  if HasBom(S) then
    Result := Copy(S, 2, MaxInt)
  else
    Result := S;
end;

class function TClean.AddBom(const S: UnicodeString): UnicodeString;
begin
  if HasBom(S) then
    Result := S
  else
    Result := WideChar($FEFF) + S;
end;

class function TClean.RemoveControl(const S: UnicodeString; Flags: Int64): UnicodeString;
var
  Cps: TUniCodePoints;
  Out_: TUniCodePoints;
  I, N: Integer;
begin
  try
    FlagsOk(Flags, 15);
    Cps := ToCodePoints(S);
    Out_ := nil;
    SetLength(Out_, Length(Cps));
    N := 0;
    for I := 0 to High(Cps) do
      if not IsCtl(Cps[I], Flags) then
      begin
        Out_[N] := Cps[I];
        Inc(N);
      end;
    Result := FromCodePoints(Out_, 0, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CLEAN_REMOVE_CONTROL, [S, Flags]);
      raise;
    end;
  end;
end;

end.
