{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 移行の照合モジュール（reconcile_totals。Python 版 hikarikit.reconcile_totals の Object Pascal 版）。
  列・行・表のハッシュ（SHA-256 ベース。SHA-256 は自前）・合計（小数も正確に）・コントロールトータル・前後の突き合わせ。
  仕様は 説明書_データ移行モジュール.md。 }
unit HikariKit.ReconcileTotals;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TTotals = class
  public
    class function Sha256Hex(const T: UnicodeString): UnicodeString;
    class function ColumnHash(const Table: TBizTable; Col: Int64; const Options: UnicodeString): UnicodeString;
    class function ColumnHashOrdered(const Table: TBizTable; Col: Int64; const Options: UnicodeString): UnicodeString;
    class function RowHash(const Cells: TUniStringArray; const Options: UnicodeString): UnicodeString;
    class function TableHash(const Table: TBizTable; const Options: UnicodeString): UnicodeString;
    class function TableHashOrdered(const Table: TBizTable; const Options: UnicodeString): UnicodeString;
    class function ColumnSum(const Table: TBizTable; Col: Int64; const Options: UnicodeString): UnicodeString;
    class function GroupTotals(const Table: TBizTable; KCol, VCol: Int64; const Options: UnicodeString): TBizTable;
    class function ControlTotals(const Table: TBizTable; const Spec, Options: UnicodeString): TBizTable;
    class function CompareTotals(const A, B: TBizTable): TBizTable;
    class function UnmatchedRows(const Before, After: TBizTable; const Options: UnicodeString): TBizTable;
    class function BlockHashes(const Table: TBizTable; Size: Int64; const Options: UnicodeString): TBizTable;
  end;

implementation

uses
  HikariKit.Migrate, HikariKit.Migrate.ErrorCodes, HikariKit.ReconcileTotals.ErrorCodes;

{ ======================================================================== SHA-256 }

type
  TDigest = array[0..31] of Byte;
  TSha = record
    H: array[0..7] of Cardinal;
    Buf: array[0..63] of Byte;
    NBuf: Integer;
    Total: QWord;
  end;

const
  K256: array[0..63] of Cardinal = (
    $428a2f98, $71374491, $b5c0fbcf, $e9b5dba5, $3956c25b, $59f111f1, $923f82a4, $ab1c5ed5,
    $d807aa98, $12835b01, $243185be, $550c7dc3, $72be5d74, $80deb1fe, $9bdc06a7, $c19bf174,
    $e49b69c1, $efbe4786, $0fc19dc6, $240ca1cc, $2de92c6f, $4a7484aa, $5cb0a9dc, $76f988da,
    $983e5152, $a831c66d, $b00327c8, $bf597fc7, $c6e00bf3, $d5a79147, $06ca6351, $14292967,
    $27b70a85, $2e1b2138, $4d2c6dfc, $53380d13, $650a7354, $766a0abb, $81c2c92e, $92722c85,
    $a2bfe8a1, $a81a664b, $c24b8b70, $c76c51a3, $d192e819, $d6990624, $f40e3585, $106aa070,
    $19a4c116, $1e376c08, $2748774c, $34b0bcb5, $391c0cb3, $4ed8aa4a, $5b9cca4f, $682e6ff3,
    $748f82ee, $78a5636f, $84c87814, $8cc70208, $90befffa, $a4506ceb, $bef9a3f7, $c67178f2);

{$PUSH}{$Q-}{$R-}
function Ror(X: Cardinal; N: Integer): Cardinal;
begin
  Result := (X shr N) or (X shl (32 - N));
end;

procedure ShaBlock(var S: TSha; const B: array of Byte; Off: Integer);
var
  W: array[0..63] of Cardinal;
  I: Integer;
  A, Bb, C, D, E, F, G, H, T1, T2, S0, S1: Cardinal;
begin
  for I := 0 to 15 do
    W[I] := (Cardinal(B[Off + 4 * I]) shl 24) or (Cardinal(B[Off + 4 * I + 1]) shl 16) or
      (Cardinal(B[Off + 4 * I + 2]) shl 8) or Cardinal(B[Off + 4 * I + 3]);
  for I := 16 to 63 do
  begin
    S0 := Ror(W[I - 15], 7) xor Ror(W[I - 15], 18) xor (W[I - 15] shr 3);
    S1 := Ror(W[I - 2], 17) xor Ror(W[I - 2], 19) xor (W[I - 2] shr 10);
    W[I] := W[I - 16] + S0 + W[I - 7] + S1;
  end;
  A := S.H[0]; Bb := S.H[1]; C := S.H[2]; D := S.H[3];
  E := S.H[4]; F := S.H[5]; G := S.H[6]; H := S.H[7];
  for I := 0 to 63 do
  begin
    S1 := Ror(E, 6) xor Ror(E, 11) xor Ror(E, 25);
    T1 := H + S1 + ((E and F) xor ((not E) and G)) + K256[I] + W[I];
    S0 := Ror(A, 2) xor Ror(A, 13) xor Ror(A, 22);
    T2 := S0 + ((A and Bb) xor (A and C) xor (Bb and C));
    H := G; G := F; F := E; E := D + T1; D := C; C := Bb; Bb := A; A := T1 + T2;
  end;
  S.H[0] := S.H[0] + A; S.H[1] := S.H[1] + Bb; S.H[2] := S.H[2] + C; S.H[3] := S.H[3] + D;
  S.H[4] := S.H[4] + E; S.H[5] := S.H[5] + F; S.H[6] := S.H[6] + G; S.H[7] := S.H[7] + H;
