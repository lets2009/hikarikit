{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 業務計算の共通部品（bizcore。Python 版 hikarikit.bizcore の Object Pascal 版）。
  拡充の新しいモジュールが共有する部品: エラー（種類 RANGE・INVALID・PARSE・PROTOCOL と場所）・小さな多倍長（TBig）・
  端数処理（RoundDiv）・muldiv・整数と小数の読み書き・spec・表の確かめ・全角英数の半角化・
  小数の一覧と固定小数の計算（bizcore.scaled。stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
  浮動小数点は使わない。外部ライブラリは使わない。説明書は 説明書_共通部品モジュール.md。 }
unit HikariKit.Bizcore;

interface

uses
  SysUtils, HikariKit.Common;

type
  TBizKind = (bkRange, bkInvalid, bkParse, bkProtocol);

  { 拡充の新しいモジュールの例外。BizKind が種類、Where が場所（HasWhere が False なら無し。空文字と区別する）。
    HikariKit.Common の EHikariKitError の子（Kind は RANGE・INVALID・PARSE のいずれか。PROTOCOL は INVALID として持つ） }
  EBizError = class(EHikariKitError)
  private
    FBizKind: TBizKind;
    FWhere: UnicodeString;
    FHasWhere: Boolean;
  public
    { ACode はエラー番号（'HK-CSV-0001' など。省略すると番号なし）。文面の先頭に '[番号] ' が付く }
    constructor CreateBiz(AKind: TBizKind; const AMessage: UnicodeString; AHasWhere: Boolean; const AWhere: UnicodeString;
      const ACode: UnicodeString = '');
    property BizKind: TBizKind read FBizKind;
    property Where: UnicodeString read FWhere;
    property HasWhere: Boolean read FHasWhere;
    { 実行役の書き方（!RANGE・!INVALID@spec など） }
    function Code: UnicodeString;
    function LookWhere(out AWhere: UnicodeString): Boolean; override;
  end;

  TMag = array of Cardinal;

  { 符号つき・任意の長さの整数（32 ビットずつの配列）。演算子は Python の整数と同じ向き:
    div・mod は床（負の無限大の方へ丸める）。0 の方へ切り捨てるときは BDivTrunc・BModTrunc。 }
  TBig = record
    Neg: Boolean;
    Mag: TMag;     // 小さい桁が先。最上位に 0 のリムを置かない。0 は長さ 0（Neg は False）
    class operator Add(const A, B: TBig): TBig;
    class operator Subtract(const A, B: TBig): TBig;
    class operator Multiply(const A, B: TBig): TBig;
    class operator IntDivide(const A, B: TBig): TBig;
    class operator Modulus(const A, B: TBig): TBig;
    class operator Negative(const A: TBig): TBig;
    class operator Implicit(A: Int64): TBig;
    class operator Equal(const A, B: TBig): Boolean;
    class operator NotEqual(const A, B: TBig): Boolean;
    class operator LessThan(const A, B: TBig): Boolean;
    class operator GreaterThan(const A, B: TBig): Boolean;
    class operator LessThanOrEqual(const A, B: TBig): Boolean;
    class operator GreaterThanOrEqual(const A, B: TBig): Boolean;
  end;
  TBigArray = array of TBig;
  TI64Array = array of Int64;

const
  ROUND_DOWN = 0;
  HALF_UP = 1;
  ROUND_UP = 2;
  HALF_EVEN = 3;
  HALF_DOWN = 4;

  INT32_MAX = 2147483647;
  INT32_MIN = -2147483648;
  INT64_MAX = High(Int64);
  { where を付けない印（場所が None のとき） }
  W_NONE = #0;
  { 値が無い（None）ことを表す印。実行役が !NULL にする }
  NULL_STR: UnicodeString = #0'null'#0;
  NULL_INT = Low(Int64);

{ ---- エラー ---- }
{ Code はエラー番号（省略すると番号なし。文面の先頭に '[番号] ' が付く） }
procedure RaiseRange(const Msg: UnicodeString = '範囲の外です'; const Code: UnicodeString = '');
procedure RaiseInvalid(const Msg: UnicodeString = '不正な値です'; const Code: UnicodeString = '');
procedure RaiseInvalidAt(const Where: UnicodeString; const Msg: UnicodeString = '不正な値です'; const Code: UnicodeString = '');
procedure RaiseParse(const Msg: UnicodeString = '読み取れません'; const Code: UnicodeString = '');
procedure RaiseShape(const Msg: UnicodeString = '表の列の数が違います');

{ ---- 多倍長 ---- }
function BigOf(V: Int64): TBig;
function BigIsZero(const A: TBig): Boolean;
function BigSign(const A: TBig): Integer;
function BigAbs(const A: TBig): TBig;
function BigCmp(const A, B: TBig): Integer;
{ 商と余り（0 の方へ切り捨て）。余りは割られる数と同じ符号 }
procedure BigDivModTrunc(const A, B: TBig; out Q, R: TBig);
{ 商と余り（床）。余りは割る数と同じ符号 }
procedure BigDivModFloor(const A, B: TBig; out Q, R: TBig);
function BDivTrunc(const A, B: TBig): TBig;
function BModTrunc(const A, B: TBig): TBig;
function BDivFloor(const A, B: TBig): TBig;
function BModFloor(const A, B: TBig): TBig;
{ 64 ビットに入る（−(2^63−1)〜2^63−1）か。 }
function BigFitsI64(const A: TBig): Boolean;
{ Int64 にする。入らなければ !RANGE（−2^63 も入らない） }
function BigToI64(const A: TBig): Int64;
{ 入らなければ !RANGE（|x| が Limit を超えても !RANGE） }
function BigToI64Limit(const A: TBig; Limit: Int64): Int64;
function BigToStr(const A: TBig): UnicodeString;
{ 数字だけの文字列（空でない）→ 多倍長 }
function BigFromDigits(const S: UnicodeString): TBig;
function BigPow10(K: Integer): TBig;
function BigMin(const A, B: TBig): TBig;
function BigMax(const A, B: TBig): TBig;
{ 昇順に並べる（安定でなくてよい。整数だけ） }
procedure SortI64(var A: TI64Array);
{ 全体の長さ（ビット） }
function BigBitLen(const A: TBig): Integer;
{ 平方根の整数部（負なら !INVALID） }
function BigISqrt(const N: TBig): TBig;

{ ---- 文字列の小さな部品（Python の startswith・endswith・int(数字だけの文字列) に当たる） ---- }
function StrStarts(const S, Prefix: UnicodeString): Boolean;
function StrEnds(const S, Suffix: UnicodeString): Boolean;
{ ASCII の数字だけの文字列（18 桁まで）→ 整数。数字以外・長すぎるときは 0 を返す（呼ぶ側が先に形を確かめる） }
function DigitsToInt(const S: UnicodeString): Int64;

{ ---- 整数の部品 ---- }
function IsAsciiDigits(const S: UnicodeString): Boolean;
{ |x| が 2^63−1 を超えたら !RANGE（−2^63 も使わない）。x を返す }
function CheckI64(X: Int64): Int64;
{ long の引数の −2^63 は受けない（!INVALID） }
function CheckLongArg(X: Int64): Int64;
{ 端数処理の番号が 0〜3（AllowHalfDown なら 0〜4）でなければ !INVALID }
function CheckRoundMode(Mode: Int64; AllowHalfDown: Boolean = False): Integer;
{ n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す }
function RoundDiv(N, D: Int64; Mode: Integer): Int64;
function RoundDivBig(const N, D: TBig; Mode: Integer): TBig;
{ a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が Limit を超えたら !RANGE }
function MulDiv(A, B, C: Int64; Mode: Integer; Limit: Int64 = High(Int64)): Int64;
{ Int64 の掛け算が 64 ビットに入るか（入れば P に積） }
function MulFits(A, B: Int64; out P: Int64): Boolean;
function AddFits(A, B: Int64; out S: Int64): Boolean;
{ 平方根の整数部（0 以上の Int64） }
function ISqrt64(N: Int64): Int64;
{ 10^k（k は 0〜18。外は !RANGE） }
function Pow10(K: Integer): Int64;
{ 床の割り算・余り（B <> 0） }
function FloorDiv(A, B: Int64): Int64;
function FloorMod(A, B: Int64): Int64;

{ 文字列の中の整数。形は -?[0-9]+（ASCII だけ。+・空白・全角は不可）で 18 桁まで。
  形の誤り・18 桁を超える・Lo 未満は !INVALID@Where。Hi を超えると !INVALID@Where（RangeIsError なら !RANGE）。
  HasLo・HasHi が False なら下限・上限なし。Where が W_NONE なら場所なし }
function ParseAsciiInt(const S: UnicodeString; HasLo: Boolean; Lo: Int64; HasHi: Boolean; Hi: Int64;
  const Where: UnicodeString = W_NONE; RangeIsError: Boolean = False): Int64;
{ 範囲なし }
function ParseInt(const S: UnicodeString; const Where: UnicodeString = W_NONE): Int64;
{ Lo〜Hi の整数 }
function ParseIntIn(const S: UnicodeString; Lo, Hi: Int64; const Where: UnicodeString = W_NONE): Int64;

{ ---- 小数 ---- }
{ 小数の文字列を 10^scale 倍の整数にする。形の誤り・負（AllowNeg でないとき）・小数点以下が Scale 桁を超える・
  整数部（先頭の 0 を除く）が MaxIntDigits（0 以下なら無制限）桁を超える・64 ビットに入らないときは !INVALID@Where }
