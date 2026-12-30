{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 固定長モジュール（fixed。Python 版 hikarikit.fixed の Object Pascal 版）。
  位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。依存: HikariKit.Encoding（CP932 の表）。仕様は 説明書_固定長モジュール.md。
  項目の定義（spec）は 名前:位置:長さ:種類 を , でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。
  名前が _ で始まる項目は読み飛ばす）。 }
unit HikariKit.Fixed;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TWidth = class
  public
    class function ByteLength(const S: UnicodeString; Other: Int64): Int64;
    class function Fits(const S: UnicodeString; Width, Other: Int64): Boolean;
    class function Truncate(const S: UnicodeString; Width, Other: Int64): UnicodeString;
  end;

  TPad = class
  public
    class function Ljust(const S: UnicodeString; Width: Int64; const Fill: UnicodeString; Overflow, Other: Int64): UnicodeString;
    class function Rjust(const S: UnicodeString; Width: Int64; const Fill: UnicodeString; Overflow, Other: Int64): UnicodeString;
    class function ZeroPad(N, Width, Sign: Int64): UnicodeString;
  end;

  TRecord = class
  public
    class function RecordLength(const Spec: UnicodeString): Int64;
    class function Split(const Line, Spec: UnicodeString): TBizTable;
    class function SplitHex(const Data: TUniBytes; const Spec: UnicodeString): TBizTable;
    class function JoinHex(const Spec: UnicodeString; const Table: TBizTable): TUniBytes;
    class function Join(const Spec: UnicodeString; const Table: TBizTable): UnicodeString;
  end;

implementation

uses
  HikariKit.Encoding, HikariKit.ComErrorCodes, HikariKit.Fixed.ErrorCodes;

const
  MAX_WIDTH = 100000;
  MAX_FIELDS = 1000;

{ 1 文字の CP932 の幅。表せなければ Other（0 は INVALID@Pos） }
function W1(CP: Integer; Other: Int64; Pos_: Integer): Integer;
begin
  Result := Cp932Width(CP);
  if Result = 0 then
  begin
    if Other = 0 then
      RaiseInvalidAt(IntStr(Pos_), '不正な値です', FIXED_E_CHAR_NOT_IN_CP932);
    Result := Integer(Other);
  end;
end;

procedure OtherOk(Other: Int64);
begin
  if (Other < 0) or (Other > 2) then
    RaiseInvalid('CP932 に無い文字の扱いが不正です', COM_E_BAD_ENUM);
end;

procedure WidthArg(Width: Int64);
begin
  if Width < 0 then
    RaiseInvalid('幅が負です', FIXED_E_BAD_WIDTH);
  if Width > MAX_WIDTH then
    RaiseRange('幅が大きすぎます', FIXED_E_WIDTH_TOO_LARGE);
end;

function ByteLen(const Cps: TUniCodePoints; Other: Int64): Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Cps) do
    Result := Result + W1(Cps[I], Other, I);
end;

{ 先頭から width バイトに収まる文字数 }
function TruncCount(const Cps: TUniCodePoints; Width, Other: Int64): Integer;
var
  I: Integer;
  Tot: Int64;
  W: Integer;
begin
  Tot := 0;
  for I := 0 to High(Cps) do
  begin
    W := W1(Cps[I], Other, I);
    if Tot + W > Width then
    begin
      Result := I;
      Exit;
    end;
    Tot := Tot + W;
  end;
  Result := Length(Cps);
end;

class function TWidth.ByteLength(const S: UnicodeString; Other: Int64): Int64;
begin
  try
    OtherOk(Other);
    Result := ByteLen(ToCodePoints(S), Other);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WIDTH_BYTE_LENGTH, [S, Other]);
      raise;
    end;
  end;
end;

class function TWidth.Fits(const S: UnicodeString; Width, Other: Int64): Boolean;
begin
  try
    OtherOk(Other);
    WidthArg(Width);
    Result := ByteLen(ToCodePoints(S), Other) <= Width;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WIDTH_FITS, [S, Width, Other]);
      raise;
    end;
  end;
end;

class function TWidth.Truncate(const S: UnicodeString; Width, Other: Int64): UnicodeString;
var
  Cps: TUniCodePoints;