end;

procedure ShaInit(var S: TSha);
begin
  S.H[0] := $6a09e667; S.H[1] := $bb67ae85; S.H[2] := $3c6ef372; S.H[3] := $a54ff53a;
  S.H[4] := $510e527f; S.H[5] := $9b05688c; S.H[6] := $1f83d9ab; S.H[7] := $5be0cd19;
  S.NBuf := 0;
  S.Total := 0;
end;

procedure ShaUpdate(var S: TSha; const D: array of Byte; From, Len: Integer);
var
  I: Integer;
begin
  I := From;
  Inc(S.Total, Len);
  while Len > 0 do
  begin
    if (S.NBuf = 0) and (Len >= 64) then
    begin
      ShaBlock(S, D, I);
      Inc(I, 64);
      Dec(Len, 64);
    end
    else
    begin
      S.Buf[S.NBuf] := D[I];
      Inc(S.NBuf);
      Inc(I);
      Dec(Len);
      if S.NBuf = 64 then
      begin
        ShaBlock(S, S.Buf, 0);
        S.NBuf := 0;
      end;
    end;
  end;
end;

procedure ShaFinal(var S: TSha; out Dg: TDigest);
var
  Bits: QWord;
  Pad: array of Byte;
  PadLen, I: Integer;
begin
  Bits := S.Total * 8;
  PadLen := 1;
  while ((S.NBuf + PadLen) mod 64) <> 56 do
    Inc(PadLen);
  SetLength(Pad, PadLen + 8);
  for I := 0 to High(Pad) do
    Pad[I] := 0;
  Pad[0] := $80;
  for I := 0 to 7 do
    Pad[PadLen + I] := Byte((Bits shr (56 - 8 * I)) and $FF);
  ShaUpdate(S, Pad, 0, Length(Pad));
  for I := 0 to 7 do
  begin
    Dg[4 * I] := Byte(S.H[I] shr 24);
    Dg[4 * I + 1] := Byte(S.H[I] shr 16);
    Dg[4 * I + 2] := Byte(S.H[I] shr 8);
    Dg[4 * I + 3] := Byte(S.H[I]);
  end;
end;
{$POP}

function Sha256Bytes(const D: TUniBytes): TDigest;
var
  S: TSha;
begin
  ShaInit(S);
  ShaUpdate(S, D, 0, Length(D));
  ShaFinal(S, Result);
end;

function HexOf(const D: array of Byte; N: Integer): UnicodeString;
const
  HX: array[0..15] of WideChar = ('0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd', 'e', 'f');
var
  I: Integer;
begin
  Result := '';
  SetLength(Result, N * 2);
  for I := 0 to N - 1 do
  begin
    Result[2 * I + 1] := HX[D[I] shr 4];
    Result[2 * I + 2] := HX[D[I] and 15];
  end;
end;

{ ---- 値の符号化とダイジェスト ---- }

{ B に C の UTF-8 を「長さ:本体」の形で足す }
procedure AppendEnc(var B: TUniBytes; var N: Integer; const C: UnicodeString);
var
  U: TUniBytes;
  L: AnsiString;
  I: Integer;
begin
  U := UniToUtf8(C);
  L := AnsiString(IntToStr(Length(U))) + ':';
  if N + Length(L) + Length(U) > Length(B) then
    SetLength(B, (N + Length(L) + Length(U)) * 2 + 16);
  for I := 1 to Length(L) do
  begin
    B[N] := Byte(Ord(L[I]));
    Inc(N);
  end;
  if Length(U) > 0 then
  begin
    Move(U[0], B[N], Length(U));
    Inc(N, Length(U));
  end;
end;

function CellDigest(const C: UnicodeString): TDigest;
var
  B: TUniBytes;
  N: Integer;
begin
  B := nil;
  SetLength(B, 32);
  B[0] := Ord('C');
  N := 1;
  AppendEnc(B, N, C);
  SetLength(B, N);
  Result := Sha256Bytes(B);
end;

function RowDigest(const Cells: TUniStringArray): TDigest;
var
  B: TUniBytes;
  N, I: Integer;
  L: AnsiString;
begin
  B := nil;
  SetLength(B, 64);
  B[0] := Ord('R');
  N := 1;
  L := AnsiString(IntToStr(Length(Cells))) + ';';
  for I := 1 to Length(L) do
  begin
    B[N] := Byte(Ord(L[I]));
    Inc(N);
  end;
  for I := 0 to High(Cells) do
    AppendEnc(B, N, Cells[I]);
  SetLength(B, N);
  Result := Sha256Bytes(B);
end;

type
  TDigests = array of TDigest;

{ 順序によらないハッシュ: 各ダイジェストの先頭 16 バイトを 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする }
function SetHash(const Ds: TDigests): UnicodeString;
var
  Hi, Lo, A, B, NewLo: QWord;
  I, K: Integer;
  Out_: array[0..15] of Byte;