function ParseDecimal(const S: UnicodeString; Scale: Integer; AllowNeg: Boolean = False;
  const Where: UnicodeString = W_NONE; MaxIntDigits: Integer = 0): Int64;
{ ParseDecimal と同じ形の検査で、64 ビットに入らない値も多倍長で返す（範囲は呼ぶ側が確かめる） }
function ParseDecimalBig(const S: UnicodeString; Scale: Integer; AllowNeg: Boolean = False;
  const Where: UnicodeString = W_NONE; MaxIntDigits: Integer = 0): TBig;
{ 小数の文字列 → 符号つきの整数と小数点以下の桁数。形の誤りは !INVALID@Where }
procedure ParseDecimalParts(const S: UnicodeString; const Where: UnicodeString; out V: TBig; out Scale: Integer);
{ 10^scale 倍の整数 v を小数の文字列にする。trim なら小数点以下の末尾の 0 を省く。0 は符号を付けない }
function FormatDecimal(V: Int64; Scale: Integer; Trim: Boolean = False): UnicodeString;
function FormatDecimalBig(const V: TBig; Scale: Integer; Trim: Boolean = False): UnicodeString;

{ ---- spec（名前=値;…） ---- }
type
  TSpec = record
    Names: TUniStringArray;
    Values: TUniStringArray;
  end;

{ spec を読む。Allowed は許す名前、Required は必須の名前 }
function ParseSpec(const Text: UnicodeString; const Allowed: array of UnicodeString;
  const Required: array of UnicodeString; const Where: UnicodeString = 'spec'): TSpec;
{ 名前をどれでも受ける spec（名前の重複と形の誤りだけを確かめる） }
function ParseSpecAny(const Text: UnicodeString; const Where: UnicodeString = 'spec'): TSpec;
function SpecHas(const Sp: TSpec; const Name: UnicodeString): Boolean;
function SpecGet(const Sp: TSpec; const Name: UnicodeString): UnicodeString;
{ spec の整数。無ければ（HasDef でなければ !INVALID@名前）Def。形・範囲の誤りは !INVALID@名前 }
function SpecInt(const Sp: TSpec; const Name: UnicodeString; HasLo: Boolean; Lo: Int64; HasHi: Boolean; Hi: Int64;
  HasDef: Boolean; Def: Int64; RangeIsError: Boolean = False): Int64;
function SpecIntIn(const Sp: TSpec; const Name: UnicodeString; Lo, Hi: Int64): Int64;
function SpecIntDef(const Sp: TSpec; const Name: UnicodeString; Lo, Hi: Int64; Def: Int64): Int64;
function SpecDecimal(const Sp: TSpec; const Name: UnicodeString; Scale: Integer; AllowNeg: Boolean;
  HasDef: Boolean; Def: Int64; MaxIntDigits: Integer = 0): Int64;

{ ---- 表 ---- }
type
  TBizTable = array of TUniStringArray;

{ 各行の列の数が NCols でなければ、表の形の誤り（PROTOCOL）。上から確かめる }
procedure NeedColumns(const Rows: TBizTable; NCols: Integer);
procedure NeedColumns2(const Rows: TBizTable; N1, N2: Integer);
{ 件数が Limit を超えたら !RANGE }
procedure NeedCount(N, Limit: Int64);
{ 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする }
function FullwidthAsciiToHalf(const S: UnicodeString): UnicodeString;

{ ---- 配列を 1 件ずつ足していく部品（容量を倍々にする） ---- }
type
  TIntArray = array of Integer;
  TRowBuf = record
    N: Integer;
    A: TBizTable;
  end;
  TStrBuf = record
    N: Integer;
    A: TUniStringArray;
  end;
  TI64Buf = record
    N: Integer;
    A: TI64Array;
  end;

procedure RowAdd(var B: TRowBuf; const R: TUniStringArray);
function RowDone(var B: TRowBuf): TBizTable;
procedure StrAdd(var B: TStrBuf; const S: UnicodeString);
function StrDone(var B: TStrBuf): TUniStringArray;
procedure I64Add(var B: TI64Buf; V: Int64);
function I64Done(var B: TI64Buf): TI64Array;
{ 文字列の並び（1 行分の欄） }
function Cells(const V: array of UnicodeString): TUniStringArray;
{ 値の並び Xs を昇順（Desc なら降順）に並べたときの添字。同じ値は添字の小さい方が先（安定） }
function SortedIdx(const Xs: TI64Array; Desc: Boolean): TIntArray;
{ 多倍長の値の並びの添字を昇順（Desc なら降順）に並べる。同じ値は添字の小さい方が先 }
function SortedIdxBig(const Xs: TBigArray; Desc: Boolean): TIntArray;
{ 文字列の大小（Unicode のコードポイントの順。Python の str の比較と同じ） }
function CompareCodePoints(const A, B: UnicodeString): Integer;
{ 文字列の並びの添字を、コードポイントの順（昇順）に並べる。同じ文字列は添字の小さい方が先 }
function SortedStrIdx(const Keys: TUniStringArray): TIntArray;
type
  { キーごとのまとめ。グループの番号は昇順の順位（0 始まり） }
  TGrouping = record
    Count: Integer;
    GroupOf: TIntArray;            // 要素 → グループ
    Keys: TUniStringArray;         // グループ → キー
    FirstIdx: TIntArray;           // グループ → いちばん最初の要素の添字
    FirstOrder: TIntArray;         // 最初に現れた順に並べたグループ
  end;
function GroupKeys(const Keys: TUniStringArray): TGrouping;
{ 昇順のキーの中から Key を探す（無ければ -1） }
function FindKey(const Keys: TUniStringArray; const Key: UnicodeString): Integer;
{ 値が無いことを表す表・一覧 }
function NullTable: TBizTable;
function NullList: TUniStringArray;

{ ---- 小数の一覧・固定小数の計算（bizcore.scaled） ---- }
const
  SC_N_MAX = 100000;           // 一覧の長さ・表の行数の上限
  SC_DIG_TOTAL = 15;           // 小数 1 つの数字の個数の上限
  SC_DIG_FRAC = 9;             // 小数点以下の桁数の上限
  SC_SCALED_MAX: Int64 = 1000000000000000;  // 共通の桁数にそろえた値の絶対値の上限（これ未満）

type
  { 小数（整数＋桁数） }
  TDec = record
    M: Int64;
    Sc: Integer;
  end;

