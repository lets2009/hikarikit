{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 文字コードモジュール（encoding。Python 版 hikarikit.encoding の Object Pascal 版）。
  UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。
  CP932・EBCDIC の変換は埋め込んだ表（HikariKit.Encoding.Tables）だけで行い、OS の変換機能は使わない。
  文字列の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
  EBCDIC の表は ICU のデータ（Unicode License v3。HikariKit.Encoding.Tables の先頭の権利表示を参照）。 }
unit HikariKit.Encoding;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  { 外字の置き換え表の適用 }
  TConvert = class
  public
    class function ApplyReplaceTable(const S, ReplaceMap: UnicodeString): UnicodeString;
  end;

  TUtf8 = class
  public
    class function Encode(const S: UnicodeString): TUniBytes;
    class function Decode(const Data: TUniBytes): UnicodeString;
    class function IsValid(const Data: TUniBytes): Boolean;
  end;

  TUtf16 = class
  public
    class function Encode(const S: UnicodeString; Endian: Int64; Bom: Boolean): TUniBytes;
    class function Decode(const Data: TUniBytes; Endian: Int64): UnicodeString;
  end;

  TBom = class
  public
    class function Detect(const Data: TUniBytes): UnicodeString;
    class function Strip(const Data: TUniBytes): TUniBytes;
  end;

  TEncCp932 = class
  public
    class function Encode(const S: UnicodeString; OnError: Int64; const ReplaceMap: UnicodeString): TUniBytes;
    class function FindUnconvertible(const S, ReplaceMap: UnicodeString): Int64;
    class function Decode(const Data: TUniBytes; OnError: Int64): UnicodeString;
  end;

  TEbcdic = class
  public
    class function Encode(const S: UnicodeString; Ccsid, OnError: Int64): TUniBytes;
    class function Decode(const Data: TUniBytes; Ccsid, OnError: Int64): UnicodeString;
    class function FindUnconvertible(const S: UnicodeString; Ccsid: Int64): Int64;
    class function IsValid(const Data: TUniBytes; Ccsid: Int64): Boolean;
  end;

  TCustom = class
  public
    class function CheckTable(const Table: UnicodeString): Int64;
    class function Encode(const S, Table: UnicodeString; OnError: Int64): TUniBytes;
    class function Decode(const Data: TUniBytes; const Table: UnicodeString; OnError: Int64): UnicodeString;
  end;

{ ---- 内部用（fixed・text_check が使う） ---- }
{ 1 文字（コードポイント）の CP932 のバイト列。表せなければ 0。1 バイトなら B1 だけ、2 バイトなら B1・B2。戻りはバイト数 }
function Cp932EncodeChar(CP: Integer; out B1, B2: Integer): Integer;
{ CP932 のバイト数（1 か 2）。表せなければ 0 }
function Cp932Width(CP: Integer): Integer;
{ Data[Index..] の先頭の 1 文字。読めれば True（CP にコードポイント）。使うバイト数を Used に }
function Cp932DecodeAt(const Data: TUniBytes; Index: Integer; out CP: Integer; out Used: Integer): Boolean;
{ コードポイントの並び → 文字列 }
function CpsToStr(const A: TUniCodePoints; N: Integer): UnicodeString;

implementation

uses
  HikariKit.Encoding.Tables, HikariKit.ComErrorCodes, HikariKit.Encoding.ErrorCodes;

const
  MAX_MAP = 10000;
  MAX_TABLE = 100000;
  FFFD = $FFFD;
  SUBCHAR = $3F;

type
  { Int64 → Int64 の開番地法のハッシュ表（キーは 0 以上） }
  TIntMap = class
  private
    FKeys: array of Int64;
    FVals: array of Int64;
    FCount: Integer;
    procedure Grow;
  public
    constructor Create;
    function TryGet(Key: Int64; out Val: Int64): Boolean;
    procedure Put(Key, Val: Int64);
    function Has(Key: Int64): Boolean;
    property Count: Integer read FCount;
  end;

constructor TIntMap.Create;
begin
  inherited Create;
  SetLength(FKeys, 16);
  SetLength(FVals, 16);
  FillChar(FKeys[0], 16 * SizeOf(Int64), $FF);
  FCount := 0;
end;

{$PUSH}{$Q-}{$R-}
function HashOf(K: Int64; Mask: Integer): Integer;
begin
  Result := Integer((QWord(K) * QWord(11400714819323198485)) shr 40) and Mask;
end;
{$POP}

procedure TIntMap.Grow;
var
  OK, OV: array of Int64;
  I, Cap: Integer;
begin
  OK := FKeys;
  OV := FVals;
  Cap := Length(OK) * 2;
  FKeys := nil;
  FVals := nil;
  SetLength(FKeys, Cap);
  SetLength(FVals, Cap);
  FillChar(FKeys[0], Cap * SizeOf(Int64), $FF);
  FCount := 0;
  for I := 0 to High(OK) do
    if OK[I] >= 0 then
      Put(OK[I], OV[I]);
end;

function TIntMap.TryGet(Key: Int64; out Val: Int64): Boolean;
var
  H, Mask: Integer;
begin
  Mask := Length(FKeys) - 1;
  H := HashOf(Key, Mask);
  while FKeys[H] >= 0 do
  begin
    if FKeys[H] = Key then
    begin
      Val := FVals[H];
      Result := True;
      Exit;
    end;
    H := (H + 1) and Mask;
  end;
  Val := 0;
  Result := False;
end;

function TIntMap.Has(Key: Int64): Boolean;
var
  V: Int64;
begin
  Result := TryGet(Key, V);
end;

procedure TIntMap.Put(Key, Val: Int64);
var
  H, Mask: Integer;
begin
  if (FCount + 1) * 2 > Length(FKeys) then
    Grow;
  Mask := Length(FKeys) - 1;
  H := HashOf(Key, Mask);
  while FKeys[H] >= 0 do
  begin
    if FKeys[H] = Key then
    begin
      FVals[H] := Val;
      Exit;
    end;
    H := (H + 1) and Mask;
  end;
  FKeys[H] := Key;
  FVals[H] := Val;
  Inc(FCount);
end;

{ ---- 文字列・コードポイントの部品 ---- }

function CpsToStr(const A: TUniCodePoints; N: Integer): UnicodeString;
begin
  Result := FromCodePoints(A, 0, N);
end;

type
  TBuf = record
    A: TUniCodePoints;
    N: Integer;
  end;