begin
  Hi := 0;
  Lo := 0;
  for I := 0 to High(Ds) do
  begin
    A := 0;
    B := 0;
    for K := 0 to 7 do
      A := (A shl 8) or Ds[I][K];
    for K := 8 to 15 do
      B := (B shl 8) or Ds[I][K];
    NewLo := Lo;
    {$PUSH}{$Q-}{$R-}
    NewLo := Lo + B;
    Hi := Hi + A;
    if NewLo < Lo then
      Hi := Hi + 1;
    {$POP}
    Lo := NewLo;
  end;
  for K := 0 to 7 do
  begin
    Out_[K] := Byte((Hi shr (56 - 8 * K)) and $FF);
    Out_[8 + K] := Byte((Lo shr (56 - 8 * K)) and $FF);
  end;
  Result := HexOf(Out_, 16);
end;

function OrderedHash(const Ds: TDigests): UnicodeString;
var
  S: TSha;
  Dg: TDigest;
  I: Integer;
begin
  ShaInit(S);
  for I := 0 to High(Ds) do
    ShaUpdate(S, Ds[I], 0, 32);
  ShaFinal(S, Dg);
  Result := HexOf(Dg, 16);
end;

{ ---- セルの整え・オプション ---- }

function NormCell(const C: UnicodeString; Trim, Num: Boolean): UnicodeString;
var
  S: UnicodeString;
  V: TBig;
  Sc: Integer;
begin
  S := C;
  if Trim then
    S := MigStrip(S);
  if Num then
  begin
    if MigStrip(S) = '' then
    begin
      Result := '';
      Exit;
    end;
    MigReadNumber(S, 2, V, Sc);
    Result := MigFmtDec(V, Sc);
    Exit;
  end;
  Result := S;
end;

procedure RaiseAtNum(E: Exception; Row: Integer);
begin
  MigRaiseAt(E, IntStr(Row));
end;

function ColNorm(const Table: TBizTable; const Rows: TIntList; Col: Integer; Trim, Num: Boolean): TUniStringArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Rows));
  for I := 0 to High(Rows) do
  begin
    try
      Result[I] := NormCell(MigCell(Table[Rows[I]], Col), Trim, Num);
    except
      on E: Exception do
        if MigIsCatch(E) then
          RaiseAtNum(E, Rows[I] + 1)
        else
          raise;
    end;
  end;
end;

procedure ColOpts(const Options: UnicodeString; out H, T, N: Boolean);
var
  O: TSpec;
begin
  O := ParseSpec(Options, ['header', 'trim', 'num'], []);
  H := MigOptInt(O, 'header', 0, 1, 0) = 1;
  T := MigOptInt(O, 'trim', 0, 1, 0) = 1;
  N := MigOptInt(O, 'num', 0, 1, 0) = 1;
end;

procedure RowOpts(const Options: UnicodeString; const Allowed: array of UnicodeString; out H, T: Boolean;
  out Num: TIntList; out Cols: TIntList; out HasCols: Boolean);
var
  O: TSpec;
  HasNum: Boolean;
begin
  O := ParseSpec(Options, Allowed, []);
  H := MigOptInt(O, 'header', 0, 1, 0) = 1;
  T := MigOptInt(O, 'trim', 0, 1, 0) = 1;
  Num := MigOptCols(O, 'num', MIG_MAX_COLS, HasNum);
  Cols := MigOptCols(O, 'cols', MIG_MAX_COLS, HasCols);
end;

function InList(const L: TIntList; V: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(L) do
    if L[I] = V then
    begin
      Result := True;
      Exit;
    end;
end;

function RowCells(const Row: TUniStringArray; const Cols: TIntList; HasCols: Boolean; NColsAll: Integer; Trim: Boolean;
  const Num: TIntList; RowNo: Integer): TUniStringArray;
var
  Cs: TIntList;
  P, C: Integer;
begin
  if HasCols then
    Cs := Cols
  else
    Cs := IdentityList(NColsAll);
  Result := nil;
  SetLength(Result, Length(Cs));
  for P := 1 to Length(Cs) do
  begin
    if HasCols then
      C := Cs[P - 1]
    else
      C := Cs[P - 1] + 1;
    try
      Result[P - 1] := NormCell(MigCell(Row, C), Trim, InList(Num, P));
    except
      on E: Exception do
        if MigIsCatch(E) then
          MigRaiseAt(E, IntStr(RowNo) + ':' + IntStr(C))
        else
          raise;
    end;
  end;
end;

function DigestsOf(const Table: TBizTable; H, T: Boolean; const Num: TIntList; const Cols: TIntList;
  HasCols: Boolean): TDigests;
var
  Rows: TIntList;
  W, I: Integer;
begin
  Rows := MigDataRows(Table, H);
  W := MigWidth(Table);
  Result := nil;
  SetLength(Result, Length(Rows));
  for I := 0 to High(Rows) do
    Result[I] := RowDigest(RowCells(Table[Rows[I]], Cols, HasCols, W, T, Num, Rows[I] + 1));
end;

function CellDigests(const Vals: TUniStringArray): TDigests;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Vals));
  for I := 0 to High(Vals) do
    Result[I] := CellDigest(Vals[I]);