begin
  try
    OtherOk(Other);
    WidthArg(Width);
    Cps := ToCodePoints(S);
    Result := FromCodePoints(Cps, 0, TruncCount(Cps, Width, Other));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_WIDTH_TRUNCATE, [S, Width, Other]);
      raise;
    end;
  end;
end;

function PadImpl(const S: UnicodeString; Width: Int64; const Fill: UnicodeString; Overflow, Other: Int64;
  Left: Boolean): UnicodeString;
var
  FC, Cps: TUniCodePoints;
  Fw, Rem, K: Integer;
  N: Int64;
  Padding: UnicodeString;
  Str: UnicodeString;
begin
  OtherOk(Other);
  WidthArg(Width);
  if (Overflow <> 0) and (Overflow <> 1) then
    RaiseInvalid('あふれたときの扱いが不正です', COM_E_BAD_ENUM);
  FC := ToCodePoints(Fill);
  if Length(FC) <> 1 then
    RaiseInvalid('埋め文字は 1 文字です', FIXED_E_BAD_FILL_LENGTH);
  Fw := Cp932Width(FC[0]);
  if Fw = 0 then
    RaiseInvalid('埋め文字が CP932 に無い文字です', FIXED_E_FILL_NOT_IN_CP932);
  Str := S;
  Cps := ToCodePoints(Str);
  N := ByteLen(Cps, Other);
  if N > Width then
  begin
    if Overflow = 0 then
      RaiseRange('幅を超えています', FIXED_E_VALUE_TOO_LONG);
    Str := FromCodePoints(Cps, 0, TruncCount(Cps, Width, Other));
    N := ByteLen(ToCodePoints(Str), Other);
  end;
  Rem := Integer(Width - N);
  Padding := '';
  for K := 1 to Rem div Fw do
    Padding := Padding + Fill;
  if Rem mod Fw <> 0 then
    Padding := Padding + ' ';
  if Left then
    Result := Padding + Str
  else
    Result := Str + Padding;
end;

class function TPad.Ljust(const S: UnicodeString; Width: Int64; const Fill: UnicodeString; Overflow, Other: Int64): UnicodeString;
begin
  try
    Result := PadImpl(S, Width, Fill, Overflow, Other, False);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PAD_LJUST, [S, Width, Fill, Overflow, Other]);
      raise;
    end;
  end;
end;

class function TPad.Rjust(const S: UnicodeString; Width: Int64; const Fill: UnicodeString; Overflow, Other: Int64): UnicodeString;
begin
  try
    Result := PadImpl(S, Width, Fill, Overflow, Other, True);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PAD_RJUST, [S, Width, Fill, Overflow, Other]);
      raise;
    end;
  end;
end;

class function TPad.ZeroPad(N, Width, Sign: Int64): UnicodeString;
var
  D: UnicodeString;
begin
  try
    WidthArg(Width);
    if (Sign <> 0) and (Sign <> 1) then
      RaiseInvalid('符号の扱いが不正です', COM_E_BAD_ENUM);
    if Width < 1 then
      RaiseInvalid('幅は 1 以上です', FIXED_E_BAD_WIDTH);
    if N < 0 then
    begin
      if Sign = 0 then
        RaiseInvalid('負の数です', FIXED_E_NEGATIVE_NOT_ALLOWED);
      D := IntStr(-N);
      if Length(D) + 1 > Width then
        RaiseRange('桁があふれます', FIXED_E_DIGITS_OVERFLOW);
      Result := '-' + UnicodeString(StringOfChar('0', Integer(Width) - 1 - Length(D))) + D;
      Exit;
    end;
    D := IntStr(N);
    if Length(D) > Width then
      RaiseRange('桁があふれます', FIXED_E_DIGITS_OVERFLOW);
    Result := UnicodeString(StringOfChar('0', Integer(Width) - Length(D))) + D;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PAD_ZERO_PAD, [N, Width, Sign]);
      raise;
    end;
  end;
end;

{ ---- 項目の定義 ---- }

type
  TField = record
    Name: UnicodeString;
    Pos_: Int64;
    Len: Int64;
    Kind: WideChar;
  end;
  TFields = array of TField;

function IsAl(C: WideChar): Boolean;
begin
  Result := ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z'));
end;

function IsName(const N: UnicodeString): Boolean;
var
  I: Integer;
