{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 名寄せモジュール（Java 版 com.mileagetechno.hikarikit.nayose の Object Pascal 版）。
  名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
  表（幅・互換・旧字体・法人格・カナ）は HikariKit.Nayose.Tables に埋め込んである（tools/embed_nayose_delphi.py で生成）。
  文字は Unicode の符号位置（コードポイント）で扱うので、𠮷 のような UTF-16 のサロゲートペアも 1 文字。
  表は初めて使うときに読み込む（スレッドから同時に初めて呼ぶ場合は、先に 1 度呼んでおく）。 }
unit HikariKit.Nayose;

interface

uses
  SysUtils, HikariKit.Common;

type
  { flags・corp_mode が範囲外のとき。Kind は ukInvalid }
  EHikariKitNayoseError = class(EHikariKitError);

  { CompanyParts の結果：法人格の種類（番号）・位置・本体 }
  TCompanyParts = record
    CorpType: Integer;   // 法人格の種類の番号（nayose_table_corp.tsv の id）。0 は法人格なし
    Position: Integer;   // 0 なし、1 前、2 後
    Body: UnicodeString; // 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）
  end;

const
  NAYOSE_WIDTH = 1;       // 英数字・記号は半角、カナは全角にそろえる
  NAYOSE_COMPAT = 2;      // 囲み文字・単位記号・互換漢字などを分解する
  NAYOSE_KANJI = 4;       // 旧字体・異体字を標準の字にする
  NAYOSE_SPACE = 8;       // 空白を取り除く
  NAYOSE_CASE = 16;       // 英字を大文字にそろえる
  NAYOSE_HYPHEN = 32;     // ハイフン・長音・ダッシュの類を 1 種類にそろえる
  NAYOSE_SYMBOL = 64;     // 中黒・読点・括弧などの区切り記号を取り除く
  NAYOSE_KANA_LOOSE = 128; // カナのゆれを吸収する
  NAYOSE_STANDARD = 63;   // WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN
  NAYOSE_LOOSE = 255;     // 全部

  NAYOSE_CORP_KEEP = 0;   // corp_mode：法人格はそのまま
  NAYOSE_CORP_REMOVE = 1; // corp_mode：法人格を取り除く
  NAYOSE_CORP_UNIFY = 2;  // corp_mode：法人格を正式名に統一する

  NAYOSE_POSITION_NONE = 0;
  NAYOSE_POSITION_FRONT = 1;
  NAYOSE_POSITION_BACK = 2;

type
  TNayose = class
  public
    { 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。
      Flags が 0〜255 でなければ EHikariKitNayoseError }
    class function NormalizeText(const S: UnicodeString; Flags: Integer): UnicodeString;
    { 旧字体・異体字を標準の字に置き換えるだけ }
    class function StandardKanji(const S: UnicodeString): UnicodeString;
    { 法人格の種類・位置・本体を返す }
    class function CompanyParts(const S: UnicodeString): TCompanyParts;
    { 会社・法人名のそろえ。CorpMode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける。
      CorpMode: 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名） }
    class function NormalizeCompany(const S: UnicodeString; Flags, CorpMode: Integer): UnicodeString;
    { 個人の氏名のそろえ。前後の空白を取り除いてから NormalizeText }
    class function NormalizePerson(const S: UnicodeString; Flags: Integer): UnicodeString;
    { 読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて NormalizeText }
    class function NormalizeKana(const S: UnicodeString; Flags: Integer): UnicodeString;
    { 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて NormalizeText し、漢数字・丁目番地号・ヶ・ノ をそろえる }
    class function NormalizeAddress(const S: UnicodeString; Flags: Integer): UnicodeString;
  end;

implementation

uses
  HikariKit.Nayose.Tables, HikariKit.Nayose.ErrorCodes, HikariKit.ComErrorCodes;

type
  TPair = record
    Key: Integer;
    Val: Integer;
  end;
  TPairArray = array of TPair;

  TMulti = record
    Key: Integer;
    Start: Integer;
    Len: Integer;
  end;
  TMultiArray = array of TMulti;

  TComposeEntry = record
    Base: Integer;
    Mark: Integer;
    Res: Integer;
  end;
  TComposeArray = array of TComposeEntry;

  TCorpVariant = record
    Text: TUniCodePoints;
    Id: Integer;
    Pos: Integer;  // Ord('A') どちらにも、Ord('F') 前だけ、Ord('B') 後ろだけ
  end;
  TCorpVariantArray = array of TCorpVariant;

  TCorpFormal = record
    Id: Integer;
    Formal: TUniCodePoints;
  end;
  TCorpFormalArray = array of TCorpFormal;

  { 符号位置を溜める入れ物 }
  TCpBuf = record
    A: TUniCodePoints;
    N: Integer;
  end;