{ 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE }
function Ck(const X: TBig): Int64;
{ 小数の文字列 → (整数, 桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE }
function ParseDec(const S: UnicodeString): TDec;
{ spec の小数。形・桁数の誤りは !INVALID@名前 }
function SDec(const Sp: TSpec; const Name: UnicodeString): TDec;
{ 桁数 Sc の整数 M を桁数 S2（>= Sc）にそろえる。絶対値が 10^15 以上なら !RANGE }
function Rescale(M: Int64; Sc, S2: Integer): Int64;
{ 小数の文字列の一覧 → 共通の桁数にそろえた整数の列と S。空は ([], 0)。件数が NMax を超えれば !RANGE }
procedure ParseDList(const Items: TUniStringArray; out Xs: TI64Array; out S: Integer; NMax: Integer = SC_N_MAX);
function Realign(const Xs: TI64Array; S, S2: Integer): TI64Array;
procedure NeedList(N: Integer; NMax: Integer = SC_N_MAX);
procedure NeedRows(N: Integer; NMax: Integer = SC_N_MAX);
{ (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0） }
function FmtDec(M: Int64; Sc: Integer): UnicodeString;
function FmtDecBig(const M: TBig; Sc: Integer): UnicodeString;
{ 答えの書き出し。|m| が 2^63−1 を超えたら !RANGE }
function FmtAnsBig(const M: TBig; Sc: Integer): UnicodeString;
function FmtAns(M: Int64; Sc: Integer): UnicodeString;
{ 端数処理の番号 0〜3（外は !INVALID） }
function PMode(Mode: Int64): Integer;
{ 小数点以下の桁数 0〜9（外は !INVALID） }
function PDigits(D: Int64): Integer;
{ lo〜hi の整数（外は !INVALID） }
function PRange(V, Lo, Hi: Int64): Int64;
{ num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし） }
function DivRoundNock(const Num, Den: TBig; E: Integer; Mode: Integer): TBig;
{ 答えが 64 ビットに入らなければ !RANGE }
function DivRound(const Num, Den: TBig; E: Integer; Mode: Integer): Int64;
{ 値 num ÷ (den × 10^sFrom) を、小数点以下 d 桁の整数に端数処理する }
function ScaledDiv(const Num, Den: TBig; SFrom, D: Integer; Mode: Integer): Int64;
{ sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数 }
function SqrtRatioRound(const W, D: TBig; E: Integer; Mode: Integer): Int64;
{ 10^k（k は 0〜18。外は !RANGE）。Pow10 と同じ }
function PowTen(K: Integer): TBig;

implementation

uses
  HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes;

{ ================================================================ エラー }

constructor EBizError.CreateBiz(AKind: TBizKind; const AMessage: UnicodeString; AHasWhere: Boolean;
  const AWhere: UnicodeString; const ACode: UnicodeString);
var
  K: THikariKitErrorKind;
  Msg: UnicodeString;
begin
  case AKind of
    bkRange: K := ukRange;
    bkParse: K := ukParse;
  else
    K := ukInvalid;
  end;
  Msg := AMessage;
  if AHasWhere and (AWhere <> '') then
    Msg := Msg + '（' + AWhere + '）';
  inherited CreateCoded(K, ACode, Msg);
  FBizKind := AKind;
  FHasWhere := AHasWhere;
  FWhere := AWhere;
end;

function EBizError.LookWhere(out AWhere: UnicodeString): Boolean;
begin
  AWhere := FWhere;
  Result := FHasWhere;
end;

function EBizError.Code: UnicodeString;
begin
  case FBizKind of
    bkRange: Result := '!RANGE';
    bkInvalid: Result := '!INVALID';
    bkParse: Result := '!PARSE';
  else
    Result := '!PROTOCOL';
  end;
  if FHasWhere then
    Result := Result + '@' + FWhere;
end;

procedure RaiseRange(const Msg: UnicodeString; const Code: UnicodeString);
begin
  raise EBizError.CreateBiz(bkRange, Msg, False, '', Code);
end;

procedure RaiseInvalid(const Msg: UnicodeString; const Code: UnicodeString);
begin
  raise EBizError.CreateBiz(bkInvalid, Msg, False, '', Code);
end;

procedure RaiseInvalidAt(const Where: UnicodeString; const Msg: UnicodeString; const Code: UnicodeString);
begin
  if Where = W_NONE then
    raise EBizError.CreateBiz(bkInvalid, Msg, False, '', Code)
  else
    raise EBizError.CreateBiz(bkInvalid, Msg, True, Where, Code);
end;

procedure RaiseParse(const Msg: UnicodeString; const Code: UnicodeString);
begin
  raise EBizError.CreateBiz(bkParse, Msg, False, '', Code);
end;

procedure RaiseShape(const Msg: UnicodeString);
begin
  raise EBizError.CreateBiz(bkProtocol, Msg, False, '');
end;

{ ================================================================ 多倍長 }

procedure Trim(var M: TMag);
var
  N: Integer;
begin
  N := Length(M);
  while (N > 0) and (M[N - 1] = 0) do
    Dec(N);
  if N <> Length(M) then
    SetLength(M, N);
end;

function MagCmp(const A, B: TMag): Integer;
var
  I: Integer;
begin
  if Length(A) <> Length(B) then
  begin
    if Length(A) < Length(B) then
      Result := -1
    else
      Result := 1;
    Exit;
  end;
  for I := Length(A) - 1 downto 0 do
    if A[I] <> B[I] then
    begin
      if A[I] < B[I] then
        Result := -1
      else
        Result := 1;
      Exit;
    end;
  Result := 0;
end;

function MagAdd(const A, B: TMag): TMag;
var
  I, N: Integer;
  C: UInt64;
begin
  if Length(A) < Length(B) then
  begin
    Result := MagAdd(B, A);
    Exit;
  end;
  Result := nil;
  SetLength(Result, Length(A) + 1);
  C := 0;
  for I := 0 to Length(A) - 1 do
  begin
    C := C + A[I];
    if I < Length(B) then
      C := C + B[I];
    Result[I] := Cardinal(C and $FFFFFFFF);
    C := C shr 32;
  end;
  N := Length(A);
  Result[N] := Cardinal(C);
  Trim(Result);
end;

{ A >= B のときの A − B }
function MagSub(const A, B: TMag): TMag;
var
  I: Integer;
  T: Int64;
  Bw: Int64;
begin
  Result := nil;
  SetLength(Result, Length(A));
  Bw := 0;
  for I := 0 to Length(A) - 1 do
  begin
    T := Int64(A[I]) - Bw;
    if I < Length(B) then
      T := T - Int64(B[I]);
    if T < 0 then
    begin
      T := T + Int64($100000000);
      Bw := 1;
    end
    else
      Bw := 0;
    Result[I] := Cardinal(T);
  end;
  Trim(Result);
end;

function MagMul(const A, B: TMag): TMag;
var
  I, J: Integer;
  C, T: UInt64;
begin
  Result := nil;
  if (Length(A) = 0) or (Length(B) = 0) then
    Exit;
  SetLength(Result, Length(A) + Length(B));
  for I := 0 to High(Result) do
    Result[I] := 0;
  for I := 0 to Length(A) - 1 do
  begin
    C := 0;
    for J := 0 to Length(B) - 1 do
    begin
      T := UInt64(A[I]) * UInt64(B[J]) + UInt64(Result[I + J]) + C;
      Result[I + J] := Cardinal(T and $FFFFFFFF);
      C := T shr 32;
    end;
    Result[I + Length(B)] := Cardinal(C);
  end;
  Trim(Result);
end;

{ 1 リムで割る }
procedure MagDivSmall(const A: TMag; D: Cardinal; out Q: TMag; out R: Cardinal);
var
  I: Integer;
  Cur: UInt64;
begin
  Q := nil;
  SetLength(Q, Length(A));
  Cur := 0;
  for I := Length(A) - 1 downto 0 do
  begin
    Cur := (Cur shl 32) or A[I];
    Q[I] := Cardinal(Cur div D);
    Cur := Cur mod D;
  end;
  R := Cardinal(Cur);
  Trim(Q);
end;

function Nlz32(X: Cardinal): Integer;
begin
  Result := 0;
  if X = 0 then
  begin
    Result := 32;
    Exit;
  end;
  while (X and $80000000) = 0 do
  begin
    X := X shl 1;
    Inc(Result);
  end;
end;

{ Knuth の割り算（アルゴリズム D）。B は 0 でない }
procedure MagDivMod(const A, B: TMag; out Q, R: TMag);
var
  N, M, I, J, S: Integer;
  U, V: TMag;
  QHat, RHat, P: UInt64;
  K: UInt64;
  T: Int64;
  Bw: Int64;
  Rm: Cardinal;
  Carry: UInt64;
begin
  Q := nil;
  R := nil;
  if MagCmp(A, B) < 0 then
  begin
    R := A;
    Exit;
  end;
  if Length(B) = 1 then
  begin
    MagDivSmall(A, B[0], Q, Rm);
    if Rm <> 0 then
    begin
      SetLength(R, 1);
      R[0] := Rm;
    end;
    Exit;
  end;
  N := Length(B);
  M := Length(A) - N;
  S := Nlz32(B[N - 1]);
  V := nil;
  SetLength(V, N);
  U := nil;
  SetLength(U, Length(A) + 1);
  if S = 0 then
  begin
    for I := 0 to N - 1 do
      V[I] := B[I];
    for I := 0 to Length(A) - 1 do
      U[I] := A[I];
    U[Length(A)] := 0;
  end
  else
  begin
    for I := N - 1 downto 1 do
      V[I] := Cardinal(((UInt64(B[I]) shl S) or (UInt64(B[I - 1]) shr (32 - S))) and $FFFFFFFF);
    V[0] := Cardinal((UInt64(B[0]) shl S) and $FFFFFFFF);
    U[Length(A)] := Cardinal(UInt64(A[Length(A) - 1]) shr (32 - S));
    for I := Length(A) - 1 downto 1 do
      U[I] := Cardinal(((UInt64(A[I]) shl S) or (UInt64(A[I - 1]) shr (32 - S))) and $FFFFFFFF);
    U[0] := Cardinal((UInt64(A[0]) shl S) and $FFFFFFFF);
  end;
  SetLength(Q, M + 1);
  for J := M downto 0 do
  begin
    QHat := ((UInt64(U[J + N]) shl 32) or UInt64(U[J + N - 1])) div V[N - 1];
    RHat := ((UInt64(U[J + N]) shl 32) or UInt64(U[J + N - 1])) mod V[N - 1];
    while (QHat >= UInt64($100000000)) or (QHat * V[N - 2] > ((RHat shl 32) or U[J + N - 2])) do
    begin
      Dec(QHat);
      RHat := RHat + V[N - 1];
      if RHat >= UInt64($100000000) then
        Break;
    end;
    // 掛けて引く
    K := 0;
    Bw := 0;
    for I := 0 to N - 1 do
    begin
      P := QHat * V[I] + K;
      K := P shr 32;
      T := Int64(U[I + J]) - Bw - Int64(P and $FFFFFFFF);
      if T < 0 then
      begin
        U[I + J] := Cardinal(T + Int64($100000000));
        Bw := 1;
      end
      else
      begin
        U[I + J] := Cardinal(T);
        Bw := 0;
      end;
    end;
    T := Int64(U[J + N]) - Bw - Int64(K);
    if T < 0 then
    begin
      U[J + N] := Cardinal(T + Int64($100000000));
      // 引きすぎたので 1 つ戻す
      Dec(QHat);
      Carry := 0;
      for I := 0 to N - 1 do
      begin
        Carry := Carry + UInt64(U[I + J]) + UInt64(V[I]);
        U[I + J] := Cardinal(Carry and $FFFFFFFF);
        Carry := Carry shr 32;
      end;
      U[J + N] := Cardinal((UInt64(U[J + N]) + Carry) and $FFFFFFFF);
    end
    else
      U[J + N] := Cardinal(T);
    Q[J] := Cardinal(QHat and $FFFFFFFF);
  end;
  Trim(Q);
  // 余り = U[0..N-1] >> S
  SetLength(R, N);
  if S = 0 then
  begin
    for I := 0 to N - 1 do
      R[I] := U[I];
  end
  else
  begin
    for I := 0 to N - 1 do
    begin
      if I + 1 < Length(U) then
        R[I] := Cardinal(((UInt64(U[I]) shr S) or (UInt64(U[I + 1]) shl (32 - S))) and $FFFFFFFF)
      else
        R[I] := Cardinal(UInt64(U[I]) shr S);
    end;
  end;
  Trim(R);
end;

function MakeBig(Neg: Boolean; const Mag: TMag): TBig;
begin
  Result.Mag := Mag;
  Trim(Result.Mag);
  Result.Neg := Neg and (Length(Result.Mag) > 0);
end;

function BigOf(V: Int64): TBig;
var
  U: UInt64;
begin
  Result.Mag := nil;
  Result.Neg := V < 0;
  if V < 0 then
    U := UInt64(-(V + 1)) + 1
  else
    U := UInt64(V);
  if U = 0 then
    Exit;
  if (U shr 32) <> 0 then
  begin
    SetLength(Result.Mag, 2);
    Result.Mag[0] := Cardinal(U and $FFFFFFFF);
    Result.Mag[1] := Cardinal(U shr 32);
  end
  else
  begin
    SetLength(Result.Mag, 1);
    Result.Mag[0] := Cardinal(U);
  end;
end;

function BigIsZero(const A: TBig): Boolean;
begin
  Result := Length(A.Mag) = 0;
end;

function BigSign(const A: TBig): Integer;
begin
  if Length(A.Mag) = 0 then
    Result := 0
  else if A.Neg then
    Result := -1
  else
    Result := 1;
end;

function BigAbs(const A: TBig): TBig;
begin
  Result.Mag := A.Mag;
  Result.Neg := False;
end;

function BigCmp(const A, B: TBig): Integer;
begin
  if A.Neg <> B.Neg then
  begin
    if A.Neg then
      Result := -1
    else
      Result := 1;
    Exit;
  end;
  Result := MagCmp(A.Mag, B.Mag);
  if A.Neg then
    Result := -Result;
end;

function BigAdd(const A, B: TBig): TBig;
var
  C: Integer;
begin
  if A.Neg = B.Neg then
    Result := MakeBig(A.Neg, MagAdd(A.Mag, B.Mag))
  else
  begin
    C := MagCmp(A.Mag, B.Mag);
    if C = 0 then
      Result := MakeBig(False, nil)
    else if C > 0 then
      Result := MakeBig(A.Neg, MagSub(A.Mag, B.Mag))
    else
      Result := MakeBig(B.Neg, MagSub(B.Mag, A.Mag));
  end;
end;

class operator TBig.Add(const A, B: TBig): TBig;
begin
  Result := BigAdd(A, B);
end;

class operator TBig.Subtract(const A, B: TBig): TBig;
var
  NB: TBig;
begin
  NB.Mag := B.Mag;
  NB.Neg := (not B.Neg) and (Length(B.Mag) > 0);
  Result := BigAdd(A, NB);
end;

class operator TBig.Multiply(const A, B: TBig): TBig;
begin
  Result := MakeBig(A.Neg <> B.Neg, MagMul(A.Mag, B.Mag));
end;

class operator TBig.Negative(const A: TBig): TBig;
begin
  Result.Mag := A.Mag;
  Result.Neg := (not A.Neg) and (Length(A.Mag) > 0);
end;

class operator TBig.Implicit(A: Int64): TBig;
begin
  Result := BigOf(A);
end;

class operator TBig.Equal(const A, B: TBig): Boolean;
begin
  Result := BigCmp(A, B) = 0;
end;

class operator TBig.NotEqual(const A, B: TBig): Boolean;
begin
  Result := BigCmp(A, B) <> 0;
end;

class operator TBig.LessThan(const A, B: TBig): Boolean;
begin
  Result := BigCmp(A, B) < 0;
end;

class operator TBig.GreaterThan(const A, B: TBig): Boolean;
begin
  Result := BigCmp(A, B) > 0;
end;

class operator TBig.LessThanOrEqual(const A, B: TBig): Boolean;
begin
  Result := BigCmp(A, B) <= 0;
end;

class operator TBig.GreaterThanOrEqual(const A, B: TBig): Boolean;
begin
  Result := BigCmp(A, B) >= 0;
end;

procedure BigDivModTrunc(const A, B: TBig; out Q, R: TBig);
var
  QM, RM: TMag;
begin
  if Length(B.Mag) = 0 then
    RaiseInvalid('0 で割ります', BIZCORE_E_BAD_DIVISOR);
  MagDivMod(A.Mag, B.Mag, QM, RM);
  Q := MakeBig(A.Neg <> B.Neg, QM);
  R := MakeBig(A.Neg, RM);
end;

procedure BigDivModFloor(const A, B: TBig; out Q, R: TBig);
var
  One: TBig;
begin
  BigDivModTrunc(A, B, Q, R);
  if (Length(R.Mag) > 0) and (R.Neg <> B.Neg) then
  begin
    One := BigOf(1);
    Q := Q - One;
    R := BigAdd(R, B);
  end;
end;

function BDivTrunc(const A, B: TBig): TBig;
var
  R: TBig;
begin
  BigDivModTrunc(A, B, Result, R);
end;

function BModTrunc(const A, B: TBig): TBig;
var
  Q: TBig;
begin
  BigDivModTrunc(A, B, Q, Result);
end;

function BDivFloor(const A, B: TBig): TBig;
var
  R: TBig;
begin
  BigDivModFloor(A, B, Result, R);
end;

function BModFloor(const A, B: TBig): TBig;
var
  Q: TBig;
begin
  BigDivModFloor(A, B, Q, Result);
end;

class operator TBig.IntDivide(const A, B: TBig): TBig;
begin
  Result := BDivFloor(A, B);
end;

class operator TBig.Modulus(const A, B: TBig): TBig;
begin
  Result := BModFloor(A, B);
end;

function BigFitsI64(const A: TBig): Boolean;
begin
  Result := (Length(A.Mag) <= 1) or ((Length(A.Mag) = 2) and (A.Mag[1] < $80000000));
end;

function BigToI64(const A: TBig): Int64;
var
  U: UInt64;
begin
  if not BigFitsI64(A) then
    RaiseRange('64 ビットの整数に入りません', BIZCORE_E_INT64_OVERFLOW);
  U := 0;
  if Length(A.Mag) >= 1 then
    U := A.Mag[0];
  if Length(A.Mag) = 2 then
    U := U or (UInt64(A.Mag[1]) shl 32);
  Result := Int64(U);
  if A.Neg then
    Result := -Result;
end;

function BigToI64Limit(const A: TBig; Limit: Int64): Int64;
begin
  Result := BigToI64(A);
  if (Result > Limit) or (Result < -Limit) then
    RaiseRange('答えが範囲に入りません', BIZCORE_E_ANSWER_OUT_OF_RANGE);
end;

function BigToStr(const A: TBig): UnicodeString;
var
  Cur, Q: TMag;
  R: Cardinal;
  Part: UnicodeString;
  I: Integer;
begin
  if Length(A.Mag) = 0 then
  begin
    Result := '0';
    Exit;
  end;
  Cur := A.Mag;
  Result := '';
  while Length(Cur) > 0 do
  begin
    MagDivSmall(Cur, 1000000000, Q, R);
    Part := UnicodeString(IntToStr(R));
    if Length(Q) > 0 then
      for I := Length(Part) + 1 to 9 do
        Part := '0' + Part;
    Result := Part + Result;
    Cur := Q;
  end;
  if A.Neg then
    Result := '-' + Result;
end;

function BigFromDigits(const S: UnicodeString): TBig;
var
  I, N, K: Integer;
  Chunk: Cardinal;
  Mag: TMag;
  C: UInt64;
  J: Integer;
  Mul: Cardinal;
begin
  Mag := nil;
  I := 1;
  N := Length(S);
  while I <= N do
  begin
    K := N - I + 1;
    if K > 9 then
      K := 9;
    Chunk := 0;
    Mul := 1;
    for J := 0 to K - 1 do
    begin
      Chunk := Chunk * 10 + Cardinal(Ord(S[I + J]) - Ord('0'));
      Mul := Mul * 10;
    end;
    // Mag := Mag * Mul + Chunk
    C := Chunk;
    for J := 0 to Length(Mag) - 1 do
    begin
      C := C + UInt64(Mag[J]) * Mul;
      Mag[J] := Cardinal(C and $FFFFFFFF);
      C := C shr 32;
    end;
    if C <> 0 then
    begin
      SetLength(Mag, Length(Mag) + 1);
      Mag[High(Mag)] := Cardinal(C);
    end;
    Inc(I, K);
  end;
  Result := MakeBig(False, Mag);
end;

function BigPow10(K: Integer): TBig;
var
  I: Integer;
  T, Ten: TBig;
begin
  T := BigOf(1);
  Ten := BigOf(10);
  for I := 1 to K do
    T := T * Ten;
  Result := T;
end;

function BigMin(const A, B: TBig): TBig;
begin
  if BigCmp(A, B) <= 0 then
    Result := A
  else
    Result := B;
end;

function BigMax(const A, B: TBig): TBig;
begin
  if BigCmp(A, B) >= 0 then
    Result := A
  else
    Result := B;
end;

procedure SortI64(var A: TI64Array);
var
  Tmp: TI64Array;

  procedure MSort(Lo, Hi: Integer);
  var
    Mid, I, J, K: Integer;
  begin
    if Hi - Lo < 1 then
      Exit;
    Mid := (Lo + Hi) div 2;
    MSort(Lo, Mid);
    MSort(Mid + 1, Hi);
    I := Lo;
    J := Mid + 1;
    K := Lo;
    while (I <= Mid) and (J <= Hi) do
    begin
      if A[J] < A[I] then
      begin
        Tmp[K] := A[J];
        Inc(J);
      end
      else
      begin
        Tmp[K] := A[I];
        Inc(I);
      end;
      Inc(K);
    end;
    while I <= Mid do
    begin
      Tmp[K] := A[I];
      Inc(I);
      Inc(K);
    end;
    while J <= Hi do
    begin
      Tmp[K] := A[J];
      Inc(J);
      Inc(K);
    end;
    for K := Lo to Hi do
      A[K] := Tmp[K];
  end;

begin
  if Length(A) < 2 then
    Exit;
  Tmp := nil;
  SetLength(Tmp, Length(A));
  MSort(0, High(A));
end;

function BigBitLen(const A: TBig): Integer;
var
  N: Integer;
begin
  N := Length(A.Mag);
  if N = 0 then
  begin
    Result := 0;
    Exit;
  end;
  Result := (N - 1) * 32 + (32 - Nlz32(A.Mag[N - 1]));
end;

function BigISqrt(const N: TBig): TBig;
var
  X, Y, One, Two: TBig;
  Bits, I: Integer;
begin
  if N.Neg then
    RaiseInvalid('負の数の平方根です', BIZCORE_E_NEGATIVE_SQRT);
  if Length(N.Mag) = 0 then
  begin
    Result := BigOf(0);
    Exit;
  end;
  One := BigOf(1);
  Two := BigOf(2);
  Bits := (BigBitLen(N) + 1) div 2;
  X := One;
  for I := 1 to Bits do
    X := X * Two;
  while True do
  begin
    Y := (X + N div X) div Two;
    if Y >= X then
    begin
      Result := X;
      Exit;
    end;
    X := Y;
  end;
end;

{ ================================================================ 整数の部品 }

function StrStarts(const S, Prefix: UnicodeString): Boolean;
begin
  Result := (Length(S) >= Length(Prefix)) and (Copy(S, 1, Length(Prefix)) = Prefix);
end;

function StrEnds(const S, Suffix: UnicodeString): Boolean;
begin
  Result := (Length(S) >= Length(Suffix)) and (Copy(S, Length(S) - Length(Suffix) + 1, Length(Suffix)) = Suffix);
end;

function DigitsToInt(const S: UnicodeString): Int64;
var
  I: Integer;
begin
  Result := 0;
  if Length(S) > 18 then
    Exit;
  for I := 1 to Length(S) do
  begin
    if (S[I] < '0') or (S[I] > '9') then
    begin
      Result := 0;
      Exit;
    end;
    Result := Result * 10 + (Ord(S[I]) - 48);
  end;
end;

function IsAsciiDigits(const S: UnicodeString): Boolean;
var
  I: Integer;
begin
  Result := Length(S) > 0;
  for I := 1 to Length(S) do
    if (S[I] < '0') or (S[I] > '9') then
    begin
      Result := False;
      Exit;
    end;
end;

function CheckI64(X: Int64): Int64;
begin
  if X = Low(Int64) then
    RaiseRange('64 ビットの整数に入りません', BIZCORE_E_INT64_OVERFLOW);
  Result := X;
end;

function CheckLongArg(X: Int64): Int64;
begin
  if X = Low(Int64) then
    RaiseInvalid('64 ビットの最小値は受けません', COM_E_INT64_MIN);
  Result := X;
end;

function CheckRoundMode(Mode: Int64; AllowHalfDown: Boolean): Integer;
begin
  if (Mode < 0) or (Mode > 3) then
    if not (AllowHalfDown and (Mode = 4)) then
      RaiseInvalid('端数処理の番号が不正です', COM_E_BAD_ENUM);
  Result := Integer(Mode);
end;

function AbsU(V: Int64): UInt64;
begin
  if V < 0 then
    Result := UInt64(-(V + 1)) + 1
  else
    Result := UInt64(V);
end;

function RoundDiv(N, D: Int64; Mode: Integer): Int64;
var
  A, Dd, Q, R: UInt64;
  Up: Boolean;
begin
  if D <= 0 then
    RaiseInvalid('割る数が 0 以下です', BIZCORE_E_BAD_DIVISOR);
  if (Mode < 0) or (Mode > 4) then
    RaiseInvalid('端数処理の番号が不正です', COM_E_BAD_ENUM);
  A := AbsU(N);
  Dd := UInt64(D);
  Q := A div Dd;
  R := A mod Dd;
  if (R = 0) or (Mode = ROUND_DOWN) then
    Up := False
  else if Mode = ROUND_UP then
    Up := True
  else
  begin
    // 2r と d の比べ（2r があふれないように、r > d − r で比べる）
    if R <> Dd - R then
      Up := R > Dd - R
    else if Mode = HALF_UP then
      Up := True
    else if Mode = HALF_EVEN then
      Up := (Q mod 2) = 1
    else
      Up := False;
  end;
  if Up then
    Q := Q + 1;
  if Q > UInt64(High(Int64)) then
  begin
    if (N < 0) and (Q = UInt64(High(Int64)) + 1) then
    begin
      Result := Low(Int64);
      Exit;
    end;
    RaiseRange('答えが範囲に入りません', BIZCORE_E_ANSWER_OUT_OF_RANGE);
  end;
  Result := Int64(Q);
  if N < 0 then
    Result := -Result;
end;

function RoundDivBig(const N, D: TBig; Mode: Integer): TBig;
var
  A, Q, R, Tw, Dm, One: TBig;
  Up: Boolean;
  C: Integer;
begin
  if (BigSign(D) <= 0) then
    RaiseInvalid('割る数が 0 以下です', BIZCORE_E_BAD_DIVISOR);
  if (Mode < 0) or (Mode > 4) then
    RaiseInvalid('端数処理の番号が不正です', COM_E_BAD_ENUM);
  A := BigAbs(N);
  BigDivModTrunc(A, D, Q, R);
  if BigIsZero(R) or (Mode = ROUND_DOWN) then
    Up := False
  else if Mode = ROUND_UP then
    Up := True
  else
  begin
    Tw := R + R;
    C := BigCmp(Tw, D);
    if C <> 0 then
      Up := C > 0
    else if Mode = HALF_UP then
      Up := True
    else if Mode = HALF_EVEN then
      Up := (Length(Q.Mag) > 0) and ((Q.Mag[0] and 1) = 1)
    else
      Up := False;
  end;
  Dm := Q;
  if Up then
  begin
    One := BigOf(1);
    Dm := Q + One;
  end;
  if N.Neg then
    Result := -Dm
  else
    Result := Dm;
end;

function MulFits(A, B: Int64; out P: Int64): Boolean;
var
  UA, UB, UP: UInt64;
  Neg: Boolean;
begin
  P := 0;
  Result := True;
  if (A = 0) or (B = 0) then
    Exit;
  Neg := (A < 0) <> (B < 0);
  UA := AbsU(A);
  UB := AbsU(B);
  if UA > UInt64(High(Int64)) div UB then
  begin
    Result := False;
    Exit;
  end;
  UP := UA * UB;
  if Neg then
    P := -Int64(UP)
  else
    P := Int64(UP);
end;

function AddFits(A, B: Int64; out S: Int64): Boolean;
begin
  S := 0;
  if (B > 0) and (A > High(Int64) - B) then
    Result := False
  else if (B < 0) and (A < Low(Int64) - B) then
    Result := False
  else
  begin
    S := A + B;
    Result := True;
  end;
end;

function MulDiv(A, B, C: Int64; Mode: Integer; Limit: Int64): Int64;
var
  P: Int64;
  Big: TBig;
begin
  if C <= 0 then
    RaiseInvalid('割る数が 0 以下です', BIZCORE_E_BAD_DIVISOR);
  if (Mode < 0) or (Mode > 4) then
    RaiseInvalid('端数処理の番号が不正です', COM_E_BAD_ENUM);
  if MulFits(A, B, P) then
    Result := RoundDiv(P, C, Mode)
  else
  begin
    Big := RoundDivBig(BigOf(A) * BigOf(B), BigOf(C), Mode);
    Result := BigToI64(Big);
  end;
  if (Result > Limit) or (Result < -Limit) then
    RaiseRange('答えが範囲に入りません', BIZCORE_E_ANSWER_OUT_OF_RANGE);
end;

function ISqrt64(N: Int64): Int64;
var
  X, Y: UInt64;
  U: UInt64;
begin
  if N < 0 then
    RaiseInvalid('負の数の平方根です', BIZCORE_E_NEGATIVE_SQRT);
  if N = 0 then
  begin
    Result := 0;
    Exit;
  end;
  U := UInt64(N);
  X := UInt64(1) shl 32;
  while True do
  begin
    Y := (X + U div X) div 2;
    if Y >= X then
      Break;
    X := Y;
  end;
  Result := Int64(X);
end;

function Pow10(K: Integer): Int64;
var
  I: Integer;
begin
  if (K < 0) or (K > 18) then
    RaiseRange('桁が大きすぎます', BIZCORE_E_VALUE_TOO_LARGE);
  Result := 1;
  for I := 1 to K do
    Result := Result * 10;
end;

function FloorDiv(A, B: Int64): Int64;
begin
  Result := A div B;
  if (A mod B <> 0) and ((A < 0) <> (B < 0)) then
    Dec(Result);
end;

function FloorMod(A, B: Int64): Int64;
begin
  Result := A - FloorDiv(A, B) * B;
end;

function ParseAsciiInt(const S: UnicodeString; HasLo: Boolean; Lo: Int64; HasHi: Boolean; Hi: Int64;
  const Where: UnicodeString; RangeIsError: Boolean): Int64;
var
  Start, I, Dg: Integer;
  Neg: Boolean;
  Acc: Int64;
begin
  Neg := (Length(S) > 0) and (S[1] = '-');
  if Neg then
    Start := 2
  else
    Start := 1;
  if (Length(S) < Start) or (Length(S) - Start + 1 > 18) then
    RaiseInvalidAt(Where, '整数ではありません', BIZCORE_E_NOT_INTEGER);
  Acc := 0;
  for I := Start to Length(S) do
  begin
    if (S[I] < '0') or (S[I] > '9') then
      RaiseInvalidAt(Where, '整数ではありません', BIZCORE_E_NOT_INTEGER);
    Dg := Ord(S[I]) - Ord('0');
    Acc := Acc * 10 + Dg;
  end;
  if Neg then
    Acc := -Acc;
  Result := Acc;
  if HasLo and (Result < Lo) then
    RaiseInvalidAt(Where, '範囲の外です', BIZCORE_E_INTEGER_NOT_ALLOWED);
  if HasHi and (Result > Hi) then
  begin
    if RangeIsError then
      RaiseRange('範囲の外です', BIZCORE_E_INTEGER_TOO_LARGE);
    RaiseInvalidAt(Where, '範囲の外です', BIZCORE_E_INTEGER_NOT_ALLOWED);
  end;
end;

function ParseInt(const S: UnicodeString; const Where: UnicodeString): Int64;
begin
  Result := ParseAsciiInt(S, False, 0, False, 0, Where, False);
end;

function ParseIntIn(const S: UnicodeString; Lo, Hi: Int64; const Where: UnicodeString): Int64;
begin
  Result := ParseAsciiInt(S, True, Lo, True, Hi, Where, False);
end;

{ ================================================================ 小数 }

{ -?[0-9]+(\.[0-9]+)? に合うか。合えば符号・整数部・小数部を返す }
function SplitDecimal(const S: UnicodeString; out Neg: Boolean; out Ip, Fp: UnicodeString): Boolean;
var
  I, P, N: Integer;
begin
  Result := False;
  Ip := '';
  Fp := '';
  N := Length(S);
  Neg := (N > 0) and (S[1] = '-');
  if Neg then
    P := 2
  else
    P := 1;
  I := P;
  while (I <= N) and (S[I] >= '0') and (S[I] <= '9') do
    Inc(I);
  if I = P then
    Exit;
  Ip := Copy(S, P, I - P);
  if I > N then
  begin
    Result := True;
    Exit;
  end;
  if S[I] <> '.' then
    Exit;
  Inc(I);
  P := I;
  while (I <= N) and (S[I] >= '0') and (S[I] <= '9') do
    Inc(I);
  if (I = P) or (I <= N) then
    Exit;
  Fp := Copy(S, P, I - P);
  Result := True;
end;

function LeadZeroTrimLen(const Ip: UnicodeString): Integer;
var
  I: Integer;
begin
  I := 1;
  while (I <= Length(Ip)) and (Ip[I] = '0') do
    Inc(I);
  Result := Length(Ip) - I + 1;
end;

function ParseDecimal(const S: UnicodeString; Scale: Integer; AllowNeg: Boolean; const Where: UnicodeString;
  MaxIntDigits: Integer): Int64;
var
  Neg: Boolean;
  Ip, Fp, Dg: UnicodeString;
  V: TBig;
  I: Integer;
begin
  if (not SplitDecimal(S, Neg, Ip, Fp)) or (Neg and not AllowNeg) then
    RaiseInvalidAt(Where, '小数ではありません', BIZCORE_E_NOT_DECIMAL);
  if Scale < 0 then
    Scale := 0;
  if Length(Fp) > Scale then
    RaiseInvalidAt(Where, '小数点以下の桁が多すぎます', BIZCORE_E_TOO_MANY_DECIMALS);
  if (MaxIntDigits > 0) and (LeadZeroTrimLen(Ip) > MaxIntDigits) then
    RaiseInvalidAt(Where, '桁が多すぎます', BIZCORE_E_TOO_MANY_INT_DIGITS);
  Dg := Ip + Fp;
  for I := Length(Fp) + 1 to Scale do
    Dg := Dg + '0';
  V := BigFromDigits(Dg);
  if Neg then
    V := -V;
  if not BigFitsI64(V) then
    RaiseInvalidAt(Where, '桁が多すぎます', BIZCORE_E_TOO_MANY_INT_DIGITS);
  Result := BigToI64(V);
end;

function ParseDecimalBig(const S: UnicodeString; Scale: Integer; AllowNeg: Boolean; const Where: UnicodeString;
  MaxIntDigits: Integer): TBig;
var
  Neg: Boolean;
  Ip, Fp, Dg: UnicodeString;
  I: Integer;
begin
  if (not SplitDecimal(S, Neg, Ip, Fp)) or (Neg and not AllowNeg) then
    RaiseInvalidAt(Where, '小数ではありません', BIZCORE_E_NOT_DECIMAL);
  if Scale < 0 then
    Scale := 0;
  if Length(Fp) > Scale then
    RaiseInvalidAt(Where, '小数点以下の桁が多すぎます', BIZCORE_E_TOO_MANY_DECIMALS);
  if (MaxIntDigits > 0) and (LeadZeroTrimLen(Ip) > MaxIntDigits) then
    RaiseInvalidAt(Where, '桁が多すぎます', BIZCORE_E_TOO_MANY_INT_DIGITS);
  Dg := Ip + Fp;
  for I := Length(Fp) + 1 to Scale do
    Dg := Dg + '0';
  Result := BigFromDigits(Dg);
  if Neg then
    Result := -Result;
end;

procedure ParseDecimalParts(const S: UnicodeString; const Where: UnicodeString; out V: TBig; out Scale: Integer);
var
  Neg: Boolean;
  Ip, Fp: UnicodeString;
begin
  if not SplitDecimal(S, Neg, Ip, Fp) then
    RaiseInvalidAt(Where, '小数ではありません', BIZCORE_E_NOT_DECIMAL);
  V := BigFromDigits(Ip + Fp);
  if Neg then
    V := -V;
  Scale := Length(Fp);
end;

function FormatDigits(Neg: Boolean; Digits: UnicodeString; Scale: Integer; Trim: Boolean): UnicodeString;
var
  Dn, IpN, Fn, I: Integer;
  Nonzero: Boolean;
  FPart: UnicodeString;
begin
  Nonzero := False;
  for I := 1 to Length(Digits) do
    if Digits[I] <> '0' then
    begin
      Nonzero := True;
      Break;
    end;
  Result := '';
  if Neg and Nonzero then
    Result := '-';
  if Scale <= 0 then
  begin
    Result := Result + Digits;
    Exit;
  end;
  Dn := Length(Digits);
  while Dn < Scale + 1 do
  begin
    Digits := '0' + Digits;
    Inc(Dn);
  end;
  IpN := Dn - Scale;
  FPart := Copy(Digits, IpN + 1, Scale);
  Fn := Scale;
  if Trim then
    while (Fn > 0) and (FPart[Fn] = '0') do
      Dec(Fn);
  Result := Result + Copy(Digits, 1, IpN);
  if Fn > 0 then
    Result := Result + '.' + Copy(FPart, 1, Fn);
end;

function FormatDecimal(V: Int64; Scale: Integer; Trim: Boolean): UnicodeString;
begin
  Result := FormatDigits(V < 0, UnicodeString(UIntToStr(AbsU(V))), Scale, Trim);
end;

function FormatDecimalBig(const V: TBig; Scale: Integer; Trim: Boolean): UnicodeString;
begin
  Result := FormatDigits(V.Neg, BigToStr(BigAbs(V)), Scale, Trim);
end;

{ ================================================================ spec }

function ParseSpec(const Text: UnicodeString; const Allowed: array of UnicodeString;
  const Required: array of UnicodeString; const Where: UnicodeString): TSpec;
var
  Parts: TUniStringArray;
  P, I, K: Integer;
  Name, Value: UnicodeString;
  Found: Boolean;
begin
  Result.Names := nil;
  Result.Values := nil;
  if Text <> '' then
  begin
    Parts := SplitChar(Text, ';');
    for P := 0 to High(Parts) do
    begin
      if Parts[P] = '' then
        Continue;
      K := IndexOfChar(Parts[P], '=');
      if (K = 0) or (K = 1) then
        RaiseInvalidAt(Where, 'spec の書き方が不正です', BIZCORE_E_SPEC_SYNTAX);
      Name := Copy(Parts[P], 1, K - 1);
      Value := Copy(Parts[P], K + 1, Length(Parts[P]));
      Found := False;
      for I := 0 to High(Allowed) do
        if Allowed[I] = Name then
          Found := True;
      if Found then
        for I := 0 to High(Result.Names) do
          if Result.Names[I] = Name then
            Found := False;
      if not Found then
        RaiseInvalidAt(Name, 'spec の名前が不正です', BIZCORE_E_SPEC_UNKNOWN_NAME);
      SetLength(Result.Names, Length(Result.Names) + 1);
      SetLength(Result.Values, Length(Result.Values) + 1);
      Result.Names[High(Result.Names)] := Name;
      Result.Values[High(Result.Values)] := Value;
    end;
  end;
  for I := 0 to High(Required) do
    if not SpecHas(Result, Required[I]) then
      RaiseInvalidAt(Required[I], 'spec に必要な名前がありません', BIZCORE_E_SPEC_MISSING_NAME);
end;

function ParseSpecAny(const Text: UnicodeString; const Where: UnicodeString): TSpec;
var
  Parts: TUniStringArray;
  P, I, K: Integer;
  Name: UnicodeString;
begin
  Result.Names := nil;
  Result.Values := nil;
  if Text = '' then
    Exit;
  Parts := SplitChar(Text, ';');
  for P := 0 to High(Parts) do
  begin
    if Parts[P] = '' then
      Continue;
    K := IndexOfChar(Parts[P], '=');
    if (K = 0) or (K = 1) then
      RaiseInvalidAt(Where, 'spec の書き方が不正です', BIZCORE_E_SPEC_SYNTAX);
    Name := Copy(Parts[P], 1, K - 1);
    for I := 0 to High(Result.Names) do
      if Result.Names[I] = Name then
        RaiseInvalidAt(Name, 'spec の名前が不正です', BIZCORE_E_SPEC_UNKNOWN_NAME);
    SetLength(Result.Names, Length(Result.Names) + 1);
    SetLength(Result.Values, Length(Result.Values) + 1);
    Result.Names[High(Result.Names)] := Name;
    Result.Values[High(Result.Values)] := Copy(Parts[P], K + 1, Length(Parts[P]));
  end;
end;

function SpecHas(const Sp: TSpec; const Name: UnicodeString): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(Sp.Names) do
    if Sp.Names[I] = Name then
    begin
      Result := True;
      Exit;
    end;
end;

function SpecGet(const Sp: TSpec; const Name: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Sp.Names) do
    if Sp.Names[I] = Name then
    begin
      Result := Sp.Values[I];
      Exit;
    end;
end;

function SpecInt(const Sp: TSpec; const Name: UnicodeString; HasLo: Boolean; Lo: Int64; HasHi: Boolean; Hi: Int64;
  HasDef: Boolean; Def: Int64; RangeIsError: Boolean): Int64;
begin
  if not SpecHas(Sp, Name) then
  begin
    if not HasDef then
      RaiseInvalidAt(Name, 'spec に必要な名前がありません', BIZCORE_E_SPEC_MISSING_NAME);
    Result := Def;
    Exit;
  end;
  Result := ParseAsciiInt(SpecGet(Sp, Name), HasLo, Lo, HasHi, Hi, Name, RangeIsError);
end;

function SpecIntIn(const Sp: TSpec; const Name: UnicodeString; Lo, Hi: Int64): Int64;
begin
  Result := SpecInt(Sp, Name, True, Lo, True, Hi, False, 0, False);
end;

function SpecIntDef(const Sp: TSpec; const Name: UnicodeString; Lo, Hi: Int64; Def: Int64): Int64;
begin
  Result := SpecInt(Sp, Name, True, Lo, True, Hi, True, Def, False);
end;

function SpecDecimal(const Sp: TSpec; const Name: UnicodeString; Scale: Integer; AllowNeg: Boolean;
  HasDef: Boolean; Def: Int64; MaxIntDigits: Integer): Int64;
begin
  if not SpecHas(Sp, Name) then
  begin
    if not HasDef then
      RaiseInvalidAt(Name, 'spec に必要な名前がありません', BIZCORE_E_SPEC_MISSING_NAME);
    Result := Def;
    Exit;
  end;
  Result := ParseDecimal(SpecGet(Sp, Name), Scale, AllowNeg, Name, MaxIntDigits);
end;

{ ================================================================ 表 }

procedure NeedColumns(const Rows: TBizTable; NCols: Integer);
var
  I: Integer;
begin
  for I := 0 to High(Rows) do
    if Length(Rows[I]) <> NCols then
      RaiseShape('表の列の数が ' + IntStr(NCols) + ' ではありません');
end;

procedure NeedColumns2(const Rows: TBizTable; N1, N2: Integer);
var
  I: Integer;
begin
  for I := 0 to High(Rows) do
    if (Length(Rows[I]) <> N1) and (Length(Rows[I]) <> N2) then
      RaiseShape('表の列の数が ' + IntStr(N1) + '・' + IntStr(N2) + ' ではありません');
end;

procedure NeedCount(N, Limit: Int64);
begin
  if N > Limit then
    RaiseRange('件数が多すぎます（' + IntStr(Limit) + ' 件まで）', BIZCORE_E_TOO_MANY_ITEMS);
end;

function FullwidthAsciiToHalf(const S: UnicodeString): UnicodeString;
var
  I: Integer;
  O: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
  begin
    O := Ord(Result[I]);
    if (O >= $FF01) and (O <= $FF5E) then
      Result[I] := WideChar(O - $FEE0)
    else if O = $3000 then
      Result[I] := ' ';
  end;
end;

{ ================================================================ 配列の部品 }

procedure RowAdd(var B: TRowBuf; const R: TUniStringArray);
begin
  if B.N >= Length(B.A) then
  begin
    if Length(B.A) = 0 then
      SetLength(B.A, 16)
    else
      SetLength(B.A, Length(B.A) * 2);
  end;
  B.A[B.N] := R;
  Inc(B.N);
end;

function RowDone(var B: TRowBuf): TBizTable;
begin
  SetLength(B.A, B.N);
  Result := B.A;
end;

procedure StrAdd(var B: TStrBuf; const S: UnicodeString);
begin
  if B.N >= Length(B.A) then
  begin
    if Length(B.A) = 0 then
      SetLength(B.A, 16)
    else
      SetLength(B.A, Length(B.A) * 2);
  end;
  B.A[B.N] := S;
  Inc(B.N);
end;

function StrDone(var B: TStrBuf): TUniStringArray;
begin
  SetLength(B.A, B.N);
  Result := B.A;
end;

procedure I64Add(var B: TI64Buf; V: Int64);
begin
  if B.N >= Length(B.A) then
  begin
    if Length(B.A) = 0 then
      SetLength(B.A, 16)
    else
      SetLength(B.A, Length(B.A) * 2);
  end;
  B.A[B.N] := V;
  Inc(B.N);
end;

function I64Done(var B: TI64Buf): TI64Array;
begin
  SetLength(B.A, B.N);
  Result := B.A;
end;

function Cells(const V: array of UnicodeString): TUniStringArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(V));
  for I := 0 to High(V) do
    Result[I] := V[I];
end;

function SortedIdx(const Xs: TI64Array; Desc: Boolean): TIntArray;
var
  Tmp: TIntArray;

  function Before(A, B: Integer): Boolean;
  begin
    if Desc then
      Result := Xs[A] > Xs[B]
    else
      Result := Xs[A] < Xs[B];
  end;

  procedure MSort(Lo, Hi: Integer);
  var
    Mid, I, J, K: Integer;
  begin
    if Hi - Lo < 1 then
      Exit;
    Mid := (Lo + Hi) div 2;
    MSort(Lo, Mid);
    MSort(Mid + 1, Hi);
    I := Lo;
    J := Mid + 1;
    K := Lo;
    while (I <= Mid) and (J <= Hi) do
    begin
      if Before(Result[J], Result[I]) then
      begin
        Tmp[K] := Result[J];
        Inc(J);
      end
      else
      begin
        Tmp[K] := Result[I];
        Inc(I);
      end;
      Inc(K);
    end;
    while I <= Mid do
    begin
      Tmp[K] := Result[I];
      Inc(I);
      Inc(K);
    end;
    while J <= Hi do
    begin
      Tmp[K] := Result[J];
      Inc(J);
      Inc(K);
    end;
    for K := Lo to Hi do
      Result[K] := Tmp[K];
  end;

var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Xs));
  for I := 0 to High(Xs) do
    Result[I] := I;
  if Length(Xs) < 2 then
    Exit;
  Tmp := nil;
  SetLength(Tmp, Length(Xs));
  MSort(0, High(Xs));
