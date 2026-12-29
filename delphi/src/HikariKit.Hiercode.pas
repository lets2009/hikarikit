{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 階層コードモジュール（hiercode。Python 版 hikarikit.hiercode の Object Pascal 版）。
  コードの定義は spec（widths・sep・pad・chars）。 }
unit HikariKit.Hiercode;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, HikariKit.Tree;

type
  THierCode = class
  public
    class function Validate(const Code, Spec: UnicodeString): Boolean;
    class function Level(const Code, Spec: UnicodeString): Int64;
    class function Segments(const Code, Spec: UnicodeString): TUniStringArray;
    class function Join(const Segments: TUniStringArray; const Spec: UnicodeString): UnicodeString;
    class function Parent(const Code, Spec: UnicodeString): UnicodeString;
    class function Ancestors(const Code, Spec: UnicodeString): TUniStringArray;
    class function IsAncestor(const A, B, Spec: UnicodeString): Boolean;
    class function Sort(const Codes: TUniStringArray; const Spec: UnicodeString): TUniStringArray;
    class function ToTable(const Codes: TUniStringArray; const Spec: UnicodeString): TBizTable;
    class function FromTable(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
    class function NextSibling(const Codes: TUniStringArray; const Parent, Spec: UnicodeString; Fill: Int64): UnicodeString;
  end;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Hiercode.ErrorCodes;

const
  LEVEL_MAX = 8;
  WIDTH_MAX = 6;
  TOTAL_MAX = 24;
  ALNUM = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

type
  TCfg = record
    W: array of Integer;
    Sep: UnicodeString;
    Pad: Integer;
    Alnum: Boolean;
    K: Integer;
  end;

function Cfg(const Spec: UnicodeString): TCfg;
var
  Sp: TSpec;
  Ws: TUniStringArray;
  I, Mn, Mx, Sm: Integer;
  Ch: UnicodeString;
  Ok: Boolean;
begin
  Sp := ParseSpec(Spec, ['widths', 'sep', 'pad', 'chars'], ['widths']);
  Ws := SplitChar(SpecGet(Sp, 'widths'), ',');
  Ok := Length(Ws) <= LEVEL_MAX;
  for I := 0 to High(Ws) do
    if not ((Length(Ws[I]) = 1) and (Ws[I][1] >= '0') and (Ws[I][1] <= '9')) then
      Ok := False;
  if not Ok then
    RaiseInvalidAt('widths', 'widths の書き方が不正です', HIERCODE_E_BAD_WIDTHS);
  Result.W := nil;
  SetLength(Result.W, Length(Ws));
  Mn := 99;
  Mx := -1;
  Sm := 0;
  for I := 0 to High(Ws) do
  begin
    Result.W[I] := Ord(Ws[I][1]) - Ord('0');
    if Result.W[I] < Mn then
      Mn := Result.W[I];
    if Result.W[I] > Mx then
      Mx := Result.W[I];
    Inc(Sm, Result.W[I]);
  end;
  if (Mn < 1) or (Mx > WIDTH_MAX) or (Sm > TOTAL_MAX) then
    RaiseInvalidAt('widths', 'widths の範囲が不正です', HIERCODE_E_BAD_WIDTHS);
  if SpecHas(Sp, 'sep') then
    Result.Sep := SpecGet(Sp, 'sep')
  else
    Result.Sep := '';
  if (Result.Sep <> '') and (Result.Sep <> '-') and (Result.Sep <> '.') and (Result.Sep <> '/') and
    (Result.Sep <> '_') and (Result.Sep <> ':') then
    RaiseInvalidAt('sep', 'sep が不正です', HIERCODE_E_BAD_SEP);
  Result.Pad := Integer(SpecIntDef(Sp, 'pad', 0, 1, 0));
  if SpecHas(Sp, 'chars') then
    Ch := SpecGet(Sp, 'chars')
  else
    Ch := 'digit';
  if (Ch <> 'digit') and (Ch <> 'alnum') then
    RaiseInvalidAt('chars', 'chars は digit か alnum です', HIERCODE_E_BAD_CHARS);
  Result.Alnum := Ch = 'alnum';
  Result.K := Length(Result.W);
end;

function OkSeg(const S: UnicodeString; W: Integer; const C: TCfg): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Length(S) <> W then
    Exit;
  for I := 1 to Length(S) do
    if C.Alnum then
    begin
      if IndexOfChar(ALNUM, S[I]) = 0 then
        Exit;
    end
    else if (S[I] < '0') or (S[I] > '9') then
      Exit;
  Result := True;
end;

function Zeros(W: Integer): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to W do
    Result := Result + '0';
end;

function SplitSep(const S, Sep: UnicodeString): TUniStringArray;
var
  P, Start, N: Integer;
begin
  Result := nil;
  N := 0;
  Start := 1;
  P := 1;
  while P <= Length(S) do
  begin
    if Copy(S, P, Length(Sep)) = Sep then
    begin
      SetLength(Result, N + 1);
      Result[N] := Copy(S, Start, P - Start);
      Inc(N);
      P := P + Length(Sep);
      Start := P;
    end
    else
      Inc(P);
  end;
  SetLength(Result, N + 1);
  Result[N] := Copy(S, Start, Length(S) - Start + 1);
end;

{ コード → 段ごとの文字列。誤りは !INVALID }
function ParseCode(const Code: UnicodeString; const C: TCfg): TUniStringArray;
var
  Parts, Segs: TUniStringArray;
  N, Tot, I, L, Pos, Cnt: Integer;
  Cuts: array of Integer;
begin
  if Code = '' then
    RaiseInvalid('コードが空です', HIERCODE_E_CODE_EMPTY);
  if C.Sep <> '' then
    Parts := SplitSep(Code, C.Sep)
  else
  begin
    N := CodePointCount(Code);
    Tot := 0;
    SetLength(Cuts, C.K);
    for I := 0 to C.K - 1 do
    begin
      Inc(Tot, C.W[I]);
      Cuts[I] := Tot;
    end;
    L := 0;
    if C.Pad = 1 then
    begin
      if N <> Tot then
        RaiseInvalid('コードの長さが不正です', HIERCODE_E_BAD_CODE_LENGTH);
      L := C.K;
    end
    else
    begin
      for I := 0 to C.K - 1 do
        if Cuts[I] = N then
        begin
          L := I + 1;
          Break;
        end;
      if L = 0 then
        RaiseInvalid('コードの長さが不正です', HIERCODE_E_BAD_CODE_LENGTH);
    end;
    SetLength(Parts, L);
    Pos := 1;
    for I := 0 to L - 1 do
    begin
      Parts[I] := Copy(Code, Pos, C.W[I]);
      Inc(Pos, C.W[I]);
    end;
  end;
  if C.Pad = 1 then
  begin
    if Length(Parts) <> C.K then
      RaiseInvalid('段の数が不正です', HIERCODE_E_BAD_LEVEL_COUNT);
  end
  else if Length(Parts) > C.K then
    RaiseInvalid('段の数が不正です', HIERCODE_E_BAD_LEVEL_COUNT);
  for I := 0 to High(Parts) do
    if not OkSeg(Parts[I], C.W[I], C) then
      RaiseInvalid('段の書き方が不正です', HIERCODE_E_BAD_SEGMENT);
  Cnt := Length(Parts);
  if C.Pad = 1 then
    while (Cnt > 0) and (Parts[Cnt - 1] = Zeros(C.W[Cnt - 1])) do
      Dec(Cnt);
  if Cnt = 0 then
    RaiseInvalid('コードが全部 0 です', HIERCODE_E_ZERO_SEGMENT);
  for I := 0 to Cnt - 1 do
    if Parts[I] = Zeros(C.W[I]) then
      RaiseInvalid('段が 0 です', HIERCODE_E_ZERO_SEGMENT);
  Segs := nil;
  SetLength(Segs, Cnt);
  for I := 0 to Cnt - 1 do
    Segs[I] := Parts[I];
  Result := Segs;
end;

function FmtCode(const Segs: TUniStringArray; N: Integer; const C: TCfg): UnicodeString;
var
  I, Total: Integer;
begin
  Result := '';
  Total := N;
  if C.Pad = 1 then
    Total := C.K;
  for I := 0 to Total - 1 do
  begin
    if I > 0 then
      Result := Result + C.Sep;
    if I < N then
      Result := Result + Segs[I]
    else
      Result := Result + Zeros(C.W[I]);
  end;
end;

function SegVal(const S: UnicodeString; const C: TCfg): Int64;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to Length(S) do
    if C.Alnum then
      Result := Result * 36 + (IndexOfChar(ALNUM, S[I]) - 1)
    else
      Result := Result * 10 + (Ord(S[I]) - Ord('0'));
end;

function SegStr(V: Int64; W: Integer; const C: TCfg): UnicodeString;
var
  X: Int64;
begin
  if V < 1 then
    RaiseInvalid('段の番号は 1 以上です');
  if C.Alnum then
  begin
    Result := '';
    X := V;
    while X > 0 do
    begin
      Result := UnicodeString(ALNUM[Integer(X mod 36) + 1]) + Result;
      X := X div 36;
    end;
  end
  else
    Result := IntStr(V);
  if Length(Result) > W then
    RaiseRange('段の桁数に入りません', HIERCODE_E_SEGMENT_OVERFLOW);
  while Length(Result) < W do
    Result := '0' + Result;
end;

class function THierCode.Validate(const Code, Spec: UnicodeString): Boolean;
var
  C: TCfg;
begin
  try
    C := Cfg(Spec);
    try
      ParseCode(Code, C);
      Result := True;
    except
      on E: EBizError do
        if (E.BizKind = bkInvalid) and not E.HasWhere then
          Result := False
        else
          raise;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_VALIDATE, [Code, Spec]);
      raise;
    end;
  end;