const
  CP_NO = $306E;
  CP_KATA_NO = $30CE;
  CP_KANO = $4E4B;
  CP_BAN = $756A;
  CP_CHI = $5730;
  CP_CHO = $4E01;
  CP_ME = $76EE;
  CP_GO = $53F7;
  CP_SHITSU = $5BA4;
  CP_SMALL_KE = $30F6;
  CP_SMALL_KE2 = $3096;
  CP_KE = $30B1;
  CP_GA = $304C;
  CP_JU = $5341;
  CP_HYAKU = $767E;
  CP_SEN = $5343;
  CP_ZERO = $3007;

  // 区切り記号（SYMBOL で取り除く）
  SYMBOL_CPS: array[0..36] of Integer = (
    $30FB, $FF65, $00B7, $3001, $FF64, $3002, $FF61, $002C, $FF0C, $002E, $FF0E, $0028, $0029, $FF08, $FF09, $005B, $005D, $FF3B, $FF3D, $007B, $007D, $FF5B, $FF5D, $300C, $300D, $FF62, $FF63, $300E, $300F, $3010, $3011, $3014, $3015, $3008, $3009, $300A, $300B);
  // ハイフン・ダッシュの類（HYPHEN で - か ー にそろえる）
  HYPHEN_CPS: array[0..14] of Integer = (
    $2D, $2010, $2011, $2012, $2013, $2014, $2015, $2212, $FF0D, $30FC, $FF70, $2500, $2501, $FE58, $FE63);
  // 空白（SPACE で取り除く）。ほかに U+2000〜U+200A
  SPACE_CPS: array[0..12] of Integer = (
    $09, $0A, $0B, $0C, $0D, $20, $A0, $1680, $2028, $2029, $202F, $205F, $3000);
  // 漢数字（0〜9 の順の 〇一二三四五六七八九）
  KDIGITS: array[0..9] of Integer = ($3007, $4E00, $4E8C, $4E09, $56DB, $4E94, $516D, $4E03, $516B, $4E5D);

var
  GReady: Boolean = False;
  GWide, GNarrow, GKanji, GFirst, GSmall, GVoice: TPairArray;
  GCompatKeys: TMultiArray;
  GCompatPool: TUniCodePoints;
  GCompose: TComposeArray;
  GCorpVariants: TCorpVariantArray;
  GCorpFormals: TCorpFormalArray;

procedure NayoseError(const Msg, Code: UnicodeString);
begin
  raise EHikariKitNayoseError.CreateCoded(ukInvalid, Code, Msg);
end;

{ ---- 入れ物 ---- }

procedure BufAdd(var B: TCpBuf; C: Integer);
begin
  if B.N >= Length(B.A) then
  begin
    if Length(B.A) = 0 then
      SetLength(B.A, 16)
    else
      SetLength(B.A, Length(B.A) * 2);
  end;
  B.A[B.N] := C;
  Inc(B.N);
end;

procedure BufAddAll(var B: TCpBuf; const Cs: TUniCodePoints);
var
  I: Integer;
begin
  for I := 0 to High(Cs) do
    BufAdd(B, Cs[I]);
end;

function BufToArray(const B: TCpBuf): TUniCodePoints;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, B.N);
  for I := 0 to B.N - 1 do
    Result[I] := B.A[I];
end;

function CpsToStr(const Cs: TUniCodePoints): UnicodeString;
begin
  Result := FromCodePoints(Cs, 0, Length(Cs));
end;

function SubCps(const Cs: TUniCodePoints; AFrom, ATo: Integer): TUniCodePoints;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, ATo - AFrom);
  for I := AFrom to ATo - 1 do
    Result[I - AFrom] := Cs[I];
end;

{ ---- 表の読み込み ---- }

function HexVal(const S: UnicodeString): Integer;
var
  I, D: Integer;
  C: WideChar;
begin
  Result := 0;
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if (C >= '0') and (C <= '9') then
      D := Ord(C) - Ord('0')
    else if (C >= 'A') and (C <= 'F') then
      D := Ord(C) - Ord('A') + 10
    else
      D := Ord(C) - Ord('a') + 10;
    Result := Result * 16 + D;
  end;
end;

