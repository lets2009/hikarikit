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
    { エラーの場所（Where）。場所を持つ例外の型が上書きする。持たなければ False。LookDetail が引数を 1 つに絞るのに使う }
    function LookWhere(out AWhere: UnicodeString): Boolean; virtual;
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

{ ---- エラーの文に「見る引数」を足す部品（docs/error-detail.md。手本は Python 版 com_error_detail.py） ----
  公開の関数の本体を次の形で包む。値は array of const で渡し、except の中でだけ組み立てるので、エラーの起きないときは遅くならない。
    try 本体 except on LookE: Exception do begin LookDetail(LookE, 分野_LOOK_名前, [引数, …]); raise; end; end;
  整数（Int64・Integer・列挙の番号）・真偽・文字列（UnicodeString）はそのまま渡す。次の値は下の関数で印を付けて渡す。
  印は LookDetail が使い終わると捨てる。 }
{ 日付 }
function LkDate: TObject;
{ 一覧・表の件数（表は行の数） }
function LkCount(N: Int64): TObject;
{ バイト列の長さ }
function LkBytes(N: Int64): TObject;
{ 値なし（省略） }
function LkNull: TObject;
{ 多倍長の整数（10 進の文字列。符号は - だけ） }
function LkBig(const Decimal: UnicodeString): TObject;
{ 省略できる整数。Has が偽なら値なし }
function LkOptInt(Has: Boolean; V: Int64): TObject;
{ 例外の文の末尾に「（引数 名前: 形）」を足す（Spec の書き方は tools/error_look.py）。
  番号の無い例外・指定に無い番号には足さない。文に「（引数 」が既にあれば、その前で切ってから付け直す（外側の関数の引数で書き直す） }
procedure LookDetail(E: Exception; const Spec: UnicodeString; const Args: array of const);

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

function EHikariKitError.LookWhere(out AWhere: UnicodeString): Boolean;
begin
  AWhere := '';
  Result := False;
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

{ ================================================================ 見る引数 }

type
  { 値の印。Kind は D 日付・C 件数・B バイト数・N 値なし・I 整数（10 進の文字列 Text）・V 整数（Num） }
  TLookMark = class
  public
    Kind: Char;
    Num: Int64;
    Text: UnicodeString;
  end;

function LookMark(AKind: Char; ANum: Int64; const AText: UnicodeString): TObject;
var
  M: TLookMark;
begin
  M := TLookMark.Create;
  M.Kind := AKind;
  M.Num := ANum;
  M.Text := AText;
  Result := M;
end;

function LkDate: TObject;
begin
  Result := LookMark('D', 0, '');
end;

function LkCount(N: Int64): TObject;
begin
  Result := LookMark('C', N, '');
end;

function LkBytes(N: Int64): TObject;
begin
  Result := LookMark('B', N, '');
end;

function LkNull: TObject;
begin
  Result := LookMark('N', 0, '');
end;

function LkBig(const Decimal: UnicodeString): TObject;
begin
  Result := LookMark('I', 0, Decimal);
end;

function LkOptInt(Has: Boolean; V: Int64): TObject;
begin
  if Has then
    Result := LookMark('V', V, '')
  else
    Result := LookMark('N', 0, '');
end;

function LookInt(V: Int64; Show: Boolean): UnicodeString;
begin
  if Show then
    Result := IntStr(V)
  else if V < 0 then
    Result := '負の数'
  else if V = 0 then
    Result := '0'
  else
    Result := IntStr(Length(IntStr(V))) + ' 桁の数';
end;

function LookText1(const S: UnicodeString): UnicodeString;
begin
  if S = '' then
    Result := '空の文字列'
  else
    Result := IntStr(CodePointCount(S)) + ' 文字';
end;

{ 値の形（Show なら値）。形は Python 版 com_error_detail.shape と同じ }
function LookShape(const R: TVarRec; Show: Boolean): UnicodeString;
var
  M: TLookMark;
