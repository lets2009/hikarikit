{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 10 進数の形式モジュール（decimal_format。Python 版 hikarikit.decimal_format の Object Pascal 版）。
  パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）。COBOL・汎用機のデータとの変換。
  値は 64 ビットの整数で、小数点の位置（V）は持たない。仕様は docs/decimal_format.md。 }
unit HikariKit.DecimalFormat;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TPacked = class
  public
    class function Encode(Value, Digits: Int64; Signed: Boolean; PositiveSign, Overflow: Int64): TUniBytes;
    class function Decode(const Data: TUniBytes; Style: Int64; Signed: Boolean): Int64;
    class function IsValid(const Data: TUniBytes; Style: Int64; Signed: Boolean): Boolean;
  end;

  TZoned = class
  public
    class function Encode(Value, Digits: Int64; Signed: Boolean; Style, PositiveSign, Overflow: Int64): TUniBytes;
    class function Decode(const Data: TUniBytes; Style: Int64; Signed: Boolean): Int64;
    class function IsValid(const Data: TUniBytes; Style: Int64; Signed: Boolean): Boolean;
  end;

  TBinary = class
  public
    class function Size(Digits, Table: Int64): Int64;
    class function Encode(Value, Digits: Int64; Signed: Boolean; Endian, Table, Overflow: Int64): TUniBytes;
    class function Decode(const Data: TUniBytes; Digits: Int64; Signed: Boolean; Endian, Table: Int64;
      Check: Boolean): Int64;
  end;

implementation

uses
  HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes, HikariKit.DecimalFormat.ErrorCodes;

const
  MAX_DIGITS = 18;
  MAX_PACKED_BYTES = 16;
  MAX_ZONED_BYTES = 31;
  POS_LETTERS = '{ABCDEFGHI';
  NEG_LETTERS = '}JKLMNOPQR';

procedure CheckDigits(D: Int64);
begin
  if (D < 1) or (D > MAX_DIGITS) then
    RaiseInvalid('桁数が 1〜18 の外です', DECIMAL_FORMAT_E_BAD_DIGIT_COUNT);
end;

procedure CheckEnum(V, N: Int64);
begin
  if (V < 0) or (V >= N) then
    RaiseInvalid('番号が不正です', COM_E_BAD_ENUM);
end;

procedure StoreMagnitude(Value, Digits: Int64; Signed: Boolean; Overflow: Int64; out A: Int64; out Neg: Boolean);
var
  Lim: Int64;
begin
  if (Overflow <> 0) and (Overflow <> 1) then
    RaiseInvalid('あふれの扱いの番号が不正です', COM_E_BAD_ENUM);
  Lim := Pow10(Integer(Digits));
  Neg := Value < 0;
  A := Abs(Value);
  if Overflow = 0 then
  begin
    if (A >= Lim) or (Neg and not Signed) then
      RaiseRange('桁があふれます', DECIMAL_FORMAT_E_DIGITS_OVERFLOW);
    Exit;
  end;
  A := A mod Lim;
  if not Signed then
    Neg := False;
  if A = 0 then
    Neg := False;
end;

function Rjust0(const S: UnicodeString; W: Integer): UnicodeString;
begin
  Result := S;
  while Length(Result) < W do
    Result := '0' + Result;
end;

function ValueOfDigits(const Digs: UnicodeString; Neg: Boolean): Int64;
var
  K: Integer;
  T: UnicodeString;
begin
  K := 1;
  while (K <= Length(Digs)) and (Digs[K] = '0') do
    Inc(K);
  T := Copy(Digs, K, MaxInt);
  if Length(T) > 18 then
    RaiseRange('18 桁を超えます', DECIMAL_FORMAT_E_VALUE_TOO_MANY_DIGITS);
  Result := DigitsToInt(T);
  if Neg then
    Result := -Result;
end;

{ ---- パック 10 進 ---- }

{ 符号の半バイト → 負なら 1・正なら 0。有効でなければ -1 }
function PackedSign(Sign: Integer; Style: Int64; Signed: Boolean): Integer;
begin
  Result := -1;
  if Style = 2 then
  begin
    if Sign = $D then Result := 1 else Result := 0;
    Exit;
  end;
  if not Signed then
  begin
    if Sign = $F then
      Result := 0;
    Exit;
  end;
  if Style = 0 then
  begin
    case Sign of
      $C, $F: Result := 0;
      $D: Result := 1;
    end;
  end
  else
    case Sign of
      $A, $C, $E, $F: Result := 0;
      $B, $D: Result := 1;
    end;