procedure BufAdd(var B: TBuf; CP: Integer);
begin
  if B.N >= Length(B.A) then
    SetLength(B.A, Length(B.A) * 2 + 16);
  B.A[B.N] := CP;
  Inc(B.N);
end;

type
  TByteBuf = record
    A: TUniBytes;
    N: Integer;
  end;

procedure BytesAdd(var B: TByteBuf; V: Integer);
begin
  if B.N >= Length(B.A) then
    SetLength(B.A, Length(B.A) * 2 + 16);
  B.A[B.N] := Byte(V);
  Inc(B.N);
end;

function BytesResult(var B: TByteBuf): TUniBytes;
begin
  SetLength(B.A, B.N);
  Result := B.A;
end;

function IsHexCh(C: WideChar): Boolean;
begin
  Result := ((C >= '0') and (C <= '9')) or ((C >= 'a') and (C <= 'f')) or ((C >= 'A') and (C <= 'F'));
end;

function HexVal(const S: UnicodeString): Int64;
var
  I: Integer;
  C: WideChar;
  D: Integer;
begin
  Result := 0;
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if (C >= '0') and (C <= '9') then
      D := Ord(C) - 48
    else if (C >= 'a') and (C <= 'f') then
      D := Ord(C) - 87
    else
      D := Ord(C) - 55;
    Result := Result * 16 + D;
  end;
end;

{ 16 進の桁だけで長さが N なら値、そうでなければ -1 }
function HexN(const Tok: UnicodeString; N: Integer): Int64;
var
  I: Integer;
begin
  Result := -1;
  if Length(Tok) <> N then
    Exit;
  for I := 1 to Length(Tok) do
    if not IsHexCh(Tok[I]) then
      Exit;
  Result := HexVal(Tok);
end;

function IsSurr(V: Int64): Boolean;
begin
  Result := (V >= $D800) and (V <= $DFFF);
end;

{ ---- 外字の置き換え表 ---- }

type
  TRepl = record
    Map: TIntMap;
    Pool: array of TUniCodePoints;
  end;

{ U+XXXX → コードポイント。読めなければ -1 }
function ParseU(const Tok: UnicodeString): Int64;
var
  H: UnicodeString;
  I: Integer;
begin
  Result := -1;
  if not StrStarts(Tok, 'U+') then
    Exit;
  H := Copy(Tok, 3, MaxInt);
  if (Length(H) < 4) or (Length(H) > 6) then
    Exit;
  for I := 1 to Length(H) do
    if not IsHexCh(H[I]) then
      Exit;
  Result := HexVal(H);
  if (Result > $10FFFF) or IsSurr(Result) then
    Result := -1;
end;

procedure ParseMap(const M: UnicodeString; out R: TRepl);
var
  Items, Toks: TUniStringArray;
  N, P, K: Integer;
  Left, Right, Where: UnicodeString;
  Src, V: Int64;
  Dst: TUniCodePoints;
  Dv: Int64;
begin
  R.Map := TIntMap.Create;
  R.Pool := nil;
  if M = '' then
    Exit;
  Items := SplitChar(M, ';');
  if Length(Items) > MAX_MAP then
    RaiseRange('置き換え表の項目が多すぎます', ENCODING_E_TABLE_TOO_LARGE);
  for N := 1 to Length(Items) do
  begin
    Where := 'map:' + IntStr(N);
    P := IndexOfChar(Items[N - 1], '=');
    if P = 0 then
      RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_REPLACE_TABLE);
    Left := Copy(Items[N - 1], 1, P - 1);
    Right := Copy(Items[N - 1], P + 1, MaxInt);
    Src := ParseU(Left);
    if Src < 0 then
      RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_REPLACE_TABLE);
    Dst := nil;
    if Right <> '' then
    begin
      Toks := SplitChar(Right, ',');
      SetLength(Dst, Length(Toks));
      for K := 0 to High(Toks) do
      begin
        V := ParseU(Toks[K]);
        if V < 0 then
          RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_REPLACE_TABLE);
        Dst[K] := Integer(V);
      end;
    end;
    if (Length(Dst) > 8) or R.Map.Has(Src) then
      RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_REPLACE_TABLE);
    SetLength(R.Pool, Length(R.Pool) + 1);
    R.Pool[High(R.Pool)] := Dst;
    R.Map.Put(Src, High(R.Pool));
    Dv := 0;
    if Dv = 1 then;
  end;
end;

class function TConvert.ApplyReplaceTable(const S, ReplaceMap: UnicodeString): UnicodeString;
var
  R: TRepl;
  Cps: TUniCodePoints;
  B: TBuf;
  I, K: Integer;
  Idx: Int64;
begin
  try
    ParseMap(ReplaceMap, R);
    try
      Cps := ToCodePoints(S);
      B.A := nil;
      B.N := 0;
      for I := 0 to High(Cps) do
        if R.Map.TryGet(Cps[I], Idx) then
        begin
          for K := 0 to High(R.Pool[Idx]) do
            BufAdd(B, R.Pool[Idx][K]);
        end
        else
          BufAdd(B, Cps[I]);
      Result := CpsToStr(B.A, B.N);
    finally
      R.Map.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CONVERT_APPLY_REPLACE_TABLE, [S, ReplaceMap]);
      raise;
    end;
  end;
end;

{ 置き換え後の (元の位置, 文字) の並び }
procedure ReplPieces(const Cps: TUniCodePoints; const R: TRepl; out Pos_, Chars: TUniCodePoints; out N: Integer);
var
  I, K: Integer;
  Idx: Int64;
  PB, CB: TBuf;
begin
  PB.A := nil; PB.N := 0; CB.A := nil; CB.N := 0;
  for I := 0 to High(Cps) do
    if R.Map.TryGet(Cps[I], Idx) then
    begin
      for K := 0 to High(R.Pool[Idx]) do
      begin
        BufAdd(PB, I);
        BufAdd(CB, R.Pool[Idx][K]);
      end;
    end
    else
    begin
      BufAdd(PB, I);
      BufAdd(CB, Cps[I]);
    end;
  Pos_ := PB.A;
  Chars := CB.A;
  N := PB.N;
end;

{ ---- UTF-8 ---- }

class function TUtf8.Encode(const S: UnicodeString): TUniBytes;
begin
  Result := UniToUtf8(S);
end;

function Utf8Decode(const D: TUniBytes; out Err: Integer): UnicodeString;
var
  I, N, Need, Lo, Hi, K, B, O: Integer;
  Out_: TBuf;
