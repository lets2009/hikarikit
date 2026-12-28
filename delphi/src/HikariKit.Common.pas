{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 共通部品: 例外・UTF-8 変換・コードポイント操作・Base64。
  文字列はすべて UnicodeString（UTF-16。Java の String と同じ数え方）で扱う。 }
unit HikariKit.Common;

interface

uses
  SysUtils;

type
  { 原因の種類（Java の HikariKitDateException.Kind と同じ）。 }
  THikariKitErrorKind = (
    ukRange,    // 対応範囲の外（C 版 UF_ERR_RANGE）
    ukInvalid,  // 存在しない日付・不正な引数（C 版 UF_ERR_INVALID）
    ukParse     // 文字列を読み取れない（C 版 UF_ERR_PARSE）
  );

  { JP Hikari Kit の例外の基底。Kind で原因の種類が分かる。 }
  EHikariKitError = class(Exception)
  private
    FKind: THikariKitErrorKind;
    FErrorCode: UnicodeString;
  public
    constructor CreateKind(AKind: THikariKitErrorKind; const AMessage: UnicodeString);
    { エラー番号つき。文面の先頭に '[HK-CSV-0001] ' を付ける（ACode が空なら CreateKind と同じ） }
    constructor CreateCoded(AKind: THikariKitErrorKind; const ACode, AMessage: UnicodeString);
    property Kind: THikariKitErrorKind read FKind;
    { エラー番号（'HK-CSV-0001' など）。番号が無ければ空文字 }
    property ErrorCode: UnicodeString read FErrorCode;
  end;

  TUniBytes = array of Byte;
  TUniStringArray = array of UnicodeString;
  { コードポイントの並び（0 始まり） }
  TUniCodePoints = array of Integer;

{ 種類の名前（'RANGE' / 'INVALID' / 'PARSE'）。正解表との照合に使う。 }
function KindName(AKind: THikariKitErrorKind): UnicodeString;

{ 整数 → 文字列（UnicodeString） }
function IntStr(N: Int64): UnicodeString;
{ 2 桁以上に 0 埋め }
function PadInt(N: Int64; Width: Integer): UnicodeString;
{ 10 進の文字列 → 整数。数字以外・空・桁あふれは False }
function TryParseInt(const S: UnicodeString; out Value: Int64): Boolean;

{ UTF-8 のバイト列 → UnicodeString。不正なバイトは U+FFFD }
function Utf8ToUni(const B: TUniBytes): UnicodeString;
{ UnicodeString → UTF-8 のバイト列 }
function UniToUtf8(const S: UnicodeString): TUniBytes;

{ UTF-16 の位置 I にあるコードポイントを返し、Len にその UTF-16 の長さ（1 か 2）を返す。I は 1 始まり }
function CodePointAt(const S: UnicodeString; I: Integer; out Len: Integer): Integer;
{ コードポイントを文字列の末尾に足す }
procedure AppendCodePoint(var S: UnicodeString; CP: Integer);
{ コードポイント 1 つの文字列 }
function CodePointStr(CP: Integer): UnicodeString;
{ 文字列 → コードポイントの並び }
function ToCodePoints(const S: UnicodeString): TUniCodePoints;
{ コードポイントの並びの [AFrom, ATo) → 文字列 }
function FromCodePoints(const A: TUniCodePoints; AFrom, ATo: Integer): UnicodeString;
{ コードポイント数 }
function CodePointCount(const S: UnicodeString): Integer;

{ 文字 C が S の何番目（1 始まり）にあるか。無ければ 0 }
function IndexOfChar(const S: UnicodeString; C: WideChar): Integer;

{ Base64（標準・パディングあり）→ バイト列。不正な文字は無視する }
function Base64Decode(const S: AnsiString): TUniBytes;

{ Sep で区切る（空の項目も残す。Java の split(sep, -1) と同じ） }
function SplitChar(const S: UnicodeString; Sep: WideChar): TUniStringArray;

implementation

constructor EHikariKitError.CreateKind(AKind: THikariKitErrorKind; const AMessage: UnicodeString);
begin
  inherited Create(string(AMessage));
  FKind := AKind;
end;