function HexList(const S: UnicodeString): TUniCodePoints;
var
  Parts: TUniStringArray;
  I: Integer;
begin
  Result := nil;
  if S = '' then
    Exit;
  Parts := SplitChar(S, ' ');
  SetLength(Result, Length(Parts));
  for I := 0 to High(Parts) do
    Result[I] := HexVal(Parts[I]);
end;

procedure PairAdd(var A: TPairArray; Key, Val: Integer);
begin
  SetLength(A, Length(A) + 1);
  A[High(A)].Key := Key;
  A[High(A)].Val := Val;
end;

{ 前後に 1 文字ずつ付ける（-1 なら付けない） }
function Wrap(Before: Integer; const Mid: TUniCodePoints; After: Integer): TUniCodePoints;
var
  B: TCpBuf;
begin
  B.A := nil;
  B.N := 0;
  if Before >= 0 then
    BufAdd(B, Before);
  BufAddAll(B, Mid);
  if After >= 0 then
    BufAdd(B, After);
  Result := BufToArray(B);
end;

function NormalizeCps(const Cps: TUniCodePoints; Flags: Integer): TUniCodePoints; forward;

procedure CorpAdd(const Text: TUniCodePoints; Id, Pos: Integer);
begin
  SetLength(GCorpVariants, Length(GCorpVariants) + 1);
  // 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）
  GCorpVariants[High(GCorpVariants)].Text := NormalizeCps(Text, NAYOSE_COMPAT or NAYOSE_WIDTH or NAYOSE_KANJI);
  GCorpVariants[High(GCorpVariants)].Id := Id;
  GCorpVariants[High(GCorpVariants)].Pos := Pos;
end;

procedure EnsureReady;
var
  I, J, Cp, K: Integer;
  F, Shorts: TUniStringArray;
  To_, Formal, Z, Sh: TUniCodePoints;
  Cl: UnicodeString;
begin
  if GReady then
    Exit;
  for I := 0 to High(NayoseCompat) do
  begin
    F := SplitChar(NayoseCompat[I], ';');
    Cp := HexVal(F[0]);
    To_ := HexList(F[2]);
    Cl := F[1];
    if Cl = 'wide' then
      PairAdd(GWide, Cp, To_[0])
    else if Cl = 'narrow' then
      PairAdd(GNarrow, Cp, To_[0])
    else if Cl = 'compose' then
    begin
      SetLength(GCompose, Length(GCompose) + 1);
      GCompose[High(GCompose)].Base := To_[0];
      GCompose[High(GCompose)].Mark := To_[1];
      GCompose[High(GCompose)].Res := Cp;
    end
    else
    begin
      SetLength(GCompatKeys, Length(GCompatKeys) + 1);
      GCompatKeys[High(GCompatKeys)].Key := Cp;
      GCompatKeys[High(GCompatKeys)].Start := Length(GCompatPool);
      GCompatKeys[High(GCompatKeys)].Len := Length(To_);
      K := Length(GCompatPool);
      SetLength(GCompatPool, K + Length(To_));
      for J := 0 to High(To_) do
        GCompatPool[K + J] := To_[J];
    end;
  end;
  for I := 0 to High(NayoseKanji) do
  begin
    F := SplitChar(NayoseKanji[I], ';');
    PairAdd(GKanji, HexVal(F[0]), HexVal(F[1]));
  end;
  for I := 0 to High(NayoseKana) do
  begin
    F := SplitChar(NayoseKana[I], ';');
    if F[0] = 'first' then
      PairAdd(GFirst, HexVal(F[1]), HexVal(F[2]))
    else if F[0] = 'small' then
      PairAdd(GSmall, HexVal(F[1]), HexVal(F[2]))
    else
      PairAdd(GVoice, HexVal(F[1]), HexVal(F[2]));
  end;
  // 表を読み終えてから法人格（NormalizeCps が上の表を使う）
  GReady := True;
  for I := 0 to High(NayoseCorp) do
  begin
    F := SplitChar(NayoseCorp[I], ';');
    Cp := Integer(StrToInt(string(F[0])));
    Formal := HexList(F[1]);
    SetLength(GCorpFormals, Length(GCorpFormals) + 1);
    GCorpFormals[High(GCorpFormals)].Id := Cp;
    GCorpFormals[High(GCorpFormals)].Formal := Formal;
    CorpAdd(Formal, Cp, Ord('A'));
    if F[2] <> '' then
    begin
      Shorts := SplitChar(F[2], '|');
      for J := 0 to High(Shorts) do
      begin
        Sh := HexList(Shorts[J]);
        CorpAdd(Wrap(Ord('('), Sh, Ord(')')), Cp, Ord('A'));
      end;
    end;
    if F[3] <> '' then
    begin
      Z := HexList(F[3]);
      CorpAdd(Wrap(-1, Z, Ord(')')), Cp, Ord('F'));
      CorpAdd(Wrap(Ord('('), Z, -1), Cp, Ord('B'));
    end;
  end;