begin
  Err := -1;
  Result := '';
  Out_.A := nil;
  Out_.N := 0;
  I := 0;
  N := Length(D);
  while I < N do
  begin
    B := D[I];
    if B < $80 then
    begin
      BufAdd(Out_, B);
      Inc(I);
      Continue;
    end;
    if (B >= $C2) and (B <= $DF) then begin Need := 1; Lo := $80; Hi := $BF; end
    else if B = $E0 then begin Need := 2; Lo := $A0; Hi := $BF; end
    else if ((B >= $E1) and (B <= $EC)) or (B = $EE) or (B = $EF) then begin Need := 2; Lo := $80; Hi := $BF; end
    else if B = $ED then begin Need := 2; Lo := $80; Hi := $9F; end
    else if B = $F0 then begin Need := 3; Lo := $90; Hi := $BF; end
    else if (B >= $F1) and (B <= $F3) then begin Need := 3; Lo := $80; Hi := $BF; end
    else if B = $F4 then begin Need := 3; Lo := $80; Hi := $8F; end
    else
    begin
      Err := I;
      Exit;
    end;
    if I + Need >= N then
    begin
      Err := I;
      Exit;
    end;
    if (D[I + 1] < Lo) or (D[I + 1] > Hi) then
    begin
      Err := I;
      Exit;
    end;
    for K := 2 to Need do
      if (D[I + K] < $80) or (D[I + K] > $BF) then
      begin
        Err := I;
        Exit;
      end;
    if Need = 1 then
      O := ((B and $1F) shl 6) or (D[I + 1] and $3F)
    else if Need = 2 then
      O := ((B and $0F) shl 12) or ((D[I + 1] and $3F) shl 6) or (D[I + 2] and $3F)
    else
      O := ((B and $07) shl 18) or ((D[I + 1] and $3F) shl 12) or ((D[I + 2] and $3F) shl 6) or (D[I + 3] and $3F);
    BufAdd(Out_, O);
    Inc(I, Need + 1);
  end;
  Result := CpsToStr(Out_.A, Out_.N);
end;

class function TUtf8.Decode(const Data: TUniBytes): UnicodeString;
var
  Err: Integer;
begin
  try
    Result := Utf8Decode(Data, Err);
    if Err >= 0 then
      RaiseInvalidAt(IntStr(Err), '不正な値です', ENCODING_E_BAD_UTF8);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_UTF8_DECODE, [LkBytes(Length(Data))]);
      raise;
    end;
  end;
end;

class function TUtf8.IsValid(const Data: TUniBytes): Boolean;
var
  Err: Integer;
begin
  Utf8Decode(Data, Err);
  Result := Err < 0;
end;

{ ---- UTF-16 ---- }

class function TUtf16.Encode(const S: UnicodeString; Endian: Int64; Bom: Boolean): TUniBytes;
var
  Cps: TUniCodePoints;
  B: TByteBuf;
  I: Integer;

  procedure Unit16(U: Integer);
  begin
    if Endian = 0 then
    begin
      BytesAdd(B, U shr 8);
      BytesAdd(B, U and $FF);
    end
    else
    begin
      BytesAdd(B, U and $FF);
      BytesAdd(B, U shr 8);
    end;
  end;

var
  O: Integer;
begin
  try
    if (Endian <> 0) and (Endian <> 1) then
      RaiseInvalid('バイト順が不正です', COM_E_BAD_ENUM);
    Cps := ToCodePoints(S);
    B.A := nil;
    B.N := 0;
    if Bom then
      Unit16($FEFF);
    for I := 0 to High(Cps) do
    begin
      O := Cps[I];
      if O >= $10000 then
      begin
        O := O - $10000;
        Unit16($D800 or (O shr 10));
        Unit16($DC00 or (O and $3FF));
      end
      else
        Unit16(O);
    end;
    Result := BytesResult(B);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_UTF16_ENCODE, [S, Endian, Bom]);
      raise;
    end;
  end;
end;

class function TUtf16.Decode(const Data: TUniBytes; Endian: Int64): UnicodeString;
var
  E, Start, I, N, U, V: Integer;
  B: TBuf;

  function U16(At: Integer): Integer;
  begin
    if E = 0 then
      Result := (Data[At] shl 8) or Data[At + 1]
    else
      Result := (Data[At + 1] shl 8) or Data[At];
  end;

begin
  try
    if (Endian < 0) or (Endian > 2) then
      RaiseInvalid('バイト順が不正です', COM_E_BAD_ENUM);
    E := Integer(Endian);
    Start := 0;
    if E = 2 then
    begin
      if (Length(Data) >= 2) and (Data[0] = $FE) and (Data[1] = $FF) then
        E := 0
      else if (Length(Data) >= 2) and (Data[0] = $FF) and (Data[1] = $FE) then
        E := 1
      else
        RaiseInvalidAt('0', '不正な値です', ENCODING_E_NO_BOM);
      Start := 2;
    end;
    B.A := nil;
    B.N := 0;
    I := Start;
    N := Length(Data);
    while I < N do
    begin
      if I + 1 >= N then
        RaiseInvalidAt(IntStr(I), '不正な値です', ENCODING_E_BAD_UTF16);
      U := U16(I);
      if (U >= $D800) and (U <= $DBFF) then
      begin
        if I + 3 >= N then
          RaiseInvalidAt(IntStr(I), '不正な値です', ENCODING_E_BAD_UTF16);
        V := U16(I + 2);
        if (V < $DC00) or (V > $DFFF) then
          RaiseInvalidAt(IntStr(I), '不正な値です', ENCODING_E_BAD_UTF16);
        BufAdd(B, $10000 + ((U - $D800) shl 10) + (V - $DC00));
        Inc(I, 4);
      end
      else if (U >= $DC00) and (U <= $DFFF) then
        RaiseInvalidAt(IntStr(I), '不正な値です', ENCODING_E_BAD_UTF16)
      else
      begin
        BufAdd(B, U);
        Inc(I, 2);
      end;
    end;
    Result := CpsToStr(B.A, B.N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_UTF16_DECODE, [LkBytes(Length(Data)), Endian]);
      raise;
    end;
  end;
end;

{ ---- BOM ---- }

procedure BomKind(const D: TUniBytes; out Name: UnicodeString; out Len: Integer);
var
  N: Integer;