end;

class function THierCode.Level(const Code, Spec: UnicodeString): Int64;
var
  C: TCfg;
begin
  try
    C := Cfg(Spec);
    Result := Length(ParseCode(Code, C));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_LEVEL, [Code, Spec]);
      raise;
    end;
  end;
end;

class function THierCode.Segments(const Code, Spec: UnicodeString): TUniStringArray;
var
  C: TCfg;
begin
  try
    C := Cfg(Spec);
    Result := ParseCode(Code, C);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_SEGMENTS, [Code, Spec]);
      raise;
    end;
  end;
end;

class function THierCode.Join(const Segments: TUniStringArray; const Spec: UnicodeString): UnicodeString;
var
  C: TCfg;
  I: Integer;
begin
  try
    C := Cfg(Spec);
    NeedList(Length(Segments));
    if (Length(Segments) = 0) or (Length(Segments) > C.K) then
      RaiseInvalid('段の数が不正です', HIERCODE_E_BAD_LEVEL_COUNT);
    for I := 0 to High(Segments) do
      if (not OkSeg(Segments[I], C.W[I], C)) or (Segments[I] = Zeros(C.W[I])) then
        RaiseInvalid('段の書き方が不正です', HIERCODE_E_BAD_SEGMENT);
    Result := FmtCode(Segments, Length(Segments), C);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_JOIN, [LkCount(Length(Segments)), Spec]);
      raise;
    end;
  end;