end;

{ ---- 検索 ---- }

function FindPair(const A: TPairArray; Key: Integer; out Val: Integer): Boolean;
var
  Lo, Hi, Mid: Integer;
begin
  Result := False;
  Val := 0;
  Lo := 0;
  Hi := High(A);
  while Lo <= Hi do
  begin
    Mid := (Lo + Hi) div 2;
    if A[Mid].Key = Key then
    begin
      Val := A[Mid].Val;
      Result := True;
      Exit;
    end;
    if A[Mid].Key < Key then
      Lo := Mid + 1
    else
      Hi := Mid - 1;
  end;
end;

function FindMulti(Key: Integer; out Idx: Integer): Boolean;
var
  Lo, Hi, Mid: Integer;
begin
  Result := False;
  Idx := -1;
  Lo := 0;
  Hi := High(GCompatKeys);
  while Lo <= Hi do
  begin
    Mid := (Lo + Hi) div 2;
    if GCompatKeys[Mid].Key = Key then
    begin
      Idx := Mid;
      Result := True;
      Exit;
    end;
    if GCompatKeys[Mid].Key < Key then
      Lo := Mid + 1
    else
      Hi := Mid - 1;
  end;
end;

function InList(const L: array of Integer; C: Integer): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to High(L) do
    if L[I] = C then
      Exit;
  Result := False;
end;

function IsSpace(C: Integer): Boolean;
begin
  Result := InList(SPACE_CPS, C) or ((C >= $2000) and (C <= $200A));
end;

function IsHyphen(C: Integer): Boolean;
begin
  Result := InList(HYPHEN_CPS, C);
end;

function IsSymbol(C: Integer): Boolean;
begin
  Result := InList(SYMBOL_CPS, C);
end;

procedure CheckFlags(Flags: Integer);
begin
  if (Flags < 0) or (Flags > 255) then
    NayoseError('flags は 0〜255', NAYOSE_E_BAD_FLAGS);
end;

function IsKana(C: Integer): Boolean;
begin
  Result := ((C >= $3041) and (C <= $3096)) or ((C >= $309D) and (C <= $309F))
    or ((C >= $30A1) and (C <= $30FA)) or ((C >= $30FC) and (C <= $30FF))
    or ((C >= $31F0) and (C <= $31FF)) or ((C >= $FF66) and (C <= $FF9F));
end;

function IsKanji(C: Integer): Boolean;
begin
  Result := ((C >= $3400) and (C <= $4DBF)) or ((C >= $4E00) and (C <= $9FFF))
    or ((C >= $F900) and (C <= $FAFF)) or ((C >= $20000) and (C <= $2FA1F)) or (C = $3005);
end;

{ ---- normalize_text の各段 ---- }

function DoCompat(const Inp: TUniCodePoints): TUniCodePoints;
var
  B: TCpBuf;
  I, J, Idx: Integer;
begin
  B.A := nil;
  B.N := 0;
  for I := 0 to High(Inp) do
    if FindMulti(Inp[I], Idx) then
    begin
      for J := 0 to GCompatKeys[Idx].Len - 1 do
        BufAdd(B, GCompatPool[GCompatKeys[Idx].Start + J]);
    end
    else
      BufAdd(B, Inp[I]);
  Result := BufToArray(B);
end;

function ComposeOf(Base, Mark: Integer; out Res: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  Res := 0;
  for I := 0 to High(GCompose) do
    if (GCompose[I].Base = Base) and (GCompose[I].Mark = Mark) then
    begin
      Res := GCompose[I].Res;
      Result := True;
      Exit;
    end;
end;

function DoWidth(const Inp: TUniCodePoints): TUniCodePoints;
var
  B: TCpBuf;
  I, C, W, M, Mark, Comp: Integer;
begin
  B.A := nil;
  B.N := 0;
  for I := 0 to High(Inp) do
  begin
    C := Inp[I];
    if FindPair(GWide, C, W) then
    begin
      BufAdd(B, W);
      Continue;
    end;
    if not FindPair(GNarrow, C, M) then
    begin
      BufAdd(B, C);
      Continue;
    end;
    if (C = $FF9E) or (C = $FF9F) then
    begin
      if C = $FF9E then
        Mark := $3099
      else
        Mark := $309A;
      if (B.N > 0) and ComposeOf(B.A[B.N - 1], Mark, Comp) then
      begin
        B.A[B.N - 1] := Comp;
        Continue;
      end;
    end;
    BufAdd(B, M);
  end;
  Result := BufToArray(B);
end;

function DoKanji(const Inp: TUniCodePoints): TUniCodePoints;
var
  I, V: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Inp));
  for I := 0 to High(Inp) do
    if FindPair(GKanji, Inp[I], V) then
      Result[I] := V
    else
      Result[I] := Inp[I];