constructor EHikariKitError.CreateCoded(AKind: THikariKitErrorKind; const ACode, AMessage: UnicodeString);
begin
  if ACode = '' then
    inherited Create(string(AMessage))
  else
    inherited Create(string('[' + ACode + '] ' + AMessage));
  FKind := AKind;
  FErrorCode := ACode;
end;

function KindName(AKind: THikariKitErrorKind): UnicodeString;
begin
  case AKind of
    ukRange: Result := 'RANGE';
    ukInvalid: Result := 'INVALID';
  else
    Result := 'PARSE';
  end;
end;

function IntStr(N: Int64): UnicodeString;
begin
  Result := UnicodeString(IntToStr(N));
end;

function PadInt(N: Int64; Width: Integer): UnicodeString;
begin
  Result := IntStr(N);
  while Length(Result) < Width do
    Result := '0' + Result;
end;

function TryParseInt(const S: UnicodeString; out Value: Int64): Boolean;
var
  I: Integer;
  D: Integer;
begin
  Value := 0;
  Result := Length(S) > 0;
  if not Result then
    Exit;
  for I := 1 to Length(S) do
  begin
    if (S[I] < '0') or (S[I] > '9') or (I > 18) then
    begin
      Result := False;
      Exit;
    end;
    D := Ord(S[I]) - Ord('0');
    Value := Value * 10 + D;
  end;
end;

function Utf8ToUni(const B: TUniBytes): UnicodeString;
var
  I, N, Need, CP, K: Integer;
  C: Integer;
begin
  Result := '';
  N := Length(B);
  SetLength(Result, N);  // 1 バイトが多くても UTF-16 の 1 単位になるので、バイト数で足りる（あとで詰める）
  K := 0;
  I := 0;
  while I < N do
  begin
    C := B[I];
    Inc(I);
    if C < $80 then
    begin
      Need := 0;
      CP := C;
    end
    else if (C >= $C2) and (C <= $DF) then
    begin
      Need := 1;
      CP := C and $1F;
    end
    else if (C >= $E0) and (C <= $EF) then
    begin
      Need := 2;
      CP := C and $0F;
    end
    else if (C >= $F0) and (C <= $F4) then
    begin
      Need := 3;
      CP := C and $07;
    end
    else
    begin
      Need := 0;
      CP := $FFFD;
    end;
    while Need > 0 do
    begin
      if (I < N) and ((B[I] and $C0) = $80) then
      begin
        CP := (CP shl 6) or (B[I] and $3F);
        Inc(I);
        Dec(Need);
      end
      else
      begin
        CP := $FFFD;
        Need := 0;
      end;
    end;
    if CP > $10FFFF then
      CP := $FFFD;
    if CP >= $10000 then
    begin
      CP := CP - $10000;
      Inc(K);
      Result[K] := WideChar($D800 + (CP shr 10));
      Inc(K);
      Result[K] := WideChar($DC00 + (CP and $3FF));
    end
    else
    begin
      Inc(K);
      Result[K] := WideChar(CP);
    end;
  end;
  SetLength(Result, K);
end;

function UniToUtf8(const S: UnicodeString): TUniBytes;
var
  I, Len, CP, N: Integer;
begin
  Result := nil;
  SetLength(Result, Length(S) * 3 + 4);
  N := 0;
  I := 1;
  while I <= Length(S) do
  begin
    CP := CodePointAt(S, I, Len);
    Inc(I, Len);
    if CP < $80 then
    begin
      Result[N] := CP;
      Inc(N);
    end
    else if CP < $800 then
    begin
      Result[N] := $C0 or (CP shr 6);
      Result[N + 1] := $80 or (CP and $3F);
      Inc(N, 2);
    end
    else if CP < $10000 then
    begin
      Result[N] := $E0 or (CP shr 12);
      Result[N + 1] := $80 or ((CP shr 6) and $3F);
      Result[N + 2] := $80 or (CP and $3F);
      Inc(N, 3);
    end
    else
    begin
      Result[N] := $F0 or (CP shr 18);
      Result[N + 1] := $80 or ((CP shr 12) and $3F);
      Result[N + 2] := $80 or ((CP shr 6) and $3F);
      Result[N + 3] := $80 or (CP and $3F);
      Inc(N, 4);
    end;
  end;
  SetLength(Result, N);
end;

function CodePointAt(const S: UnicodeString; I: Integer; out Len: Integer): Integer;
var
  Hi, Lo: Integer;
