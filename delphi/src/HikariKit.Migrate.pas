{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit データ移行・変換モジュール（migrate。Python 版 hikarikit.migrate の Object Pascal 版）。
  項目の値の変換（空・真偽・数のゆれ・桁数・文字数）と、定義の表による一括変換。
  このユニットの「内部用」は codemap・reconcile_totals・delta・validate が使う共通の部品（python の migrate/_core.py）。
  依存: HikariKit.Bizcore・HikariKit.DatesText・HikariKit.Text・HikariKit.Nayose・HikariKit.Number・HikariKit.Dates。
  仕様は 説明書_データ移行モジュール.md。 }
unit HikariKit.Migrate;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TMigrateValue = class
  public
    class function IsBlank(const T: UnicodeString): Boolean;
    { 真偽。空のゆれなら -1（!NULL）、偽 0、真 1 }
    class function ParseBool(const T: UnicodeString): Integer;
    class function ParseNumber(const T: UnicodeString; Mode: Int64): UnicodeString;
    class function SetScale(const T: UnicodeString; Scale, Mode: Int64): UnicodeString;
    class function FitDecimal(const T: UnicodeString; Prec, Scale, Mode: Int64): UnicodeString;
    class function FitInt(const T: UnicodeString; Bits: Int64; Signed: Boolean): UnicodeString;
    class function Length(const T: UnicodeString; Unit_: Int64): Int64;
    class function FitText(const T: UnicodeString; Mx, Unit_, Mode: Int64): UnicodeString;
    class function Pad(const T: UnicodeString; W: Int64; const Fill: UnicodeString; Side: Int64): UnicodeString;
    class function Substr(const T: UnicodeString; Start, Ln: Int64): UnicodeString;
    class function SplitPart(const T, Delim: UnicodeString; Idx: Int64): UnicodeString;
  end;

  TMigrateConvert = class
  public
    class function Value(const Text, Kind: UnicodeString; const Params: TUniStringArray): UnicodeString;
    class function Kinds: TUniStringArray;
    class function Apply(const Table, Defs: TBizTable; const Options: UnicodeString): TBizTable;
    class function ApplyColumn(const Table: TBizTable; Col: Int64; const Kind: UnicodeString;
      const Params: TUniStringArray; const Options: UnicodeString): TBizTable;
    class function Errors(const Table, Defs: TBizTable; const Options: UnicodeString): TBizTable;
    class function CheckDefs(const Defs: TBizTable; NCols: Int64): Int64;
    class function FindOverflow(const Table, Limits: TBizTable; const Options: UnicodeString): TBizTable;
  end;

{ ======================================================================== 内部用（migrate/_core.py） }
const
  MIG_MAX_ROWS = 2000000;
  MIG_MAX_COLS = 1000;
  MIG_MAX_LEN = 1000000;
  MIG_MAX_DIGITS = 38;
  MIG_MAX_SCALE_SUM = 9;
  MIG_I63 = High(Int64);
  MIG_MAX_LIST = 1000000;

type
  { 文字列 → 0 以上の整数の索引（キーは追加順に 0, 1, 2 …）。順序の決まった集合・辞書に使う }
  TStrIndex = class
  private
    FKeys: TUniStringArray;
    FSlots: array of Integer;
    FCount: Integer;
    procedure Rehash;
  public
    constructor Create;
    function Find(const Key: UnicodeString): Integer;
    { 無ければ追加して新しい番号、あれば既存の番号を返す。Added は新規か }
    function Add(const Key: UnicodeString; out Added: Boolean): Integer;
    function Key(I: Integer): UnicodeString;
    property Count: Integer read FCount;
  end;

  TIntList = array of Integer;
  { 比べる関数（Ctx は呼ぶ側が渡す任意のもの。負・0・正） }
  TCmpFn = function(Ctx: Pointer; A, B: Integer): Integer;

{ 文字列をコードポイントの順に比べる（−1・0・1） }
function CmpStr(const A, B: UnicodeString): Integer;
{ 文字列の並び（Ctx は TUniStringArray へのポインタ）の添字 A・B を比べる（コードポイントの順） }
function CmpStrIdx(Ctx: Pointer; A, B: Integer): Integer;
{ 添字の並び Idx を Cmp で安定に並べ替える（マージソート） }
procedure StableSort(var Idx: TIntList; Ctx: Pointer; Cmp: TCmpFn);
{ 0..N-1 の添字の並び }
function IdentityList(N: Integer): TIntList;
{ 文字列の並びを並べ替える（コードポイントの順）。重複は残す }
procedure SortStrings(var A: TUniStringArray);

{ エラーを実行役の書き方（!INVALID@場所 など）にする。日付の例外も扱う }
function MigCodeOf(E: Exception): UnicodeString;
{ 表の where 番目（行:列）で起きたエラー E を、場所つきのエラーにして上げる（RANGE は場所なし・PARSE は INVALID@場所） }
procedure MigRaiseAt(E: Exception; const Where: UnicodeString);
{ この例外はこのモジュールの捕まえる種類（bizcore の例外・日付の例外）か }
function MigIsCatch(E: Exception): Boolean;

function MigStrip(const S: UnicodeString): UnicodeString;
function MigAsciiLower(const S: UnicodeString): UnicodeString;
function MigFoldKey(const S: UnicodeString; Flags: Integer): UnicodeString;
function MigIsDig(const S: UnicodeString): Boolean;
function MigParseCols(const V, Where: UnicodeString; MaxN: Integer): TIntList;
{ spec の列番号の並び。無ければ HasIt が False }
function MigOptCols(const O: TSpec; const Name: UnicodeString; MaxN: Integer; out HasIt: Boolean): TIntList;
function MigOptInt(const O: TSpec; const Name: UnicodeString; Lo, Hi, Def: Int64): Int64;
procedure MigCheckTable(const T: TBizTable);
function MigCell(const Row: TUniStringArray; C: Integer): UnicodeString;
function MigWidth(const T: TBizTable): Integer;
procedure MigNeedCol(C: Int64);

{ 数のゆれを読む。Mode 0 そのまま・1 整数だけ・2 小数点以下の末尾の 0 を落とす。読めなければ PARSE・桁が 38 超は RANGE }
procedure MigReadNumber(const Text: UnicodeString; Mode: Integer; out V: TBig; out Scale: Integer);
function MigFmtDec(const V: TBig; Scale: Integer): UnicodeString;
function MigRescale(const V: TBig; S, New_, Mode: Integer): TBig;
function MigDecCmp(const Va: TBig; Sa: Integer; const Vb: TBig; Sb: Integer): Integer;
{ (整数, 桁数) の並びの合計。桁数は最大にそろえる。9 超は RANGE。Check なら ±(2^63−1) に入らないとき RANGE }
procedure MigSumScaled(const Vals: array of TBig; const Scales: array of Integer; Check: Boolean; out Total: TBig;
  out Sc: Integer);
function MigIsBlank(const T: UnicodeString): Boolean;
function MigParseBool(const T: UnicodeString): Integer;
procedure MigSurrogateFree(const S: UnicodeString);
function MigTextLength(const S: UnicodeString; Unit_: Integer): Int64;
{ 行番号つきのデータ行（見出しを除く）の添字（0 始まりの添字の並び）。行番号は添字 + 1 }
function MigDataRows(const T: TBizTable; Header: Boolean): TIntList;

implementation

uses
  HikariKit.Dates, HikariKit.DatesCalc, HikariKit.DatesText, HikariKit.Text, HikariKit.Nayose, HikariKit.Number, HikariKit.ComErrorCodes, HikariKit.Migrate.ErrorCodes;

{ ---- 文字列の比較・並べ替え・索引 ---- }

function CpKey(U: Word): Integer;
begin
  if U >= $E000 then
    Result := U - $800
  else if U >= $D800 then
    Result := U + $2000
  else
    Result := U;
end;

function CmpStr(const A, B: UnicodeString): Integer;
var
  I, N: Integer;
  Ka, Kb: Integer;
begin
  N := Length(A);
  if Length(B) < N then
    N := Length(B);
  for I := 1 to N do
    if A[I] <> B[I] then
    begin
      Ka := CpKey(Word(A[I]));
      Kb := CpKey(Word(B[I]));
      if Ka < Kb then
        Result := -1
      else
        Result := 1;
      Exit;
    end;
  if Length(A) < Length(B) then
    Result := -1
  else if Length(A) > Length(B) then
    Result := 1
  else
    Result := 0;
end;

function IdentityList(N: Integer): TIntList;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, N);
  for I := 0 to N - 1 do
    Result[I] := I;
end;

procedure StableSort(var Idx: TIntList; Ctx: Pointer; Cmp: TCmpFn);
var
  Tmp: TIntList;
  N, W, Lo, Mid, Hi, I, J, K: Integer;
