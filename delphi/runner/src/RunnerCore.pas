{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit Delphi 版の実行役（runner）の本体。取り決めは docs/runner-protocol.md。
  値の読み書き・関数の表・1 行の処理・標準入出力の読み書きだけを持つ。モジュールごとの関数は
  RunnerDates・RunnerText … のユニットが、initialization で RegisterFn を呼んで足す
  （build.sh が delphi/src/ にあるモジュールのユニットだけを uses に入れた HikariKitRunner.dpr を作る）。 }
unit RunnerCore;

interface

uses
  SysUtils, Classes, HikariKit.Common, HikariKit.ComErrorCodes;

type
  TRunValueKind = (vkNull, vkInt, vkStr, vkBool, vkDate, vkBytes, vkTable, vkDateList, vkLongList);
  TRunTable = array of TUniStringArray;

  { 年月日（HikariKit.Dates に依存しないよう、実行役の本体は自前の型で持つ。変換は RunnerDateConv） }
  TRunDate = record
    Year: Integer;
    Month: Integer;
    Day: Integer;
  end;
  TRunDateArray = array of TRunDate;
  TRunLongArray = array of Int64;

  { 引数・戻り値 1 つ。Kind に応じた欄だけを使う（int・long・enum・bool は I） }
  TRunValue = record
    Kind: TRunValueKind;
    I: Int64;
    S: UnicodeString;
    D: TRunDate;
    Bytes: TUniBytes;
    Table: TRunTable;
    Dates: TRunDateArray;
    Longs: TRunLongArray;
  end;
  TRunArgs = array of TRunValue;

  { 関数 1 つの呼び出し。引数は型に応じて読み込み済み（省略は vkNull） }
  TRunFn = function(const A: TRunArgs): TRunValue;
  { 例外 → エラーの表記（'!RANGE' など）。自分のものでなければ空文字列 }
  TRunErrMap = function(E: Exception): UnicodeString;

  { 取り決め違反（引数の形・数の誤り）。!PROTOCOL で返す }
  ERunProtocol = class(Exception);
  { 実行役自身が返すエラー（Code は '!INVALID' など） }
  ERunErr = class(Exception)
  private
    FCode: UnicodeString;
  public
    { ANo はエラー番号（'HK-COM-0001' など。省略すると番号なし。文面の先頭に '[番号] ' が付く） }
    constructor CreateCode(const ACode, AMessage: UnicodeString; const ANo: UnicodeString = '');
    property Code: UnicodeString read FCode;
  end;

const
  RUNNER_VERSION = '1.0.0';

{ 関数を足す。Types は空白区切りの型の並び（int long string bool date enum bytes table list:date list:long list:string。末尾 ? は省略可）、
  Ret は戻り値の型 }
procedure RegisterFn(const Id, Types, Ret: UnicodeString; Fn: TRunFn);
procedure RegisterErrMap(Map: TRunErrMap);

{ 戻り値を作る }
function RvNull: TRunValue;
function RvInt(N: Int64): TRunValue;
function RvStr(const S: UnicodeString): TRunValue;
function RvBool(B: Boolean): TRunValue;
function RvDate(const D: TRunDate): TRunValue;
function RvBytes(const B: TUniBytes): TRunValue;
function RvTable(const T: TRunTable): TRunValue;
function RvDateList(const L: TRunDateArray): TRunValue;
function RvLongList(const L: TRunLongArray): TRunValue;
{ 文字列の並び（list:string） }
function RvStrList(const L: TUniStringArray): TRunValue;

{ 引数の取り出し }
function ArgInt(const A: TRunArgs; K: Integer): Integer;
function ArgLong(const A: TRunArgs; K: Integer): Int64;
function ArgStr(const A: TRunArgs; K: Integer): UnicodeString;
function ArgBool(const A: TRunArgs; K: Integer): Boolean;
function ArgDate(const A: TRunArgs; K: Integer): TRunDate;
function ArgDates(const A: TRunArgs; K: Integer): TRunDateArray;
function ArgLongs(const A: TRunArgs; K: Integer): TRunLongArray;
function ArgTable(const A: TRunArgs; K: Integer): TRunTable;
function ArgBytes(const A: TRunArgs; K: Integer): TUniBytes;
function ArgIsNull(const A: TRunArgs; K: Integer): Boolean;

{ 関数 Id の型の数（省略できる引数も含む）。無ければ -1。正解表の単体テストが使う }
function RunnerFnTypeCount(const Id: UnicodeString): Integer;

{ 列挙の番号が表に無いとき（!INVALID） }
procedure RaiseBadEnum(Code: Int64);
{ 取り決め違反 }
procedure RaiseProtocol(const Msg: UnicodeString);
{ 表の 1 つの数値セル（10 進の整数）。整数でなければ !INVALID }
function CellToInt64(const S: UnicodeString): Int64;