begin
  Result := (N <> '') and (IsAl(N[1]) or (N[1] = '_'));
  if Result then
    for I := 2 to Length(N) do
      if not (IsAl(N[I]) or ((N[I] >= '0') and (N[I] <= '9')) or (N[I] = '_')) then
      begin
        Result := False;
        Exit;
      end;
end;

function ParseFieldsSpec(const Spec: UnicodeString): TFields;
var
  Items, P: TUniStringArray;
  N, I, J, X, K: Integer;
  Names: TUniStringArray;
  Ord_: array of Integer;
  Tmp, Mx: Integer;
  PosV, LnV: Int64;
  Dup: Boolean;
begin
  if Spec = '' then
    RaiseInvalidAt('1', '不正な値です', FIXED_E_SPEC_EMPTY);
  Items := SplitChar(Spec, ',');
  if Length(Items) > MAX_FIELDS then
    RaiseRange('項目が多すぎます', FIXED_E_TOO_MANY_FIELDS);
  Result := nil;
  SetLength(Result, Length(Items));
  Names := nil;
  for N := 1 to Length(Items) do
  begin
    P := SplitChar(Items[N - 1], ':');
    if (Length(P) <> 4) or (not IsName(P[0])) or (Length(P[3]) <> 1) or (Pos(P[3], 'XMC9S') = 0) then
      RaiseInvalidAt(IntStr(N), '不正な値です', FIXED_E_BAD_FIELD_DEFINITION);
    for X := 1 to 2 do
      if (not IsAsciiDigits(P[X])) or (Length(P[X]) > 9) then
        RaiseInvalidAt(IntStr(N), '不正な値です', FIXED_E_BAD_FIELD_DEFINITION);
    PosV := DigitsToInt(P[1]);
    LnV := DigitsToInt(P[2]);
    if (PosV < 1) or (LnV < 1) then
      RaiseInvalidAt(IntStr(N), '不正な値です', FIXED_E_BAD_FIELD_DEFINITION);
    if PosV + LnV - 1 > MAX_WIDTH then
      RaiseRange('レコードが長すぎます', FIXED_E_RECORD_TOO_LONG);
    if (P[3] = 'M') and (LnV mod 2 <> 0) then
      RaiseInvalidAt(IntStr(N), '不正な値です', FIXED_E_BAD_FIELD_DEFINITION);
    if P[0][1] <> '_' then
    begin
      Dup := False;
      for K := 0 to High(Names) do
        if Names[K] = P[0] then
          Dup := True;
      if Dup then
        RaiseInvalidAt(IntStr(N), '不正な値です', FIXED_E_BAD_FIELD_DEFINITION);
      SetLength(Names, Length(Names) + 1);
      Names[High(Names)] := P[0];
    end;
    Result[N - 1].Name := P[0];
    Result[N - 1].Pos_ := PosV;
    Result[N - 1].Len := LnV;
    Result[N - 1].Kind := P[3][1];
  end;
  // (位置, 末尾, 番号) の昇順に並べて、隣どうしの重なりを調べる
  SetLength(Ord_, Length(Result));
  for I := 0 to High(Ord_) do
    Ord_[I] := I;
  for I := 1 to High(Ord_) do
  begin
    Tmp := Ord_[I];
    J := I - 1;
    while J >= 0 do
    begin
      if (Result[Ord_[J]].Pos_ > Result[Tmp].Pos_) or
        ((Result[Ord_[J]].Pos_ = Result[Tmp].Pos_) and
         ((Result[Ord_[J]].Pos_ + Result[Ord_[J]].Len > Result[Tmp].Pos_ + Result[Tmp].Len) or
          ((Result[Ord_[J]].Pos_ + Result[Ord_[J]].Len = Result[Tmp].Pos_ + Result[Tmp].Len) and (Ord_[J] > Tmp)))) then
      begin
        Ord_[J + 1] := Ord_[J];
        Dec(J);
      end
      else
        Break;
    end;
    Ord_[J + 1] := Tmp;
  end;
  for I := 0 to High(Ord_) - 1 do
    if Result[Ord_[I + 1]].Pos_ <= Result[Ord_[I]].Pos_ + Result[Ord_[I]].Len - 1 then
    begin
      Mx := Ord_[I];
      if Ord_[I + 1] > Mx then
        Mx := Ord_[I + 1];
      RaiseInvalidAt(IntStr(Mx + 1), '不正な値です', FIXED_E_BAD_FIELD_DEFINITION);
    end;