end;

{ 桁の文字列と負かを返す。形が読めなければ PARSE }
procedure PackedRead(const D: TUniBytes; Style: Int64; Signed: Boolean; out Digs: UnicodeString; out Neg: Boolean);
var
  N, I, Nib, S: Integer;
  Nibs: array of Integer;
begin
  if Length(D) = 0 then
    RaiseParse('空です', DECIMAL_FORMAT_E_EMPTY_DATA);
  N := Length(D) * 2;
  SetLength(Nibs, N);
  for I := 0 to Length(D) - 1 do
  begin
    Nibs[2 * I] := D[I] shr 4;
    Nibs[2 * I + 1] := D[I] and 15;
  end;
  for I := 0 to N - 2 do
    if Nibs[I] > 9 then
      RaiseParse('桁に 0〜9 以外があります', DECIMAL_FORMAT_E_BAD_DIGIT_BYTE);
  S := PackedSign(Nibs[N - 1], Style, Signed);
  if S < 0 then
    RaiseParse('符号の半バイトが不正です', DECIMAL_FORMAT_E_BAD_SIGN);
  Neg := S = 1;
  Digs := '';
  SetLength(Digs, N - 1);
  for I := 0 to N - 2 do
    Digs[I + 1] := WideChar(48 + Nibs[I]);
end;

class function TPacked.Encode(Value, Digits: Int64; Signed: Boolean; PositiveSign, Overflow: Int64): TUniBytes;
var
  A: Int64;
  Neg: Boolean;
  Sign, I: Integer;
  Nib: UnicodeString;
  Vals: array of Integer;
begin
  try
    CheckEnum(PositiveSign, 2);
    CheckEnum(Overflow, 2);
    CheckLongArg(Value);
    CheckDigits(Digits);
    StoreMagnitude(Value, Digits, Signed, Overflow, A, Neg);
    if not Signed then
      Sign := $F
    else if Neg then
      Sign := $D
    else if PositiveSign = 0 then
      Sign := $C
    else
      Sign := $F;
    Nib := Rjust0(IntStr(A), Integer(Digits));
    if Digits mod 2 = 0 then
      Nib := '0' + Nib;
    SetLength(Vals, Length(Nib) + 1);
    for I := 1 to Length(Nib) do
      Vals[I - 1] := Ord(Nib[I]) - 48;
    Vals[Length(Nib)] := Sign;
    Result := nil;
    SetLength(Result, Length(Vals) div 2);
    for I := 0 to High(Result) do
      Result[I] := Byte(Vals[2 * I] * 16 + Vals[2 * I + 1]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PACKED_ENCODE, [Value, Digits, Signed, PositiveSign, Overflow]);
      raise;
    end;
  end;
end;

class function TPacked.Decode(const Data: TUniBytes; Style: Int64; Signed: Boolean): Int64;
var
  Digs: UnicodeString;
  Neg: Boolean;
begin
  try
    CheckEnum(Style, 3);
    PackedRead(Data, Style, Signed, Digs, Neg);
    if Length(Data) > MAX_PACKED_BYTES then
      RaiseRange('バイト数が多すぎます', DECIMAL_FORMAT_E_TOO_MANY_BYTES);
    if Digs = '' then
      Result := 0
    else
      Result := ValueOfDigits(Digs, Neg);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PACKED_DECODE, [LkBytes(Length(Data)), Style, Signed]);
      raise;
    end;
  end;
end;

class function TPacked.IsValid(const Data: TUniBytes; Style: Int64; Signed: Boolean): Boolean;
var
  Digs: UnicodeString;
  Neg: Boolean;
begin
  try
    CheckEnum(Style, 3);
    Result := True;
    try
      PackedRead(Data, Style, Signed, Digs, Neg);
    except
      on E: EBizError do
        if E.BizKind = bkParse then
          Result := False
        else
          raise;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PACKED_IS_VALID, [LkBytes(Length(Data)), Style, Signed]);
      raise;
    end;
  end;
end;

{ ---- ゾーン 10 進 ---- }

procedure ZonedRead(const Bs: TUniBytes; Style: Int64; Signed: Boolean; out Digs: UnicodeString; out Neg: Boolean);
var
  I, Z, D, B: Integer;
  Last: Boolean;
  Ch: WideChar;
  P: Integer;