begin
  N := Length(Idx);
  if N < 2 then
    Exit;
  Tmp := nil;
  SetLength(Tmp, N);
  W := 1;
  while W < N do
  begin
    Lo := 0;
    while Lo < N do
    begin
      Mid := Lo + W;
      if Mid > N then
        Mid := N;
      Hi := Lo + 2 * W;
      if Hi > N then
        Hi := N;
      I := Lo;
      J := Mid;
      K := Lo;
      while (I < Mid) and (J < Hi) do
      begin
        if Cmp(Ctx, Idx[J], Idx[I]) < 0 then
        begin
          Tmp[K] := Idx[J];
          Inc(J);
        end
        else
        begin
          Tmp[K] := Idx[I];
          Inc(I);
        end;
        Inc(K);
      end;
      while I < Mid do
      begin
        Tmp[K] := Idx[I];
        Inc(I);
        Inc(K);
      end;
      while J < Hi do
      begin
        Tmp[K] := Idx[J];
        Inc(J);
        Inc(K);
      end;
      Lo := Lo + 2 * W;
    end;
    for I := 0 to N - 1 do
      Idx[I] := Tmp[I];
    W := W * 2;
  end;
end;

type
  PStrArr = ^TUniStringArray;

function CmpStrIdx(Ctx: Pointer; A, B: Integer): Integer;
begin
  Result := CmpStr(PStrArr(Ctx)^[A], PStrArr(Ctx)^[B]);
end;

procedure SortStrings(var A: TUniStringArray);
var
  Idx: TIntList;
  R: TUniStringArray;
  I: Integer;
begin
  Idx := IdentityList(Length(A));
  StableSort(Idx, @A, CmpStrIdx);
  R := nil;
  SetLength(R, Length(A));
  for I := 0 to High(A) do
    R[I] := A[Idx[I]];
  A := R;
end;

{$PUSH}{$Q-}{$R-}
function HashStr(const S: UnicodeString): Cardinal;
var
  I: Integer;
  H: Cardinal;
begin
  H := 2166136261;
  for I := 1 to Length(S) do
    H := (H xor Cardinal(Ord(S[I]))) * 16777619;
  Result := H;
end;
{$POP}

constructor TStrIndex.Create;
begin
  inherited Create;
  SetLength(FSlots, 16);
  FillChar(FSlots[0], 16 * SizeOf(Integer), $FF);
  FCount := 0;
end;

procedure TStrIndex.Rehash;
var
  I, Cap, H: Integer;
begin
  Cap := Length(FSlots) * 2;
  SetLength(FSlots, Cap);
  FillChar(FSlots[0], Cap * SizeOf(Integer), $FF);
  for I := 0 to FCount - 1 do
  begin
    H := Integer(HashStr(FKeys[I]) and Cardinal(Cap - 1));
    while FSlots[H] >= 0 do
      H := (H + 1) and (Cap - 1);
    FSlots[H] := I;
  end;
end;

function TStrIndex.Find(const Key: UnicodeString): Integer;
var
  H, Mask: Integer;
begin
  Mask := Length(FSlots) - 1;
  H := Integer(HashStr(Key) and Cardinal(Mask));
  while FSlots[H] >= 0 do
  begin
    if FKeys[FSlots[H]] = Key then
    begin
      Result := FSlots[H];
      Exit;
    end;
    H := (H + 1) and Mask;
  end;
  Result := -1;
end;

function TStrIndex.Add(const Key: UnicodeString; out Added: Boolean): Integer;
var
  H, Mask: Integer;
begin
  Mask := Length(FSlots) - 1;
  H := Integer(HashStr(Key) and Cardinal(Mask));
  while FSlots[H] >= 0 do
  begin
    if FKeys[FSlots[H]] = Key then
    begin
      Result := FSlots[H];
      Added := False;
      Exit;
    end;
    H := (H + 1) and Mask;
  end;
  if FCount >= Length(FKeys) then
    SetLength(FKeys, Length(FKeys) * 2 + 8);
  FKeys[FCount] := Key;
  FSlots[H] := FCount;
  Result := FCount;
  Inc(FCount);
  Added := True;
  if FCount * 2 > Length(FSlots) then
    Rehash;
end;

function TStrIndex.Key(I: Integer): UnicodeString;
begin
  Result := FKeys[I];
end;

{ ---- エラー ---- }

function MigIsCatch(E: Exception): Boolean;
begin
  Result := (E is EBizError) or (E is EHikariKitDateError);
end;

function KindStr(K: THikariKitErrorKind): UnicodeString;
begin
  case K of
    ukRange: Result := '!RANGE';
    ukParse: Result := '!PARSE';
  else
    Result := '!INVALID';
  end;
end;

function MigCodeOf(E: Exception): UnicodeString;
begin
  if E is EBizError then
    Result := EBizError(E).Code
  else if E is EHikariKitError then
    Result := KindStr(EHikariKitError(E).Kind)
  else
    Result := '!INVALID';
end;

procedure MigRaiseAt(E: Exception; const Where: UnicodeString);
var
  K: THikariKitErrorKind;
begin
  if E is EBizError then
  begin
    case EBizError(E).BizKind of
      bkRange: RaiseRange('範囲の外です', EBizError(E).ErrorCode);
      bkProtocol: RaiseShape;
      // PARSE は種類が INVALID に変わるので、元の番号は引き継げない（番号の種類は 1 つ）
      bkParse: RaiseInvalidAt(Where, '不正な値です', MIGRATE_E_CELL_UNREADABLE);
    else
      RaiseInvalidAt(Where, '不正な値です', EBizError(E).ErrorCode);
    end;
  end;
  K := ukInvalid;
  if E is EHikariKitError then
    K := EHikariKitError(E).Kind;
  if K = ukRange then
    RaiseRange('範囲の外です', EHikariKitError(E).ErrorCode)
  else if K = ukParse then
    RaiseInvalidAt(Where, '不正な値です', MIGRATE_E_CELL_UNREADABLE)
  else if E is EHikariKitError then
    RaiseInvalidAt(Where, '不正な値です', EHikariKitError(E).ErrorCode)
  else
    RaiseInvalidAt(Where);
end;

{ ---- 小さな部品 ---- }