end;

{ ---- TTotals ---- }

class function TTotals.Sha256Hex(const T: UnicodeString): UnicodeString;
var
  D: TDigest;
begin
  MigSurrogateFree(T);
  D := Sha256Bytes(UniToUtf8(T));
  Result := HexOf(D, 32);
end;

class function TTotals.ColumnHash(const Table: TBizTable; Col: Int64; const Options: UnicodeString): UnicodeString;
var
  H, T, N: Boolean;
begin
  try
    MigNeedCol(Col);
    ColOpts(Options, H, T, N);
    Result := SetHash(CellDigests(ColNorm(Table, MigDataRows(Table, H), Integer(Col), T, N)));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_COLUMN_HASH, [LkCount(Length(Table)), Col, Options]);
      raise;
    end;
  end;
end;

class function TTotals.ColumnHashOrdered(const Table: TBizTable; Col: Int64; const Options: UnicodeString): UnicodeString;
var
  H, T, N: Boolean;
begin
  try
    MigNeedCol(Col);
    ColOpts(Options, H, T, N);
    Result := OrderedHash(CellDigests(ColNorm(Table, MigDataRows(Table, H), Integer(Col), T, N)));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_COLUMN_HASH_ORDERED, [LkCount(Length(Table)), Col, Options]);
      raise;
    end;
  end;
end;

class function TTotals.RowHash(const Cells: TUniStringArray; const Options: UnicodeString): UnicodeString;
var
  O: TSpec;
  T, HasNum: Boolean;
  Num: TIntList;
  D: TDigest;
begin
  try
    O := ParseSpec(Options, ['trim', 'num'], []);
    T := MigOptInt(O, 'trim', 0, 1, 0) = 1;
    Num := MigOptCols(O, 'num', MIG_MAX_COLS, HasNum);
    if Length(Cells) > MIG_MAX_COLS then
      RaiseRange('範囲の外です', RECONCILE_TOTALS_E_ROW_TOO_WIDE);
    D := RowDigest(RowCells(Cells, nil, False, Length(Cells), T, Num, 1));
    Result := HexOf(D, 16);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_ROW_HASH, [LkCount(Length(Cells)), Options]);
      raise;
    end;
  end;
end;

class function TTotals.TableHash(const Table: TBizTable; const Options: UnicodeString): UnicodeString;
var
  H, T, HasCols: Boolean;
  Num, Cols: TIntList;
begin
  try
    RowOpts(Options, ['header', 'trim', 'num', 'cols'], H, T, Num, Cols, HasCols);
    Result := SetHash(DigestsOf(Table, H, T, Num, Cols, HasCols));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_TABLE_HASH, [LkCount(Length(Table)), Options]);
      raise;
    end;
  end;
end;

class function TTotals.TableHashOrdered(const Table: TBizTable; const Options: UnicodeString): UnicodeString;
var
  H, T, HasCols: Boolean;
  Num, Cols: TIntList;
begin
  try
    RowOpts(Options, ['header', 'trim', 'num', 'cols'], H, T, Num, Cols, HasCols);
    Result := OrderedHash(DigestsOf(Table, H, T, Num, Cols, HasCols));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_TABLE_HASH_ORDERED, [LkCount(Length(Table)), Options]);
      raise;
    end;
  end;
end;

{ 列の数のゆれを読む（空は読み飛ばす。BlankMode 1 なら空は INVALID@行） }
procedure ReadColNums(const Table: TBizTable; const Rows: TIntList; Col: Integer; BlankMode: Int64;
  out Vals: array of TBig; out Scales: array of Integer; out N: Integer);
var
  I: Integer;
  C: UnicodeString;
  V: TBig;
  S: Integer;
begin
  N := 0;
  for I := 0 to High(Rows) do
  begin
    C := MigCell(Table[Rows[I]], Col);
    if MigStrip(C) = '' then
    begin
      if BlankMode = 1 then
        RaiseInvalidAt(IntStr(Rows[I] + 1), '不正な値です', RECONCILE_TOTALS_E_BLANK_NUMBER);
      Continue;
    end;
    try
      MigReadNumber(C, 0, V, S);
    except
      on E: Exception do
        if MigIsCatch(E) then
          RaiseAtNum(E, Rows[I] + 1)
        else
          raise;
    end;
    Vals[N] := V;
    Scales[N] := S;
    Inc(N);
  end;
end;

class function TTotals.ColumnSum(const Table: TBizTable; Col: Int64; const Options: UnicodeString): UnicodeString;
var
  O: TSpec;
  H: Boolean;
  B: Int64;
  Rows: TIntList;
  Vals: array of TBig;
  Scales: array of Integer;
  N, Sc: Integer;
  Tot: TBig;