begin
  if Length(Bs) = 0 then
    RaiseParse('空です', DECIMAL_FORMAT_E_EMPTY_DATA);
  Neg := False;
  Digs := '';
  SetLength(Digs, Length(Bs));
  for I := 0 to High(Bs) do
  begin
    B := Bs[I];
    Last := I = High(Bs);
    D := 0;
    if (Style = 0) or (Style = 1) then
    begin
      Z := B shr 4;
      D := B and 15;
      if D > 9 then
        RaiseParse('桁に 0〜9 以外があります', DECIMAL_FORMAT_E_BAD_DIGIT_BYTE);
      if (not Last) or (not Signed) then
      begin
        if Z <> $F then
          RaiseParse('ゾーンが F ではありません', DECIMAL_FORMAT_E_BAD_DIGIT_BYTE);
      end
      else
      begin
        if Style = 0 then
        begin
          case Z of
            $C, $F: Neg := False;
            $D: Neg := True;
          else
            RaiseParse('符号のゾーンが不正です', DECIMAL_FORMAT_E_BAD_SIGN);
          end;
        end
        else
          case Z of
            $A, $C, $E, $F: Neg := False;
            $B, $D: Neg := True;
          else
            RaiseParse('符号のゾーンが不正です', DECIMAL_FORMAT_E_BAD_SIGN);
          end;
      end;
    end
    else if Style = 2 then
    begin
      if (B >= $30) and (B <= $39) then
        D := B - $30
      else if Last and Signed and (B >= $70) and (B <= $79) then
      begin
        D := B - $70;
        Neg := True;
      end
      else
        RaiseParse('桁が不正です', DECIMAL_FORMAT_E_BAD_DIGIT_BYTE);
    end
    else
    begin
      if Last and Signed then
      begin
        if B < 128 then
          Ch := WideChar(B)
        else
          Ch := #0;
        P := 0;
        if Ch <> #0 then
          P := Pos(Ch, POS_LETTERS);
        if P > 0 then
          D := P - 1
        else
        begin
          if Ch <> #0 then
            P := Pos(Ch, NEG_LETTERS);
          if P > 0 then
          begin
            D := P - 1;
            Neg := True;
          end
          else
            RaiseParse('符号の文字が不正です', DECIMAL_FORMAT_E_BAD_SIGN);
        end;
      end
      else if (B >= $30) and (B <= $39) then
        D := B - $30
      else
        RaiseParse('桁が不正です', DECIMAL_FORMAT_E_BAD_DIGIT_BYTE);
    end;
    Digs[I + 1] := WideChar(48 + D);
  end;
end;

class function TZoned.Encode(Value, Digits: Int64; Signed: Boolean; Style, PositiveSign, Overflow: Int64): TUniBytes;
var
  A: Int64;
  Neg, Last, Ebcdic: Boolean;
  Ds: UnicodeString;
  I, D, Zone: Integer;
begin
  try
    CheckEnum(Style, 4);
    CheckEnum(PositiveSign, 2);
    CheckEnum(Overflow, 2);
    CheckLongArg(Value);
    CheckDigits(Digits);
    StoreMagnitude(Value, Digits, Signed, Overflow, A, Neg);
    Ds := Rjust0(IntStr(A), Integer(Digits));
    Ebcdic := (Style = 0) or (Style = 1);
    Result := nil;
    SetLength(Result, Digits);
    for I := 0 to Integer(Digits) - 1 do
    begin
      D := Ord(Ds[I + 1]) - 48;
      Last := I = Digits - 1;
      if Ebcdic then
      begin
        Zone := $F;
        if Last and Signed then
        begin
          if Neg then
            Zone := $D
          else if PositiveSign = 0 then
            Zone := $C
          else
            Zone := $F;
        end;
        Result[I] := Byte(Zone * 16 + D);
      end
      else if Style = 2 then
      begin
        if Last and Signed and Neg then
          Result[I] := Byte($70 + D)
        else
          Result[I] := Byte($30 + D);
      end
      else
      begin
        if Last and Signed then
        begin
          if Neg then
            Result[I] := Byte(Ord(NEG_LETTERS[D + 1]))
          else
            Result[I] := Byte(Ord(POS_LETTERS[D + 1]));
        end
        else
          Result[I] := Byte($30 + D);
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ZONED_ENCODE, [Value, Digits, Signed, Style, PositiveSign, Overflow]);
      raise;
    end;
  end;
end;

class function TZoned.Decode(const Data: TUniBytes; Style: Int64; Signed: Boolean): Int64;
var
  Digs: UnicodeString;
  Neg: Boolean;