end;

function DoHyphen(const Inp: TUniCodePoints): TUniCodePoints;
var
  B: TCpBuf;
  I: Integer;
begin
  B.A := nil;
  B.N := 0;
  for I := 0 to High(Inp) do
    if IsHyphen(Inp[I]) then
    begin
      if (B.N > 0) and IsKana(B.A[B.N - 1]) then
        BufAdd(B, $30FC)
      else
        BufAdd(B, $2D);
    end
    else
      BufAdd(B, Inp[I]);
  Result := BufToArray(B);
end;

function LooseOne(C: Integer): Integer;
var
  Hira: Boolean;
  V: Integer;
begin
  Hira := ((C >= $3041) and (C <= $3096)) or (C = $309D) or (C = $309E);
  if Hira then
    C := C + $60;
  if FindPair(GFirst, C, V) then
    C := V;
  if FindPair(GSmall, C, V) then
    C := V;
  if FindPair(GVoice, C, V) then
    C := V;
  if Hira then
    C := C - $60;
  Result := C;
end;

function DoLoose(const Inp: TUniCodePoints): TUniCodePoints;
var
  B: TCpBuf;
  I, C: Integer;
begin
  B.A := nil;
  B.N := 0;
  for I := 0 to High(Inp) do
  begin
    C := Inp[I];
    if (C = $30FC) or ((C >= $3099) and (C <= $309C)) then
      Continue;
    BufAdd(B, LooseOne(C));
  end;
  Result := BufToArray(B);
end;

function DoUpper(const Inp: TUniCodePoints): TUniCodePoints;
var
  I, C: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Inp));
  for I := 0 to High(Inp) do
  begin
    C := Inp[I];
    if ((C >= $61) and (C <= $7A)) or ((C >= $FF41) and (C <= $FF5A)) then
      C := C - $20;
    Result[I] := C;
  end;
end;

function DoRemoveSymbols(const Inp: TUniCodePoints): TUniCodePoints;
var
  B: TCpBuf;
  I: Integer;
begin
  B.A := nil;
  B.N := 0;
  for I := 0 to High(Inp) do
    if not IsSymbol(Inp[I]) then
      BufAdd(B, Inp[I]);
  Result := BufToArray(B);
end;

function DoRemoveSpaces(const Inp: TUniCodePoints): TUniCodePoints;
var
  B: TCpBuf;
  I: Integer;
begin
  B.A := nil;
  B.N := 0;
  for I := 0 to High(Inp) do
    if not IsSpace(Inp[I]) then
      BufAdd(B, Inp[I]);
  Result := BufToArray(B);
end;

function NormalizeCps(const Cps: TUniCodePoints; Flags: Integer): TUniCodePoints;
begin
  EnsureReady;
  Result := Cps;
  if (Flags and NAYOSE_COMPAT) <> 0 then
    Result := DoCompat(Result);
  if (Flags and NAYOSE_WIDTH) <> 0 then
    Result := DoWidth(Result);
  if (Flags and NAYOSE_KANJI) <> 0 then
    Result := DoKanji(Result);
  if (Flags and NAYOSE_HYPHEN) <> 0 then
    Result := DoHyphen(Result);
  if (Flags and NAYOSE_KANA_LOOSE) <> 0 then
    Result := DoLoose(Result);
  if (Flags and NAYOSE_SYMBOL) <> 0 then
    Result := DoRemoveSymbols(Result);
  if (Flags and NAYOSE_SPACE) <> 0 then
    Result := DoRemoveSpaces(Result);
  if (Flags and NAYOSE_CASE) <> 0 then
    Result := DoUpper(Result);
end;

function TrimCps(const Inp: TUniCodePoints): TUniCodePoints;
var
  A, B: Integer;