function IsWsCh(C: WideChar): Boolean;
begin
  Result := (C = ' ') or (C = #9) or (C = #13) or (C = #10) or (Ord(C) = $3000);
end;

function MigStrip(const S: UnicodeString): UnicodeString;
var
  A, B: Integer;
begin
  A := 1;
  B := Length(S);
  while (A <= B) and IsWsCh(S[A]) do
    Inc(A);
  while (B >= A) and IsWsCh(S[B]) do
    Dec(B);
  if (A = 1) and (B = Length(S)) then
    Result := S
  else
    Result := Copy(S, A, B - A + 1);
end;

function MigAsciiLower(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    if (Result[I] >= 'A') and (Result[I] <= 'Z') then
      Result[I] := WideChar(Ord(Result[I]) + 32);
end;

function MigFoldKey(const S: UnicodeString; Flags: Integer): UnicodeString;
begin
  Result := S;
  if (Flags and 2) <> 0 then
    Result := FullwidthAsciiToHalf(Result);
  if (Flags and 1) <> 0 then
    Result := MigStrip(Result);
  if (Flags and 4) <> 0 then
    Result := MigAsciiLower(Result);
end;

function MigIsDig(const S: UnicodeString): Boolean;
begin
  Result := IsAsciiDigits(S);
end;

function MigParseCols(const V, Where: UnicodeString; MaxN: Integer): TIntList;
var
  Parts: TUniStringArray;
  I, J, N: Integer;
begin
  Parts := SplitChar(V, ',');
  if Length(Parts) > MaxN then
    RaiseInvalidAt(Where, '不正な値です', MIGRATE_E_BAD_COLUMN_LIST);
  Result := nil;
  SetLength(Result, Length(Parts));
  for I := 0 to High(Parts) do
  begin
    if (not IsAsciiDigits(Parts[I])) or (Length(Parts[I]) > 4) or (Parts[I][1] = '0') then
      RaiseInvalidAt(Where, '不正な値です', MIGRATE_E_BAD_COLUMN_LIST);
    N := Integer(DigitsToInt(Parts[I]));
    if (N < 1) or (N > MIG_MAX_COLS) then
      RaiseInvalidAt(Where, '不正な値です', MIGRATE_E_BAD_COLUMN_LIST);
    for J := 0 to I - 1 do
      if Result[J] = N then
        RaiseInvalidAt(Where, '不正な値です', MIGRATE_E_BAD_COLUMN_LIST);
    Result[I] := N;
  end;
end;

function MigOptCols(const O: TSpec; const Name: UnicodeString; MaxN: Integer; out HasIt: Boolean): TIntList;
begin
  HasIt := SpecHas(O, Name);
  if HasIt then
    Result := MigParseCols(SpecGet(O, Name), Name, MaxN)
  else
    Result := nil;
end;

function MigOptInt(const O: TSpec; const Name: UnicodeString; Lo, Hi, Def: Int64): Int64;
begin
  Result := SpecIntDef(O, Name, Lo, Hi, Def);
end;

procedure MigCheckTable(const T: TBizTable);
begin
  if Length(T) > MIG_MAX_ROWS then
    RaiseRange('範囲の外です', MIGRATE_E_TOO_MANY_ROWS);
end;

function MigCell(const Row: TUniStringArray; C: Integer): UnicodeString;
begin
  if C <= Length(Row) then
    Result := Row[C - 1]
  else
    Result := '';
end;

function MigWidth(const T: TBizTable): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(T) do
    if Length(T[I]) > Result then
      Result := Length(T[I]);
end;

procedure MigNeedCol(C: Int64);
begin
  if C < 1 then
    RaiseInvalid('不正な値です', MIGRATE_E_BAD_COLUMN_NUMBER);
  if C > MIG_MAX_COLS then
    RaiseRange('範囲の外です', MIGRATE_E_COLUMN_TOO_LARGE);
end;

function MigDataRows(const T: TBizTable; Header: Boolean): TIntList;
var
  I, N, St: Integer;
begin
  MigCheckTable(T);
  if Header then
    St := 1
  else
    St := 0;
  Result := nil;
  if Length(T) <= St then
    Exit;
  SetLength(Result, Length(T) - St);
  N := 0;
  for I := St to High(T) do
  begin
    Result[N] := I;
    Inc(N);
  end;
end;

{ ---- 10 進数 ---- }

function LStripZeros(const S: UnicodeString): UnicodeString;
var
  K: Integer;
begin
  K := 1;
  while (K <= Length(S)) and (S[K] = '0') do
    Inc(K);
  Result := Copy(S, K, MaxInt);
end;

function RStripZeros(const S: UnicodeString): UnicodeString;
var
  N: Integer;
begin
  N := Length(S);
  while (N > 0) and (S[N] = '0') do
    Dec(N);
  Result := Copy(S, 1, N);
end;

procedure MigReadNumber(const Text: UnicodeString; Mode: Integer; out V: TBig; out Scale: Integer);
var
  S, Ip, Fp: UnicodeString;
  Neg, P, I, K, NDig: Integer;
  G: TUniStringArray;
  Ok: Boolean;
begin
  S := FullwidthAsciiToHalf(Text);
  for I := 1 to Length(S) do
    if Ord(S[I]) = $2212 then
      S[I] := '-'
    else if Ord(S[I]) = $FFE5 then
      S[I] := WideChar($A5);
  S := MigStrip(S);
  Neg := 0;
  if (Length(S) >= 2) and (S[1] = '(') and (S[Length(S)] = ')') then
  begin
    Inc(Neg);
    S := MigStrip(Copy(S, 2, Length(S) - 2));
  end;
  if (S <> '') and ((Ord(S[1]) = $25B3) or (Ord(S[1]) = $25B2)) then
  begin
    Inc(Neg);
    S := MigStrip(Copy(S, 2, MaxInt));
  end;
  if (S <> '') and ((S[1] = '+') or (S[1] = '-')) then
  begin
    if S[1] = '-' then
      Inc(Neg);
    S := MigStrip(Copy(S, 2, MaxInt));
  end;
  if (S <> '') and (Ord(S[1]) = $A5) then
  begin
    S := MigStrip(Copy(S, 2, MaxInt));
    if (S <> '') and ((S[1] = '+') or (S[1] = '-')) then
    begin
      if S[1] = '-' then
        Inc(Neg);
      S := MigStrip(Copy(S, 2, MaxInt));
    end;
  end;
  if (S <> '') and (Ord(S[Length(S)]) = $5186) then
    S := MigStrip(Copy(S, 1, Length(S) - 1));
  if (S <> '') and (S[Length(S)] = '-') then
  begin
    Inc(Neg);
    S := MigStrip(Copy(S, 1, Length(S) - 1));
  end;
  if (Neg > 1) or (S = '') then
    RaiseParse('読み取れません', MIGRATE_E_NUMBER_UNREADABLE);
  P := Pos('.', S);
  if P > 0 then
  begin
    Ip := Copy(S, 1, P - 1);
    Fp := Copy(S, P + 1, MaxInt);
    if not IsAsciiDigits(Fp) then
      RaiseParse('読み取れません', MIGRATE_E_NUMBER_UNREADABLE);
  end
  else
  begin
    Ip := S;
    Fp := '';
  end;
  if Pos(',', Ip) > 0 then
  begin
    G := SplitChar(Ip, ',');
    Ok := (Length(G[0]) >= 1) and (Length(G[0]) <= 3);
    for K := 1 to High(G) do
      if Length(G[K]) <> 3 then
        Ok := False;
    for K := 0 to High(G) do
      if not IsAsciiDigits(G[K]) then
        Ok := False;
    if not Ok then
      RaiseParse('読み取れません', MIGRATE_E_NUMBER_UNREADABLE);
    Ip := '';
    for K := 0 to High(G) do
      Ip := Ip + G[K];
  end;
  if not IsAsciiDigits(Ip) then
    RaiseParse('読み取れません', MIGRATE_E_NUMBER_UNREADABLE);
  Ip := LStripZeros(Ip);
  if Ip = '' then
    Ip := '0';
  if Mode = 2 then
    Fp := RStripZeros(Fp)
  else if Mode = 1 then
  begin
    if RStripZeros(Fp) <> '' then
      RaiseInvalid('不正な値です', MIGRATE_E_NOT_WHOLE_NUMBER);
    Fp := '';
  end;
  if Ip = '0' then
    NDig := 0
  else
    NDig := Length(Ip);
  if NDig + Length(Fp) > MIG_MAX_DIGITS then
    RaiseRange('範囲の外です', MIGRATE_E_NUMBER_TOO_LONG);
  V := BigFromDigits(Ip + Fp);
  if (Neg > 0) and not BigIsZero(V) then
    V := -V;
  Scale := Length(Fp);
end;

function MigFmtDec(const V: TBig; Scale: Integer): UnicodeString;
var
  S: UnicodeString;
begin
  S := BigToStr(BigAbs(V));
  while Length(S) < Scale + 1 do
    S := '0' + S;
  if Scale = 0 then
    Result := S
  else
    Result := Copy(S, 1, Length(S) - Scale) + '.' + Copy(S, Length(S) - Scale + 1, Scale);
  if V.Neg then
    Result := '-' + Result;
end;

function MigRescale(const V: TBig; S, New_, Mode: Integer): TBig;
begin
  if New_ >= S then
    Result := V * BigPow10(New_ - S)
  else
    Result := RoundDivBig(V, BigPow10(S - New_), Mode);
end;

function MigDecCmp(const Va: TBig; Sa: Integer; const Vb: TBig; Sb: Integer): Integer;
var
  S: Integer;
  X, Y: TBig;
begin
  if Sa > Sb then
    S := Sa
  else
    S := Sb;
  X := Va * BigPow10(S - Sa);
  Y := Vb * BigPow10(S - Sb);
  Result := BigCmp(X, Y);
end;

procedure MigSumScaled(const Vals: array of TBig; const Scales: array of Integer; Check: Boolean; out Total: TBig;
  out Sc: Integer);
var
  I: Integer;
begin
  Sc := 0;
  for I := 0 to High(Vals) do
    if Scales[I] > Sc then
      Sc := Scales[I];
  if Sc > MIG_MAX_SCALE_SUM then
    RaiseRange('範囲の外です', MIGRATE_E_SCALE_TOO_LARGE);
  Total := BigOf(0);
  for I := 0 to High(Vals) do
    Total := Total + Vals[I] * BigPow10(Sc - Scales[I]);
  if Check and (not BigFitsI64(Total)) then
    RaiseRange('範囲の外です', MIGRATE_E_SUM_OUT_OF_RANGE);
end;

{ ---- 空・真偽 ---- }

const
  TRUE_TOKENS: array[0..15] of UnicodeString = ('1', 'y', 'yes', 'true', 't', 'on', '有', '有り', 'あり', '○', '〇',
    '◯', '◎', 'はい', '要', '真');
  FALSE_TOKENS: array[0..13] of UnicodeString = ('0', 'n', 'no', 'false', 'f', 'off', '無', '無し', 'なし', '×', '✕',
    'いいえ', '不要', '偽');

function Tok(const S: UnicodeString): UnicodeString;
begin
  Result := MigAsciiLower(MigStrip(FullwidthAsciiToHalf(S)));
end;

function IsBlankTok(const T: UnicodeString): Boolean;
begin
  Result := (T = '') or (T = 'null') or (T = 'nil') or (T = 'n/a') or (T = '-') or (T = '--') or (T = '\n');
end;

function MigIsBlank(const T: UnicodeString): Boolean;
begin
  Result := IsBlankTok(Tok(T));
end;

function MigParseBool(const T: UnicodeString): Integer;
var
  S: UnicodeString;
  I: Integer;
begin
  S := Tok(T);
  if IsBlankTok(S) then
  begin
    Result := -1;
    Exit;
  end;
  for I := 0 to High(TRUE_TOKENS) do
    if TRUE_TOKENS[I] = S then
    begin
      Result := 1;
      Exit;
    end;
  for I := 0 to High(FALSE_TOKENS) do
    if FALSE_TOKENS[I] = S then
    begin
      Result := 0;
      Exit;
    end;
  RaiseInvalid('不正な値です', MIGRATE_E_BAD_BOOL);
  Result := 0;
end;

{ ---- 長さ・文字 ---- }

procedure MigSurrogateFree(const S: UnicodeString);
var
  I: Integer;
  U: Integer;
begin
  I := 1;
  while I <= Length(S) do
  begin
    U := Ord(S[I]);
    if (U >= $D800) and (U <= $DBFF) and (I < Length(S)) and (Ord(S[I + 1]) >= $DC00) and (Ord(S[I + 1]) <= $DFFF) then
      Inc(I, 2)
    else
    begin
      if (U >= $D800) and (U <= $DFFF) then
        RaiseInvalid('不正な値です', MIGRATE_E_SURROGATE_CHAR);
      Inc(I);
    end;
  end;
end;

function CharLen(CP: Integer; Unit_: Integer): Integer;
begin
  if Unit_ = 0 then
    Result := 1
  else if Unit_ = 2 then
  begin
    if CP < $80 then Result := 1
    else if CP < $800 then Result := 2
    else if CP < $10000 then Result := 3
    else Result := 4;
  end
  else
  begin
    if not TCp932.IsCp932Char(CP) then
      RaiseInvalid('不正な値です', MIGRATE_E_CHAR_NOT_CP932);
    if (CP <= $7F) or ((CP >= $FF61) and (CP <= $FF9F)) then
      Result := 1
    else
      Result := 2;
  end;
end;

function MigTextLength(const S: UnicodeString; Unit_: Integer): Int64;
var
  Cps: TUniCodePoints;
  I: Integer;
begin
  Cps := ToCodePoints(S);
  Result := 0;
  for I := 0 to High(Cps) do
    Result := Result + CharLen(Cps[I], Unit_);
end;

{ ---- 例外を INVALID にして既存のモジュールを呼ぶ（lib） ---- }
{ 既存のモジュールの例外は INVALID にする。このモジュールの例外・日付の例外はそのまま通す。
  使い方: try X except on E: Exception do LibFail(E); end;  の形が書けないので、各呼び出しで下の形にする。 }

function LibKanaHankaku(const T: UnicodeString; Flags: Integer): UnicodeString;
begin
  try
    Result := TKana.ToHankaku(T, Flags);
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibKanaZenkaku(const T: UnicodeString; Flags: Integer): UnicodeString;
begin
  try
    Result := TKana.ToZenkaku(T, Flags);
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibHira2Kata(const T: UnicodeString): UnicodeString;
begin
  try
    Result := TKana.HiraganaToKatakana(T);
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibKata2Hira(const T: UnicodeString): UnicodeString;
begin
  try
    Result := TKana.KatakanaToHiragana(T);
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function IsoOf(const D: TUniDate): UnicodeString;
begin
  Result := DxFmtDate(DxOrdOf(D));
end;

function ParseDateStrip(const T: UnicodeString): TUniDate;
begin
  Result := TDateText.ParseDate(MigStrip(T));
end;

function LibWarekiParse(const T: UnicodeString): UnicodeString;
begin
  try
    Result := IsoOf(TWareki.Parse(T));
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibWarekiFormat(const D: TUniDate; Style: Integer): UnicodeString;
begin
  try
    Result := TWareki.Format(D, TWarekiStyle(Style));
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibNayose(Which: Integer; const T: UnicodeString; A, B: Integer): UnicodeString;
begin
  try
    case Which of
      0: Result := TNayose.NormalizeText(T, A);
      1: Result := TNayose.NormalizeCompany(T, A, B);
      2: Result := TNayose.NormalizePerson(T, A);
      3: Result := TNayose.NormalizeKana(T, A);
      4: Result := TNayose.NormalizeAddress(T, A);
    else
      Result := TNayose.StandardKanji(T);
    end;
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibPhone(const T: UnicodeString; Postal: Boolean): UnicodeString;
begin
  try
    if Postal then
      Result := TPhoneNumbers.FormatPostalCode(T)
    else
      Result := TPhoneNumbers.FormatPhone(T);
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibCp932Safe(const T: UnicodeString): UnicodeString;
begin
  try
    Result := TCp932.ToCp932Safe(T);
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

function LibCodeNormalize(const T: UnicodeString): UnicodeString;
begin
  try
    Result := TCheckDigits.Normalize(T);
  except
    on EBizError do raise;
    on EHikariKitDateError do raise;
    on E: EHikariKitError do RaiseInvalid('不正な値です', E.ErrorCode);
  end;
end;

{ ---- TMigrateValue ---- }

procedure NeedMode4(M: Int64);
begin
  if (M < 0) or (M > 3) then
    RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
end;

class function TMigrateValue.IsBlank(const T: UnicodeString): Boolean;
begin
  Result := MigIsBlank(T);
end;

class function TMigrateValue.ParseBool(const T: UnicodeString): Integer;
begin
  try
    Result := MigParseBool(T);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_PARSE_BOOL, [T]);
      raise;
    end;
  end;
end;

class function TMigrateValue.ParseNumber(const T: UnicodeString; Mode: Int64): UnicodeString;
var
  V: TBig;
  S: Integer;
begin
  try
    if (Mode < 0) or (Mode > 2) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    MigReadNumber(T, Integer(Mode), V, S);
    Result := MigFmtDec(V, S);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_PARSE_NUMBER, [T, Mode]);
      raise;
    end;
  end;