begin
  try
    MigNeedCol(Col);
    O := ParseSpec(Options, ['header', 'blank'], []);
    H := MigOptInt(O, 'header', 0, 1, 0) = 1;
    B := MigOptInt(O, 'blank', 0, 1, 0);
    Rows := MigDataRows(Table, H);
    SetLength(Vals, Length(Rows));
    SetLength(Scales, Length(Rows));
    ReadColNums(Table, Rows, Integer(Col), B, Vals, Scales, N);
    SetLength(Vals, N);
    SetLength(Scales, N);
    MigSumScaled(Vals, Scales, True, Tot, Sc);
    Result := MigFmtDec(Tot, Sc);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_COLUMN_SUM, [LkCount(Length(Table)), Col, Options]);
      raise;
    end;
  end;
end;

type
  TGroupCtx = record
    Keys: TStrIndex;
  end;

function CmpGroupKey(Ctx: Pointer; A, B: Integer): Integer;
begin
  Result := CmpStr(TStrIndex(Ctx).Key(A), TStrIndex(Ctx).Key(B));
end;

class function TTotals.GroupTotals(const Table: TBizTable; KCol, VCol: Int64; const Options: UnicodeString): TBizTable;
var
  O: TSpec;
  H, Tr: Boolean;
  Rows: TIntList;
  Groups: TStrIndex;
  Counts: array of Integer;
  GVals: array of array of TBig;
  GScales: array of array of Integer;
  AllMax, I, K, J, Sc: Integer;
  Key, C: UnicodeString;
  V, Tot: TBig;
  S: Integer;
  Added: Boolean;
  Order: TIntList;
  Vs: array of TBig;
  Ss: array of Integer;
begin
  try
    MigNeedCol(KCol);
    MigNeedCol(VCol);
    O := ParseSpec(Options, ['header', 'trim'], []);
    H := MigOptInt(O, 'header', 0, 1, 0) = 1;
    Tr := MigOptInt(O, 'trim', 0, 1, 0) = 1;
    Rows := MigDataRows(Table, H);
    Groups := TStrIndex.Create;
    try
      AllMax := 0;
      for I := 0 to High(Rows) do
      begin
        Key := MigCell(Table[Rows[I]], Integer(KCol));
        if Tr then
          Key := MigStrip(Key);
        K := Groups.Add(Key, Added);
        if Added then
        begin
          SetLength(Counts, K + 1);
          SetLength(GVals, K + 1);
          SetLength(GScales, K + 1);
        end;
        Inc(Counts[K]);
        C := MigCell(Table[Rows[I]], Integer(VCol));
        if MigStrip(C) <> '' then
        begin
          try
            MigReadNumber(C, 0, V, S);
          except
            on E: Exception do
              if MigIsCatch(E) then
                RaiseAtNum(E, Rows[I] + 1)
              else
                raise;
          end;
          SetLength(GVals[K], Length(GVals[K]) + 1);
          SetLength(GScales[K], Length(GScales[K]) + 1);
          GVals[K][High(GVals[K])] := V;
          GScales[K][High(GScales[K])] := S;
          if S > AllMax then
            AllMax := S;
        end;
      end;
      Sc := AllMax;
      if Sc > MIG_MAX_SCALE_SUM then
        RaiseRange('範囲の外です', MIGRATE_E_SCALE_TOO_LARGE);
      Order := IdentityList(Groups.Count);
      StableSort(Order, Groups, CmpGroupKey);
      Result := nil;
      SetLength(Result, Groups.Count);
      for I := 0 to High(Order) do
      begin
        K := Order[I];
        SetLength(Vs, Length(GVals[K]) + 1);
        SetLength(Ss, Length(GVals[K]) + 1);
        for J := 0 to High(GVals[K]) do
        begin
          Vs[J] := GVals[K][J];
          Ss[J] := GScales[K][J];
        end;
        Vs[High(Vs)] := BigOf(0);
        Ss[High(Ss)] := Sc;
        MigSumScaled(Vs, Ss, True, Tot, J);
        SetLength(Result[I], 3);
        Result[I][0] := Groups.Key(K);
        Result[I][1] := IntStr(Counts[K]);
        Result[I][2] := MigFmtDec(Tot, Sc);
      end;
    finally
      Groups.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_GROUP_TOTALS, [LkCount(Length(Table)), KCol, VCol, Options]);
      raise;
    end;
  end;
end;

class function TTotals.ControlTotals(const Table: TBizTable; const Spec, Options: UnicodeString): TBizTable;
const
  KINDS: array[0..5] of UnicodeString = ('sum', 'hash', 'ordhash', 'nonblank', 'blank', 'distinct');
var
  O: TSpec;
  Items: array of record Col: Integer; Kind: UnicodeString; end;
  Parts: TUniStringArray;
  I, J, P, N, Cnt, Sc, S: Integer;
  C, K, TK: UnicodeString;
  HasTK, Ok, H, T, HasCols: Boolean;
  Num, Cols: TIntList;
  Rows: TIntList;
  Out_: TBizTable;
  Vals: array of TBig;
  Scales: array of Integer;
  Tot: TBig;
  Vs: TUniStringArray;
  Dist: TStrIndex;
  Added: Boolean;
  Ds: TDigests;
  ColV: Integer;