begin
  A := 0;
  B := Length(Inp);
  while (A < B) and IsSpace(Inp[A]) do
    Inc(A);
  while (B > A) and IsSpace(Inp[B - 1]) do
    Dec(B);
  Result := SubCps(Inp, A, B);
end;

class function TNayose.NormalizeText(const S: UnicodeString; Flags: Integer): UnicodeString;
begin
  try
    CheckFlags(Flags);
    Result := CpsToStr(NormalizeCps(ToCodePoints(S), Flags));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_NAYOSE_NORMALIZE_TEXT, [S, Flags]);
      raise;
    end;
  end;
end;

class function TNayose.StandardKanji(const S: UnicodeString): UnicodeString;
begin
  EnsureReady;
  Result := CpsToStr(DoKanji(ToCodePoints(S)));
end;

{ ---- 会社・法人 ---- }

function StartsWithCps(const S, P: TUniCodePoints): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Length(P) > Length(S) then
    Exit;
  for I := 0 to High(P) do
    if S[I] <> P[I] then
      Exit;
  Result := True;
end;

function EndsWithCps(const S, P: TUniCodePoints): Boolean;
var
  I, Off: Integer;
begin
  Result := False;
  if Length(P) > Length(S) then
    Exit;
  Off := Length(S) - Length(P);
  for I := 0 to High(P) do
    if S[Off + I] <> P[I] then
      Exit;
  Result := True;
end;

class function TNayose.CompanyParts(const S: UnicodeString): TCompanyParts;
var
  D: TUniCodePoints;
  BestLen, BestId, I, Len, Id, Pos: Integer;
begin
  D := TrimCps(NormalizeCps(ToCodePoints(S), NAYOSE_COMPAT or NAYOSE_WIDTH or NAYOSE_KANJI));
  BestLen := -1;
  BestId := 0;
  for I := 0 to High(GCorpVariants) do
  begin
    Pos := GCorpVariants[I].Pos;
    if ((Pos = Ord('A')) or (Pos = Ord('F'))) and StartsWithCps(D, GCorpVariants[I].Text) then
    begin
      Id := GCorpVariants[I].Id;
      Len := Length(GCorpVariants[I].Text);
      if (Len > BestLen) or ((Len = BestLen) and (Id < BestId)) then
      begin
        BestLen := Len;
        BestId := Id;
      end;
    end;
  end;
  if BestLen >= 0 then
  begin
    Result.CorpType := BestId;
    Result.Position := NAYOSE_POSITION_FRONT;
    Result.Body := CpsToStr(TrimCps(SubCps(D, BestLen, Length(D))));
    Exit;
  end;
  for I := 0 to High(GCorpVariants) do
  begin
    Pos := GCorpVariants[I].Pos;
    if ((Pos = Ord('A')) or (Pos = Ord('B'))) and EndsWithCps(D, GCorpVariants[I].Text) then
    begin
      Id := GCorpVariants[I].Id;
      Len := Length(GCorpVariants[I].Text);
      if (Len > BestLen) or ((Len = BestLen) and (Id < BestId)) then
      begin
        BestLen := Len;
        BestId := Id;
      end;
    end;
  end;
  if BestLen >= 0 then
  begin
    Result.CorpType := BestId;
    Result.Position := NAYOSE_POSITION_BACK;
    Result.Body := CpsToStr(TrimCps(SubCps(D, 0, Length(D) - BestLen)));
    Exit;
  end;
  Result.CorpType := 0;
  Result.Position := NAYOSE_POSITION_NONE;
  Result.Body := CpsToStr(D);
end;

class function TNayose.NormalizeCompany(const S: UnicodeString; Flags, CorpMode: Integer): UnicodeString;
var
  P: TCompanyParts;
  Body, Formal: UnicodeString;
  I: Integer;
begin
  try
    CheckFlags(Flags);
    if (CorpMode < 0) or (CorpMode > 2) then
      NayoseError('corp_mode は 0〜2', COM_E_BAD_ENUM);
    if CorpMode = NAYOSE_CORP_KEEP then
    begin
      Result := NormalizeText(S, Flags);
      Exit;
    end;
    P := CompanyParts(S);
    Body := P.Body;
    if (CorpMode = NAYOSE_CORP_UNIFY) and (P.CorpType <> 0) then
    begin
      Formal := '';
      for I := 0 to High(GCorpFormals) do
        if GCorpFormals[I].Id = P.CorpType then
          Formal := CpsToStr(GCorpFormals[I].Formal);
      if P.Position = NAYOSE_POSITION_FRONT then
        Body := Formal + Body
      else
        Body := Body + Formal;
    end;
    Result := NormalizeText(Body, Flags);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_NAYOSE_NORMALIZE_COMPANY, [S, Flags, CorpMode]);
      raise;
    end;
  end;