end;

function NDigitsOf(const V: TBig): Integer;
begin
  Result := System.Length(BigToStr(BigAbs(V)));
end;

class function TMigrateValue.SetScale(const T: UnicodeString; Scale, Mode: Int64): UnicodeString;
var
  V, R: TBig;
  S: Integer;
begin
  try
    if (Scale < 0) or (Scale > 18) then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    NeedMode4(Mode);
    MigReadNumber(T, 0, V, S);
    R := MigRescale(V, S, Integer(Scale), Integer(Mode));
    if NDigitsOf(R) > MIG_MAX_DIGITS then
      RaiseRange('範囲の外です', MIGRATE_E_NUMBER_TOO_LONG);
    Result := MigFmtDec(R, Integer(Scale));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_SET_SCALE, [T, Scale, Mode]);
      raise;
    end;
  end;
end;

class function TMigrateValue.FitDecimal(const T: UnicodeString; Prec, Scale, Mode: Int64): UnicodeString;
var
  V, R, Ip: TBig;
  S, N: Integer;
begin
  try
    if (Prec < 1) or (Prec > MIG_MAX_DIGITS) or (Scale < 0) or (Scale > Prec) then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    NeedMode4(Mode);
    MigReadNumber(T, 0, V, S);
    R := MigRescale(V, S, Integer(Scale), Integer(Mode));
    Ip := BDivTrunc(BigAbs(R), BigPow10(Integer(Scale)));
    if BigIsZero(Ip) then
      N := 0
    else
      N := NDigitsOf(Ip);
    if N > Prec - Scale then
      RaiseRange('範囲の外です', MIGRATE_E_DECIMAL_OVERFLOW);
    Result := MigFmtDec(R, Integer(Scale));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_FIT_DECIMAL, [T, Prec, Scale, Mode]);
      raise;
    end;
  end;
end;

class function TMigrateValue.FitInt(const T: UnicodeString; Bits: Int64; Signed: Boolean): UnicodeString;
var
  V, Lo, Hi: TBig;
  S: Integer;