begin
  try
    O := ParseSpec(Spec, ['cols', 'table'], []);
    Items := nil;
    if SpecHas(O, 'cols') then
    begin
      Parts := SplitChar(SpecGet(O, 'cols'), ',');
      if Length(Parts) > MIG_MAX_COLS then
        RaiseInvalidAt('cols', '不正な値です', RECONCILE_TOTALS_E_BAD_CONTROL_SPEC);
      SetLength(Items, Length(Parts));
      for I := 0 to High(Parts) do
      begin
        P := Pos(':', Parts[I]);
        if P > 0 then
        begin
          C := Copy(Parts[I], 1, P - 1);
          K := Copy(Parts[I], P + 1, MaxInt);
        end
        else
        begin
          C := Parts[I];
          K := '';
        end;
        Ok := False;
        for J := 0 to 5 do
          if KINDS[J] = K then
            Ok := True;
        if (not IsAsciiDigits(C)) or (Length(C) > 4) or (C[1] = '0') or (DigitsToInt(C) > MIG_MAX_COLS) or not Ok then
          RaiseInvalidAt('cols', '不正な値です', RECONCILE_TOTALS_E_BAD_CONTROL_SPEC);
        Items[I].Col := Integer(DigitsToInt(C));
        Items[I].Kind := K;
      end;
    end;
    HasTK := SpecHas(O, 'table');
    TK := SpecGet(O, 'table');
    if HasTK and (TK <> 'hash') and (TK <> 'ordhash') then
      RaiseInvalidAt('table', '不正な値です', RECONCILE_TOTALS_E_BAD_CONTROL_SPEC);
    RowOpts(Options, ['header', 'trim', 'num'], H, T, Num, Cols, HasCols);
    Rows := MigDataRows(Table, H);
    Out_ := nil;
    SetLength(Out_, Length(Items) + 2);
    N := 0;
    SetLength(Out_[N], 3);
    Out_[N][0] := '0';
    Out_[N][1] := 'rows';
    Out_[N][2] := IntStr(Length(Rows));
    Inc(N);
    for I := 0 to High(Items) do
    begin
      ColV := Items[I].Col;
      K := Items[I].Kind;
      SetLength(Out_[N], 3);
      Out_[N][0] := IntStr(ColV);
      Out_[N][1] := K;
      if K = 'sum' then
      begin
        SetLength(Vals, Length(Rows));
        SetLength(Scales, Length(Rows));
        ReadColNums(Table, Rows, ColV, 0, Vals, Scales, Cnt);
        SetLength(Vals, Cnt);
        SetLength(Scales, Cnt);
        MigSumScaled(Vals, Scales, True, Tot, Sc);
        Out_[N][2] := MigFmtDec(Tot, Sc);
        Inc(N);
        Continue;
      end;
      Vs := ColNorm(Table, Rows, ColV, T, InList(Num, ColV));
      if K = 'hash' then
        Out_[N][2] := SetHash(CellDigests(Vs))
      else if K = 'ordhash' then
        Out_[N][2] := OrderedHash(CellDigests(Vs))
      else if K = 'nonblank' then
      begin
        Cnt := 0;
        for J := 0 to High(Vs) do
          if MigStrip(Vs[J]) <> '' then
            Inc(Cnt);
        Out_[N][2] := IntStr(Cnt);
      end
      else if K = 'blank' then
      begin
        Cnt := 0;
        for J := 0 to High(Vs) do
          if MigStrip(Vs[J]) = '' then
            Inc(Cnt);
        Out_[N][2] := IntStr(Cnt);
      end
      else
      begin
        Dist := TStrIndex.Create;
        try
          for J := 0 to High(Vs) do
            if MigStrip(Vs[J]) <> '' then
              Dist.Add(Vs[J], Added);
          Out_[N][2] := IntStr(Dist.Count);
        finally
          Dist.Free;
        end;
      end;
      Inc(N);
    end;
    if HasTK and (TK <> '') then
    begin
      Ds := DigestsOf(Table, H, T, Num, nil, False);
      SetLength(Out_[N], 3);
      Out_[N][0] := '0';
      Out_[N][1] := 'table' + TK;
      if TK = 'hash' then
        Out_[N][2] := SetHash(Ds)
      else
        Out_[N][2] := OrderedHash(Ds);
      Inc(N);
    end;
    SetLength(Out_, N);
    Result := Out_;
    S := 0;
    if S = 1 then;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_CONTROL_TOTALS, [LkCount(Length(Table)), Spec, Options]);
      raise;
    end;
  end;
end;

{ ---- 突き合わせ ---- }

{ 先頭の 0 を除いた数字の文字列（空は '0'） }
function NumNorm(const S: UnicodeString): UnicodeString;
var
  K: Integer;
begin
  K := 1;
  while (K <= Length(S)) and (S[K] = '0') do
    Inc(K);
  Result := Copy(S, K, MaxInt);
  if Result = '' then
    Result := '0';
end;

type
  TTotEntry = record
    Num: UnicodeString;
    Kind: UnicodeString;
    A, B: UnicodeString;
    HasA, HasB: Boolean;
  end;
  TTotEntries = array of TTotEntry;

function CmpTotEntry(Ctx: Pointer; X, Y: Integer): Integer;
var
  P: ^TTotEntries;