begin
  Hi := Ord(S[I]);
  Len := 1;
  Result := Hi;
  if (Hi >= $D800) and (Hi <= $DBFF) and (I < Length(S)) then
  begin
    Lo := Ord(S[I + 1]);
    if (Lo >= $DC00) and (Lo <= $DFFF) then
    begin
      Result := $10000 + ((Hi - $D800) shl 10) + (Lo - $DC00);
      Len := 2;
    end;
  end;
end;

procedure AppendCodePoint(var S: UnicodeString; CP: Integer);
begin
  if CP >= $10000 then
  begin
    CP := CP - $10000;
    S := S + WideChar($D800 + (CP shr 10)) + WideChar($DC00 + (CP and $3FF));
  end
  else
    S := S + WideChar(CP);
end;

function CodePointStr(CP: Integer): UnicodeString;
begin
  Result := '';
  AppendCodePoint(Result, CP);
end;

function ToCodePoints(const S: UnicodeString): TUniCodePoints;
var
  I, Len, N: Integer;
begin
  Result := nil;
  SetLength(Result, Length(S));
  N := 0;
  I := 1;
  while I <= Length(S) do
  begin
    Result[N] := CodePointAt(S, I, Len);
    Inc(N);
    Inc(I, Len);
  end;
  SetLength(Result, N);
end;

function FromCodePoints(const A: TUniCodePoints; AFrom, ATo: Integer): UnicodeString;
var
  I, K, CP: Integer;
begin
  Result := '';
  if ATo <= AFrom then
    Exit;
  SetLength(Result, (ATo - AFrom) * 2);
  K := 0;
  for I := AFrom to ATo - 1 do
  begin
    CP := A[I];
    if CP >= $10000 then
    begin
      CP := CP - $10000;
      Inc(K);
      Result[K] := WideChar($D800 + (CP shr 10));
      Inc(K);
      Result[K] := WideChar($DC00 + (CP and $3FF));
    end
    else
    begin
      Inc(K);
      Result[K] := WideChar(CP);
    end;
  end;
  SetLength(Result, K);
end;

function CodePointCount(const S: UnicodeString): Integer;
var
  I, Len: Integer;
begin
  Result := 0;
  I := 1;
  while I <= Length(S) do
  begin
    CodePointAt(S, I, Len);
    Inc(I, Len);
    Inc(Result);
  end;
end;

function IndexOfChar(const S: UnicodeString; C: WideChar): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Length(S) do
    if S[I] = C then
    begin
      Result := I;
      Exit;
    end;
end;

function Base64Decode(const S: AnsiString): TUniBytes;
var
  I, N, Acc, Bits, V: Integer;
  C: AnsiChar;
begin
  Result := nil;
  SetLength(Result, (Length(S) * 3) div 4 + 3);
  N := 0;
  Acc := 0;
  Bits := 0;
  for I := 1 to Length(S) do
  begin
    C := S[I];
    case C of
      'A'..'Z': V := Ord(C) - Ord('A');
      'a'..'z': V := Ord(C) - Ord('a') + 26;
      '0'..'9': V := Ord(C) - Ord('0') + 52;
      '+': V := 62;
      '/': V := 63;
    else
      V := -1;
    end;
    if V < 0 then
      Continue;
    Acc := ((Acc shl 6) or V) and $FFFFFF;
    Inc(Bits, 6);
    if Bits >= 8 then
    begin
      Dec(Bits, 8);
      Result[N] := (Acc shr Bits) and $FF;
      Inc(N);
    end;
  end;
  SetLength(Result, N);
end;

function SplitChar(const S: UnicodeString; Sep: WideChar): TUniStringArray;
var
  I, Start, N: Integer;
begin
  Result := nil;
  N := 1;
  for I := 1 to Length(S) do
    if S[I] = Sep then
      Inc(N);
  SetLength(Result, N);
  N := 0;
  Start := 1;
  for I := 1 to Length(S) do
    if S[I] = Sep then
    begin
      Result[N] := Copy(S, Start, I - Start);
      Inc(N);
      Start := I + 1;
    end;
  Result[N] := Copy(S, Start, Length(S) - Start + 1);
  Inc(N);
  SetLength(Result, N);
end;

end.