end;

function RecLen(const F: TFields): Int64;
var
  I: Integer;
  E: Int64;
begin
  Result := 0;
  for I := 0 to High(F) do
  begin
    E := F[I].Pos_ + F[I].Len - 1;
    if E > Result then
      Result := E;
  end;
end;

function Rstrip(const S: UnicodeString; C: WideChar): UnicodeString;
var
  N: Integer;
begin
  N := Length(S);
  while (N > 0) and (S[N] = C) do
    Dec(N);
  Result := Copy(S, 1, N);
end;

{ バイト列 → 値。形が合わなければ PARSE }
function DecodeField(const Raw: TUniBytes; Kind: WideChar): UnicodeString;
var
  I, CP, Used, K: Integer;
  Cps, Ns: TUniCodePoints;
  N: Integer;
  T: UnicodeString;
  Neg, AllSpace: Boolean;
begin
  Cps := nil;
  Ns := nil;
  SetLength(Cps, Length(Raw));
  SetLength(Ns, Length(Raw));
  N := 0;
  I := 0;
  while I < Length(Raw) do
  begin
    if not Cp932DecodeAt(Raw, I, CP, Used) then
      RaiseParse('CP932 として読めません', FIXED_E_BAD_CP932_BYTES);
    Cps[N] := CP;
    Ns[N] := Used;
    Inc(N);
    Inc(I, Used);
  end;
  if Kind = 'X' then
  begin
    for K := 0 to N - 1 do
      if Ns[K] <> 1 then
        RaiseParse('半角の項目に全角があります', FIXED_E_FIELD_KIND_MISMATCH);
    Result := Rstrip(FromCodePoints(Cps, 0, N), ' ');
    Exit;
  end;
  if Kind = 'M' then
  begin
    for K := 0 to N - 1 do
      if Ns[K] <> 2 then
        RaiseParse('全角の項目に半角があります', FIXED_E_FIELD_KIND_MISMATCH);
    Result := Rstrip(FromCodePoints(Cps, 0, N), WideChar($3000));
    Exit;
  end;
  if Kind = 'C' then
  begin
    Result := Rstrip(FromCodePoints(Cps, 0, N), ' ');
    Exit;
  end;
  for I := 0 to High(Raw) do
    if Raw[I] >= $80 then
      RaiseParse('数字の項目に半角英数以外があります', FIXED_E_NOT_A_NUMBER);
  T := '';
  SetLength(T, Length(Raw));
  AllSpace := True;
  for I := 0 to High(Raw) do
  begin
    T[I + 1] := WideChar(Raw[I]);
    if Raw[I] <> 32 then
      AllSpace := False;
  end;
  if AllSpace then
  begin
    Result := '';
    Exit;
  end;
  Neg := False;
  if (Kind = 'S') and ((T[1] = '-') or (T[1] = '+')) then
  begin
    Neg := T[1] = '-';
    T := Copy(T, 2, MaxInt);
  end;
  if not IsAsciiDigits(T) then
    RaiseParse('数字の項目が数字ではありません', FIXED_E_NOT_A_NUMBER);
  K := 1;
  while (K <= Length(T)) and (T[K] = '0') do
    Inc(K);
  T := Copy(T, K, MaxInt);
  if T = '' then
    T := '0';
  if Neg and (T <> '0') then
    Result := '-' + T
  else
    Result := T;
end;

function SubBytes(const D: TUniBytes; From, Len: Int64): TUniBytes;
begin
  Result := nil;
  SetLength(Result, Len);
  if Len > 0 then
    Move(D[From], Result[0], Len);
end;

function SplitBytes(const Data: TUniBytes; const Spec: UnicodeString): TBizTable;
var
  F: TFields;
  I, N: Integer;
begin
  F := ParseFieldsSpec(Spec);
  if Length(Data) <> RecLen(F) then
    RaiseParse('レコードの長さが定義と違います', FIXED_E_RECORD_LENGTH_MISMATCH);
  Result := nil;
  SetLength(Result, Length(F));
  N := 0;
  for I := 0 to High(F) do
  begin
    if F[I].Name[1] = '_' then
      Continue;
    SetLength(Result[N], 2);
    Result[N][0] := F[I].Name;
    Result[N][1] := DecodeField(SubBytes(Data, F[I].Pos_ - 1, F[I].Len), F[I].Kind);
    Inc(N);
  end;
  SetLength(Result, N);