begin
  P := Ctx;
  if Length(P^[X].Num) <> Length(P^[Y].Num) then
    Result := Length(P^[X].Num) - Length(P^[Y].Num)
  else
  begin
    Result := CmpStr(P^[X].Num, P^[Y].Num);
    if Result = 0 then
      Result := CmpStr(P^[X].Kind, P^[Y].Kind);
  end;
end;

class function TTotals.CompareTotals(const A, B: TBizTable): TBizTable;
var
  Idx: TStrIndex;
  Ents: TTotEntries;
  I, K, N: Integer;
  Added: Boolean;
  Tbl: TBizTable;
  Pass: Integer;
  Row: TUniStringArray;
  Same: Boolean;
  Va, Vb: TBig;
  Sa, Sb: Integer;
  Order: TIntList;
  Num: UnicodeString;
begin
  try
    NeedColumns(A, 3);
    NeedColumns(B, 3);
    for I := 0 to High(A) do
      if not IsAsciiDigits(A[I][0]) then
        RaiseInvalid('不正な値です', RECONCILE_TOTALS_E_BAD_TOTAL_COLUMN);
    for I := 0 to High(B) do
      if not IsAsciiDigits(B[I][0]) then
        RaiseInvalid('不正な値です', RECONCILE_TOTALS_E_BAD_TOTAL_COLUMN);
    Idx := TStrIndex.Create;
    try
      Ents := nil;
      for Pass := 0 to 1 do
      begin
        if Pass = 0 then
          Tbl := A
        else
          Tbl := B;
        for I := 0 to High(Tbl) do
        begin
          Row := Tbl[I];
          Num := NumNorm(Row[0]);
          K := Idx.Add(Num + #0 + Row[1], Added);
          if Added then
          begin
            SetLength(Ents, K + 1);
            Ents[K].Num := Num;
            Ents[K].Kind := Row[1];
          end;
          if Pass = 0 then
          begin
            Ents[K].A := Row[2];
            Ents[K].HasA := True;
          end
          else
          begin
            Ents[K].B := Row[2];
            Ents[K].HasB := True;
          end;
        end;
      end;
      Order := IdentityList(Length(Ents));
      StableSort(Order, @Ents, CmpTotEntry);
      Result := nil;
      SetLength(Result, Length(Order));
      N := 0;
      for I := 0 to High(Order) do
      begin
        K := Order[I];
        SetLength(Result[N], 5);
        Result[N][0] := Ents[K].Num;
        Result[N][1] := Ents[K].Kind;
        if Ents[K].HasA and Ents[K].HasB then
        begin
          Same := Ents[K].A = Ents[K].B;
          if (not Same) and (Ents[K].Kind = 'sum') then
          begin
            try
              MigReadNumber(Ents[K].A, 0, Va, Sa);
              MigReadNumber(Ents[K].B, 0, Vb, Sb);
              Same := MigDecCmp(Va, Sa, Vb, Sb) = 0;
            except
              on E: Exception do
                if MigIsCatch(E) then
                  Same := False
                else
                  raise;
            end;
          end;
          Result[N][2] := Ents[K].A;
          Result[N][3] := Ents[K].B;
          if Same then
            Result[N][4] := 'OK'
          else
            Result[N][4] := 'NG';
        end
        else if Ents[K].HasA then
        begin
          Result[N][2] := Ents[K].A;
          Result[N][3] := '';
          Result[N][4] := '前のみ';
        end
        else
        begin
          Result[N][2] := '';
          Result[N][3] := Ents[K].B;
          Result[N][4] := '後のみ';
        end;
        Inc(N);
      end;
      SetLength(Result, N);
    finally
      Idx.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_COMPARE_TOTALS, [LkCount(Length(A)), LkCount(Length(B))]);
      raise;
    end;
  end;
end;

type
  TRowHex = record
    Row: Integer;
    Hex: UnicodeString;
  end;
  TRowHexes = array of TRowHex;

function CmpRowHexHexFirst(Ctx: Pointer; X, Y: Integer): Integer;
var
  P: ^TRowHexes;
begin
  P := Ctx;
  Result := CmpStr(P^[X].Hex, P^[Y].Hex);
  if Result = 0 then
    Result := P^[X].Row - P^[Y].Row;
end;

function CmpRowHexRowFirst(Ctx: Pointer; X, Y: Integer): Integer;
var
  P: ^TRowHexes;
begin
  P := Ctx;
  Result := P^[X].Row - P^[Y].Row;
  if Result = 0 then
    Result := CmpStr(P^[X].Hex, P^[Y].Hex);
end;