end;

function SortedIdxBig(const Xs: TBigArray; Desc: Boolean): TIntArray;
var
  Tmp: TIntArray;

  function Before(A, B: Integer): Boolean;
  begin
    if Desc then
      Result := BigCmp(Xs[A], Xs[B]) > 0
    else
      Result := BigCmp(Xs[A], Xs[B]) < 0;
  end;

  procedure MSort(Lo, Hi: Integer);
  var
    Mid, I, J, K: Integer;
  begin
    if Hi - Lo < 1 then
      Exit;
    Mid := (Lo + Hi) div 2;
    MSort(Lo, Mid);
    MSort(Mid + 1, Hi);
    I := Lo;
    J := Mid + 1;
    K := Lo;
    while (I <= Mid) and (J <= Hi) do
    begin
      if Before(Result[J], Result[I]) then
      begin
        Tmp[K] := Result[J];
        Inc(J);
      end
      else
      begin
        Tmp[K] := Result[I];
        Inc(I);
      end;
      Inc(K);
    end;
    while I <= Mid do
    begin
      Tmp[K] := Result[I];
      Inc(I);
      Inc(K);
    end;
    while J <= Hi do
    begin
      Tmp[K] := Result[J];
      Inc(J);
      Inc(K);
    end;
    for K := Lo to Hi do
      Result[K] := Tmp[K];
  end;