end;

class function THierCode.Parent(const Code, Spec: UnicodeString): UnicodeString;
var
  C: TCfg;
  Segs: TUniStringArray;
begin
  try
    C := Cfg(Spec);
    Segs := ParseCode(Code, C);
    if Length(Segs) = 1 then
      Result := NULL_STR
    else
      Result := FmtCode(Segs, Length(Segs) - 1, C);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_PARENT, [Code, Spec]);
      raise;
    end;
  end;
end;

class function THierCode.Ancestors(const Code, Spec: UnicodeString): TUniStringArray;
var
  C: TCfg;
  Segs: TUniStringArray;
  K, N: Integer;
begin
  try
    C := Cfg(Spec);
    Segs := ParseCode(Code, C);
    N := 0;
    Result := nil;
    SetLength(Result, Length(Segs));
    for K := Length(Segs) - 1 downto 1 do
    begin
      Result[N] := FmtCode(Segs, K, C);
      Inc(N);
    end;
    SetLength(Result, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_ANCESTORS, [Code, Spec]);
      raise;
    end;
  end;
end;

class function THierCode.IsAncestor(const A, B, Spec: UnicodeString): Boolean;
var
  C: TCfg;
  Sa, Sb: TUniStringArray;
  I: Integer;
begin
  try
    C := Cfg(Spec);
    Sa := ParseCode(A, C);
    Sb := ParseCode(B, C);
    Result := Length(Sa) < Length(Sb);
    if Result then
      for I := 0 to High(Sa) do
        if Sa[I] <> Sb[I] then
          Result := False;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_IS_ANCESTOR, [A, B, Spec]);
      raise;
    end;
  end;