{ 1 行を処理して返す 1 行（改行なし）。Quit が True なら終了 }
function HandleLine(const Line: UnicodeString; out Quit: Boolean): UnicodeString;
{ 標準入力から LF 区切りで読み、標準出力へ 1 行ずつ返す（!quit か入力の終わりまで） }
procedure RunStdio;

implementation

{$IFDEF MSWINDOWS}
uses
  Windows;
{$ENDIF}

type
  TFnEntry = record
    Id: UnicodeString;
    Types: TUniStringArray;
    Ret: UnicodeString;
    Fn: TRunFn;
  end;

var
  GFuncs: array of TFnEntry;
  GErrMaps: array of TRunErrMap;

const
  NULL_TEXT = '!NULL';
  { 拡充の新しいモジュール（docs/porting-guide-4.md）。この関数たちは long の引数の −2^63 を !INVALID にする }
  EXPANSION_MODULES: array[0..41] of UnicodeString = (
    'time', 'dates_terms', 'kintai', 'encoding', 'text_check', 'fixed', 'csv', 'numtext', 'allocate', 'kinshu',
    'decimal_format', 'units', 'migrate', 'codemap', 'reconcile_totals', 'delta', 'validate', 'stats', 'ranking',
    'aggregate', 'ratio', 'tree', 'bom', 'hiercode', 'report', 'chihouzei', 'kokuho', 'fukushi', 'gyousei', 'shuunou',
    'koumuin_kyuyo', 'koumuin_teate', 'kimatsu_kinben', 'kyousai', 'taishoku_teate', 'tokubetsushoku', 'shaho',
    'zaiko', 'kessai', 'tsuhan', 'yoyaku', 'compound');
  LIMIT10 = Int64(-922337203685477580); // Low(Int64) を 10 で割った商（0 方向へ切り捨て）
  TAB = #9;
  LF = #10;

constructor ERunErr.CreateCode(const ACode, AMessage: UnicodeString; const ANo: UnicodeString);
begin
  if ANo = '' then
    inherited Create(string(AMessage))
  else
    inherited Create(string('[' + ANo + '] ' + AMessage));
  FCode := ACode;
end;

procedure RaiseBadEnum(Code: Int64);
begin
  raise ERunErr.CreateCode('!INVALID', '列挙の番号が不正です: ' + IntStr(Code), COM_E_BAD_ENUM);
end;

procedure RaiseProtocol(const Msg: UnicodeString);
begin
  raise ERunProtocol.Create(string(Msg));
end;

procedure RegisterFn(const Id, Types, Ret: UnicodeString; Fn: TRunFn);
var
  N, I: Integer;
begin
  // id の昇順（!list の並び）に差し込む
  N := Length(GFuncs);
  SetLength(GFuncs, N + 1);
  I := N;
  while (I > 0) and (GFuncs[I - 1].Id > Id) do
  begin
    GFuncs[I] := GFuncs[I - 1];
    Dec(I);
  end;
  GFuncs[I].Id := Id;
  if Types = '' then
    GFuncs[I].Types := nil
  else
    GFuncs[I].Types := SplitChar(Types, ' ');
  GFuncs[I].Ret := Ret;
  GFuncs[I].Fn := Fn;
end;

procedure RegisterErrMap(Map: TRunErrMap);
begin
  SetLength(GErrMaps, Length(GErrMaps) + 1);
  GErrMaps[High(GErrMaps)] := Map;
end;

{ ---- 戻り値と引数 ---- }

function RvNull: TRunValue;
begin
  Result.Kind := vkNull;
  Result.I := 0;
  Result.S := '';
  Result.Bytes := nil;
  Result.Table := nil;
  Result.Dates := nil;
  Result.Longs := nil;
  Result.D.Year := 0;
  Result.D.Month := 0;
  Result.D.Day := 0;
end;

function RvInt(N: Int64): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkInt;
  Result.I := N;
end;

function RvStr(const S: UnicodeString): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkStr;
  Result.S := S;
end;

function RvBool(B: Boolean): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkBool;
  if B then
    Result.I := 1;
end;

function RvDate(const D: TRunDate): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkDate;
  Result.D := D;
end;

function RvBytes(const B: TUniBytes): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkBytes;
  Result.Bytes := B;
end;

function RvTable(const T: TRunTable): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkTable;
  Result.Table := T;
end;

function RvDateList(const L: TRunDateArray): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkDateList;
  Result.Dates := L;
end;

function RvLongList(const L: TRunLongArray): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkLongList;
  Result.Longs := L;
end;

function RvStrList(const L: TUniStringArray): TRunValue;
begin
  Result := RvNull;
  Result.Kind := vkTable;
  SetLength(Result.Table, 1);
  Result.Table[0] := L;
end;

function ArgInt(const A: TRunArgs; K: Integer): Integer;
begin
  Result := Integer(A[K].I);
end;

function ArgLong(const A: TRunArgs; K: Integer): Int64;
begin
  Result := A[K].I;
end;

function ArgStr(const A: TRunArgs; K: Integer): UnicodeString;
begin
  Result := A[K].S;
end;