begin
  try
    if (Bits <> 8) and (Bits <> 16) and (Bits <> 32) and (Bits <> 64) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    MigReadNumber(T, 1, V, S);
    Lo := BigOf(0);
    case Bits of
      8: Hi := BigOf(255);
      16: Hi := BigOf(65535);
      32: Hi := BigOf(Int64(4294967295));
    else
      Hi := BigFromDigits('18446744073709551615');
    end;
    if Signed then
      case Bits of
        8: begin Lo := BigOf(-128); Hi := BigOf(127); end;
        16: begin Lo := BigOf(-32768); Hi := BigOf(32767); end;
        32: begin Lo := BigOf(Int64(-2147483648)); Hi := BigOf(Int64(2147483647)); end;
      else
        begin
          Lo := -BigFromDigits('9223372036854775808');
          Hi := BigFromDigits('9223372036854775807');
        end;
      end;
    if (V < Lo) or (V > Hi) then
      RaiseRange('範囲の外です', MIGRATE_E_INT_OVERFLOW);
    Result := BigToStr(V);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_FIT_INT, [T, Bits, Signed]);
      raise;
    end;
  end;
end;

class function TMigrateValue.Length(const T: UnicodeString; Unit_: Int64): Int64;
begin
  try
    if (Unit_ < 0) or (Unit_ > 2) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    MigSurrogateFree(T);
    Result := MigTextLength(T, Integer(Unit_));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_LENGTH, [T, Unit_]);
      raise;
    end;
  end;
end;

class function TMigrateValue.FitText(const T: UnicodeString; Mx, Unit_, Mode: Int64): UnicodeString;
var
  Cps: TUniCodePoints;
  Lens: array of Integer;
  I, K: Integer;
  Total: Int64;
begin
  try
    if Mx < 1 then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    if Mx > MIG_MAX_LEN then
      RaiseRange('範囲の外です', MIGRATE_E_VALUE_TOO_LARGE);
    if (Unit_ < 0) or (Unit_ > 2) or (Mode < 0) or (Mode > 1) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    MigSurrogateFree(T);
    Cps := ToCodePoints(T);
    SetLength(Lens, System.Length(Cps));
    for I := 0 to High(Cps) do
      Lens[I] := CharLen(Cps[I], Integer(Unit_));
    Total := 0;
    K := 0;
    while (K < System.Length(Cps)) and (Total + Lens[K] <= Mx) do
    begin
      Total := Total + Lens[K];
      Inc(K);
    end;
    if (K < System.Length(Cps)) and (Mode = 1) then
      RaiseRange('範囲の外です', MIGRATE_E_TEXT_TOO_LONG);
    Result := FromCodePoints(Cps, 0, K);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_FIT_TEXT, [T, Mx, Unit_, Mode]);
      raise;
    end;
  end;
end;

class function TMigrateValue.Pad(const T: UnicodeString; W: Int64; const Fill: UnicodeString; Side: Int64): UnicodeString;
var
  N, K: Integer;
  Fc: TUniCodePoints;
  Padding: UnicodeString;
begin
  try
    if W < 0 then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    if W > MIG_MAX_LEN then
      RaiseRange('範囲の外です', MIGRATE_E_VALUE_TOO_LARGE);
    Fc := ToCodePoints(Fill);
    if (System.Length(Fc) <> 1) or ((Side <> 0) and (Side <> 1)) then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    N := CodePointCount(T);
    if N >= W then
    begin
      Result := T;
      Exit;
    end;
    Padding := '';
    for K := 1 to Integer(W) - N do
      Padding := Padding + Fill;
    if Side = 0 then
      Result := Padding + T
    else
      Result := T + Padding;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_PAD, [T, W, Fill, Side]);
      raise;
    end;
  end;
end;

class function TMigrateValue.Substr(const T: UnicodeString; Start, Ln: Int64): UnicodeString;
var
  Cps: TUniCodePoints;
  A, B: Int64;
begin
  try
    if (Start < 1) or (Ln < 0) then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    if (Start > MIG_MAX_LEN) or (Ln > MIG_MAX_LEN) then
      RaiseRange('範囲の外です', MIGRATE_E_VALUE_TOO_LARGE);
    Cps := ToCodePoints(T);
    A := Start - 1;
    B := A + Ln;
    if A > System.Length(Cps) then
      A := System.Length(Cps);
    if B > System.Length(Cps) then
      B := System.Length(Cps);
    Result := FromCodePoints(Cps, Integer(A), Integer(B));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_SUBSTR, [T, Start, Ln]);
      raise;
    end;
  end;
end;

class function TMigrateValue.SplitPart(const T, Delim: UnicodeString; Idx: Int64): UnicodeString;
var
  P, Start, K: Integer;
  Rest: UnicodeString;
begin
  try
    if (Delim = '') or (Idx < 1) then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    if Idx > MIG_MAX_LEN then
      RaiseRange('範囲の外です', MIGRATE_E_VALUE_TOO_LARGE);
    Rest := T;
    K := 1;
    while K < Idx do
    begin
      P := Pos(Delim, Rest);
      if P = 0 then
      begin
        Result := '';
        Exit;
      end;
      Rest := Copy(Rest, P + System.Length(Delim), MaxInt);
      Inc(K);
    end;
    P := Pos(Delim, Rest);
    if P = 0 then
      Result := Rest
    else
      Result := Copy(Rest, 1, P - 1);
    Start := 0;
    if Start = 1 then;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_SPLIT_PART, [T, Delim, Idx]);
      raise;
    end;
  end;
end;

{ ---- 変換の種類（kind） ---- }

type
  TSpecTyp = (stInt, stStr, stStrNonEmpty, stEnum);
  TParamSpec = record
    Typ: TSpecTyp;
    Lo, Hi: Int64;
    HasDef: Boolean;
    DefInt: Int64;
    DefStr: UnicodeString;
    Cands: TUniStringArray;
  end;
  TParamVal = record
    I: Int64;
    S: UnicodeString;
  end;
  TParams = array of TParamVal;

  TKindDef = record
    Name: UnicodeString;
    Specs: array of TParamSpec;
    IsRead: Boolean;
    Id: Integer;     // 変換の関数の番号。-1 は apply だけ（concat）
  end;

var
  GKinds: array of TKindDef;
  GKindsReady: Boolean;

function SpI(Lo, Hi: Int64; HasDef: Boolean; Def: Int64): TParamSpec;
begin
  Result.Typ := stInt;
  Result.Lo := Lo;
  Result.Hi := Hi;
  Result.HasDef := HasDef;
  Result.DefInt := Def;
  Result.DefStr := '';
  Result.Cands := nil;
end;

function SpS(HasDef: Boolean; const Def: UnicodeString): TParamSpec;
begin
  Result := SpI(0, 0, False, 0);
  Result.Typ := stStr;
  Result.HasDef := HasDef;
  Result.DefStr := Def;
end;

function SpSN(HasDef: Boolean; const Def: UnicodeString): TParamSpec;
begin
  Result := SpS(HasDef, Def);
  Result.Typ := stStrNonEmpty;
end;

function SpE(const Cands: array of UnicodeString; HasDef: Boolean; const Def: UnicodeString): TParamSpec;
var
  I: Integer;
begin
  Result := SpS(HasDef, Def);
  Result.Typ := stEnum;
  SetLength(Result.Cands, System.Length(Cands));
  for I := 0 to High(Cands) do
    Result.Cands[I] := Cands[I];
end;

procedure AddKind(const Name: UnicodeString; IsRead: Boolean; Id: Integer; const Specs: array of TParamSpec);
var
  I, N: Integer;
begin
  N := System.Length(GKinds);
  SetLength(GKinds, N + 1);
  GKinds[N].Name := Name;
  GKinds[N].IsRead := IsRead;
  GKinds[N].Id := Id;
  SetLength(GKinds[N].Specs, System.Length(Specs));
  for I := 0 to High(Specs) do
    GKinds[N].Specs[I] := Specs[I];
end;