begin
  N := Length(D);
  Name := 'none';
  Len := 0;
  if (N >= 3) and (D[0] = $EF) and (D[1] = $BB) and (D[2] = $BF) then begin Name := 'utf8'; Len := 3; end
  else if (N >= 4) and (D[0] = $FF) and (D[1] = $FE) and (D[2] = 0) and (D[3] = 0) then begin Name := 'utf32le'; Len := 4; end
  else if (N >= 4) and (D[0] = 0) and (D[1] = 0) and (D[2] = $FE) and (D[3] = $FF) then begin Name := 'utf32be'; Len := 4; end
  else if (N >= 2) and (D[0] = $FF) and (D[1] = $FE) then begin Name := 'utf16le'; Len := 2; end
  else if (N >= 2) and (D[0] = $FE) and (D[1] = $FF) then begin Name := 'utf16be'; Len := 2; end;
end;

class function TBom.Detect(const Data: TUniBytes): UnicodeString;
var
  L: Integer;
begin
  BomKind(Data, Result, L);
end;

class function TBom.Strip(const Data: TUniBytes): TUniBytes;
var
  Nm: UnicodeString;
  L: Integer;
begin
  BomKind(Data, Nm, L);
  Result := nil;
  SetLength(Result, Length(Data) - L);
  if Length(Result) > 0 then
    Move(Data[L], Result[0], Length(Result));
end;

{ ---- CP932 ---- }

var
  GCp932Ready: Boolean;
  GCpDec: array of Word;   // 2 バイトのコード → Unicode（0 は無し）
  GCpEnc: array of Word;   // Unicode → 2 バイトのコード（0 は無し）

function CpRank(Code: Integer): Integer;
var
  A: Integer;
begin
  A := Code shr 8;
  if A = $87 then
    Result := 1
  else if (A >= $FA) and (A <= $FC) then
    Result := 2
  else if (A = $ED) or (A = $EE) then
    Result := 3
  else
    Result := 0;
end;

function SplitSp(const S: AnsiString): TUniStringArray;
var
  I, Start: Integer;
begin
  Result := nil;
  Start := 1;
  for I := 1 to Length(S) + 1 do
    if (I > Length(S)) or (S[I] = ' ') then
    begin
      if I > Start then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := UnicodeString(Copy(S, Start, I - Start));
      end;
      Start := I + 1;
    end;
end;

procedure LoadCp932;
var
  I, K, Code, Uni, N, Old: Integer;
  F: TUniStringArray;
begin
  if GCp932Ready then
    Exit;
  SetLength(GCpDec, 65536);
  SetLength(GCpEnc, 65536);
  for I := 0 to High(Cp932Lines) do
  begin
    F := SplitSp(Cp932Lines[I]);
    Code := Integer(HexVal(F[0]));
    Uni := Integer(HexVal(F[1]));
    N := Integer(DigitsToInt(F[2]));
    for K := 0 to N - 1 do
      GCpDec[Code + K] := Word(Uni + K);
  end;
  // 順位の小さい・コードの小さいものを書き込みに使う
  for Code := 0 to 65535 do
    if GCpDec[Code] <> 0 then
    begin
      Uni := GCpDec[Code];
      Old := GCpEnc[Uni];
      if (Old = 0) or (CpRank(Code) < CpRank(Old)) or ((CpRank(Code) = CpRank(Old)) and (Code < Old)) then
        GCpEnc[Uni] := Word(Code);
    end;
  GCp932Ready := True;
end;

function Cp932EncodeChar(CP: Integer; out B1, B2: Integer): Integer;
var
  Code: Integer;
begin
  B1 := 0;
  B2 := 0;
  Result := 0;
  if CP < $80 then
  begin
    B1 := CP;
    Result := 1;
    Exit;
  end;
  if (CP >= $FF61) and (CP <= $FF9F) then
  begin
    B1 := CP - $FF61 + $A1;
    Result := 1;
    Exit;
  end;
  if CP > $FFFF then
    Exit;
  LoadCp932;
  Code := GCpEnc[CP];
  if Code = 0 then
    Exit;
  B1 := Code shr 8;
  B2 := Code and $FF;
  Result := 2;
end;

function Cp932Width(CP: Integer): Integer;
var
  B1, B2: Integer;
begin
  Result := Cp932EncodeChar(CP, B1, B2);
end;

function Cp932DecodeAt(const Data: TUniBytes; Index: Integer; out CP: Integer; out Used: Integer): Boolean;
var
  B, T, U: Integer;
begin
  Result := False;
  CP := 0;
  B := Data[Index];
  if B < $80 then
  begin
    CP := B; Used := 1; Result := True; Exit;
  end;
  if (B >= $A1) and (B <= $DF) then
  begin
    CP := B - $A1 + $FF61; Used := 1; Result := True; Exit;
  end;
  if ((B >= $81) and (B <= $9F)) or ((B >= $E0) and (B <= $FC)) then
  begin
    if Index + 1 >= Length(Data) then
    begin
      Used := 1;
      Exit;
    end;
    T := Data[Index + 1];
    if not (((T >= $40) and (T <= $7E)) or ((T >= $80) and (T <= $FC))) then
    begin
      Used := 1;
      Exit;
    end;
    LoadCp932;
    U := GCpDec[(B shl 8) or T];
    Used := 2;
    if U = 0 then
      Exit;
    CP := U;
    Result := True;
    Exit;
  end;
  Used := 1;
end;

class function TEncCp932.Encode(const S: UnicodeString; OnError: Int64; const ReplaceMap: UnicodeString): TUniBytes;
var
  R: TRepl;
  Cps, Pos_, Chars: TUniCodePoints;
  N, I, B1, B2, L, Q: Integer;
  B: TByteBuf;
begin
  try
    if (OnError < 0) or (OnError > 3) then
      RaiseInvalid('変換できない文字の扱いが不正です', COM_E_BAD_ENUM);
    ParseMap(ReplaceMap, R);
    try
      Cps := ToCodePoints(S);
      ReplPieces(Cps, R, Pos_, Chars, N);
    finally
      R.Map.Free;
    end;
    B.A := nil;
    B.N := 0;
    for I := 0 to N - 1 do
    begin
      L := Cp932EncodeChar(Chars[I], B1, B2);
      if L = 0 then
      begin
        if OnError = 0 then
          RaiseInvalidAt(IntStr(Pos_[I]), '不正な値です', ENCODING_E_CHAR_NOT_CONVERTIBLE);
        if OnError = 1 then
        begin
          L := 1;
          B1 := Ord('?');
        end
        else if OnError = 2 then
          L := Cp932EncodeChar($3013, B1, B2)
        else
          Continue;
      end;
      BytesAdd(B, B1);
      if L = 2 then
        BytesAdd(B, B2);
      Q := 0;
      if Q = 1 then;
    end;
    Result := BytesResult(B);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CP932_ENCODE, [S, OnError, ReplaceMap]);
      raise;
    end;
  end;