function ArgBool(const A: TRunArgs; K: Integer): Boolean;
begin
  Result := A[K].I <> 0;
end;

function ArgDate(const A: TRunArgs; K: Integer): TRunDate;
begin
  Result := A[K].D;
end;

function ArgDates(const A: TRunArgs; K: Integer): TRunDateArray;
begin
  Result := A[K].Dates;
end;

function ArgLongs(const A: TRunArgs; K: Integer): TRunLongArray;
begin
  Result := A[K].Longs;
end;

function ArgTable(const A: TRunArgs; K: Integer): TRunTable;
begin
  Result := A[K].Table;
end;

function ArgBytes(const A: TRunArgs; K: Integer): TUniBytes;
begin
  Result := A[K].Bytes;
end;

function ArgIsNull(const A: TRunArgs; K: Integer): Boolean;
begin
  Result := A[K].Kind = vkNull;
end;

{ ---- 値の読み書き ---- }

{ 10 進の整数の形か。形が合えば True。Int64 に入らなければ Fits=False（V は符号つきの値のうち入る所まで） }
function ParseIntShape(const S: UnicodeString; out V: Int64; out Fits: Boolean): Boolean;
var
  Neg: Boolean;
  Start, I, Dg: Integer;
  Acc: Int64;
begin
  V := 0;
  Fits := True;
  Result := False;
  Neg := (Length(S) > 0) and (S[1] = '-');
  if Neg then
    Start := 2
  else
    Start := 1;
  if Length(S) < Start then
    Exit;
  for I := Start to Length(S) do
    if (S[I] < '0') or (S[I] > '9') then
      Exit;
  Result := True;
  // 負の側で足して、Low(Int64) まで正確に扱う
  Acc := 0;
  for I := Start to Length(S) do
  begin
    Dg := Ord(S[I]) - Ord('0');
    if (Acc < LIMIT10) or ((Acc = LIMIT10) and (Dg > 8)) then
    begin
      Fits := False;
      Break;
    end;
    Acc := Acc * 10 - Dg;
  end;
  if Fits then
  begin
    if Neg then
      V := Acc
    else if Acc = Low(Int64) then
      Fits := False
    else
      V := -Acc;
  end;
end;

function CellToInt64(const S: UnicodeString): Int64;
var
  Fits: Boolean;
begin
  if not ParseIntShape(S, Result, Fits) or not Fits then
    // 共通の部品から特定の分野の定数を参照しない（分野を絞った組み立てで外れるため）ので、番号は文字列で書く
    raise ERunErr.CreateCode('!INVALID', '税率・金額が整数ではありません: ' + Copy(S, 1, 40), 'HK-MONEY-0006');
end;

{ 文字列の組み立て（長い文字列を 1 文字ずつ足しても件数に比例する時間で済むよう、容量を倍々にする） }
type
  TSB = record
    S: UnicodeString;
    N: Integer;
  end;

procedure SBInit(var B: TSB; Cap: Integer);
begin
  B.N := 0;
  if Cap < 16 then
    Cap := 16;
  SetLength(B.S, Cap);
end;

procedure SBAddCh(var B: TSB; C: WideChar);
begin
  if B.N >= Length(B.S) then
    SetLength(B.S, Length(B.S) * 2);
  Inc(B.N);
  B.S[B.N] := C;
end;

procedure SBAddStr(var B: TSB; const S: UnicodeString);
var
  K: Integer;
begin
  for K := 1 to Length(S) do
    SBAddCh(B, S[K]);
end;

function SBResult(var B: TSB): UnicodeString;
begin
  SetLength(B.S, B.N);
  Result := B.S;
end;

function Unescape(const S: UnicodeString): UnicodeString;
var
  I: Integer;
  B: TSB;
  C: WideChar;