procedure InitKinds;
begin
  if GKindsReady then
    Exit;
  AddKind('copy', False, 0, []);
  AddKind('trim', False, 1, []);
  AddKind('const', False, 2, [SpS(False, '')]);
  AddKind('default', False, 3, [SpS(False, '')]);
  AddKind('blank', False, 4, []);
  AddKind('upper', False, 5, []);
  AddKind('lower', False, 6, []);
  AddKind('substr', False, 7, [SpI(1, MIG_MAX_LEN, False, 0), SpI(0, MIG_MAX_LEN, False, 0)]);
  AddKind('split', False, 8, [SpSN(False, ''), SpI(1, MIG_MAX_LEN, False, 0)]);
  AddKind('pad', False, 9, [SpI(0, MIG_MAX_LEN, False, 0), SpS(True, '0'), SpE(['L', 'R'], True, 'L')]);
  AddKind('replace', False, 10, [SpSN(False, ''), SpS(False, '')]);
  AddKind('digits', False, 11, []);
  AddKind('fit', False, 12, [SpI(1, MIG_MAX_LEN, False, 0), SpE(['chars', 'cp932', 'utf8'], True, 'chars'),
    SpE(['cut', 'error'], True, 'cut')]);
  AddKind('bool', True, 13, [SpS(True, 'true'), SpS(True, 'false')]);
  AddKind('number', True, 14, [SpI(0, 2, True, 0)]);
  AddKind('scale', True, 15, [SpI(0, 18, False, 0), SpI(0, 3, True, 1)]);
  AddKind('decimal', True, 16, [SpI(1, 38, False, 0), SpI(0, 38, False, 0), SpI(0, 3, True, 1)]);
  AddKind('int', True, 17, [SpE(['8', '16', '32', '64'], True, '64'), SpE(['0', '1'], True, '1')]);
  AddKind('date', True, 18, []);
  AddKind('wareki', True, 19, []);
  AddKind('date_format', True, 20, [SpSN(False, '')]);
  AddKind('year_month', True, 21, []);
  AddKind('wareki_format', True, 22, [SpI(0, 3, True, 0)]);
  AddKind('hankaku', False, 23, [SpI(0, 15, True, 15)]);
  AddKind('zenkaku', False, 24, [SpI(0, 15, True, 15)]);
  AddKind('hira2kata', False, 25, []);
  AddKind('kata2hira', False, 26, []);
  AddKind('nayose_text', False, 27, [SpI(0, 255, True, 63)]);
  AddKind('nayose_company', False, 28, [SpI(0, 255, True, 63), SpI(0, 2, True, 0)]);
  AddKind('nayose_person', False, 29, [SpI(0, 255, True, 63)]);
  AddKind('nayose_kana', False, 30, [SpI(0, 255, True, 63)]);
  AddKind('nayose_address', False, 31, [SpI(0, 255, True, 63)]);
  AddKind('kanji', False, 32, []);
  AddKind('phone', True, 33, []);
  AddKind('postal', True, 34, []);
  AddKind('cp932_safe', False, 35, []);
  AddKind('code_normalize', False, 36, []);
  AddKind('concat', False, -1, [SpS(True, '')]);
  GKindsReady := True;
end;

function FindKind(const Name: UnicodeString): Integer;
var
  I: Integer;
begin
  InitKinds;
  for I := 0 to High(GKinds) do
    if GKinds[I].Name = Name then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

function ListIndexOf(const L: array of UnicodeString; const S: UnicodeString): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(L) do
    if L[I] = S then
    begin
      Result := I;
      Exit;
    end;
end;

function NormParams(KindIdx: Integer; const Params: array of UnicodeString): TParams;
var
  I: Integer;
  Sp: TParamSpec;
  P: UnicodeString;
begin
  if KindIdx < 0 then
    RaiseInvalid('不正な値です', MIGRATE_E_BAD_PARAM);
  if System.Length(Params) > System.Length(GKinds[KindIdx].Specs) then
    RaiseInvalid('不正な値です', MIGRATE_E_BAD_PARAM);
  Result := nil;
  SetLength(Result, System.Length(GKinds[KindIdx].Specs));
  for I := 0 to High(Result) do
  begin
    Sp := GKinds[KindIdx].Specs[I];
    Result[I].I := 0;
    Result[I].S := '';
    if I < System.Length(Params) then
    begin
      P := Params[I];
      case Sp.Typ of
        stInt:
          begin
            if (not IsAsciiDigits(P)) or (System.Length(P) > 9) or (DigitsToInt(P) < Sp.Lo) or (DigitsToInt(P) > Sp.Hi) then
              RaiseInvalid('不正な値です', MIGRATE_E_BAD_PARAM);
            Result[I].I := DigitsToInt(P);
          end;
        stEnum:
          begin
            if ListIndexOf(Sp.Cands, P) < 0 then
              RaiseInvalid('不正な値です', MIGRATE_E_BAD_PARAM);
            Result[I].S := P;
          end;
      else
        begin
          if (P = '') and (Sp.Typ = stStrNonEmpty) then
            RaiseInvalid('不正な値です', MIGRATE_E_BAD_PARAM);
          Result[I].S := P;
        end;
      end;
    end
    else
    begin
      if not Sp.HasDef then
        RaiseInvalid('不正な値です', MIGRATE_E_BAD_PARAM);
      if Sp.Typ = stInt then
        Result[I].I := Sp.DefInt
      else
        Result[I].S := Sp.DefStr;
    end;
  end;
  if GKinds[KindIdx].Name = 'decimal' then
    if Result[1].I > Result[0].I then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_PARAM);
end;

function ReplaceAll(const T, A, B: UnicodeString): UnicodeString;
var
  P: Integer;
  Rest: UnicodeString;
begin
  Result := '';
  Rest := T;
  P := Pos(A, Rest);
  while P > 0 do
  begin
    Result := Result + Copy(Rest, 1, P - 1) + B;
    Rest := Copy(Rest, P + System.Length(A), MaxInt);
    P := Pos(A, Rest);
  end;
  Result := Result + Rest;
end;

function RunKind(Id: Integer; const T: UnicodeString; const P: TParams): UnicodeString;
var
  I: Integer;
  B: Integer;
begin
  case Id of
    0: Result := T;
    1: Result := MigStrip(T);
    2: Result := P[0].S;
    3: if MigIsBlank(T) then Result := P[0].S else Result := T;
    4: if MigIsBlank(T) then Result := '' else Result := T;
    5:
      begin
        Result := T;
        for I := 1 to System.Length(Result) do
          if (Result[I] >= 'a') and (Result[I] <= 'z') then
            Result[I] := WideChar(Ord(Result[I]) - 32);
      end;
    6: Result := MigAsciiLower(T);
    7: Result := TMigrateValue.Substr(T, P[0].I, P[1].I);
    8: Result := TMigrateValue.SplitPart(T, P[0].S, P[1].I);
    9: Result := TMigrateValue.Pad(T, P[0].I, P[1].S, Ord(P[2].S <> 'L'));
    10: Result := ReplaceAll(T, P[0].S, P[1].S);
    11:
      begin
        Result := '';
        for I := 1 to System.Length(FullwidthAsciiToHalf(T)) do
          if (FullwidthAsciiToHalf(T)[I] >= '0') and (FullwidthAsciiToHalf(T)[I] <= '9') then
            Result := Result + FullwidthAsciiToHalf(T)[I];
      end;
    12:
      begin
        if P[1].S = 'chars' then B := 0 else if P[1].S = 'cp932' then B := 1 else B := 2;
        Result := TMigrateValue.FitText(T, P[0].I, B, Ord(P[2].S = 'error'));
      end;
    13:
      if MigParseBool(T) = 1 then Result := P[0].S else Result := P[1].S;
    14: Result := TMigrateValue.ParseNumber(T, P[0].I);
    15: Result := TMigrateValue.SetScale(T, P[0].I, P[1].I);
    16: Result := TMigrateValue.FitDecimal(T, P[0].I, P[1].I, P[2].I);
    17: Result := TMigrateValue.FitInt(T, DigitsToInt(P[0].S), P[1].S = '1');
    18: Result := IsoOf(ParseDateStrip(T));
    19: Result := LibWarekiParse(MigStrip(T));
    20: Result := TDateText.FormatDate(ParseDateStrip(T), P[0].S);
    21: Result := TDateText.ParseYearMonth(MigStrip(T));
    22: Result := LibWarekiFormat(ParseDateStrip(T), Integer(P[0].I));
    23: Result := LibKanaHankaku(T, Integer(P[0].I));
    24: Result := LibKanaZenkaku(T, Integer(P[0].I));
    25: Result := LibHira2Kata(T);
    26: Result := LibKata2Hira(T);
    27: Result := LibNayose(0, T, Integer(P[0].I), 0);
    28: Result := LibNayose(1, T, Integer(P[0].I), Integer(P[1].I));
    29: Result := LibNayose(2, T, Integer(P[0].I), 0);
    30: Result := LibNayose(3, T, Integer(P[0].I), 0);
    31: Result := LibNayose(4, T, Integer(P[0].I), 0);
    32: Result := LibNayose(5, T, 0, 0);
    33: Result := LibPhone(MigStrip(T), False);
    34: Result := LibPhone(MigStrip(T), True);
    35: Result := LibCp932Safe(T);
    36: Result := LibCodeNormalize(T);
  else
    begin
      RaiseInvalid('不正な値です', MIGRATE_E_CONCAT_NEEDS_TABLE);
      Result := '';
    end;
  end;
end;

function ConvertValue(const Text, Kind: UnicodeString; const Params: array of UnicodeString): UnicodeString;
var
  K: Integer;
  P: TParams;
begin
  K := FindKind(Kind);
  P := NormParams(K, Params);
  if GKinds[K].Id < 0 then
    RaiseInvalid('不正な値です', MIGRATE_E_CONCAT_NEEDS_TABLE);
  if GKinds[K].IsRead and MigIsBlank(Text) then
  begin
    Result := '';
    Exit;
  end;
  MigSurrogateFree(Text);
  Result := RunKind(GKinds[K].Id, Text, P);