end;

{ 文字列 → CP932 のバイト列。表せない文字は INVALID@位置 }
function LineBytes(const Line: UnicodeString): TUniBytes;
var
  Cps: TUniCodePoints;
  I, B1, B2, L, N: Integer;
begin
  Cps := ToCodePoints(Line);
  Result := nil;
  SetLength(Result, Length(Cps) * 2);
  N := 0;
  for I := 0 to High(Cps) do
  begin
    L := Cp932EncodeChar(Cps[I], B1, B2);
    if L = 0 then
      RaiseInvalidAt(IntStr(I), '不正な値です', FIXED_E_CHAR_NOT_IN_CP932);
    Result[N] := B1;
    Inc(N);
    if L = 2 then
    begin
      Result[N] := B2;
      Inc(N);
    end;
  end;
  SetLength(Result, N);
end;

function EncodeField(const Name, Value: UnicodeString; Ln: Int64; Kind: WideChar): TUniBytes;
var
  B: TUniBytes;
  I, PadLen, Pw: Integer;
  Pad: array[0..1] of Byte;
  T, Digits: UnicodeString;
  Neg: Boolean;
  Cps: TUniCodePoints;
  B1, B2, K: Integer;
  Ok: Boolean;
begin
  Ok := True;
  try
    B := LineBytes(Value);
  except
    on EBizError do
    begin
      Ok := False;
      B := nil;
    end;
  end;
  if not Ok then
    RaiseInvalidAt(Name, '不正な値です', FIXED_E_CHAR_NOT_IN_CP932);
  Cps := ToCodePoints(Value);
  Pw := 1;
  Pad[0] := 32;
  if Kind = 'X' then
  begin
    for I := 0 to High(B) do
      if (B[I] >= $80) and not ((B[I] >= $A1) and (B[I] <= $DF)) then
        RaiseInvalidAt(Name, '不正な値です', FIXED_E_VALUE_KIND_MISMATCH);
    if Length(B) <> Length(Cps) then
      RaiseInvalidAt(Name, '不正な値です', FIXED_E_VALUE_KIND_MISMATCH);
  end
  else if Kind = 'M' then
  begin
    if Length(B) <> 2 * Length(Cps) then
      RaiseInvalidAt(Name, '不正な値です', FIXED_E_VALUE_KIND_MISMATCH);
    Cp932EncodeChar($3000, B1, B2);
    Pad[0] := Byte(B1);
    Pad[1] := Byte(B2);
    Pw := 2;
  end
  else if Kind = 'C' then
  begin
  end
  else
  begin
    Result := nil;
    SetLength(Result, Ln);
    if Value = '' then
    begin
      for I := 0 to Ln - 1 do
        Result[I] := 32;
      Exit;
    end;
    T := Value;
    Neg := False;
    if (Kind = 'S') and (T[1] = '-') then
    begin
      Neg := True;
      T := Copy(T, 2, MaxInt);
    end;
    if not IsAsciiDigits(T) then
      RaiseInvalidAt(Name, '不正な値です', FIXED_E_VALUE_NOT_A_NUMBER);
    K := 1;
    while (K <= Length(T)) and (T[K] = '0') do
      Inc(K);
    T := Copy(T, K, MaxInt);
    if T = '' then
      T := '0';
    if T = '0' then
      Neg := False;
    Digits := T;
    if Neg then
      Digits := '-' + T;
    if Length(Digits) > Ln then
      RaiseRange('桁があふれます', FIXED_E_DIGITS_OVERFLOW);
    if Neg then
      Digits := '-' + UnicodeString(StringOfChar('0', Integer(Ln) - Length(Digits))) + T
    else
      Digits := UnicodeString(StringOfChar('0', Integer(Ln) - Length(Digits))) + T;
    for I := 0 to Ln - 1 do
      Result[I] := Byte(Ord(Digits[I + 1]));
    Exit;
  end;
  if Length(B) > Ln then
    RaiseRange('項目の長さを超えています', FIXED_E_VALUE_TOO_LONG);
  Result := nil;
  SetLength(Result, Ln);
  for I := 0 to High(B) do
    Result[I] := B[I];
  PadLen := Integer((Ln - Length(B)) div Pw);
  for I := 0 to PadLen - 1 do
    for K := 0 to Pw - 1 do
      Result[Length(B) + I * Pw + K] := Pad[K];
  // 余りは Python の b + pad*n と同じく足さない（M は幅が偶数なので余りが出ない）
  SetLength(Result, Length(B) + PadLen * Pw);