end;

var
  GSortSegs: array of TUniStringArray;

function SegCmp(A, B: Integer): Integer;
var
  I, N: Integer;
begin
  N := Length(GSortSegs[A]);
  if Length(GSortSegs[B]) < N then
    N := Length(GSortSegs[B]);
  for I := 0 to N - 1 do
  begin
    Result := CompareCodePoints(GSortSegs[A][I], GSortSegs[B][I]);
    if Result <> 0 then
      Exit;
  end;
  if Length(GSortSegs[A]) < Length(GSortSegs[B]) then
    Result := -1
  else if Length(GSortSegs[A]) > Length(GSortSegs[B]) then
    Result := 1
  else
    Result := 0;
end;

class function THierCode.Sort(const Codes: TUniStringArray; const Spec: UnicodeString): TUniStringArray;
var
  C: TCfg;
  I, N: Integer;
  Ix, Tmp: TIntArray;

  procedure MSort(Lo, Hi: Integer);
  var
    Mid, A, B, K: Integer;
  begin
    if Hi - Lo < 1 then
      Exit;
    Mid := (Lo + Hi) div 2;
    MSort(Lo, Mid);
    MSort(Mid + 1, Hi);
    A := Lo;
    B := Mid + 1;
    K := Lo;
    while (A <= Mid) and (B <= Hi) do
    begin
      if SegCmp(Ix[B], Ix[A]) < 0 then
      begin
        Tmp[K] := Ix[B];
        Inc(B);
      end
      else
      begin
        Tmp[K] := Ix[A];
        Inc(A);
      end;
      Inc(K);
    end;
    while A <= Mid do
    begin
      Tmp[K] := Ix[A];
      Inc(A);
      Inc(K);
    end;
    while B <= Hi do
    begin
      Tmp[K] := Ix[B];
      Inc(B);
      Inc(K);
    end;
    for K := Lo to Hi do
      Ix[K] := Tmp[K];
  end;

begin
  try
    C := Cfg(Spec);
    NeedList(Length(Codes));
    N := Length(Codes);
    SetLength(GSortSegs, N);
    for I := 0 to N - 1 do
      GSortSegs[I] := ParseCode(Codes[I], C);
    SetLength(Ix, N);
    SetLength(Tmp, N);
    for I := 0 to N - 1 do
      Ix[I] := I;
    if N > 1 then
      MSort(0, N - 1);
    Result := nil;
    SetLength(Result, N);
    for I := 0 to N - 1 do
      Result[I] := Codes[Ix[I]];
    GSortSegs := nil;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_SORT, [LkCount(Length(Codes)), Spec]);
      raise;
    end;
  end;
end;

class function THierCode.ToTable(const Codes: TUniStringArray; const Spec: UnicodeString): TBizTable;
var
  C: TCfg;
  I: Integer;
  Segs: TUniStringArray;
begin
  try
    C := Cfg(Spec);
    NeedList(Length(Codes));
    Result := nil;
    SetLength(Result, Length(Codes));
    for I := 0 to High(Codes) do
    begin
      Segs := ParseCode(Codes[I], C);
      if Length(Segs) > 1 then
        Result[I] := Cells([Codes[I], FmtCode(Segs, Length(Segs) - 1, C)])
      else
        Result[I] := Cells([Codes[I], '']);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_TO_TABLE, [LkCount(Length(Codes)), Spec]);
      raise;
    end;
  end;
end;