end;

class function TMigrateConvert.Value(const Text, Kind: UnicodeString; const Params: TUniStringArray): UnicodeString;
begin
  try
    Result := ConvertValue(Text, Kind, Params);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CONVERT_VALUE, [Text, Kind, LkCount(Length(Params))]);
      raise;
    end;
  end;
end;

class function TMigrateConvert.Kinds: TUniStringArray;
var
  I: Integer;
begin
  InitKinds;
  Result := nil;
  SetLength(Result, System.Length(GKinds));
  for I := 0 to High(GKinds) do
    Result[I] := GKinds[I].Name;
  SortStrings(Result);
end;

{ ---- 定義の表 ---- }

type
  TRule = record
    Name: UnicodeString;
    Srcs: TIntList;
    KindIdx: Integer;
    Params: TParams;
  end;
  TRules = array of TRule;

function PrepDefs(const Defs: TBizTable; NCols: Integer): TRules;
var
  I, J, N: Integer;
  R: TUniStringArray;
  W, Src, KindS: UnicodeString;
  Parts: TUniStringArray;
  K: Integer;
  Ps: array of UnicodeString;
  Ok: Boolean;
  ErrCode: UnicodeString;
begin
  ErrCode := '';
  if System.Length(Defs) > MIG_MAX_COLS then
    RaiseRange('範囲の外です', MIGRATE_E_TOO_MANY_RULES);
  if System.Length(Defs) = 0 then
    RaiseInvalidAt('defs:0', '不正な値です', MIGRATE_E_EMPTY_DEFS);
  Result := nil;
  SetLength(Result, System.Length(Defs));
  for I := 1 to System.Length(Defs) do
  begin
    R := Defs[I - 1];
    W := 'defs:' + IntStr(I);
    if System.Length(R) < 3 then
      RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_ROW);
    Src := R[1];
    KindS := R[2];
    K := FindKind(KindS);
    if K < 0 then
      RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_ROW);
    Result[I - 1].Name := R[0];
    Result[I - 1].Srcs := nil;
    if Src = '0' then
    begin
      if KindS <> 'const' then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_ROW);
    end
    else
    begin
      Parts := SplitChar(Src, '+');
      if (System.Length(Parts) > 1) and (KindS <> 'concat') then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_ROW);
      SetLength(Result[I - 1].Srcs, System.Length(Parts));
      for J := 0 to High(Parts) do
      begin
        if (not IsAsciiDigits(Parts[J])) or (System.Length(Parts[J]) > 4) or (Parts[J][1] = '0') or
          (DigitsToInt(Parts[J]) > MIG_MAX_COLS) then
          RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_SOURCE);
        if (NCols <> 0) and (DigitsToInt(Parts[J]) > NCols) then
          RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_SOURCE);
        Result[I - 1].Srcs[J] := Integer(DigitsToInt(Parts[J]));
      end;
      if System.Length(Parts) > MIG_MAX_LEN then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_SOURCE);
    end;
    if (KindS = 'const') and (Src <> '0') and (System.Length(Result[I - 1].Srcs) <> 1) then
      RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_DEF_ROW);
    Ps := nil;
    SetLength(Ps, System.Length(R) - 3);
    for N := 3 to High(R) do
      Ps[N - 3] := R[N];
    Ok := True;
    try
      Result[I - 1].Params := NormParams(K, Ps);
    except
      on E: Exception do
        if MigIsCatch(E) then
        begin
          Ok := False;
          if E is EHikariKitError then
            ErrCode := EHikariKitError(E).ErrorCode   // 引数の誤りの番号を引き継ぐ
          else
            ErrCode := '';
        end
        else
          raise;
    end;
    if not Ok then
      RaiseInvalidAt(W, '不正な値です', ErrCode);
    Result[I - 1].KindIdx := K;
  end;
end;

function ApplyRule(const Row: TUniStringArray; const Rule: TRule): UnicodeString;
var
  I: Integer;
  T: UnicodeString;
begin
  if GKinds[Rule.KindIdx].Name = 'concat' then
  begin
    for I := 0 to High(Rule.Srcs) do
      MigSurrogateFree(MigCell(Row, Rule.Srcs[I]));
    Result := '';
    for I := 0 to High(Rule.Srcs) do
    begin
      if I > 0 then
        Result := Result + Rule.Params[0].S;
      Result := Result + MigCell(Row, Rule.Srcs[I]);
    end;
    Exit;
  end;
  if System.Length(Rule.Srcs) > 0 then
    T := MigCell(Row, Rule.Srcs[0])
  else
    T := '';
  if GKinds[Rule.KindIdx].IsRead and MigIsBlank(T) then
  begin
    Result := '';
    Exit;
  end;
  MigSurrogateFree(T);
  Result := RunKind(GKinds[Rule.KindIdx].Id, T, Rule.Params);
end;

function ConvertTable(const Table: TBizTable; const Rules: TRules; Header: Boolean; OnError: Int64;
  Collect: Boolean; var Errs: TBizTable): TBizTable;
var
  RI, K, N, NE: Integer;
  Row, New_: TUniStringArray;
  Src: UnicodeString;
  Failed: Boolean;
  Msg: UnicodeString;
begin
  MigCheckTable(Table);
  Result := nil;
  SetLength(Result, System.Length(Table) + 1);
  N := 0;
  if Header and (System.Length(Table) > 0) then
  begin
    SetLength(New_, System.Length(Rules));
    for K := 0 to High(Rules) do
      New_[K] := Rules[K].Name;
    Result[N] := New_;
    Inc(N);
  end;
  NE := System.Length(Errs);
  for RI := 1 to System.Length(Table) do
  begin
    if Header and (RI = 1) then
      Continue;
    Row := Table[RI - 1];
    New_ := nil;
    SetLength(New_, System.Length(Rules));
    for K := 1 to System.Length(Rules) do
    begin
      Failed := False;
      try
        New_[K - 1] := ApplyRule(Row, Rules[K - 1]);
      except
        on E: Exception do
        begin
          if not MigIsCatch(E) then
            raise;
          Failed := True;
          Msg := MigCodeOf(E);
          if Collect then
          begin
            if System.Length(Rules[K - 1].Srcs) > 0 then
              Src := MigCell(Row, Rules[K - 1].Srcs[0])
            else
              Src := '';
            if NE >= System.Length(Errs) then
              SetLength(Errs, NE * 2 + 8);
            SetLength(Errs[NE], 5);
            Errs[NE][0] := IntStr(RI);
            Errs[NE][1] := IntStr(K);
            Errs[NE][2] := Rules[K - 1].Name;
            Errs[NE][3] := Msg;
            Errs[NE][4] := Src;
            Inc(NE);
          end;
          if (not Collect) and (OnError = 0) then
            MigRaiseAt(E, IntStr(RI) + ':' + IntStr(K));
        end;
      end;
      if Failed then
      begin
        if (OnError = 2) and (System.Length(Rules[K - 1].Srcs) > 0) then
          New_[K - 1] := MigCell(Row, Rules[K - 1].Srcs[0])
        else
          New_[K - 1] := '';
      end;
    end;
    Result[N] := New_;
    Inc(N);
  end;
  SetLength(Result, N);
  if Collect then
    SetLength(Errs, NE);
end;

procedure ConvOpts(const Options: UnicodeString; out Header: Boolean; out OnError: Int64);
var
  O: TSpec;
begin
  O := ParseSpec(Options, ['header', 'on_error'], []);
  Header := MigOptInt(O, 'header', 0, 1, 0) = 1;
  OnError := MigOptInt(O, 'on_error', 0, 2, 0);
end;

class function TMigrateConvert.Apply(const Table, Defs: TBizTable; const Options: UnicodeString): TBizTable;
var
  Header: Boolean;
  OnError: Int64;
  Rules: TRules;
  Errs: TBizTable;
begin
  try
    ConvOpts(Options, Header, OnError);
    Rules := PrepDefs(Defs, MigWidth(Table));
    Errs := nil;
    Result := ConvertTable(Table, Rules, Header, OnError, False, Errs);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CONVERT_APPLY, [LkCount(Length(Table)), LkCount(Length(Defs)), Options]);
      raise;
    end;
  end;
end;

class function TMigrateConvert.CheckDefs(const Defs: TBizTable; NCols: Int64): Int64;
begin
  try
    if NCols < 0 then
      RaiseInvalid('不正な値です', MIGRATE_E_BAD_ARGUMENT);
    Result := System.Length(PrepDefs(Defs, Integer(NCols)));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CONVERT_CHECK_DEFS, [LkCount(Length(Defs)), NCols]);
      raise;
    end;
  end;