end;

class function TEncCp932.FindUnconvertible(const S, ReplaceMap: UnicodeString): Int64;
var
  R: TRepl;
  Cps, Pos_, Chars: TUniCodePoints;
  N, I, B1, B2: Integer;
begin
  try
    ParseMap(ReplaceMap, R);
    try
      Cps := ToCodePoints(S);
      ReplPieces(Cps, R, Pos_, Chars, N);
    finally
      R.Map.Free;
    end;
    Result := -1;
    for I := 0 to N - 1 do
      if Cp932EncodeChar(Chars[I], B1, B2) = 0 then
      begin
        Result := Pos_[I];
        Exit;
      end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CP932_FIND_UNCONVERTIBLE, [S, ReplaceMap]);
      raise;
    end;
  end;
end;

class function TEncCp932.Decode(const Data: TUniBytes; OnError: Int64): UnicodeString;
var
  I, CP, Used: Integer;
  B: TBuf;
begin
  try
    if (OnError < 0) or (OnError > 2) then
      RaiseInvalid('読めないバイトの扱いが不正です', COM_E_BAD_ENUM);
    B.A := nil;
    B.N := 0;
    I := 0;
    while I < Length(Data) do
    begin
      if not Cp932DecodeAt(Data, I, CP, Used) then
      begin
        if OnError = 0 then
          RaiseInvalidAt(IntStr(I), '不正な値です', ENCODING_E_BAD_BYTES);
        if OnError = 1 then
          BufAdd(B, FFFD);
      end
      else
        BufAdd(B, CP);
      Inc(I, Used);
    end;
    Result := CpsToStr(B.A, B.N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CP932_DECODE, [LkBytes(Length(Data)), OnError]);
      raise;
    end;
  end;
end;

{ ---- 表で変換する部品（EBCDIC と利用者の変換表で共通） ---- }

type
  TCps = record
    N: Integer;          // 1 か 2
    C: array[0..1] of Integer;
  end;

  TEntry = record
    Code: Integer;
    Cps: TCps;
    Flag: Integer;
  end;
  TEntries = array of TEntry;

  TCodec = class
  private
    FSo, FSi: Integer;     // -1 はシフトなし
    FStateful: Boolean;
    FSdec: TIntMap;        // バイト → FPool の添字
    FDdec: TIntMap;        // 2 バイトのコード → FPool の添字
    FSenc: TIntMap;        // キー → code*4+flag
    FDenc: TIntMap;
    FPool: array of TCps;
    FMaxSeq: Integer;
    FLeads: array[0..255] of Boolean;
    function PoolAdd(const C: TCps): Integer;
    procedure PutEnc(M: TIntMap; Key: Int64; Code, Flag: Integer);
  public
    constructor Create(const SEntries, DEntries: TEntries; So, Si: Integer);
    destructor Destroy; override;
    function Find(const Cps: TUniCodePoints; I: Integer; out Len: Integer; out IsS: Boolean; out Code: Integer): Boolean;
    function Encode(const Cps: TUniCodePoints; OnError: Integer): TUniBytes;
    function Decode(const D: TUniBytes; OnError: Integer): UnicodeString;
  end;

function KeyOf(const C: TCps): Int64;
begin
  if C.N = 1 then
    Result := C.C[0]
  else
    Result := Int64(C.C[0]) + (Int64(C.C[1]) + 1) * 4194304;
end;

function TCodec.PoolAdd(const C: TCps): Integer;
begin
  SetLength(FPool, Length(FPool) + 1);
  FPool[High(FPool)] := C;
  Result := High(FPool);
end;

procedure TCodec.PutEnc(M: TIntMap; Key: Int64; Code, Flag: Integer);
var
  Old: Int64;
  OC, OFl: Integer;
begin
  if M.TryGet(Key, Old) then
  begin
    OC := Integer(Old shr 2);
    OFl := Integer(Old and 3);
    if not (((Flag = 0) and (OFl <> 0)) or ((Flag = OFl) and (Code < OC))) then
      Exit;
  end;
  M.Put(Key, Int64(Code) * 4 + Flag);
end;

constructor TCodec.Create(const SEntries, DEntries: TEntries; So, Si: Integer);
var
  I: Integer;
  K: Int64;
  Old: Int64;
begin
  inherited Create;
  FSo := So;
  FSi := Si;
  FStateful := So >= 0;
  FSdec := TIntMap.Create;
  FDdec := TIntMap.Create;
  FSenc := TIntMap.Create;
  FDenc := TIntMap.Create;
  FMaxSeq := 1;
  for I := 0 to High(SEntries) do
  begin
    if (SEntries[I].Flag = 0) or (SEntries[I].Flag = 3) then
      if not FSdec.TryGet(SEntries[I].Code, Old) then
        FSdec.Put(SEntries[I].Code, PoolAdd(SEntries[I].Cps));
    if (SEntries[I].Flag = 0) or (SEntries[I].Flag = 1) then
    begin
      PutEnc(FSenc, KeyOf(SEntries[I].Cps), SEntries[I].Code, SEntries[I].Flag);
      if SEntries[I].Cps.N > FMaxSeq then
        FMaxSeq := SEntries[I].Cps.N;
    end;
  end;
  for I := 0 to High(DEntries) do
  begin
    if (DEntries[I].Flag = 0) or (DEntries[I].Flag = 3) then
    begin
      if not FDdec.TryGet(DEntries[I].Code, Old) then
        FDdec.Put(DEntries[I].Code, PoolAdd(DEntries[I].Cps));
      FLeads[DEntries[I].Code shr 8] := True;
    end;
    if (DEntries[I].Flag = 0) or (DEntries[I].Flag = 1) then
    begin
      K := KeyOf(DEntries[I].Cps);
      PutEnc(FDenc, K, DEntries[I].Code, DEntries[I].Flag);
      if DEntries[I].Cps.N > FMaxSeq then
        FMaxSeq := DEntries[I].Cps.N;
    end;
  end;
end;

destructor TCodec.Destroy;
begin
  FSdec.Free;
  FDdec.Free;
  FSenc.Free;
  FDenc.Free;
  inherited Destroy;
end;

function TCodec.Find(const Cps: TUniCodePoints; I: Integer; out Len: Integer; out IsS: Boolean;
  out Code: Integer): Boolean;
var
  L, MaxL: Integer;
  Key, V: Int64;