var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Xs));
  for I := 0 to High(Xs) do
    Result[I] := I;
  if Length(Xs) < 2 then
    Exit;
  Tmp := nil;
  SetLength(Tmp, Length(Xs));
  MSort(0, High(Xs));
end;

function CompareCodePoints(const A, B: UnicodeString): Integer;
var
  I, N: Integer;
  X, Y: Word;
  SurX, SurY: Boolean;
begin
  N := Length(A);
  if Length(B) < N then
    N := Length(B);
  for I := 1 to N do
    if A[I] <> B[I] then
    begin
      X := Ord(A[I]);
      Y := Ord(B[I]);
      SurX := (X >= $D800) and (X <= $DFFF);
      SurY := (Y >= $D800) and (Y <= $DFFF);
      if SurX <> SurY then
      begin
        // 片方だけがサロゲート（U+10000 以上）: サロゲートの方が大きい
        if SurX then
          Result := 1
        else
          Result := -1;
      end
      else if X < Y then
        Result := -1
      else
        Result := 1;
      Exit;
    end;
  if Length(A) = Length(B) then
    Result := 0
  else if Length(A) < Length(B) then
    Result := -1
  else
    Result := 1;
end;

function SortedStrIdx(const Keys: TUniStringArray): TIntArray;
var
  Tmp: TIntArray;

  procedure MSort(Lo, Hi: Integer);
  var
    Mid, I, J, K: Integer;
  begin
    if Hi - Lo < 1 then
      Exit;
    Mid := (Lo + Hi) div 2;
    MSort(Lo, Mid);
    MSort(Mid + 1, Hi);
    I := Lo;
    J := Mid + 1;
    K := Lo;
    while (I <= Mid) and (J <= Hi) do
    begin
      if CompareCodePoints(Keys[Result[J]], Keys[Result[I]]) < 0 then
      begin
        Tmp[K] := Result[J];
        Inc(J);
      end
      else
      begin
        Tmp[K] := Result[I];
        Inc(I);
      end;
      Inc(K);
    end;
    while I <= Mid do
    begin
      Tmp[K] := Result[I];
      Inc(I);
      Inc(K);
    end;
    while J <= Hi do
    begin
      Tmp[K] := Result[J];
      Inc(J);
      Inc(K);
    end;
    for K := Lo to Hi do
      Result[K] := Tmp[K];
  end;