end;

class function TMigrateConvert.Errors(const Table, Defs: TBizTable; const Options: UnicodeString): TBizTable;
var
  Header: Boolean;
  OnError: Int64;
  Rules: TRules;
  Dummy: TBizTable;
begin
  try
    ConvOpts(Options, Header, OnError);
    Rules := PrepDefs(Defs, MigWidth(Table));
    Result := nil;
    Dummy := ConvertTable(Table, Rules, Header, 1, True, Result);
    if System.Length(Dummy) < 0 then;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CONVERT_ERRORS, [LkCount(Length(Table)), LkCount(Length(Defs)), Options]);
      raise;
    end;
  end;
end;

class function TMigrateConvert.ApplyColumn(const Table: TBizTable; Col: Int64; const Kind: UnicodeString;
  const Params: TUniStringArray; const Options: UnicodeString): TBizTable;
var
  Header: Boolean;
  OnError: Int64;
  K, RI: Integer;
  Row: TUniStringArray;
  Text, V: UnicodeString;
  Failed: Boolean;
  P: TParams;
begin
  try
    ConvOpts(Options, Header, OnError);
    MigNeedCol(Col);
    K := FindKind(Kind);
    P := NormParams(K, Params);
    if System.Length(P) < 0 then;
    if GKinds[K].Id < 0 then
      RaiseInvalid('不正な値です', MIGRATE_E_CONCAT_NEEDS_TABLE);
    MigCheckTable(Table);
    Result := nil;
    SetLength(Result, System.Length(Table));
    for RI := 1 to System.Length(Table) do
    begin
      Row := Copy(Table[RI - 1], 0, System.Length(Table[RI - 1]));
      if not (Header and (RI = 1)) then
      begin
        Text := MigCell(Row, Integer(Col));
        Failed := False;
        V := '';
        try
          V := ConvertValue(Text, Kind, Params);
        except
          on E: Exception do
          begin
            if not MigIsCatch(E) then
              raise;
            if OnError = 0 then
              MigRaiseAt(E, IntStr(RI) + ':' + IntStr(Col));
            Failed := True;
          end;
        end;
        if Failed then
        begin
          if OnError = 2 then
            V := Text
          else
            V := '';
        end;
        if Col > System.Length(Row) then
          SetLength(Row, Col);
        Row[Col - 1] := V;
      end;
      Result[RI - 1] := Row;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CONVERT_APPLY_COLUMN, [LkCount(Length(Table)), Col, Kind, LkCount(Length(Params)), Options]);
      raise;
    end;
  end;
end;

{ ---- 桁あふれ・文字数あふれの検出 ---- }

type
  TLimit = record
    Col: Integer;
    Kind: UnicodeString;
    A0, A1: Int64;
  end;

function PrepLimits(const Limits: TBizTable): TUniStringArray;
begin
  Result := nil;
end;

class function TMigrateConvert.FindOverflow(const Table, Limits: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TSpec;
  Header: Boolean;
  Lim: array of TLimit;
  I, J, RI, NOut, Need: Integer;
  R: TUniStringArray;
  W, K, T, Unit_: UnicodeString;
  A: array of Int64;
  Out_: TBizTable;
  N: Int64;
  Failed: Boolean;
  UnitN: Integer;

  procedure Emit(const Cols: array of UnicodeString);
  var
    X: Integer;
  begin
    if NOut >= System.Length(Out_) then
      SetLength(Out_, NOut * 2 + 8);
    SetLength(Out_[NOut], System.Length(Cols));
    for X := 0 to High(Cols) do
      Out_[NOut][X] := Cols[X];
    Inc(NOut);
  end;

begin
  try
    O := ParseSpec(Options, ['header'], []);
    Header := MigOptInt(O, 'header', 0, 1, 0) = 1;
    if System.Length(Limits) > MIG_MAX_COLS then
      RaiseRange('範囲の外です', MIGRATE_E_TOO_MANY_RULES);
    SetLength(Lim, System.Length(Limits));
    for I := 1 to System.Length(Limits) do
    begin
      R := Limits[I - 1];
      W := 'limits:' + IntStr(I);
      if (System.Length(R) < 3) or (not IsAsciiDigits(R[0])) or (System.Length(R[0]) > 4) or (R[0][1] = '0') or
        (DigitsToInt(R[0]) > MIG_MAX_COLS) then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_LIMIT_ROW);
      K := R[1];
      if (K = 'chars') or (K = 'cp932') or (K = 'utf8') then
        Need := 1
      else if (K = 'decimal') or (K = 'int') then
        Need := 2
      else
      begin
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_LIMIT_ROW);
        Need := 0;
      end;
      if System.Length(R) <> 2 + Need then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_LIMIT_ROW);
      for J := 2 to High(R) do
        if (not IsAsciiDigits(R[J])) or (System.Length(R[J]) > 9) then
          RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_LIMIT_ROW);
      Lim[I - 1].Col := Integer(DigitsToInt(R[0]));
      Lim[I - 1].Kind := K;
      Lim[I - 1].A0 := DigitsToInt(R[2]);
      Lim[I - 1].A1 := 0;
      if Need = 2 then
        Lim[I - 1].A1 := DigitsToInt(R[3]);
      if (Need = 1) and ((Lim[I - 1].A0 < 1) or (Lim[I - 1].A0 > MIG_MAX_LEN)) then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_LIMIT_ROW);
      if (K = 'decimal') and not ((Lim[I - 1].A0 >= 1) and (Lim[I - 1].A0 <= 38) and (Lim[I - 1].A1 >= 0) and
        (Lim[I - 1].A1 <= Lim[I - 1].A0)) then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_LIMIT_ROW);
      if (K = 'int') and not (((Lim[I - 1].A0 = 8) or (Lim[I - 1].A0 = 16) or (Lim[I - 1].A0 = 32) or
        (Lim[I - 1].A0 = 64)) and ((Lim[I - 1].A1 = 0) or (Lim[I - 1].A1 = 1))) then
        RaiseInvalidAt(W, '不正な値です', MIGRATE_E_BAD_LIMIT_ROW);
    end;
    MigCheckTable(Table);
    Out_ := nil;
    NOut := 0;
    A := nil;
    for RI := 1 to System.Length(Table) do
    begin
      if Header and (RI = 1) then
        Continue;
      for I := 0 to High(Lim) do
      begin
        K := Lim[I].Kind;
        T := MigCell(Table[RI - 1], Lim[I].Col);
        if MigIsBlank(T) and ((K = 'decimal') or (K = 'int')) then
          Continue;
        if (T = '') and ((K = 'chars') or (K = 'cp932') or (K = 'utf8')) then
          Continue;
        if (K = 'chars') or (K = 'cp932') or (K = 'utf8') then
        begin
          if K = 'chars' then UnitN := 0 else if K = 'cp932' then UnitN := 1 else UnitN := 2;
          Failed := False;
          N := 0;
          try
            N := MigTextLength(T, UnitN);
          except
            on E: Exception do
            begin
              if not MigIsCatch(E) then
                raise;
              Failed := True;
            end;
          end;
          if Failed then
            Emit([IntStr(RI), IntStr(Lim[I].Col), K, '-', IntStr(Lim[I].A0)])
          else if N > Lim[I].A0 then
            Emit([IntStr(RI), IntStr(Lim[I].Col), K, IntStr(N), IntStr(Lim[I].A0)]);
        end
        else if K = 'decimal' then
        begin
          Failed := False;
          try
            TMigrateValue.FitDecimal(T, Lim[I].A0, Lim[I].A1, 0);
          except
            on E: Exception do
            begin
              if not MigIsCatch(E) then
                raise;
              Failed := True;
            end;
          end;
          if Failed then
            Emit([IntStr(RI), IntStr(Lim[I].Col), K, T, IntStr(Lim[I].A0) + ',' + IntStr(Lim[I].A1)]);
        end
        else
        begin
          Failed := False;
          try
            TMigrateValue.FitInt(T, Lim[I].A0, Lim[I].A1 = 1);
          except
            on E: Exception do
            begin
              if not MigIsCatch(E) then
                raise;
              Failed := True;
            end;
          end;
          if Failed then
          begin
            if Lim[I].A1 <> 0 then
              Unit_ := 's'
            else
              Unit_ := 'u';
            Emit([IntStr(RI), IntStr(Lim[I].Col), K, T, Unit_ + IntStr(Lim[I].A0)]);
          end;
        end;
      end;
    end;
    SetLength(Out_, NOut);
    Result := Out_;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CONVERT_FIND_OVERFLOW, [LkCount(Length(Table)), LkCount(Length(Limits)), Options]);
      raise;
    end;
  end;
end;

end.