begin
  Result := False;
  Len := 0;
  IsS := False;
  Code := 0;
  if FMaxSeq >= 2 then
    MaxL := 2
  else
    MaxL := 1;
  for L := MaxL downto 1 do
    if I + L <= Length(Cps) then
    begin
      if L = 1 then
        Key := Cps[I]
      else
        Key := Int64(Cps[I]) + (Int64(Cps[I + 1]) + 1) * 4194304;
      if FSenc.TryGet(Key, V) then
      begin
        Len := L; IsS := True; Code := Integer(V shr 2); Result := True; Exit;
      end;
      if FDenc.TryGet(Key, V) then
      begin
        Len := L; IsS := False; Code := Integer(V shr 2); Result := True; Exit;
      end;
    end;
end;

function TCodec.Encode(const Cps: TUniCodePoints; OnError: Integer): TUniBytes;
var
  B: TByteBuf;
  Shifted, IsS: Boolean;
  I, Len, Code: Integer;
begin
  B.A := nil;
  B.N := 0;
  Shifted := False;
  I := 0;
  while I < Length(Cps) do
  begin
    if not Find(Cps, I, Len, IsS, Code) then
    begin
      if OnError = 0 then
        RaiseInvalidAt(IntStr(I), '不正な値です', ENCODING_E_CHAR_NOT_CONVERTIBLE);
      if OnError = 1 then
      begin
        if Shifted then
        begin
          BytesAdd(B, FSi);
          Shifted := False;
        end;
        BytesAdd(B, SUBCHAR);
      end;
      Inc(I);
      Continue;
    end;
    if IsS then
    begin
      if Shifted then
      begin
        BytesAdd(B, FSi);
        Shifted := False;
      end;
      BytesAdd(B, Code);
    end
    else
    begin
      if FStateful and not Shifted then
      begin
        BytesAdd(B, FSo);
        Shifted := True;
      end;
      BytesAdd(B, Code shr 8);
      BytesAdd(B, Code and $FF);
    end;
    Inc(I, Len);
  end;
  if Shifted then
    BytesAdd(B, FSi);
  Result := BytesResult(B);
end;

function TCodec.Decode(const D: TUniBytes; OnError: Integer): UnicodeString;
var
  B: TBuf;
  Shifted: Boolean;
  I, N, K, Bt: Integer;
  V: Int64;

  function Bad(Pos_, Len: Integer): Integer;
  begin
    if OnError = 0 then
      RaiseInvalidAt(IntStr(Pos_), '不正な値です', ENCODING_E_BAD_BYTES);
    if OnError = 1 then
      BufAdd(B, FFFD);
    Result := Len;
  end;

begin
  B.A := nil;
  B.N := 0;
  Shifted := False;
  I := 0;
  N := Length(D);
  while I < N do
  begin
    Bt := D[I];
    if FStateful then
    begin
      if (not Shifted) and (Bt = FSo) then
      begin
        Shifted := True;
        Inc(I);
        Continue;
      end;
      if Bt = FSi then
      begin
        Shifted := False;
        Inc(I);
        Continue;
      end;
    end;
    if Shifted or ((not FStateful) and FLeads[Bt] and (not FSdec.Has(Bt))) then
    begin
      if I + 1 >= N then
      begin
        Inc(I, Bad(I, 1));
        Continue;
      end;
      if not FDdec.TryGet((Bt shl 8) or D[I + 1], V) then
        Inc(I, Bad(I, 2))
      else
      begin
        for K := 0 to FPool[V].N - 1 do
          BufAdd(B, FPool[V].C[K]);
        Inc(I, 2);
      end;
      Continue;
    end;
    if not FSdec.TryGet(Bt, V) then
      Inc(I, Bad(I, 1))
    else
    begin
      for K := 0 to FPool[V].N - 1 do
        BufAdd(B, FPool[V].C[K]);
      Inc(I);
    end;
  end;
  if Shifted and (OnError = 0) then
    RaiseInvalidAt(IntStr(N), '不正な値です', ENCODING_E_BAD_BYTES);
  Result := CpsToStr(B.A, B.N);
end;

{ ---- EBCDIC の表 ---- }

type
  TDbList = array of TEntry;           // 1 つのコードの (文字の並び, 印) の並び（Code は使わない）
  TDbTable = array of TDbList;         // 添字はコード（0〜65535）
  TCcRec = record
    Sb, Db: Integer;
  end;

var
  GEbReady: Boolean;
  GSb: array[0..5] of TEntries;        // CCSID の並び（37・290・930・939・1390・1399）の 1 バイトの表
  GSbNum: array[0..5] of Integer;
  GDb930, GDb1390: TDbTable;
  GCc: array[0..5] of TCcRec;
  GCodecs: array[0..5] of TCodec;

const
  CCSIDS: array[0..5] of Integer = (37, 290, 930, 939, 1390, 1399);

function ParseCps(const Tok: UnicodeString): TCps;
var
  Parts: TUniStringArray;
  I: Integer;
begin
  Parts := SplitChar(Tok, '+');
  Result.N := Length(Parts);
  if Result.N > 2 then
    Result.N := 2;
  Result.C[0] := 0;
  Result.C[1] := 0;
  for I := 0 to Result.N - 1 do
    Result.C[I] := Integer(HexVal(Parts[I]));
end;

procedure LoadEbcdic;
var
  I, K, N, Cur, CurKind, Code, Cnt, Flag, SbIdx: Integer;
  Line: AnsiString;
  F: TUniStringArray;
  Tbl: ^TDbTable;
  Cps: TCps;
  Delta: array of Boolean;
  Ent: TEntry;
  P: Integer;
  Hdr, Rest: UnicodeString;
  Kv: TUniStringArray;
  CcIdx: Integer;
  Sb: TUniStringArray;

  function CcsidIndex(V: Integer): Integer;
  var
    J: Integer;
  begin
    Result := -1;
    for J := 0 to 5 do
      if CCSIDS[J] = V then
        Result := J;
  end;