var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Keys));
  for I := 0 to High(Keys) do
    Result[I] := I;
  if Length(Keys) < 2 then
    Exit;
  Tmp := nil;
  SetLength(Tmp, Length(Keys));
  MSort(0, High(Keys));
end;

function GroupKeys(const Keys: TUniStringArray): TGrouping;
var
  Idx: TIntArray;
  I, G: Integer;
  Pos: TI64Array;
  Ord_: TIntArray;
begin
  Idx := SortedStrIdx(Keys);
  Result.Count := 0;
  Result.GroupOf := nil;
  Result.Keys := nil;
  Result.FirstIdx := nil;
  Result.FirstOrder := nil;
  SetLength(Result.GroupOf, Length(Keys));
  SetLength(Result.Keys, Length(Keys));
  SetLength(Result.FirstIdx, Length(Keys));
  G := -1;
  for I := 0 to High(Idx) do
  begin
    if (I = 0) or (CompareCodePoints(Keys[Idx[I]], Keys[Idx[I - 1]]) <> 0) then
    begin
      Inc(G);
      Result.Keys[G] := Keys[Idx[I]];
      Result.FirstIdx[G] := Idx[I];
    end;
    Result.GroupOf[Idx[I]] := G;
  end;
  Result.Count := G + 1;
  SetLength(Result.Keys, Result.Count);
  SetLength(Result.FirstIdx, Result.Count);
  Pos := nil;
  SetLength(Pos, Result.Count);
  for I := 0 to Result.Count - 1 do
    Pos[I] := Result.FirstIdx[I];
  Ord_ := SortedIdx(Pos, False);
  Result.FirstOrder := Ord_;