begin
  if IndexOfChar(S, '\') = 0 then
  begin
    Result := S;
    Exit;
  end;
  SBInit(B, Length(S));
  I := 1;
  while I <= Length(S) do
  begin
    C := S[I];
    if (C = '\') and (I < Length(S)) and ((S[I + 1] = 't') or (S[I + 1] = 'n') or (S[I + 1] = 'r') or (S[I + 1] = '\')) then
    begin
      case S[I + 1] of
        't': SBAddCh(B, TAB);
        'n': SBAddCh(B, LF);
        'r': SBAddCh(B, #13);
      else
        SBAddCh(B, '\');
      end;
      Inc(I, 2);
    end
    else
    begin
      SBAddCh(B, C);
      Inc(I);
    end;
  end;
  Result := SBResult(B);
end;

function Escape(const S: UnicodeString): UnicodeString;
var
  I: Integer;
  B: TSB;
begin
  SBInit(B, Length(S) + 16);
  for I := 1 to Length(S) do
    case S[I] of
      '\': begin SBAddCh(B, '\'); SBAddCh(B, '\'); end;
      #9: begin SBAddCh(B, '\'); SBAddCh(B, 't'); end;
      #10: begin SBAddCh(B, '\'); SBAddCh(B, 'n'); end;
      #13: begin SBAddCh(B, '\'); SBAddCh(B, 'r'); end;
    else
      SBAddCh(B, S[I]);
    end;
  Result := SBResult(B);
end;

{ 表・リスト用: 「\」で始まる 2 文字を 1 つとして区切る。要素の「\」はまだ外さない }
function SplitEsc(const S: UnicodeString; Sep: WideChar): TUniStringArray;
var
  I, N, K, Start: Integer;
begin
  Result := nil;
  N := 1;
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '\') and (I < Length(S)) then
      Inc(I, 2)
    else
    begin
      if S[I] = Sep then
        Inc(N);
      Inc(I);
    end;
  end;
  SetLength(Result, N);
  K := 0;
  Start := 1;
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '\') and (I < Length(S)) then
      Inc(I, 2)
    else
    begin
      if S[I] = Sep then
      begin
        Result[K] := Copy(S, Start, I - Start);
        Inc(K);
        Start := I + 1;
      end;
      Inc(I);
    end;
  end;
  Result[K] := Copy(S, Start, Length(S) - Start + 1);
end;

{ 表のセルの書き戻し（\; \| \\ \t \n \r）。S の [From, To] を戻す }
function CellUnescapeRange(const S: UnicodeString; From, To_: Integer): UnicodeString;
var
  I, K: Integer;
  C: WideChar;
  Plain: Boolean;
begin
  Plain := True;
  for I := From to To_ do
    if S[I] = '\' then
    begin
      Plain := False;
      Break;
    end;
  if Plain then
  begin
    Result := Copy(S, From, To_ - From + 1);
    Exit;
  end;
  Result := '';
  SetLength(Result, To_ - From + 1);
  K := 0;
  I := From;
  while I <= To_ do
  begin
    if (S[I] = '\') and (I < To_) and ((S[I + 1] = ';') or (S[I + 1] = '|') or (S[I + 1] = '\')
      or (S[I + 1] = 't') or (S[I + 1] = 'n') or (S[I + 1] = 'r')) then
    begin
      C := S[I + 1];
      Inc(K);
      if C = 't' then
        Result[K] := TAB
      else if C = 'n' then
        Result[K] := LF
      else if C = 'r' then
        Result[K] := #13
      else
        Result[K] := C;
      Inc(I, 2);
    end
    else
    begin
      Inc(K);
      Result[K] := S[I];
      Inc(I);
    end;
  end;
  SetLength(Result, K);
end;

function CellUnescape(const S: UnicodeString): UnicodeString;
begin
  Result := CellUnescapeRange(S, 1, Length(S));
end;

function CellEscape(const S: UnicodeString): UnicodeString;
var
  I: Integer;
  B: TSB;
begin
  SBInit(B, Length(S) + 16);
  for I := 1 to Length(S) do
    case S[I] of
      '\': begin SBAddCh(B, '\'); SBAddCh(B, '\'); end;
      ';': begin SBAddCh(B, '\'); SBAddCh(B, ';'); end;
      '|': begin SBAddCh(B, '\'); SBAddCh(B, '|'); end;
      #9: begin SBAddCh(B, '\'); SBAddCh(B, 't'); end;
      #10: begin SBAddCh(B, '\'); SBAddCh(B, 'n'); end;
      #13: begin SBAddCh(B, '\'); SBAddCh(B, 'r'); end;
    else
      SBAddCh(B, S[I]);
    end;
  Result := SBResult(B);
end;

{ 表を 1 回の走査で読む（行は ; 列は |。「\」で始まる 2 文字は 1 つとして扱う）。件数に比例する時間 }
function ParseTable(const S: UnicodeString): TRunTable;
var
  NRows, R, C, I, RowStart, CellStart, NCells, L: Integer;
begin
  Result := nil;
  L := Length(S);
  if L = 0 then
    Exit;
  // 行の数
  NRows := 1;
  I := 1;
  while I <= L do
  begin
    if (S[I] = '\') and (I < L) then
      Inc(I, 2)
    else
    begin
      if S[I] = ';' then
        Inc(NRows);
      Inc(I);
    end;
  end;
  SetLength(Result, NRows);
  R := 0;
  RowStart := 1;
  I := 1;
  while RowStart <= L + 1 do
  begin
    // 行の終わり（次の ; の手前か文字列の終わり）と列の数
    NCells := 1;
    I := RowStart;
    while I <= L do
    begin
      if (S[I] = '\') and (I < L) then
        Inc(I, 2)
      else
      begin
        if S[I] = ';' then
          Break;
        if S[I] = '|' then
          Inc(NCells);
        Inc(I);
      end;
    end;
    // 行は [RowStart, I-1]
    SetLength(Result[R], NCells);
    C := 0;
    CellStart := RowStart;
    L := Length(S);
    while True do
    begin
      // セルの終わりを探す
      NCells := CellStart;
      while NCells < I do
      begin
        if (S[NCells] = '\') and (NCells < Length(S)) then
          Inc(NCells, 2)
        else if S[NCells] = '|' then
          Break
        else
          Inc(NCells);
      end;
      if NCells > I then
        NCells := I;
      Result[R][C] := CellUnescapeRange(S, CellStart, NCells - 1);
      Inc(C);
      if NCells >= I then
        Break;
      CellStart := NCells + 1;
    end;
    Inc(R);
    RowStart := I + 1;
  end;
end;

function FormatTable(const T: TRunTable): UnicodeString;
var
  R, C: Integer;
  B: TSB;
  Cell: UnicodeString;
  I: Integer;
  Tot: Integer;
begin
  Tot := 16;
  for R := 0 to High(T) do
    for C := 0 to High(T[R]) do
      Tot := Tot + Length(T[R][C]) + 1;
  SBInit(B, Tot);
  for R := 0 to High(T) do
  begin
    if R > 0 then
      SBAddCh(B, ';');
    for C := 0 to High(T[R]) do
    begin
      if C > 0 then
        SBAddCh(B, '|');
      Cell := T[R][C];
      for I := 1 to Length(Cell) do
        case Cell[I] of
          '\': begin SBAddCh(B, '\'); SBAddCh(B, '\'); end;
          ';': begin SBAddCh(B, '\'); SBAddCh(B, ';'); end;
          '|': begin SBAddCh(B, '\'); SBAddCh(B, '|'); end;
          #9: begin SBAddCh(B, '\'); SBAddCh(B, 't'); end;
          #10: begin SBAddCh(B, '\'); SBAddCh(B, 'n'); end;
          #13: begin SBAddCh(B, '\'); SBAddCh(B, 'r'); end;
        else
          SBAddCh(B, Cell[I]);
        end;
    end;
  end;
  Result := SBResult(B);
end;

function IsDateShape(const S: UnicodeString): Boolean;
var
  I: Integer;
begin
  Result := False;
  if (Length(S) <> 10) or (S[5] <> '-') or (S[8] <> '-') then
    Exit;
  for I := 1 to 10 do
    if (I <> 5) and (I <> 8) and ((S[I] < '0') or (S[I] > '9')) then
      Exit;
  Result := True;
end;

function ParseDateValue(const S: UnicodeString): TRunDate;
var
  Y, M, D, Dim: Integer;
begin
  Result.Year := 0;
  Result.Month := 0;
  Result.Day := 0;
  if not IsDateShape(S) then
    RaiseProtocol('日付（YYYY-MM-DD）ではありません: ' + S);
  Y := StrToInt(string(Copy(S, 1, 4)));
  M := StrToInt(string(Copy(S, 6, 2)));
  D := StrToInt(string(Copy(S, 9, 2)));
  // 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29・0000-01-01 など）は、取り決めどおり !INVALID（!PROTOCOL ではない）
  if (Y < 1) or (M < 1) or (M > 12) then
    raise ERunErr.CreateCode('!INVALID', '存在しない日付です: ' + S, COM_E_NO_SUCH_DATE);
  case M of
    2:
      if ((Y mod 4 = 0) and (Y mod 100 <> 0)) or (Y mod 400 = 0) then
        Dim := 29
      else
        Dim := 28;
    4, 6, 9, 11: Dim := 30;
  else
    Dim := 31;
  end;
  if (D < 1) or (D > Dim) then
    raise ERunErr.CreateCode('!INVALID', '存在しない日付です: ' + S, COM_E_NO_SUCH_DATE);
  Result.Year := Y;
  Result.Month := M;
  Result.Day := D;
end;

function HexDigit(C: WideChar): Integer;
begin
  if (C >= '0') and (C <= '9') then
    Result := Ord(C) - Ord('0')
  else if (C >= 'a') and (C <= 'f') then
    Result := Ord(C) - Ord('a') + 10
  else
  begin
    Result := 0;
    RaiseProtocol('16 進（小文字・偶数桁）ではありません');
  end;
end;

{ 型 T（int long string bool date enum bytes table list:date）の文字列を値にする }
function ParseValue(const T, S: UnicodeString): TRunValue;
var
  V: Int64;
  Fits: Boolean;
  Parts: TUniStringArray;
  I: Integer;
begin
  Result := RvNull;
  if T = 'list:string' then
  begin
    { 文字列の並びは、1 行だけの表（Table[0]）として持つ }
    Result.Kind := vkTable;
    SetLength(Result.Table, 1);
    Result.Table[0] := nil;
    if S <> '' then
    begin
      Parts := SplitEsc(S, '|');
      SetLength(Result.Table[0], Length(Parts));
      for I := 0 to High(Parts) do
        Result.Table[0][I] := Unescape(CellUnescape(Parts[I]));
    end;
  end
  else if (T = 'list:long') or (T = 'list:int') then
  begin
    Result.Kind := vkLongList;
    if S <> '' then
    begin
      Parts := SplitEsc(S, '|');
      SetLength(Result.Longs, Length(Parts));
      for I := 0 to High(Parts) do
      begin
        if not ParseIntShape(CellUnescape(Parts[I]), V, Fits) then
          RaiseProtocol('整数ではありません: ' + Parts[I]);
        if not Fits then
          RaiseProtocol('64 ビットに入らない整数です: ' + Parts[I]);
        if (T = 'list:int') and ((V > High(Integer)) or (V < Low(Integer))) then
          RaiseProtocol('整数の範囲を超えています: ' + Parts[I]);
        Result.Longs[I] := V;
      end;
    end;
  end
  else if T = 'list:date' then
  begin
    Result.Kind := vkDateList;
    if S <> '' then
    begin
      Parts := SplitEsc(S, '|');
      SetLength(Result.Dates, Length(Parts));
      for I := 0 to High(Parts) do
        Result.Dates[I] := ParseDateValue(CellUnescape(Parts[I]));
    end;
  end
  else if (T = 'int') or (T = 'enum') then
  begin
    if not ParseIntShape(S, V, Fits) then
      RaiseProtocol('整数ではありません: ' + S);
    // int・enum は 32 ビットに入る値だけ（外は !PROTOCOL。docs/boundary-rules.md の 2.3）
    if (not Fits) or (V > High(Integer)) or (V < Low(Integer)) then
      RaiseProtocol('整数の範囲を超えています: ' + S);
    Result := RvInt(V);
  end
  else if T = 'long' then
  begin
    if not ParseIntShape(S, V, Fits) then
      RaiseProtocol('整数ではありません: ' + S);
    if not Fits then
      RaiseProtocol('64 ビットに入らない整数です: ' + S);
    Result := RvInt(V);
  end
  else if T = 'string' then
    Result := RvStr(Unescape(S))
  else if T = 'bool' then
  begin
    if (S <> 'true') and (S <> 'false') then
      RaiseProtocol('true / false ではありません: ' + S);
    Result := RvBool(S = 'true');
  end
  else if T = 'date' then
    Result := RvDate(ParseDateValue(S))
  else if T = 'bytes' then
  begin
    if Length(S) mod 2 <> 0 then
      RaiseProtocol('16 進ではありません');
    Result.Kind := vkBytes;
    SetLength(Result.Bytes, Length(S) div 2);
    for I := 0 to High(Result.Bytes) do
      Result.Bytes[I] := HexDigit(S[2 * I + 1]) * 16 + HexDigit(S[2 * I + 2]);
  end
  else if T = 'table' then
    Result := RvTable(ParseTable(S))
  else
    RaiseProtocol('知らない型: ' + T);
end;

function FormatValue(const T: UnicodeString; const V: TRunValue): UnicodeString;
const
  HEXCH: array[0..15] of Char = ('0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f');
var
  I: Integer;
  LB: TSB;
begin
  if V.Kind = vkNull then
  begin
    Result := NULL_TEXT;
    Exit;
  end;
  if (T = 'int') or (T = 'long') or (T = 'enum') then
    Result := IntStr(V.I)
  else if T = 'string' then
    Result := Escape(V.S)
  else if T = 'bool' then
  begin
    if V.I <> 0 then
      Result := 'true'
    else
      Result := 'false';
  end
  else if T = 'date' then
    Result := PadInt(V.D.Year, 4) + '-' + PadInt(V.D.Month, 2) + '-' + PadInt(V.D.Day, 2)
  else if T = 'bytes' then
  begin
    // 長さを先に決めて 1 回で埋める（1 バイトずつ文字列に足すと、長いとき件数の 2 乗の時間になる）
    Result := '';
    SetLength(Result, 2 * Length(V.Bytes));
    for I := 0 to High(V.Bytes) do
    begin
      Result[2 * I + 1] := WideChar(HEXCH[V.Bytes[I] shr 4]);
      Result[2 * I + 2] := WideChar(HEXCH[V.Bytes[I] and 15]);
    end;
  end
  else if T = 'table' then
    Result := FormatTable(V.Table)
  else if T = 'list:date' then
  begin
    SBInit(LB, 16 + 11 * Length(V.Dates));
    for I := 0 to High(V.Dates) do
    begin
      if I > 0 then
        SBAddCh(LB, '|');
      SBAddStr(LB, PadInt(V.Dates[I].Year, 4) + '-' + PadInt(V.Dates[I].Month, 2) + '-' + PadInt(V.Dates[I].Day, 2));
    end;
    Result := SBResult(LB);
  end
  else if (T = 'list:int') or (T = 'list:long') then
  begin
    SBInit(LB, 16 + 8 * Length(V.Longs));
    for I := 0 to High(V.Longs) do
    begin
      if I > 0 then
        SBAddCh(LB, '|');
      SBAddStr(LB, IntStr(V.Longs[I]));
    end;
    Result := SBResult(LB);
  end
  else if T = 'list:string' then
  begin
    SBInit(LB, 16);
    if Length(V.Table) > 0 then
      for I := 0 to High(V.Table[0]) do
      begin
        if I > 0 then
          SBAddCh(LB, '|');
        SBAddStr(LB, Escape(V.Table[0][I]));
      end;
    Result := SBResult(LB);
  end
  else
  begin
    Result := '';
    RaiseProtocol('知らない型: ' + T);
  end;
end;

{ ---- 1 行の処理 ---- }

function OneLine(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    if (Result[I] = #9) or (Result[I] = #10) or (Result[I] = #13) then
      Result[I] := ' ';
end;

function ErrorCode(E: Exception): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  if E is ERunErr then
  begin
    Result := ERunErr(E).Code;
    Exit;
  end;
  // 後から足した表を先に見る（カレンダーの誤りは日付の誤りの一種なので、より細かい表を先にする）
  for I := High(GErrMaps) downto 0 do
  begin
    Result := GErrMaps[I](E);
    if Result <> '' then
      Exit;
  end;
  // どの表にも無い製品の例外（日付の部品の例外など）は種類（RANGE・INVALID・PARSE）をそのまま書く
  if E is EHikariKitError then
  begin
    Result := '!' + KindName(EHikariKitError(E).Kind);
    Exit;
  end;
  Result := '!INVALID';
end;

{ 関数 id が拡充の新しいモジュールのものか（id の先頭の語。dates.terms.* だけ dates_terms） }
function IsExpansionFn(const Id: UnicodeString): Boolean;
var
  P, I: Integer;
  M: UnicodeString;
begin
  Result := False;
  if Copy(Id, 1, 12) = 'dates.terms.' then
    M := 'dates_terms'
  else
  begin
    P := IndexOfChar(Id, '.');
    if P = 0 then
      Exit;
    M := Copy(Id, 1, P - 1);
  end;
  for I := 0 to High(EXPANSION_MODULES) do
    if EXPANSION_MODULES[I] = M then
    begin
      Result := True;
      Exit;
    end;
end;

function FindFn(const Id: UnicodeString): Integer;
var
  Lo, Hi, Mid: Integer;
begin
  // GFuncs は Id の昇順（RegisterFn が差し込む）
  Result := -1;
  Lo := 0;
  Hi := High(GFuncs);
  while Lo <= Hi do
  begin
    Mid := (Lo + Hi) div 2;
    if GFuncs[Mid].Id = Id then
    begin
      Result := Mid;
      Exit;
    end;
    if GFuncs[Mid].Id < Id then
      Lo := Mid + 1
    else
      Hi := Mid - 1;
  end;
end;

function RunnerFnTypeCount(const Id: UnicodeString): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(GFuncs) do
    if GFuncs[I].Id = Id then
    begin
      Result := Length(GFuncs[I].Types);
      Exit;
    end;
end;

function HandleLine(const Line: UnicodeString; out Quit: Boolean): UnicodeString;
var
  Fields: TUniStringArray;
  Idx, NRaw, Required, I: Integer;
  T: UnicodeString;
  Optional: Boolean;
  Args: TRunArgs;
  Value: TRunValue;
begin
  Quit := False;
  if Line = '!quit' then
  begin
    Quit := True;
    Result := '';
    Exit;
  end;
  if Line = '!hello' then
  begin
    Result := 'OK' + TAB + 'hikarikit-runner' + TAB + 'delphi' + TAB + RUNNER_VERSION + TAB + IntStr(Length(GFuncs));
    Exit;
  end;
  if Line = '!list' then
  begin
    Result := 'OK' + TAB;
    for I := 0 to High(GFuncs) do
    begin
      if I > 0 then
        Result := Result + '|';
      Result := Result + GFuncs[I].Id;
    end;
    Exit;
  end;
  Fields := SplitChar(Line, TAB);
  Idx := FindFn(Fields[0]);
  if Idx < 0 then
  begin
    Result := 'ERR' + TAB + '!PROTOCOL' + TAB + OneLine('この実行役にない関数です: ' + Fields[0]);
    Exit;
  end;
  NRaw := Length(Fields) - 1;
  Required := 0;
  for I := 0 to High(GFuncs[Idx].Types) do
    if Copy(GFuncs[Idx].Types[I], Length(GFuncs[Idx].Types[I]), 1) <> '?' then
      Required := I + 1;
  if (NRaw < Required) or (NRaw > Length(GFuncs[Idx].Types)) then
  begin
    Result := 'ERR' + TAB + '!PROTOCOL' + TAB + OneLine('引数の数が違います（' + IntStr(Required) + '〜'
      + IntStr(Length(GFuncs[Idx].Types)) + ' 個。受け取ったのは ' + IntStr(NRaw) + ' 個）');
    Exit;
  end;
  Args := nil;
  SetLength(Args, Length(GFuncs[Idx].Types));
  try
    for I := 0 to High(GFuncs[Idx].Types) do
    begin
      T := GFuncs[Idx].Types[I];
      Optional := Copy(T, Length(T), 1) = '?';
      if Optional then
        T := Copy(T, 1, Length(T) - 1);
      if (I >= NRaw) or (Fields[I + 1] = NULL_TEXT) then
      begin
        if not Optional then
          RaiseProtocol(IntStr(I + 1) + ' 番目の引数は省略できません');
        Args[I] := RvNull;
      end
      else
        Args[I] := ParseValue(T, Fields[I + 1]);
    end;
    // 拡充の新しいモジュールの関数は long の引数の −2^63 を受けない（docs/boundary-rules.md の 3.1）
    if IsExpansionFn(Fields[0]) then
      for I := 0 to High(GFuncs[Idx].Types) do
        if (Copy(GFuncs[Idx].Types[I], 1, 4) = 'long') and (Args[I].Kind = vkInt) and (Args[I].I = Low(Int64)) then
          raise ERunErr.CreateCode('!INVALID', '64 ビットの最小値は受けません', COM_E_INT64_MIN);
  except
    on E: ERunProtocol do
    begin
      Result := 'ERR' + TAB + '!PROTOCOL' + TAB + OneLine(UnicodeString(E.Message));
      Exit;
    end;
    on E: ERunErr do
    begin
      Result := 'ERR' + TAB + OneLine(ERunErr(E).Code) + TAB + OneLine(UnicodeString(E.Message));
      Exit;
    end;
    on E: Exception do
    begin
      Result := 'ERR' + TAB + '!INTERNAL' + TAB + OneLine(UnicodeString(E.ClassName) + ': ' + UnicodeString(E.Message));
      Exit;
    end;
  end;
  try
    Value := GFuncs[Idx].Fn(Args);
    Result := 'OK' + TAB + FormatValue(GFuncs[Idx].Ret, Value);
  except
    on E: ERunProtocol do
      Result := 'ERR' + TAB + '!PROTOCOL' + TAB + OneLine(UnicodeString(E.Message));
    on E: ERunErr do
      Result := 'ERR' + TAB + OneLine(ERunErr(E).Code) + TAB + OneLine(UnicodeString(E.Message));
    on E: EHikariKitError do
      Result := 'ERR' + TAB + OneLine(ErrorCode(E)) + TAB + OneLine(UnicodeString(E.Message));
    on E: Exception do
      Result := 'ERR' + TAB + '!INTERNAL' + TAB + OneLine(UnicodeString(E.ClassName) + ': ' + UnicodeString(E.Message));
  end;
end;

{ ---- 標準入出力 ---- }

procedure RunStdio;
var
  SIn, SOut: THandleStream;
  Buf: array[0..65535] of Byte;
  Pending: TUniBytes;
  NPend, Got, I, Start, Scanned: Integer;
  LineBytes, OutBytes: TUniBytes;
  Resp: UnicodeString;
  Quit, Eof: Boolean;

  procedure Process(From, Len: Integer);
  var
    L: Integer;
  begin
    LineBytes := nil;
    SetLength(LineBytes, Len);
    for L := 0 to Len - 1 do
      LineBytes[L] := Pending[From + L];
    Resp := HandleLine(Utf8ToUni(LineBytes), Quit);
    if Quit then
      Exit;
    OutBytes := UniToUtf8(Resp + LF);
    SOut.WriteBuffer(OutBytes[0], Length(OutBytes));
  end;

begin
  {$IFDEF MSWINDOWS}
  SIn := THandleStream.Create(GetStdHandle(STD_INPUT_HANDLE));
  SOut := THandleStream.Create(GetStdHandle(STD_OUTPUT_HANDLE));
  {$ELSE}
  SIn := THandleStream.Create(0);
  SOut := THandleStream.Create(1);
  {$ENDIF}
  try
    Pending := nil;
    NPend := 0;
    Scanned := 0;
    Quit := False;
    Eof := False;
    while not Quit do
    begin
      // 溜めた分から 1 行ずつ取り出す（調べ終えた所は覚えておく。長い 1 行を何度も頭から調べ直さない）
      Start := 0;
      I := Scanned;
      while (I < NPend) and not Quit do
      begin
        if Pending[I] = 10 then
        begin
          Process(Start, I - Start);
          Start := I + 1;
        end;
        Inc(I);
      end;
      if Quit then
        Break;
      // 残りを前に詰める
      if Start > 0 then
      begin
        if NPend > Start then
          Move(Pending[Start], Pending[0], NPend - Start);
        Dec(NPend, Start);
      end;
      Scanned := NPend;
      if Eof then
      begin
        if NPend > 0 then
          Process(0, NPend);
        Break;
      end;
      Got := SIn.Read(Buf[0], SizeOf(Buf));
      if Got <= 0 then
        Eof := True
      else
      begin
        if NPend + Got > Length(Pending) then
          SetLength(Pending, (NPend + Got) * 2);
        Move(Buf[0], Pending[NPend], Got);
        Inc(NPend, Got);
      end;
    end;
  finally
    SIn.Free;
    SOut.Free;
  end;
end;

end.