begin
  if GEbReady then
    Exit;
  SetLength(GDb930, 65536);
  SetLength(GDb1390, 65536);
  SetLength(Delta, 65536);
  CurKind := 0;
  Cur := 0;
  SbIdx := -1;
  Tbl := nil;
  for I := 0 to High(EbcdicLines) do
  begin
    Line := EbcdicLines[I];
    if Line[1] = '[' then
    begin
      P := Pos(']', Line);
      Hdr := UnicodeString(Copy(Line, 2, P - 2));
      Rest := UnicodeString(Copy(Line, P + 1, MaxInt));
      Sb := SplitSp(AnsiString(Hdr));
      Cur := Integer(DigitsToInt(Sb[1]));
      if Sb[0] = 'sbcs' then
      begin
        CurKind := 1;
        SbIdx := CcsidIndex(Cur);
        GSbNum[SbIdx] := Cur;
      end
      else if Sb[0] = 'dbcs' then
      begin
        CurKind := 2;
        if Cur = 930 then
          Tbl := @GDb930
        else
        begin
          for K := 0 to 65535 do
            GDb1390[K] := Copy(GDb930[K], 0, Length(GDb930[K]));
          for K := 0 to 65535 do
            Delta[K] := False;
          Tbl := @GDb1390;
        end;
      end
      else
      begin
        CurKind := 3;
        CcIdx := CcsidIndex(Cur);
        Kv := SplitSp(AnsiString(Rest));
        for K := 0 to High(Kv) do
        begin
          N := IndexOfChar(Kv[K], '=');
          if Copy(Kv[K], 1, N - 1) = 'sbcs' then
            GCc[CcIdx].Sb := Integer(DigitsToInt(Copy(Kv[K], N + 1, MaxInt)));
          if Copy(Kv[K], 1, N - 1) = 'dbcs' then
            if Copy(Kv[K], N + 1, MaxInt) = '-' then
              GCc[CcIdx].Db := 0
            else
              GCc[CcIdx].Db := Integer(DigitsToInt(Copy(Kv[K], N + 1, MaxInt)));
        end;
      end;
      Continue;
    end;
    if CurKind = 1 then
    begin
      F := SplitSp(Line);
      Ent.Code := Integer(HexVal(F[0]));
      Ent.Cps := ParseCps(F[1]);
      Ent.Flag := Integer(DigitsToInt(F[2]));
      SetLength(GSb[SbIdx], Length(GSb[SbIdx]) + 1);
      GSb[SbIdx][High(GSb[SbIdx])] := Ent;
      Continue;
    end;
    if CurKind = 2 then
    begin
      if Line[1] = '-' then
      begin
        Code := Integer(HexVal(UnicodeString(Copy(Line, 2, MaxInt))));
        Tbl^[Code] := nil;
        Continue;
      end;
      F := SplitSp(Line);
      Code := Integer(HexVal(F[0]));
      Cps := ParseCps(F[1]);
      Cnt := Integer(DigitsToInt(F[2]));
      Flag := Integer(DigitsToInt(F[3]));
      for K := 0 to Cnt - 1 do
      begin
        N := Code + K;
        if (Cur = 1390) and (not Delta[N]) then
        begin
          Delta[N] := True;
          Tbl^[N] := nil;
        end;
        Ent.Code := N;
        Ent.Cps := Cps;
        Ent.Cps.C[0] := Cps.C[0] + K;
        if Cps.N > 1 then
          Ent.Cps.C[1] := Cps.C[1] + K;
        Ent.Flag := Flag;
        SetLength(Tbl^[N], Length(Tbl^[N]) + 1);
        Tbl^[N][High(Tbl^[N])] := Ent;
      end;
    end;
  end;
  GEbReady := True;
end;

function EbcdicCodec(Ccsid: Int64): TCodec;
var
  Idx, J, Sb, Db, K: Integer;
  D: TEntries;
  Src: ^TDbTable;
  SIdx: Integer;
begin
  Idx := -1;
  for J := 0 to 5 do
    if CCSIDS[J] = Ccsid then
      Idx := J;
  if Idx < 0 then
    RaiseInvalid('CCSID が不正です', COM_E_BAD_ENUM);
  if GCodecs[Idx] <> nil then
  begin
    Result := GCodecs[Idx];
    Exit;
  end;
  LoadEbcdic;
  Sb := GCc[Idx].Sb;
  Db := GCc[Idx].Db;
  SIdx := -1;
  for J := 0 to 5 do
    if GSbNum[J] = Sb then
      SIdx := J;
  D := nil;
  if Db <> 0 then
  begin
    if Db = 930 then
      Src := @GDb930
    else
      Src := @GDb1390;
    for J := 0 to 65535 do
      for K := 0 to High(Src^[J]) do
      begin
        SetLength(D, Length(D) + 1);
        D[High(D)] := Src^[J][K];
        D[High(D)].Code := J;
      end;
    GCodecs[Idx] := TCodec.Create(GSb[SIdx], D, $0E, $0F);
  end
  else
    GCodecs[Idx] := TCodec.Create(GSb[SIdx], D, -1, -1);
  Result := GCodecs[Idx];
end;

class function TEbcdic.Encode(const S: UnicodeString; Ccsid, OnError: Int64): TUniBytes;
var
  C: TCodec;
begin
  try
    C := EbcdicCodec(Ccsid);
    if (OnError < 0) or (OnError > 2) then
      RaiseInvalid('変換できない文字の扱いが不正です', COM_E_BAD_ENUM);
    Result := C.Encode(ToCodePoints(S), Integer(OnError));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_EBCDIC_ENCODE, [S, Ccsid, OnError]);
      raise;
    end;
  end;
end;

class function TEbcdic.Decode(const Data: TUniBytes; Ccsid, OnError: Int64): UnicodeString;
var
  C: TCodec;
begin
  try
    C := EbcdicCodec(Ccsid);
    if (OnError < 0) or (OnError > 2) then
      RaiseInvalid('読めないバイトの扱いが不正です', COM_E_BAD_ENUM);
    Result := C.Decode(Data, Integer(OnError));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_EBCDIC_DECODE, [LkBytes(Length(Data)), Ccsid, OnError]);
      raise;
    end;
  end;
end;

class function TEbcdic.FindUnconvertible(const S: UnicodeString; Ccsid: Int64): Int64;
var
  C: TCodec;
  Cps: TUniCodePoints;
  I, Len, Code: Integer;
  IsS: Boolean;
begin
  try
    C := EbcdicCodec(Ccsid);
    Cps := ToCodePoints(S);
    I := 0;
    while I < Length(Cps) do
    begin
      if not C.Find(Cps, I, Len, IsS, Code) then
      begin
        Result := I;
        Exit;
      end;
      Inc(I, Len);
    end;
    Result := -1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_EBCDIC_FIND_UNCONVERTIBLE, [S, Ccsid]);
      raise;
    end;
  end;
end;

class function TEbcdic.IsValid(const Data: TUniBytes; Ccsid: Int64): Boolean;
var
  C: TCodec;