end;

function FindKey(const Keys: TUniStringArray; const Key: UnicodeString): Integer;
var
  Lo, Hi, Mid, C: Integer;
begin
  Lo := 0;
  Hi := High(Keys);
  while Lo <= Hi do
  begin
    Mid := (Lo + Hi) div 2;
    C := CompareCodePoints(Keys[Mid], Key);
    if C = 0 then
    begin
      Result := Mid;
      Exit;
    end;
    if C < 0 then
      Lo := Mid + 1
    else
      Hi := Mid - 1;
  end;
  Result := -1;
end;

function NullTable: TBizTable;
begin
  Result := nil;
  SetLength(Result, 1);
  SetLength(Result[0], 1);
  Result[0][0] := NULL_STR;
end;

function NullList: TUniStringArray;
begin
  Result := nil;
  SetLength(Result, 1);
  Result[0] := NULL_STR;
end;

{ ================================================================ scaled }

function Ck(const X: TBig): Int64;
begin
  Result := BigToI64(X);
end;

function ParseDec(const S: UnicodeString): TDec;
var
  Neg: Boolean;
  Ip, Fp: UnicodeString;
  V: Int64;
begin
  if not SplitDecimal(S, Neg, Ip, Fp) then
    RaiseInvalid('小数ではありません', BIZCORE_E_NOT_DECIMAL);
  if (Length(Ip) + Length(Fp) > SC_DIG_TOTAL) or (Length(Fp) > SC_DIG_FRAC) then
    RaiseRange('小数の桁が多すぎます', BIZCORE_E_DECIMAL_TOO_LONG);
  V := Ck(BigFromDigits(Ip + Fp));
  if Neg then
    V := -V;
  Result.M := V;
  Result.Sc := Length(Fp);