begin
  try
    CheckEnum(Style, 4);
    ZonedRead(Data, Style, Signed, Digs, Neg);
    if Length(Data) > MAX_ZONED_BYTES then
      RaiseRange('バイト数が多すぎます', DECIMAL_FORMAT_E_TOO_MANY_BYTES);
    Result := ValueOfDigits(Digs, Neg);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ZONED_DECODE, [LkBytes(Length(Data)), Style, Signed]);
      raise;
    end;
  end;
end;

class function TZoned.IsValid(const Data: TUniBytes; Style: Int64; Signed: Boolean): Boolean;
var
  Digs: UnicodeString;
  Neg: Boolean;
begin
  try
    CheckEnum(Style, 4);
    Result := True;
    try
      ZonedRead(Data, Style, Signed, Digs, Neg);
    except
      on E: EBizError do
        if E.BizKind = bkParse then
          Result := False
        else
          raise;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ZONED_IS_VALID, [LkBytes(Length(Data)), Style, Signed]);
      raise;
    end;
  end;
end;

{ ---- バイナリ ---- }

function BinSize(Digits, Table: Int64): Integer;
begin
  if Table = 0 then
  begin
    if Digits <= 4 then Result := 2
    else if Digits <= 9 then Result := 4
    else Result := 8;
  end
  else
  begin
    if Digits <= 2 then Result := 1
    else if Digits <= 4 then Result := 2
    else if Digits <= 9 then Result := 4
    else Result := 8;
  end;
end;

class function TBinary.Size(Digits, Table: Int64): Int64;
begin
  try
    CheckEnum(Table, 2);
    CheckDigits(Digits);
    Result := BinSize(Digits, Table);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BINARY_SIZE, [Digits, Table]);
      raise;
    end;
  end;
end;

class function TBinary.Encode(Value, Digits: Int64; Signed: Boolean; Endian, Table, Overflow: Int64): TUniBytes;
var
  Sz, I: Integer;
  A: Int64;
  Neg: Boolean;
  U: QWord;
begin
  try
    CheckEnum(Endian, 2);
    CheckEnum(Table, 2);
    CheckEnum(Overflow, 3);
    CheckLongArg(Value);
    CheckDigits(Digits);
    Sz := BinSize(Digits, Table);
    if Overflow = 2 then
      U := QWord(Value)
    else
    begin
      StoreMagnitude(Value, Digits, Signed, Overflow, A, Neg);
      if Neg then
        U := QWord(-A)
      else
        U := QWord(A);
    end;
    Result := nil;
    SetLength(Result, Sz);
    for I := 0 to Sz - 1 do
    begin
      // 下位のバイトから
      if Endian = 0 then
        Result[Sz - 1 - I] := Byte(U and $FF)
      else
        Result[I] := Byte(U and $FF);
      U := U shr 8;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BINARY_ENCODE, [Value, Digits, Signed, Endian, Table, Overflow]);
      raise;
    end;
  end;
end;

class function TBinary.Decode(const Data: TUniBytes; Digits: Int64; Signed: Boolean; Endian, Table: Int64;
  Check: Boolean): Int64;
var
  Sz, I, Bits: Integer;
  U, M, Half: QWord;
  Neg: Boolean;
begin
  try
    CheckEnum(Endian, 2);
    CheckEnum(Table, 2);
    CheckDigits(Digits);
    Sz := BinSize(Digits, Table);
    if Length(Data) <> Sz then
      RaiseParse('バイト数が合いません', DECIMAL_FORMAT_E_BYTE_LENGTH_MISMATCH);
    U := 0;
    for I := 0 to Sz - 1 do
    begin
      if Endian = 0 then
        U := (U shl 8) or Data[I]
      else
        U := (U shl 8) or Data[Sz - 1 - I];
    end;
    Bits := Sz * 8;
    Half := QWord(1) shl (Bits - 1);
    Neg := False;
    if Signed and (U >= Half) then
    begin
      Neg := True;
      if Bits = 64 then
        M := (not U) + 1
      else
        M := (QWord(1) shl Bits) - U;
    end
    else
      M := U;
    if M > QWord(High(Int64)) then
      RaiseRange('64 ビットに入りません', BIZCORE_E_INT64_OVERFLOW);
    Result := Int64(M);
    if Neg then
      Result := -Result;
    if Check and (Abs(Result) >= Pow10(Integer(Digits))) then
      RaiseRange('PICTURE の桁数に収まりません', DECIMAL_FORMAT_E_PICTURE_OVERFLOW);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BINARY_DECODE, [LkBytes(Length(Data)), Digits, Signed, Endian, Table, Check]);
      raise;
    end;
  end;
end;

end.