begin
  case R.VType of
    vtInteger:
      Result := LookInt(R.VInteger, Show);
    vtInt64:
      Result := LookInt(R.VInt64^, Show);
    vtBoolean:
      if not Show then
        Result := '値'
      else if R.VBoolean then
        Result := 'true'
      else
        Result := 'false';
    vtUnicodeString:
      Result := LookText1(UnicodeString(R.VUnicodeString));
    vtAnsiString:
      Result := LookText1(UnicodeString(AnsiString(R.VAnsiString)));
    vtWideString:
      Result := LookText1(UnicodeString(WideString(R.VWideString)));
    vtChar, vtWideChar:
      Result := '1 文字';
    vtObject:
      if R.VObject is TLookMark then
      begin
        M := TLookMark(R.VObject);
        case M.Kind of
          'D': Result := '日付';
          'C': Result := IntStr(M.Num) + ' 件';
          'B': Result := IntStr(M.Num) + ' バイト';
          'N': Result := '値なし';
          'V': Result := LookInt(M.Num, Show);
          'I':
            if Show then
              Result := M.Text
            else if (M.Text <> '') and (M.Text[1] = '-') then
              Result := '負の数'
            else if (M.Text = '') or (M.Text = '0') then
              Result := '0'
            else
              Result := IntStr(Length(M.Text)) + ' 桁の数';
        else
          Result := '値';
        end;
      end
      else
        Result := '値';
  else
    Result := '値';
  end;
end;

{ 足す文（見る引数が分からなければ空文字） }
function LookText(const Spec: UnicodeString; const Code: UnicodeString; const Args: array of const;
  HasWhere: Boolean; const Where: UnicodeString): UnicodeString;
var
  Bar, P, Q, I, K, N: Integer;
  Head, Tail, At, Key, Wh, Nm: UnicodeString;
  Names, Parts: TUniStringArray;
  Idx, Pick: array of Integer;
begin
  Result := '';
  Bar := Pos('|', Spec);
  if Bar = 0 then
    Exit;
  Head := Copy(Spec, 1, Bar - 1);
  Tail := ' ' + Copy(Spec, Bar + 1, Length(Spec));
  Key := ' ' + Code + '=';
  P := Pos(Key, Tail);
  if P = 0 then
    Exit;
  Q := P + Length(Key);
  K := Q;
  while (K <= Length(Tail)) and (Tail[K] <> ' ') do
    Inc(K);
  At := Copy(Tail, Q, K - Q);
  Names := SplitChar(Head, ',');
  Parts := SplitChar(At, '.');
  SetLength(Idx, Length(Parts));
  for I := 0 to High(Parts) do
    Idx[I] := StrToIntDef(string(Parts[I]), 0);
  // 候補が 2 つ以上でも、エラーの場所（: の前）が引数の名前ならその 1 つにする
  if HasWhere and (Length(Idx) > 1) then
  begin
    Wh := Where;
    K := Pos(':', Wh);
    if K > 0 then
      Wh := Copy(Wh, 1, K - 1);
    Pick := nil;
    for I := 0 to High(Idx) do
    begin
      if Idx[I] > High(Names) then
        Continue;
      Nm := Names[Idx[I]];
      while (Nm <> '') and ((Nm[Length(Nm)] = '=') or (Nm[Length(Nm)] = '-')) do
        Nm := Copy(Nm, 1, Length(Nm) - 1);
      if Nm = Wh then
      begin
        N := Length(Pick);
        SetLength(Pick, N + 1);
        Pick[N] := Idx[I];
      end;
    end;
    if Length(Pick) > 0 then
      Idx := Pick;
  end;
  N := 0;
  for I := 0 to High(Idx) do
  begin
    K := Idx[I];
    if (K < 0) or (K > High(Names)) or (K > High(Args)) then
      Continue;
    Nm := Names[K];
    if N > 0 then
      Result := Result + '、';
    Inc(N);
    if Nm[Length(Nm)] = '-' then
      Result := Result + Copy(Nm, 1, Length(Nm) - 1)
    else if Nm[Length(Nm)] = '=' then
      Result := Result + Copy(Nm, 1, Length(Nm) - 1) + ': ' + LookShape(Args[K], True)
    else
      Result := Result + Nm + ': ' + LookShape(Args[K], False);
  end;
  if Result <> '' then
    Result := '（引数 ' + Result + '）';
end;

procedure LookDetail(E: Exception; const Spec: UnicodeString; const Args: array of const);
var
  Err: EHikariKitError;
  Msg, Wh: UnicodeString;
  P, I: Integer;
  Has: Boolean;
begin
  try
    if not (E is EHikariKitError) then
      Exit;
    Err := EHikariKitError(E);
    if Err.ErrorCode = '' then
      Exit;
    Msg := UnicodeString(E.Message);
    P := Pos('（引数 ', Msg);
    if P > 0 then
      Msg := Copy(Msg, 1, P - 1);
    Wh := '';
    Has := Err.LookWhere(Wh);
    E.Message := string(Msg + LookText(Spec, Err.ErrorCode, Args, Has, Wh));
  finally
    for I := 0 to High(Args) do
      if (Args[I].VType = vtObject) and (Args[I].VObject is TLookMark) then
        Args[I].VObject.Free;
  end;
end;

end.