end;

function SDec(const Sp: TSpec; const Name: UnicodeString): TDec;
begin
  try
    Result := ParseDec(SpecGet(Sp, Name));
  except
    on E: EBizError do
      RaiseInvalidAt(Name, '小数の指定が不正です', BIZCORE_E_BAD_DECIMAL_SPEC);
  end;
end;

function Rescale(M: Int64; Sc, S2: Integer): Int64;
var
  X: TBig;
begin
  if S2 = Sc then
    X := BigOf(M)
  else
    X := BigOf(M) * BigPow10(S2 - Sc);
  if (X >= BigOf(SC_SCALED_MAX)) or (X <= -BigOf(SC_SCALED_MAX)) then
    RaiseRange('値が大きすぎます', BIZCORE_E_VALUE_TOO_LARGE);
  Result := BigToI64(X);
end;

procedure ParseDList(const Items: TUniStringArray; out Xs: TI64Array; out S: Integer; NMax: Integer);
var
  Ps: array of TDec;
  I: Integer;
begin
  Xs := nil;
  S := 0;
  if Length(Items) = 0 then
    Exit;
  SetLength(Ps, Length(Items));
  for I := 0 to High(Items) do
    Ps[I] := ParseDec(Items[I]);
  if Length(Ps) > NMax then
    RaiseRange('件数が多すぎます', BIZCORE_E_TOO_MANY_ITEMS);
  for I := 0 to High(Ps) do
    if Ps[I].Sc > S then
      S := Ps[I].Sc;
  SetLength(Xs, Length(Ps));
  for I := 0 to High(Ps) do
    Xs[I] := Rescale(Ps[I].M, Ps[I].Sc, S);
end;

function Realign(const Xs: TI64Array; S, S2: Integer): TI64Array;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Xs));
  for I := 0 to High(Xs) do
    Result[I] := Rescale(Xs[I], S, S2);
end;

procedure NeedList(N: Integer; NMax: Integer);
begin
  if N > NMax then
    RaiseRange('件数が多すぎます', BIZCORE_E_TOO_MANY_ITEMS);
end;

procedure NeedRows(N: Integer; NMax: Integer);
begin
  if N > NMax then
    RaiseRange('行が多すぎます', BIZCORE_E_TOO_MANY_ROWS);
end;

function FmtDec(M: Int64; Sc: Integer): UnicodeString;
begin
  Result := FmtDecBig(BigOf(M), Sc);
end;

function FmtDecBig(const M: TBig; Sc: Integer): UnicodeString;
var
  Body: UnicodeString;
begin
  Body := BigToStr(BigAbs(M));
  if Sc > 0 then
  begin
    while Length(Body) < Sc + 1 do
      Body := '0' + Body;
    Body := Copy(Body, 1, Length(Body) - Sc) + '.' + Copy(Body, Length(Body) - Sc + 1, Sc);
  end;
  if M.Neg and not BigIsZero(M) then
    Result := '-' + Body
  else
    Result := Body;
end;

function FmtAnsBig(const M: TBig; Sc: Integer): UnicodeString;
begin
  Result := FmtDec(Ck(M), Sc);
end;

function FmtAns(M: Int64; Sc: Integer): UnicodeString;
begin
  Result := FmtDec(CheckI64(M), Sc);
end;

function PMode(Mode: Int64): Integer;
begin
  Result := CheckRoundMode(Mode);
end;

function PDigits(D: Int64): Integer;
begin
  if (D < 0) or (D > SC_DIG_FRAC) then
    RaiseInvalid('桁数が 0〜9 ではありません', BIZCORE_E_BAD_DIGITS);
  Result := Integer(D);
end;

function PRange(V, Lo, Hi: Int64): Int64;
begin
  if (V < Lo) or (V > Hi) then
    RaiseInvalid('範囲の外です', BIZCORE_E_INTEGER_NOT_ALLOWED);
  Result := V;
end;

function DivRoundNock(const Num, Den: TBig; E: Integer; Mode: Integer): TBig;
begin
  if E >= 0 then
    Result := RoundDivBig(Num * BigPow10(E), Den, Mode)
  else
    Result := RoundDivBig(Num, Den * BigPow10(-E), Mode);
end;

function DivRound(const Num, Den: TBig; E: Integer; Mode: Integer): Int64;
begin
  Result := Ck(DivRoundNock(Num, Den, E, Mode));
end;

function ScaledDiv(const Num, Den: TBig; SFrom, D: Integer; Mode: Integer): Int64;
begin
  Result := DivRound(Num, Den, D - SFrom, Mode);
end;

function SqrtRatioRound(const W, D: TBig; E: Integer; Mode: Integer): Int64;
var
  X, R, Lhs, Rhs, T: TBig;
  Exact, Up: Boolean;
  One: TBig;
begin
  One := BigOf(1);
  X := W * BigPow10(2 * E);
  R := BigISqrt(X div D);
  if Mode = 0 then
  begin
    Result := Ck(R);
    Exit;
  end;
  Exact := (R * R * D = X);
  if Mode = 2 then
  begin
    if Exact then
      Result := Ck(R)
    else
      Result := Ck(R + One);
    Exit;
  end;
  Lhs := BigOf(4) * X;
  T := BigOf(2) * R + One;
  Rhs := D * T * T;
  if Mode = 1 then
    Up := Lhs >= Rhs
  else
    Up := (Lhs > Rhs) or ((Lhs = Rhs) and (Length(R.Mag) > 0) and ((R.Mag[0] and 1) = 1));
  if Up then
    Result := Ck(R + One)
  else
    Result := Ck(R);
end;

function PowTen(K: Integer): TBig;
begin
  if (K < 0) or (K > 18) then
    RaiseRange('桁が大きすぎます', BIZCORE_E_VALUE_TOO_LARGE);
  Result := BigPow10(K);
end;

end.