end;

function JoinBytes(const Spec: UnicodeString; const Table: TBizTable): TUniBytes;
var
  F: TFields;
  I, J, K: Integer;
  Names: TUniStringArray;
  Vals: TUniStringArray;
  Ok: Boolean;
  Enc: TUniBytes;
begin
  NeedColumns(Table, 2);
  F := ParseFieldsSpec(Spec);
  Names := nil;
  Vals := nil;
  for I := 0 to High(Table) do
  begin
    for J := 0 to High(Names) do
      if Names[J] = Table[I][0] then
        RaiseInvalidAt(Table[I][0], '不正な値です', FIXED_E_FIELD_NAME_MISMATCH);
    SetLength(Names, Length(Names) + 1);
    SetLength(Vals, Length(Vals) + 1);
    Names[High(Names)] := Table[I][0];
    Vals[High(Vals)] := Table[I][1];
  end;
  for J := 0 to High(Names) do
  begin
    Ok := False;
    for I := 0 to High(F) do
      if (F[I].Name[1] <> '_') and (F[I].Name = Names[J]) then
        Ok := True;
    if not Ok then
      RaiseInvalidAt(Names[J], '不正な値です', FIXED_E_FIELD_NAME_MISMATCH);
  end;
  Result := nil;
  SetLength(Result, RecLen(F));
  for I := 0 to High(Result) do
    Result[I] := 32;
  for I := 0 to High(F) do
  begin
    if F[I].Name[1] = '_' then
      Continue;
    K := -1;
    for J := 0 to High(Names) do
      if Names[J] = F[I].Name then
        K := J;
    if K < 0 then
      RaiseInvalidAt(F[I].Name, '不正な値です', FIXED_E_FIELD_NAME_MISMATCH);
    Enc := EncodeField(F[I].Name, Vals[K], F[I].Len, F[I].Kind);
    for J := 0 to High(Enc) do
      Result[F[I].Pos_ - 1 + J] := Enc[J];
  end;
end;

class function TRecord.RecordLength(const Spec: UnicodeString): Int64;
begin
  try
    Result := RecLen(ParseFieldsSpec(Spec));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RECORD_RECORD_LENGTH, [Spec]);
      raise;
    end;
  end;
end;

class function TRecord.Split(const Line, Spec: UnicodeString): TBizTable;
begin
  try
    ParseFieldsSpec(Spec);
    Result := SplitBytes(LineBytes(Line), Spec);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RECORD_SPLIT, [Line, Spec]);
      raise;
    end;
  end;
end;

class function TRecord.SplitHex(const Data: TUniBytes; const Spec: UnicodeString): TBizTable;
begin
  try
    Result := SplitBytes(Data, Spec);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RECORD_SPLIT_HEX, [LkBytes(Length(Data)), Spec]);
      raise;
    end;
  end;
end;

class function TRecord.JoinHex(const Spec: UnicodeString; const Table: TBizTable): TUniBytes;
begin
  try
    Result := JoinBytes(Spec, Table);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RECORD_JOIN_HEX, [Spec, LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

class function TRecord.Join(const Spec: UnicodeString; const Table: TBizTable): UnicodeString;
var
  B: TUniBytes;
  I, CP, Used, N: Integer;
  Cps: TUniCodePoints;
begin
  try
    B := JoinBytes(Spec, Table);
    Cps := nil;
    SetLength(Cps, Length(B));
    N := 0;
    I := 0;
    while I < Length(B) do
    begin
      Cp932DecodeAt(B, I, CP, Used);
      Cps[N] := CP;
      Inc(N);
      Inc(I, Used);
    end;
    Result := FromCodePoints(Cps, 0, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RECORD_JOIN, [Spec, LkCount(Length(Table))]);
      raise;
    end;
  end;
end;

end.