end;

{ ---- 個人・カナ・住所 ---- }

class function TNayose.NormalizePerson(const S: UnicodeString; Flags: Integer): UnicodeString;
begin
  try
    CheckFlags(Flags);
    Result := CpsToStr(NormalizeCps(TrimCps(ToCodePoints(S)), Flags));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_NAYOSE_NORMALIZE_PERSON, [S, Flags]);
      raise;
    end;
  end;
end;

class function TNayose.NormalizeKana(const S: UnicodeString; Flags: Integer): UnicodeString;
var
  Cps: TUniCodePoints;
  I, C: Integer;
begin
  try
    CheckFlags(Flags);
    Cps := ToCodePoints(S);
    for I := 0 to High(Cps) do
    begin
      C := Cps[I];
      if ((C >= $3041) and (C <= $3096)) or (C = $309D) or (C = $309E) then
        Cps[I] := C + $60;
    end;
    Result := CpsToStr(NormalizeCps(Cps, Flags or NAYOSE_WIDTH));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_NAYOSE_NORMALIZE_KANA, [S, Flags]);
      raise;
    end;
  end;
end;

function IsKNum(C: Integer): Boolean;
begin
  Result := (C = CP_JU) or (C = CP_HYAKU) or (C = CP_SEN) or InList(KDIGITS, C);
end;

function IsDigitCp(C: Integer): Boolean;
begin
  Result := (C >= Ord('0')) and (C <= Ord('9'));
end;

{ T の位置 I から文字列 Lit が続くか }
function HasLit(const T: TUniCodePoints; I: Integer; const Lit: UnicodeString): Boolean;
var
  K: Integer;
begin
  Result := False;
  if I + Length(Lit) > Length(T) then
    Exit;
  for K := 1 to Length(Lit) do
    if T[I + K - 1] <> Ord(Lit[K]) then
      Exit;
  Result := True;
end;

function KDigit(C: Integer): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to 9 do
    if KDIGITS[I] = C then
    begin
      Result := I;
      Exit;
    end;
end;

function KUnit(C: Integer): Integer;
begin
  if C = CP_JU then
    Result := 10
  else if C = CP_HYAKU then
    Result := 100
  else if C = CP_SEN then
    Result := 1000
  else
    Result := 0;
end;

{ 漢数字の並び [From, To) → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ False }
function KanjiNumber(const T: TUniCodePoints; From, To_: Integer; out Res: UnicodeString): Boolean;
var
  Pos: Boolean;
  I, C, U, Total, Cur, Last: Integer;
begin
  Result := False;
  Res := '';
  Pos := False;
  for I := From to To_ - 1 do
    if KUnit(T[I]) <> 0 then
      Pos := True;
  if not Pos then
  begin
    for I := From to To_ - 1 do
      Res := Res + IntStr(KDigit(T[I]));
    Result := True;
    Exit;
  end;
  Total := 0;
  Cur := -1;
  Last := 10000;
  for I := From to To_ - 1 do
  begin
    C := T[I];
    U := KUnit(C);
    if U = 0 then
    begin
      if Cur <> -1 then
        Exit;
      Cur := KDigit(C);
    end
    else
    begin
      if U >= Last then
        Exit;
      if Cur = -1 then
        Total := Total + U
      else
        Total := Total + Cur * U;
      Cur := -1;
      Last := U;
    end;
  end;
  if Cur <> -1 then
    Total := Total + Cur;
  Res := IntStr(Total);
  Result := True;
end;

function AfterHyphen(const B: TCpBuf): Boolean;
var
  K: Integer;
begin
  K := B.N;
  while (K > 0) and IsDigitCp(B.A[K - 1]) do
    Dec(K);
  Result := (K > 0) and (B.A[K - 1] = Ord('-'));
end;

function IsNoChar(C: Integer): Boolean;
begin
  Result := (C = CP_NO) or (C = CP_KATA_NO) or (C = CP_KANO);
end;

function AddressRules(const Inp: TUniCodePoints): TUniCodePoints;
var
  T: TUniCodePoints;
  Out1: TCpBuf;
  I, J, K, N, C: Integer;
  Conv: UnicodeString;
  HasConv, AfterNo, PrevK, NextK: Boolean;
  UnitS: UnicodeString;