begin
  try
    C := EbcdicCodec(Ccsid);
    Result := True;
    try
      C.Decode(Data, 0);
    except
      on EBizError do
        Result := False;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_EBCDIC_IS_VALID, [LkBytes(Length(Data)), Ccsid]);
      raise;
    end;
  end;
end;

{ ---- 利用者の表 ---- }

function ParseCustom(const Table: UnicodeString): TCodec;
var
  Items, Hs: TUniStringArray;
  N, I, P, Q, K: Integer;
  Where, Item, Left, Right, Fl: UnicodeString;
  So, Si, Flag: Integer;
  V, H: Int64;
  Kind: WideChar;
  SEnt, DEnt: TEntries;
  Ent: TEntry;
  SeenS, SeenD: TIntMap;
  Seen: TIntMap;
  SBytes: array[0..255] of Boolean;
  Cps: TCps;
begin
  if Table = '' then
    Items := nil
  else
    Items := SplitChar(Table, ';');
  if Length(Items) > MAX_TABLE then
    RaiseRange('変換表の項目が多すぎます', ENCODING_E_TABLE_TOO_LARGE);
  So := -1;
  Si := -1;
  SEnt := nil;
  DEnt := nil;
  SeenS := TIntMap.Create;
  SeenD := TIntMap.Create;
  try
    for N := 1 to Length(Items) do
    begin
      Item := Items[N - 1];
      Where := 'table:' + IntStr(N);
      if StrStarts(Item, 'so=') or StrStarts(Item, 'si=') then
      begin
        V := HexN(Copy(Item, 4, MaxInt), 2);
        if V < 0 then
          RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
        if Copy(Item, 1, 2) = 'so' then
        begin
          if So >= 0 then
            RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
          So := Integer(V);
        end
        else
        begin
          if Si >= 0 then
            RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
          Si := Integer(V);
        end;
        Continue;
      end;
      if (Length(Item) < 3) or (Item[2] <> ':') or ((Item[1] <> 's') and (Item[1] <> 'd')) or
        (IndexOfChar(Item, '=') = 0) then
        RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
      Kind := Item[1];
      P := IndexOfChar(Copy(Item, 3, MaxInt), '=');
      Left := Copy(Item, 3, P - 1);
      Right := Copy(Item, 3 + P, MaxInt);
      Flag := 0;
      Q := IndexOfChar(Right, '|');
      if Q > 0 then
      begin
        Fl := Copy(Right, Q + 1, MaxInt);
        Right := Copy(Right, 1, Q - 1);
        if (Fl <> '0') and (Fl <> '1') and (Fl <> '3') then
          RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
        Flag := Integer(DigitsToInt(Fl));
      end;
      if Kind = 's' then
        V := HexN(Left, 2)
      else
        V := HexN(Left, 4);
      if (V < 0) or (not StrStarts(Right, 'U+')) then
        RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
      Hs := SplitChar(Copy(Right, 3, MaxInt), '+');
      Cps.N := 0;
      Cps.C[0] := 0;
      Cps.C[1] := 0;
      if Length(Hs) > 2 then
        RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
      for K := 0 to High(Hs) do
      begin
        H := -1;
        if (Length(Hs[K]) >= 4) and (Length(Hs[K]) <= 6) then
          H := HexN(Hs[K], Length(Hs[K]));
        if (H < 0) or (H > $10FFFF) or IsSurr(H) then
          RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
        Cps.C[K] := Integer(H);
        Inc(Cps.N);
      end;
      if Kind = 's' then
        Seen := SeenS
      else
        Seen := SeenD;
      if (Flag = 0) or (Flag = 3) then
      begin
        if Seen.Has(V) then
          RaiseInvalidAt(Where, '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
        Seen.Put(V, 1);
      end;
      Ent.Code := Integer(V);
      Ent.Cps := Cps;
      Ent.Flag := Flag;
      if Kind = 's' then
      begin
        SetLength(SEnt, Length(SEnt) + 1);
        SEnt[High(SEnt)] := Ent;
      end
      else
      begin
        SetLength(DEnt, Length(DEnt) + 1);
        DEnt[High(DEnt)] := Ent;
      end;
    end;
  finally
    SeenS.Free;
    SeenD.Free;
  end;
  if ((So < 0) <> (Si < 0)) or ((So >= 0) and (So = Si)) then
    RaiseInvalidAt('table:so', '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
  for I := 0 to 255 do
    SBytes[I] := False;
  for I := 0 to High(SEnt) do
    SBytes[SEnt[I].Code] := True;
  if (So >= 0) and (SBytes[So] or SBytes[Si]) then
    RaiseInvalidAt('table:so', '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
  if So < 0 then
    for I := 0 to High(DEnt) do
      if SBytes[DEnt[I].Code shr 8] then
        RaiseInvalidAt('table:lead', '不正な値です', ENCODING_E_BAD_CONVERSION_TABLE);
  Result := TCodec.Create(SEnt, DEnt, So, Si);
end;

class function TCustom.CheckTable(const Table: UnicodeString): Int64;
var
  C: TCodec;
  Items: TUniStringArray;
  I: Integer;
begin
  try
    C := ParseCustom(Table);
    C.Free;
    Result := 0;
    if Table <> '' then
    begin
      Items := SplitChar(Table, ';');
      for I := 0 to High(Items) do
        if not (StrStarts(Items[I], 'so=') or StrStarts(Items[I], 'si=')) then
          Inc(Result);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CUSTOM_CHECK_TABLE, [Table]);
      raise;
    end;
  end;
end;

class function TCustom.Encode(const S, Table: UnicodeString; OnError: Int64): TUniBytes;
var
  C: TCodec;
begin
  try
    C := ParseCustom(Table);
    try
      if (OnError < 0) or (OnError > 2) then
        RaiseInvalid('変換できない文字の扱いが不正です', COM_E_BAD_ENUM);
      Result := C.Encode(ToCodePoints(S), Integer(OnError));
    finally
      C.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CUSTOM_ENCODE, [S, Table, OnError]);
      raise;
    end;
  end;
end;

class function TCustom.Decode(const Data: TUniBytes; const Table: UnicodeString; OnError: Int64): UnicodeString;
var
  C: TCodec;
begin
  try
    C := ParseCustom(Table);
    try
      if (OnError < 0) or (OnError > 2) then
        RaiseInvalid('読めないバイトの扱いが不正です', COM_E_BAD_ENUM);
      Result := C.Decode(Data, Integer(OnError));
    finally
      C.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CUSTOM_DECODE, [LkBytes(Length(Data)), Table, OnError]);
      raise;
    end;
  end;
end;

end.