class function TTotals.UnmatchedRows(const Before, After: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TSpec;
  H, T, HasNum, HasCa, HasCb: Boolean;
  Num, Ca, Cb: TIntList;
  Da, Db: TRowHexes;
  Sa, Sb: TIntList;
  Ua, Ub: TRowHexes;
  I, J, N: Integer;
  Oa, Ob: TIntList;

  function Digs(const Table: TBizTable; const Cols: TIntList; HasC: Boolean): TRowHexes;
  var
    Rows: TIntList;
    W, K: Integer;
    D: TDigest;
  begin
    Rows := MigDataRows(Table, H);
    W := MigWidth(Table);
    Result := nil;
    SetLength(Result, Length(Rows));
    for K := 0 to High(Rows) do
    begin
      D := RowDigest(RowCells(Table[Rows[K]], Cols, HasC, W, T, Num, Rows[K] + 1));
      Result[K].Row := Rows[K] + 1;
      Result[K].Hex := HexOf(D, 16);
    end;
  end;

begin
  try
    O := ParseSpec(Options, ['header', 'trim', 'num', 'cols', 'cols_b'], []);
    H := MigOptInt(O, 'header', 0, 1, 0) = 1;
    T := MigOptInt(O, 'trim', 0, 1, 0) = 1;
    Num := MigOptCols(O, 'num', MIG_MAX_COLS, HasNum);
    Ca := MigOptCols(O, 'cols', MIG_MAX_COLS, HasCa);
    Cb := MigOptCols(O, 'cols_b', MIG_MAX_COLS, HasCb);
    if not HasCb then
    begin
      Cb := Ca;
      HasCb := HasCa;
    end;
    Da := Digs(Before, Ca, HasCa);
    Db := Digs(After, Cb, HasCb);
    Sa := IdentityList(Length(Da));
    StableSort(Sa, @Da, CmpRowHexHexFirst);
    Sb := IdentityList(Length(Db));
    StableSort(Sb, @Db, CmpRowHexHexFirst);
    I := 0;
    J := 0;
    Ua := nil;
    Ub := nil;
    while (I < Length(Sa)) and (J < Length(Sb)) do
    begin
      N := CmpStr(Da[Sa[I]].Hex, Db[Sb[J]].Hex);
      if N = 0 then
      begin
        Inc(I);
        Inc(J);
      end
      else if N < 0 then
      begin
        SetLength(Ua, Length(Ua) + 1);
        Ua[High(Ua)] := Da[Sa[I]];
        Inc(I);
      end
      else
      begin
        SetLength(Ub, Length(Ub) + 1);
        Ub[High(Ub)] := Db[Sb[J]];
        Inc(J);
      end;
    end;
    while I < Length(Sa) do
    begin
      SetLength(Ua, Length(Ua) + 1);
      Ua[High(Ua)] := Da[Sa[I]];
      Inc(I);
    end;
    while J < Length(Sb) do
    begin
      SetLength(Ub, Length(Ub) + 1);
      Ub[High(Ub)] := Db[Sb[J]];
      Inc(J);
    end;
    Oa := IdentityList(Length(Ua));
    StableSort(Oa, @Ua, CmpRowHexRowFirst);
    Ob := IdentityList(Length(Ub));
    StableSort(Ob, @Ub, CmpRowHexRowFirst);
    Result := nil;
    SetLength(Result, Length(Ua) + Length(Ub));
    for I := 0 to High(Oa) do
    begin
      SetLength(Result[I], 3);
      Result[I][0] := '前';
      Result[I][1] := IntStr(Ua[Oa[I]].Row);
      Result[I][2] := Ua[Oa[I]].Hex;
    end;
    for I := 0 to High(Ob) do
    begin
      SetLength(Result[Length(Ua) + I], 3);
      Result[Length(Ua) + I][0] := '後';
      Result[Length(Ua) + I][1] := IntStr(Ub[Ob[I]].Row);
      Result[Length(Ua) + I][2] := Ub[Ob[I]].Hex;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_UNMATCHED_ROWS, [LkCount(Length(Before)), LkCount(Length(After)), Options]);
      raise;
    end;
  end;
end;

class function TTotals.BlockHashes(const Table: TBizTable; Size: Int64; const Options: UnicodeString): TBizTable;
var
  H, T, HasCols: Boolean;
  Num, Cols, Rows: TIntList;
  W, S, K, E, N: Integer;
  Ds: TDigests;
begin
  try
    if Size < 1 then
      RaiseInvalid('不正な値です', RECONCILE_TOTALS_E_BAD_BLOCK_SIZE);
    if Size > Int64(MIG_MAX_LEN) * 10 then
      RaiseRange('範囲の外です', RECONCILE_TOTALS_E_BLOCK_SIZE_TOO_LARGE);
    RowOpts(Options, ['header', 'trim', 'num', 'cols'], H, T, Num, Cols, HasCols);
    Rows := MigDataRows(Table, H);
    W := MigWidth(Table);
    Result := nil;
    N := 0;
    S := 0;
    while S < Length(Rows) do
    begin
      if S + Size > Length(Rows) then
        E := Length(Rows)
      else
        E := S + Integer(Size);
      Ds := nil;
      SetLength(Ds, E - S);
      for K := S to E - 1 do
        Ds[K - S] := RowDigest(RowCells(Table[Rows[K]], Cols, HasCols, W, T, Num, Rows[K] + 1));
      SetLength(Result, N + 1);
      SetLength(Result[N], 3);
      Result[N][0] := IntStr(Rows[S] + 1);
      Result[N][1] := IntStr(Rows[E - 1] + 1);
      Result[N][2] := OrderedHash(Ds);
      Inc(N);
      S := E;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TOTAL_BLOCK_HASHES, [LkCount(Length(Table)), Size, Options]);
      raise;
    end;
  end;
end;

end.