class function THierCode.FromTable(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
var
  C: TCfg;
  T: TTreeData;
  Cap, Sp, K, No, L, I, U: Integer;
  StK, StNo: TIntArray;
  StSegs: array of TUniStringArray;
  Psegs, Segs: TUniStringArray;
  Buf: TRowBuf;
begin
  try
    C := Cfg(Spec);
    NeedRows(Length(Table));
    T := LoadTree(Table, False);
    Cap := T.N + 1;
    SetLength(StK, Cap);
    SetLength(StNo, Cap);
    SetLength(StSegs, Cap);
    Sp := 0;
    for I := High(T.Roots) downto 0 do
    begin
      StK[Sp] := T.Roots[I];
      StNo[Sp] := I + 1;
      StSegs[Sp] := nil;
      Inc(Sp);
    end;
    Buf.N := 0;
    Buf.A := nil;
    while Sp > 0 do
    begin
      Dec(Sp);
      K := StK[Sp];
      No := StNo[Sp];
      Psegs := StSegs[Sp];
      L := Length(Psegs) + 1;
      if L > C.K then
        RaiseRange('段の数が多すぎます', HIERCODE_E_TOO_MANY_LEVELS);
      Segs := nil;
      SetLength(Segs, L);
      for I := 0 to L - 2 do
        Segs[I] := Psegs[I];
      Segs[L - 1] := SegStr(No, C.W[L - 1], C);
      RowAdd(Buf, Cells([T.G.Keys[K], FmtCode(Segs, L, C)]));
      for I := High(T.Kids[K]) downto 0 do
      begin
        U := T.Kids[K][I];
        StK[Sp] := U;
        StNo[Sp] := I + 1;
        StSegs[Sp] := Segs;
        Inc(Sp);
      end;
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_FROM_TABLE, [LkCount(Length(Table)), Spec]);
      raise;
    end;
  end;
end;

class function THierCode.NextSibling(const Codes: TUniStringArray; const Parent, Spec: UnicodeString; Fill: Int64): UnicodeString;
var
  C: TCfg;
  Cs: array of TUniStringArray;
  Psegs, Segs: TUniStringArray;
  L, I, J, N: Integer;
  Used: TI64Array;
  V: Int64;
  Same: Boolean;
  Mx: Int64;
  Found: Boolean;
begin
  try
    C := Cfg(Spec);
    if (Fill < 0) or (Fill > 1) then
      RaiseInvalid('fill は 0 か 1 です', COM_E_BAD_ENUM);
    NeedList(Length(Codes));
    SetLength(Cs, Length(Codes));
    for I := 0 to High(Codes) do
      Cs[I] := ParseCode(Codes[I], C);
    Psegs := nil;
    if Parent <> '' then
      Psegs := ParseCode(Parent, C);
    L := Length(Psegs) + 1;
    if L > C.K then
      RaiseRange('段の数が多すぎます', HIERCODE_E_TOO_MANY_LEVELS);
    Used := nil;
    N := 0;
    SetLength(Used, Length(Cs));
    for I := 0 to High(Cs) do
    begin
      if Length(Cs[I]) <> L then
        Continue;
      Same := True;
      for J := 0 to L - 2 do
        if Cs[I][J] <> Psegs[J] then
          Same := False;
      if Same then
      begin
        Used[N] := SegVal(Cs[I][L - 1], C);
        Inc(N);
      end;
    end;
    SetLength(Used, N);
    SortI64(Used);
    if Fill = 0 then
    begin
      Mx := 0;
      if N > 0 then
        Mx := Used[N - 1];
      V := Mx + 1;
    end
    else
    begin
      V := 1;
      repeat
        Found := False;
        for I := 0 to N - 1 do
          if Used[I] = V then
          begin
            Found := True;
            Break;
          end;
        if Found then
          Inc(V);
      until not Found;
    end;
    Segs := nil;
    SetLength(Segs, L);
    for I := 0 to L - 2 do
      Segs[I] := Psegs[I];
    Segs[L - 1] := SegStr(V, C.W[L - 1], C);
    Result := FmtCode(Segs, L, C);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CODE_NEXT_SIBLING, [LkCount(Length(Codes)), Parent, Spec, Fill]);
      raise;
    end;
  end;
end;

end.