begin
  T := Inp;
  // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
  Out1.A := nil;
  Out1.N := 0;
  I := 0;
  while I < Length(T) do
  begin
    if IsKNum(T[I]) then
    begin
      J := I;
      while (J < Length(T)) and IsKNum(T[J]) do
        Inc(J);
      HasConv := False;
      Conv := '';
      N := Out1.N;
      AfterNo := (N >= 2) and IsNoChar(Out1.A[N - 1])
        and ((Out1.A[N - 2] = CP_BAN)
          or ((N >= 3) and (Out1.A[N - 3] = CP_CHO) and (Out1.A[N - 2] = CP_ME))
          or ((N >= 3) and (Out1.A[N - 3] = CP_BAN) and (Out1.A[N - 2] = CP_CHI)));
      if AfterNo then
        HasConv := KanjiNumber(T, I, J, Conv)
      else if HasLit(T, J, '丁目') or HasLit(T, J, '番地') or HasLit(T, J, '号') or HasLit(T, J, '階') then
        HasConv := KanjiNumber(T, I, J, Conv)
      else if HasLit(T, J, '番') and not ((J - I = 1) and (T[I] = CP_JU)) then
      begin
        if (J + 1 < Length(T)) and (IsDigitCp(T[J + 1]) or IsKNum(T[J + 1])) then
          HasConv := KanjiNumber(T, I, J, Conv);
      end;
      if HasConv then
      begin
        for K := 1 to Length(Conv) do
          BufAdd(Out1, Ord(Conv[K]));
      end
      else
        for K := I to J - 1 do
          BufAdd(Out1, T[K]);
      I := J;
    end
    else
    begin
      BufAdd(Out1, T[I]);
      Inc(I);
    end;
  end;
  T := BufToArray(Out1);
  // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
  Out1.A := nil;
  Out1.N := 0;
  I := 0;
  while I < Length(T) do
  begin
    C := T[I];
    if (I > 0) and IsDigitCp(T[I - 1]) then
    begin
      UnitS := '';
      if HasLit(T, I, '丁目') then
        UnitS := '丁目'
      else if HasLit(T, I, '番地') then
        UnitS := '番地'
      else if HasLit(T, I, '番') then
        UnitS := '番';
      if UnitS <> '' then
      begin
        K := I + Length(UnitS);
        if (K < Length(T)) and IsDigitCp(T[K]) then
        begin
          BufAdd(Out1, Ord('-'));
          I := K;
          Continue;
        end;
        if (K + 1 < Length(T)) and IsNoChar(T[K]) and IsDigitCp(T[K + 1]) then
        begin
          BufAdd(Out1, Ord('-'));
          I := K + 1;
          Continue;
        end;
      end;
      if IsNoChar(C) and (I + 1 < Length(T)) and IsDigitCp(T[I + 1]) then
      begin
        BufAdd(Out1, Ord('-'));
        Inc(I);
        Continue;
      end;
      if (C = CP_GO) and ((I + 1 = Length(T)) or ((T[I + 1] <> CP_SHITSU) and AfterHyphen(Out1))) then
      begin
        Inc(I);
        Continue;
      end;
    end;
    BufAdd(Out1, C);
    Inc(I);
  end;
  T := BufToArray(Out1);
  // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
  Out1.A := nil;
  Out1.N := 0;
  for I := 0 to High(T) do
  begin
    C := T[I];
    PrevK := (I > 0) and IsKanji(T[I - 1]);
    NextK := (I + 1 < Length(T)) and IsKanji(T[I + 1]);
    if (C = CP_SMALL_KE) or (C = CP_SMALL_KE2) then
      BufAdd(Out1, CP_KE)
    else if (C = CP_GA) and PrevK and NextK then
      BufAdd(Out1, CP_KE)
    else if IsNoChar(C) and PrevK and NextK then
      BufAdd(Out1, CP_KATA_NO)
    else
      BufAdd(Out1, C);
  end;
  Result := BufToArray(Out1);
end;

class function TNayose.NormalizeAddress(const S: UnicodeString; Flags: Integer): UnicodeString;
begin
  try
    CheckFlags(Flags);
    Result := CpsToStr(AddressRules(NormalizeCps(ToCodePoints(S),
      Flags or NAYOSE_WIDTH or NAYOSE_COMPAT or NAYOSE_HYPHEN)));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_NAYOSE_NORMALIZE_ADDRESS, [S, Flags]);
      raise;
    end;
  end;
end;

end.
