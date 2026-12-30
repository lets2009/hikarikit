{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 値の検査モジュール（validate。Python 版 hikarikit.validate の Object Pascal 版）。
  値の形・検査の定義による表の検査・重複・参照・列の間・合計の照合。
  依存: HikariKit.Migrate（数のゆれの読み取りなどの部品）・HikariKit.DatesText・HikariKit.Number。仕様は 説明書_入力の検査モジュール.md。 }
unit HikariKit.Validate;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TValueCheck = class
  public
    class function IsInteger(const T: UnicodeString): Boolean;
    class function IsDecimal(const T: UnicodeString; Prec, Scale: Int64): Boolean;
    class function IsDate(const T: UnicodeString; Mode: Int64): Boolean;
    class function IsTime(const T: UnicodeString; Mode: Int64): Boolean;
    class function IsYearMonth(const T: UnicodeString): Boolean;
    class function IsPostal(const T: UnicodeString; Mode: Int64): Boolean;
    class function IsEmail(const T: UnicodeString; Mode: Int64): Boolean;
    class function IsCharset(const T: UnicodeString; Classes: Int64): Boolean;
    class function MatchesMask(const T, Mask: UnicodeString): Boolean;
    class function CompareDecimal(const A, B: UnicodeString): Int64;
  end;

  TRuleCheck = class
  public
    class function Reasons: TBizTable;
    class function CheckValue(const Text, Kind: UnicodeString; const Params: TUniStringArray): Int64;
    class function CheckRules(const Rules: TBizTable): Int64;
  end;

  TTableCheck = class
  public
    class function Check(const Table, Rules: TBizTable; const Options: UnicodeString): TBizTable;
    class function Summary(const Errors: TBizTable): TBizTable;
    class function FindDuplicates(const Table: TBizTable; const Keys: TUniStringArray;
      const Options: UnicodeString): TBizTable;
    class function CheckRef(const Table: TBizTable; const Cols: TUniStringArray; const Ref: TBizTable;
      const RefCols: TUniStringArray; const Options: UnicodeString): TBizTable;
    class function CheckRows(const Table, Rr: TBizTable; const Options: UnicodeString): TBizTable;
    class function CheckSum(const Detail, Totals: TBizTable; const Spec: UnicodeString): TBizTable;
  end;

implementation

uses
  HikariKit.Dates, HikariKit.DatesCalc, HikariKit.DatesText, HikariKit.Number, HikariKit.Migrate, HikariKit.ComErrorCodes, HikariKit.Validate.ErrorCodes;

type
  TReason = record
    Code: Integer;
    Text: UnicodeString;
  end;

const
  REASON_TABLE: array[0..41] of TReason = (
    (Code: 101; Text: '必須項目が空です'),
    (Code: 111; Text: '整数ではありません'),
    (Code: 112; Text: '小数の形（桁数・小数点以下の桁数）が違います'),
    (Code: 113; Text: '日付として読めません'),
    (Code: 114; Text: '時刻として読めません'),
    (Code: 115; Text: '年月として読めません'),
    (Code: 116; Text: '真偽の値として読めません'),
    (Code: 117; Text: '郵便番号の形ではありません'),
    (Code: 118; Text: '電話番号として読めません'),
    (Code: 119; Text: 'メールアドレスの形ではありません'),
    (Code: 120; Text: '使えない文字が含まれています'),
    (Code: 121; Text: 'CP932 で表せない文字が含まれています'),
    (Code: 131; Text: '個人番号として正しくありません'),
    (Code: 132; Text: '法人番号として正しくありません'),
    (Code: 133; Text: '適格請求書発行事業者の登録番号として正しくありません'),
    (Code: 134; Text: 'GTIN（JAN）として正しくありません'),
    (Code: 135; Text: '検査数字（Luhn）が合いません'),
    (Code: 141; Text: '長すぎます'),
    (Code: 142; Text: '短すぎます'),
    (Code: 143; Text: '長さが決まりと違います'),
    (Code: 151; Text: '最小値より小さいです'),
    (Code: 152; Text: '最大値より大きいです'),
    (Code: 153; Text: '日付が早すぎます'),
    (Code: 154; Text: '日付が遅すぎます'),
    (Code: 161; Text: '形式（マスク）に合いません'),
    (Code: 162; Text: '先頭が決まりと違います'),
    (Code: 163; Text: '末尾が決まりと違います'),
    (Code: 171; Text: '選べる値にありません'),
    (Code: 172; Text: '使えない値です'),
    (Code: 181; Text: '前の列が後の列より大きいです'),
    (Code: 182; Text: '前の列が後の列以上です'),
    (Code: 183; Text: '2 つの列が同じではありません'),
    (Code: 184; Text: '2 つの列が同じです'),
    (Code: 185; Text: '値を比べられません'),
    (Code: 186; Text: '合計が各列の和と合いません'),
    (Code: 187; Text: '合計が積と合いません'),
    (Code: 188; Text: '条件の列が決まった値のとき、必須の列が空です'),
    (Code: 189; Text: 'どの列も空です（どれか 1 つは必要）'),
    (Code: 191; Text: '参照先にありません'),
    (Code: 201; Text: '合計が明細の和と合いません'),
    (Code: 202; Text: '明細に対応する合計がありません'),
    (Code: 203; Text: '金額として読めません')
  );

function ReasonOf(Code: Integer): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(REASON_TABLE) do
    if REASON_TABLE[I].Code = Code then
    begin
      Result := REASON_TABLE[I].Text;
      Exit;
    end;
end;

{ ---- 値 1 つの形の検査 ---- }

function DateParts(const T: UnicodeString; Sep: WideChar; out Y, M, D: Int64): Boolean;
var
  Ys, Ms, Ds: UnicodeString;
begin
  Result := False;
  if Sep <> #0 then
  begin
    if (Length(T) <> 10) or (T[5] <> Sep) or (T[8] <> Sep) then
      Exit;
    Ys := Copy(T, 1, 4);
    Ms := Copy(T, 6, 2);
    Ds := Copy(T, 9, 2);
  end
  else
  begin
    if Length(T) <> 8 then
      Exit;
    Ys := Copy(T, 1, 4);
    Ms := Copy(T, 5, 2);
    Ds := Copy(T, 7, 2);
  end;
  if not (IsAsciiDigits(Ys) and IsAsciiDigits(Ms) and IsAsciiDigits(Ds)) then
    Exit;
  Y := DigitsToInt(Ys);
  M := DigitsToInt(Ms);
  D := DigitsToInt(Ds);
  if (Y < 1) or (M < 1) or (M > 12) or (D < 1) or (D > DxDim(Y, Integer(M))) then
    Exit;
  Result := True;
end;

function DateOk(const T: UnicodeString; Sep: WideChar): Boolean;
var
  Y, M, D: Int64;
begin
  Result := DateParts(T, Sep, Y, M, D);
end;

function IsAtext(C: WideChar): Boolean;
begin
  Result := ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or ((C >= '0') and (C <= '9')) or
    (Pos(C, '!#$%&''*+/=?^_`{|}~.-') > 0);
end;

function IsAlnumCh(C: WideChar): Boolean;
begin
  Result := ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z')) or ((C >= '0') and (C <= '9'));
end;

function ClassHas(Bit, O: Integer): Boolean;
begin
  case Bit of
    1: Result := (O >= $30) and (O <= $39);
    2: Result := (O >= $41) and (O <= $5A);
    4: Result := (O >= $61) and (O <= $7A);
    8: Result := (O >= $21) and (O <= $7E) and not (((O >= $30) and (O <= $39)) or ((O >= $41) and (O <= $5A)) or
         ((O >= $61) and (O <= $7A)));
    16: Result := O = $20;
    32: Result := ((O >= $30A1) and (O <= $30F6)) or (O = $30FB) or (O = $30FC);
    64: Result := ((O >= $3041) and (O <= $3096)) or (O = $30FC);
    128: Result := (O >= $FF61) and (O <= $FF9F);
    256: Result := O = $3000;
    512: Result := ((O >= $FF10) and (O <= $FF19)) or ((O >= $FF21) and (O <= $FF3A)) or ((O >= $FF41) and (O <= $FF5A));
  else
    Result := ((O >= $4E00) and (O <= $9FFF)) or ((O >= $3400) and (O <= $4DBF)) or (O = $3005) or (O = $3006);
  end;
end;

type
  TMaskItem = record
    IsCls: Boolean;
    Ch: Integer;
  end;
  TMask = array of TMaskItem;

function MaskParse(const Mask: UnicodeString): TMask;
var
  Cps: TUniCodePoints;
  I, N: Integer;
begin
  Cps := ToCodePoints(Mask);
  Result := nil;
  SetLength(Result, Length(Cps));
  N := 0;
  I := 0;
  while I < Length(Cps) do
  begin
    if Cps[I] = Ord('\') then
    begin
      if I + 1 >= Length(Cps) then
        RaiseInvalid('不正な値です', VALIDATE_E_BAD_MASK);
      Result[N].IsCls := False;
      Result[N].Ch := Cps[I + 1];
      Inc(I, 2);
    end
    else
    begin
      Result[N].IsCls := (Cps[I] < 128) and (Pos(WideChar(Cps[I]), '9AaZN*K') > 0);
      Result[N].Ch := Cps[I];
      Inc(I);
    end;
    Inc(N);
  end;
  SetLength(Result, N);
end;

function MaskOk(const M: TMaskItem; C: Integer): Boolean;
begin
  if not M.IsCls then
  begin
    Result := C = M.Ch;
    Exit;
  end;
  case WideChar(M.Ch) of
    '9': Result := (C >= $30) and (C <= $39);
    'A': Result := (C >= $41) and (C <= $5A);
    'a': Result := (C >= $61) and (C <= $7A);
    'Z': Result := ((C >= $41) and (C <= $5A)) or ((C >= $61) and (C <= $7A));
    'N': Result := ((C >= $30) and (C <= $39)) or ((C >= $41) and (C <= $5A)) or ((C >= $61) and (C <= $7A));
    '*': Result := True;
  else
    Result := ((C >= $30A1) and (C <= $30F6)) or (C = $30FB) or (C = $30FC);
  end;
end;

function DateTextOk(const T: UnicodeString): Boolean;
begin
  Result := True;
  try
    TDateText.ParseDate(T);
  except
    on E: Exception do
      if MigIsCatch(E) then
        Result := False
      else
        raise;
  end;
end;

class function TValueCheck.IsInteger(const T: UnicodeString): Boolean;
var
  Body: UnicodeString;
begin
  if (T <> '') and ((T[1] = '+') or (T[1] = '-')) then
    Body := Copy(T, 2, MaxInt)
  else
    Body := T;
  Result := IsAsciiDigits(Body) and (Length(Body) <= 38);
end;

class function TValueCheck.IsDecimal(const T: UnicodeString; Prec, Scale: Int64): Boolean;
var
  Body, Ip, Fp: UnicodeString;
  P, K: Integer;
  HasDot: Boolean;
begin
  try
    if (Prec < 1) or (Prec > 38) or (Scale < 0) or (Scale > Prec) then
      RaiseInvalid('不正な値です', VALIDATE_E_BAD_DECIMAL_SPEC);
    if (T <> '') and ((T[1] = '+') or (T[1] = '-')) then
      Body := Copy(T, 2, MaxInt)
    else
      Body := T;
    P := Pos('.', Body);
    HasDot := P > 0;
    if HasDot then
    begin
      Ip := Copy(Body, 1, P - 1);
      Fp := Copy(Body, P + 1, MaxInt);
    end
    else
    begin
      Ip := Body;
      Fp := '';
    end;
    Result := False;
    if (not IsAsciiDigits(Ip)) or (HasDot and not IsAsciiDigits(Fp)) then
      Exit;
    K := 1;
    while (K <= Length(Ip)) and (Ip[K] = '0') do
      Inc(K);
    Ip := Copy(Ip, K, MaxInt);
    Result := (Length(Fp) <= Scale) and (Length(Ip) <= Prec - Scale);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_IS_DECIMAL, [T, Prec, Scale]);
      raise;
    end;
  end;
end;

class function TValueCheck.IsDate(const T: UnicodeString; Mode: Int64): Boolean;
begin
  try
    if (Mode < 0) or (Mode > 2) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    if Mode = 2 then
    begin
      Result := DateTextOk(T);
      Exit;
    end;
    if DateOk(T, '-') then
    begin
      Result := True;
      Exit;
    end;
    Result := (Mode = 1) and (DateOk(T, '/') or DateOk(T, #0));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_IS_DATE, [T, Mode]);
      raise;
    end;
  end;
end;

class function TValueCheck.IsTime(const T: UnicodeString; Mode: Int64): Boolean;
var
  N: Integer;
  Hh, Mm, Ss: UnicodeString;
  H, M, S: Int64;
begin
  try
    if (Mode < 0) or (Mode > 2) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    Result := False;
    if Mode = 2 then
      N := 8
    else
      N := 5;
    if (Length(T) <> N) or (T[3] <> ':') or ((Mode = 2) and (T[6] <> ':')) then
      Exit;
    Hh := Copy(T, 1, 2);
    Mm := Copy(T, 4, 2);
    if Mode = 2 then
      Ss := Copy(T, 7, MaxInt)
    else
      Ss := '00';
    if not (IsAsciiDigits(Hh) and IsAsciiDigits(Mm) and IsAsciiDigits(Ss)) then
      Exit;
    H := DigitsToInt(Hh);
    M := DigitsToInt(Mm);
    S := DigitsToInt(Ss);
    if (Mode = 1) and (H = 24) then
    begin
      Result := M = 0;
      Exit;
    end;
    Result := (H <= 23) and (M <= 59) and (S <= 59);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_IS_TIME, [T, Mode]);
      raise;
    end;
  end;
end;

class function TValueCheck.IsYearMonth(const T: UnicodeString): Boolean;
begin
  Result := False;
  if (Length(T) <> 7) or (T[5] <> '-') or (not IsAsciiDigits(Copy(T, 1, 4))) or (not IsAsciiDigits(Copy(T, 6, 2))) then
    Exit;
  Result := (DigitsToInt(Copy(T, 1, 4)) >= 1) and (DigitsToInt(Copy(T, 6, 2)) >= 1) and
    (DigitsToInt(Copy(T, 6, 2)) <= 12);
end;

class function TValueCheck.IsPostal(const T: UnicodeString; Mode: Int64): Boolean;
begin
  try
    if (Mode < 0) or (Mode > 1) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    if (Length(T) = 8) and (T[4] = '-') then
    begin
      Result := IsAsciiDigits(Copy(T, 1, 3)) and IsAsciiDigits(Copy(T, 5, MaxInt));
      Exit;
    end;
    Result := (Mode = 1) and (Length(T) = 7) and IsAsciiDigits(T);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_IS_POSTAL, [T, Mode]);
      raise;
    end;
  end;
end;

class function TValueCheck.IsEmail(const T: UnicodeString; Mode: Int64): Boolean;
var
  Cnt, At, I, J: Integer;
  Local, Domain, Lb: UnicodeString;
  Labels: TUniStringArray;
begin
  try
    if (Mode < 0) or (Mode > 1) then
      RaiseInvalid('不正な値です', COM_E_BAD_ENUM);
    Result := False;
    Cnt := 0;
    At := 0;
    for I := 1 to Length(T) do
      if T[I] = '@' then
      begin
        Inc(Cnt);
        At := I;
      end;
    if (CodePointCount(T) > 254) or (Cnt <> 1) then
      Exit;
    Local := Copy(T, 1, At - 1);
    Domain := Copy(T, At + 1, MaxInt);
    if (CodePointCount(Local) < 1) or (CodePointCount(Local) > 64) then
      Exit;
    for I := 1 to Length(Local) do
      if not IsAtext(Local[I]) then
        Exit;
    if (Mode = 0) and ((Local[1] = '.') or (Local[Length(Local)] = '.') or (Pos('..', Local) > 0)) then
      Exit;
    Labels := SplitChar(Domain, '.');
    if Length(Labels) < 2 then
      Exit;
    for J := 0 to High(Labels) do
    begin
      Lb := Labels[J];
      if (CodePointCount(Lb) < 1) or (CodePointCount(Lb) > 63) or (Lb[1] = '-') or (Lb[Length(Lb)] = '-') then
        Exit;
      for I := 1 to Length(Lb) do
        if (not IsAlnumCh(Lb[I])) and (Lb[I] <> '-') then
          Exit;
    end;
    Result := not IsAsciiDigits(Labels[High(Labels)]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_IS_EMAIL, [T, Mode]);
      raise;
    end;
  end;
end;

class function TValueCheck.IsCharset(const T: UnicodeString; Classes: Int64): Boolean;
var
  Cps: TUniCodePoints;
  I, B: Integer;
  Ok: Boolean;
begin
  try
    if (Classes < 1) or (Classes > 2047) then
      RaiseInvalid('不正な値です', VALIDATE_E_BAD_CHARSET_CLASSES);
    Cps := ToCodePoints(T);
    Result := True;
    for I := 0 to High(Cps) do
    begin
      Ok := False;
      B := 1;
      while B <= 1024 do
      begin
        if ((Classes and B) <> 0) and ClassHas(B, Cps[I]) then
        begin
          Ok := True;
          Break;
        end;
        B := B * 2;
      end;
      if not Ok then
      begin
        Result := False;
        Exit;
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_IS_CHARSET, [T, Classes]);
      raise;
    end;
  end;
end;

class function TValueCheck.MatchesMask(const T, Mask: UnicodeString): Boolean;
var
  M: TMask;
  Cps: TUniCodePoints;
  I: Integer;
begin
  try
    M := MaskParse(Mask);
    if Length(M) = 0 then
      RaiseInvalid('不正な値です', VALIDATE_E_BAD_MASK);
    Cps := ToCodePoints(T);
    Result := False;
    if Length(Cps) <> Length(M) then
      Exit;
    for I := 0 to High(M) do
      if not MaskOk(M[I], Cps[I]) then
        Exit;
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_MATCHES_MASK, [T, Mask]);
      raise;
    end;
  end;
end;

class function TValueCheck.CompareDecimal(const A, B: UnicodeString): Int64;
var
  Va, Vb: TBig;
  Sa, Sb: Integer;
begin
  try
    MigReadNumber(A, 0, Va, Sa);
    MigReadNumber(B, 0, Vb, Sb);
    Result := MigDecCmp(Va, Sa, Vb, Sb);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_VALUE_COMPARE_DECIMAL, [A, B]);
      raise;
    end;
  end;
end;

{ ---- 検査の種類（規則） ---- }

type
  TRuleKind = (rkRequired, rkInt, rkDecimal, rkDate, rkTime, rkYearMonth, rkBool, rkPostal, rkPhone, rkEmail,
    rkCharset, rkCp932, rkMyNumber, rkCorpNo, rkInvoice, rkGtin, rkLuhn, rkMaxLen, rkMinLen, rkLen, rkMin, rkMax,
    rkDateMin, rkDateMax, rkMask, rkPrefix, rkSuffix, rkIn, rkNotIn);

  TRuleParams = record
    Ints: array of Int64;
    Str: UnicodeString;
    List: TUniStringArray;
    Dv: TBig;
    Ds: Integer;
  end;

  TRuleDef = record
    Name: UnicodeString;
    Kind: TRuleKind;
    Reason: Integer;
  end;

const
  RULE_NAMES: array[0..28] of TRuleDef = (
    (Name: 'required'; Kind: rkRequired; Reason: 101),
    (Name: 'int'; Kind: rkInt; Reason: 111),
    (Name: 'decimal'; Kind: rkDecimal; Reason: 112),
    (Name: 'date'; Kind: rkDate; Reason: 113),
    (Name: 'time'; Kind: rkTime; Reason: 114),
    (Name: 'yearmonth'; Kind: rkYearMonth; Reason: 115),
    (Name: 'bool'; Kind: rkBool; Reason: 116),
    (Name: 'postal'; Kind: rkPostal; Reason: 117),
    (Name: 'phone'; Kind: rkPhone; Reason: 118),
    (Name: 'email'; Kind: rkEmail; Reason: 119),
    (Name: 'charset'; Kind: rkCharset; Reason: 120),
    (Name: 'cp932'; Kind: rkCp932; Reason: 121),
    (Name: 'mynumber'; Kind: rkMyNumber; Reason: 131),
    (Name: 'corpno'; Kind: rkCorpNo; Reason: 132),
    (Name: 'invoice'; Kind: rkInvoice; Reason: 133),
    (Name: 'gtin'; Kind: rkGtin; Reason: 134),
    (Name: 'luhn'; Kind: rkLuhn; Reason: 135),
    (Name: 'maxlen'; Kind: rkMaxLen; Reason: 141),
    (Name: 'minlen'; Kind: rkMinLen; Reason: 142),
    (Name: 'len'; Kind: rkLen; Reason: 143),
    (Name: 'min'; Kind: rkMin; Reason: 151),
    (Name: 'max'; Kind: rkMax; Reason: 152),
    (Name: 'datemin'; Kind: rkDateMin; Reason: 153),
    (Name: 'datemax'; Kind: rkDateMax; Reason: 154),
    (Name: 'mask'; Kind: rkMask; Reason: 161),
    (Name: 'prefix'; Kind: rkPrefix; Reason: 162),
    (Name: 'suffix'; Kind: rkSuffix; Reason: 163),
    (Name: 'in'; Kind: rkIn; Reason: 171),
    (Name: 'notin'; Kind: rkNotIn; Reason: 172));

function FindRule(const Name: UnicodeString): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(RULE_NAMES) do
    if RULE_NAMES[I].Name = Name then
    begin
      Result := I;
      Exit;
    end;
end;

procedure IntParam(const P: array of UnicodeString; I: Integer; Lo, Hi: Int64; HasDef: Boolean; Def: Int64;
  var Dest: TRuleParams);
begin
  SetLength(Dest.Ints, Length(Dest.Ints) + 1);
  if I >= Length(P) then
  begin
    if not HasDef then
      RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
    Dest.Ints[High(Dest.Ints)] := Def;
    Exit;
  end;
  if (not IsAsciiDigits(P[I])) or (Length(P[I]) > 9) or (DigitsToInt(P[I]) < Lo) or (DigitsToInt(P[I]) > Hi) then
    RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
  Dest.Ints[High(Dest.Ints)] := DigitsToInt(P[I]);
end;

function NormRuleParams(Idx: Integer; const Params: array of UnicodeString): TRuleParams;
var
  Y, M, D: Int64;
  I: Integer;
begin
  if Idx < 0 then
    RaiseInvalid('不正な値です', VALIDATE_E_UNKNOWN_RULE);
  Result.Ints := nil;
  Result.List := nil;
  Result.Str := '';
  Result.Dv := BigOf(0);
  Result.Ds := 0;
  case RULE_NAMES[Idx].Kind of
    rkIn, rkNotIn:
      begin
        if Length(Params) = 0 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        SetLength(Result.List, Length(Params));
        for I := 0 to High(Params) do
          Result.List[I] := Params[I];
        Exit;
      end;
    rkRequired, rkInt, rkYearMonth, rkBool, rkPhone, rkCp932, rkMyNumber, rkCorpNo, rkInvoice, rkGtin, rkLuhn:
      if Length(Params) > 0 then
        RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
    rkDecimal:
      begin
        if Length(Params) > 2 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        IntParam(Params, 0, 1, 38, False, 0, Result);
        IntParam(Params, 1, 0, 38, False, 0, Result);
        if Result.Ints[1] > Result.Ints[0] then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
      end;
    rkDate, rkTime:
      begin
        if Length(Params) > 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        IntParam(Params, 0, 0, 2, True, 0, Result);
      end;
    rkPostal, rkEmail:
      begin
        if Length(Params) > 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        IntParam(Params, 0, 0, 1, True, 0, Result);
      end;
    rkCharset:
      begin
        if Length(Params) > 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        IntParam(Params, 0, 1, 2047, False, 0, Result);
      end;
    rkMaxLen, rkMinLen, rkLen:
      begin
        if Length(Params) > 2 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        IntParam(Params, 0, 0, MIG_MAX_LEN, False, 0, Result);
        IntParam(Params, 1, 0, 2, True, 0, Result);
      end;
    rkMin, rkMax:
      begin
        if Length(Params) > 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        if Length(Params) < 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        MigReadNumber(Params[0], 0, Result.Dv, Result.Ds);
      end;
    rkDateMin, rkDateMax:
      begin
        if Length(Params) > 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        if Length(Params) < 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        if not DateParts(Params[0], '-', Y, M, D) then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        Result.Str := Params[0];
      end;
    rkMask:
      begin
        if Length(Params) > 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        if Length(Params) < 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        MaskParse(Params[0]);
        if Params[0] = '' then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_MASK);
        Result.Str := Params[0];
      end;
    rkPrefix, rkSuffix:
      begin
        if Length(Params) > 1 then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        if (Length(Params) < 1) or (Params[0] = '') then
          RaiseInvalid('不正な値です', VALIDATE_E_BAD_RULE_PARAM);
        Result.Str := Params[0];
      end;
  end;
end;

function LenOf(const V: UnicodeString; Unit_: Integer; out Len: Int64): Boolean;
begin
  Result := True;
  try
    Len := MigTextLength(V, Unit_);
  except
    on E: Exception do
      if MigIsCatch(E) then
      begin
        Len := 0;
        Result := False;
      end
      else
        raise;
  end;
end;

function DateIso(const V: UnicodeString; out Iso: UnicodeString): Boolean;
begin
  Result := True;
  try
    Iso := DxFmtDate(DxOrdOf(TDateText.ParseDate(MigStrip(V))));
  except
    on E: Exception do
      if MigIsCatch(E) then
      begin
        Iso := '';
        Result := False;
      end
      else
        raise;
  end;
end;

function BoolOk(const V: UnicodeString): Boolean;
begin
  Result := False;
  try
    Result := MigParseBool(V) >= 0;
  except
    on E: Exception do
      if not MigIsCatch(E) then
        raise;
  end;
end;

{ 数の比べ。比べられなければ 2 }
function NumCmp(const V: UnicodeString; const Bv: TBig; Bs: Integer): Integer;
var
  X: TBig;
  S: Integer;
begin
  Result := 2;
  try
    MigReadNumber(V, 0, X, S);
    Result := MigDecCmp(X, S, Bv, Bs);
  except
    on E: Exception do
      if not MigIsCatch(E) then
        raise;
  end;
end;

function RunRule(Idx: Integer; const V: UnicodeString; const P: TRuleParams): Boolean;
var
  Len: Int64;
  Iso: UnicodeString;
  I: Integer;
  C: Integer;
begin
  Result := False;
  case RULE_NAMES[Idx].Kind of
    rkRequired: Result := False;
    rkInt: Result := TValueCheck.IsInteger(V);
    rkDecimal: Result := TValueCheck.IsDecimal(V, P.Ints[0], P.Ints[1]);
    rkDate: Result := TValueCheck.IsDate(V, P.Ints[0]);
    rkTime: Result := TValueCheck.IsTime(V, P.Ints[0]);
    rkYearMonth: Result := TValueCheck.IsYearMonth(V);
    rkBool: Result := BoolOk(V);
    rkPostal: Result := TValueCheck.IsPostal(V, P.Ints[0]);
    rkPhone: Result := TPhoneNumbers.IsValidPhone(V);
    rkEmail: Result := TValueCheck.IsEmail(V, P.Ints[0]);
    rkCharset: Result := TValueCheck.IsCharset(V, P.Ints[0]);
    rkCp932: Result := LenOf(V, 1, Len);
    rkMyNumber: Result := TCheckDigits.IsValidMyNumber(V);
    rkCorpNo: Result := TCheckDigits.IsValidCorporateNumber(V);
    rkInvoice: Result := TCheckDigits.IsValidInvoiceNumber(V);
    rkGtin: Result := TCheckDigits.IsValidGtin(V);
    rkLuhn: Result := TCheckDigits.IsValidLuhn(V);
    rkMaxLen: Result := LenOf(V, Integer(P.Ints[1]), Len) and (Len <= P.Ints[0]);
    rkMinLen: Result := LenOf(V, Integer(P.Ints[1]), Len) and (Len >= P.Ints[0]);
    rkLen: Result := LenOf(V, Integer(P.Ints[1]), Len) and (Len = P.Ints[0]);
    rkMin:
      begin
        C := NumCmp(V, P.Dv, P.Ds);
        Result := (C = 0) or (C = 1);
      end;
    rkMax:
      begin
        C := NumCmp(V, P.Dv, P.Ds);
        Result := (C = 0) or (C = -1);
      end;
    rkDateMin: Result := DateIso(V, Iso) and (CmpStr(Iso, P.Str) >= 0);
    rkDateMax: Result := DateIso(V, Iso) and (CmpStr(Iso, P.Str) <= 0);
    rkMask: Result := TValueCheck.MatchesMask(V, P.Str);
    rkPrefix: Result := StrStarts(V, P.Str);
    rkSuffix: Result := StrEnds(V, P.Str);
    rkIn:
      for I := 0 to High(P.List) do
        if P.List[I] = V then
          Result := True;
    rkNotIn:
      begin
        Result := True;
        for I := 0 to High(P.List) do
          if P.List[I] = V then
            Result := False;
      end;
  end;
end;

{ 規則を実行する。このモジュールの例外・日付の例外は不合格にする }
function RunRuleSafe(Idx: Integer; const V: UnicodeString; const P: TRuleParams): Boolean;
begin
  try
    Result := RunRule(Idx, V, P);
  except
    on E: Exception do
      if MigIsCatch(E) then
        Result := False
      else
        raise;
  end;
end;

type
  TRuleRef = record
    Idx: Integer;
    P: TRuleParams;
  end;
  TColRules = record
    Col: Integer;
    Rules: array of TRuleRef;
  end;
  TColRulesArr = array of TColRules;

function PrepRules(const Rules: TBizTable): TColRulesArr;
var
  I, J, K, Col, N: Integer;
  R: TUniStringArray;
  W: UnicodeString;
  Ps: array of UnicodeString;
  P: TRuleParams;
  Idx: Integer;
  Ok: Boolean;
  ErrCode: UnicodeString;
  Tmp: TColRules;
begin
  ErrCode := '';
  if Length(Rules) > 10000 then
    RaiseRange('範囲の外です', VALIDATE_E_TOO_MANY_RULES);
  Result := nil;
  N := 0;
  for I := 1 to Length(Rules) do
  begin
    R := Rules[I - 1];
    W := 'rules:' + IntStr(I);
    if (Length(R) < 2) or (not IsAsciiDigits(R[0])) or (Length(R[0]) > 4) or (R[0][1] = '0') or
      (DigitsToInt(R[0]) > MIG_MAX_COLS) then
      RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
    Ps := nil;
    SetLength(Ps, Length(R) - 2);
    for J := 2 to High(R) do
      Ps[J - 2] := R[J];
    Ok := True;
    Idx := FindRule(R[1]);
    try
      P := NormRuleParams(Idx, Ps);
    except
      on E: Exception do
        if MigIsCatch(E) then
        begin
          Ok := False;
          // INVALID の誤りは番号を引き継ぐ。RANGE・PARSE（数の読み取り）は種類が変わるので、この行の番号にする
          if (E is EHikariKitError) and (EHikariKitError(E).Kind = ukInvalid) then
            ErrCode := EHikariKitError(E).ErrorCode
          else
            ErrCode := VALIDATE_E_BAD_RULE_ROW;
        end
        else
          raise;
    end;
    if not Ok then
      RaiseInvalidAt(W, '不正な値です', ErrCode);
    Col := Integer(DigitsToInt(R[0]));
    K := -1;
    for J := 0 to N - 1 do
      if Result[J].Col = Col then
        K := J;
    if K < 0 then
    begin
      SetLength(Result, N + 1);
      Result[N].Col := Col;
      Result[N].Rules := nil;
      K := N;
      Inc(N);
    end;
    SetLength(Result[K].Rules, Length(Result[K].Rules) + 1);
    Result[K].Rules[High(Result[K].Rules)].Idx := Idx;
    Result[K].Rules[High(Result[K].Rules)].P := P;
  end;
  // 列番号の昇順
  for I := 1 to N - 1 do
  begin
    Tmp := Result[I];
    J := I - 1;
    while (J >= 0) and (Result[J].Col > Tmp.Col) do
    begin
      Result[J + 1] := Result[J];
      Dec(J);
    end;
    Result[J + 1] := Tmp;
  end;
end;

class function TRuleCheck.Reasons: TBizTable;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(REASON_TABLE));
  for I := 0 to High(REASON_TABLE) do
  begin
    SetLength(Result[I], 2);
    Result[I][0] := IntStr(REASON_TABLE[I].Code);
    Result[I][1] := REASON_TABLE[I].Text;
  end;
end;

class function TRuleCheck.CheckValue(const Text, Kind: UnicodeString; const Params: TUniStringArray): Int64;
var
  Idx: Integer;
  P: TRuleParams;
  Ok: Boolean;
begin
  try
    Idx := FindRule(Kind);
    P := NormRuleParams(Idx, Params);
    if RULE_NAMES[Idx].Kind = rkRequired then
    begin
      if MigStrip(Text) = '' then
        Result := 101
      else
        Result := 0;
      Exit;
    end;
    if MigStrip(Text) = '' then
    begin
      Result := 0;
      Exit;
    end;
    Ok := RunRuleSafe(Idx, Text, P);
    if Ok then
      Result := 0
    else
      Result := RULE_NAMES[Idx].Reason;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RULE_CHECK_VALUE, [Text, Kind, LkCount(Length(Params))]);
      raise;
    end;
  end;
end;

class function TRuleCheck.CheckRules(const Rules: TBizTable): Int64;
begin
  try
    PrepRules(Rules);
    Result := Length(Rules);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_RULE_CHECK_RULES, [LkCount(Length(Rules))]);
      raise;
    end;
  end;
end;

{ ---- 表の検査 ---- }

procedure CheckOpts(const Options: UnicodeString; out Header, Trim, Nulls, AllF: Boolean; out MaxE: Int64);
var
  O: TSpec;
begin
  O := ParseSpec(Options, ['header', 'trim', 'nulls', 'all', 'max_errors'], []);
  Header := MigOptInt(O, 'header', 0, 1, 0) = 1;
  Trim := MigOptInt(O, 'trim', 0, 1, 0) = 1;
  Nulls := MigOptInt(O, 'nulls', 0, 1, 0) = 1;
  AllF := MigOptInt(O, 'all', 0, 1, 0) = 1;
  MaxE := MigOptInt(O, 'max_errors', 1, 10000000, 1000000);
end;

class function TTableCheck.Check(const Table, Rules: TBizTable; const Options: UnicodeString): TBizTable;
var
  Header, Trim, Nulls, AllF, Blank, Bad: Boolean;
  MaxE: Int64;
  Cols: TColRulesArr;
  RI, CI, K, N, Code: Integer;
  Raw, V: UnicodeString;
  Row: TUniStringArray;
begin
  try
    CheckOpts(Options, Header, Trim, Nulls, AllF, MaxE);
    Cols := PrepRules(Rules);
    MigCheckTable(Table);
    Result := nil;
    N := 0;
    for RI := 1 to Length(Table) do
    begin
      if Header and (RI = 1) then
        Continue;
      Row := Table[RI - 1];
      for CI := 0 to High(Cols) do
      begin
        Raw := MigCell(Row, Cols[CI].Col);
        if Trim then
          V := MigStrip(Raw)
        else
          V := Raw;
        if Nulls then
          Blank := MigIsBlank(V)
        else
          Blank := MigStrip(V) = '';
        for K := 0 to High(Cols[CI].Rules) do
        begin
          Code := RULE_NAMES[Cols[CI].Rules[K].Idx].Reason;
          if RULE_NAMES[Cols[CI].Rules[K].Idx].Kind = rkRequired then
            Bad := Blank
          else if Blank then
            Continue
          else
            Bad := not RunRuleSafe(Cols[CI].Rules[K].Idx, V, Cols[CI].Rules[K].P);
          if Bad then
          begin
            if N >= Length(Result) then
              SetLength(Result, N * 2 + 8);
            SetLength(Result[N], 5);
            Result[N][0] := IntStr(RI);
            Result[N][1] := IntStr(Cols[CI].Col);
            Result[N][2] := IntStr(Code);
            Result[N][3] := ReasonOf(Code);
            Result[N][4] := Raw;
            Inc(N);
            if N >= MaxE then
            begin
              SetLength(Result, N);
              Exit;
            end;
            if not AllF then
              Break;
            if RULE_NAMES[Cols[CI].Rules[K].Idx].Kind = rkRequired then
              Break;
          end;
        end;
      end;
    end;
    SetLength(Result, N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TABLE_CHECK, [LkCount(Length(Table)), LkCount(Length(Rules)), Options]);
      raise;
    end;
  end;
end;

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
  TNumKeyCtx = record
    Keys: TStrIndex;
  end;

function CmpNumKey(Ctx: Pointer; A, B: Integer): Integer;
var
  X, Y: UnicodeString;
begin
  X := TStrIndex(Ctx).Key(A);
  Y := TStrIndex(Ctx).Key(B);
  if Length(X) <> Length(Y) then
    Result := Length(X) - Length(Y)
  else
    Result := CmpStr(X, Y);
end;

class function TTableCheck.Summary(const Errors: TBizTable): TBizTable;
var
  I, K, N, Code: Integer;
  Idx: TStrIndex;
  Cnt: array of Integer;
  Added: Boolean;
  Order: TIntList;
begin
  try
    NeedColumns(Errors, 5);
    for I := 0 to High(Errors) do
      if not IsAsciiDigits(Errors[I][2]) then
        RaiseInvalid('不正な値です', VALIDATE_E_BAD_ERROR_LIST);
    Idx := TStrIndex.Create;
    try
      for I := 0 to High(Errors) do
      begin
        K := Idx.Add(NumNorm(Errors[I][2]), Added);
        if Added then
          SetLength(Cnt, K + 1);
        Inc(Cnt[K]);
      end;
      Order := IdentityList(Idx.Count);
      StableSort(Order, Idx, CmpNumKey);
      Result := nil;
      SetLength(Result, Idx.Count);
      for N := 0 to High(Order) do
      begin
        K := Order[N];
        SetLength(Result[N], 3);
        Result[N][0] := Idx.Key(K);
        if Length(Idx.Key(K)) <= 4 then
          Code := Integer(DigitsToInt(Idx.Key(K)))
        else
          Code := -1;
        Result[N][1] := ReasonOf(Code);
        Result[N][2] := IntStr(Cnt[K]);
      end;
    finally
      Idx.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TABLE_SUMMARY, [LkCount(Length(Errors))]);
      raise;
    end;
  end;
end;

function KeyCols(const Cols: TUniStringArray): TIntList;
var
  I, J: Integer;
begin
  if (Length(Cols) = 0) or (Length(Cols) > 20) then
    RaiseInvalid('不正な値です', VALIDATE_E_BAD_KEY_COLUMNS);
  Result := nil;
  SetLength(Result, Length(Cols));
  for I := 0 to High(Cols) do
  begin
    if (not IsAsciiDigits(Cols[I])) or (Length(Cols[I]) > 4) or (Cols[I][1] = '0') or
      (DigitsToInt(Cols[I]) > MIG_MAX_COLS) then
      RaiseInvalid('不正な値です', VALIDATE_E_BAD_KEY_COLUMNS);
    for J := 0 to I - 1 do
      if Result[J] = DigitsToInt(Cols[I]) then
        RaiseInvalid('不正な値です', VALIDATE_E_BAD_KEY_COLUMNS);
    Result[I] := Integer(DigitsToInt(Cols[I]));
  end;
end;

function TupleKey(const Cs: TUniStringArray; Fold: Integer): UnicodeString;
var
  I: Integer;
  F: UnicodeString;
begin
  Result := '';
  for I := 0 to High(Cs) do
  begin
    F := MigFoldKey(Cs[I], Fold);
    Result := Result + IntStr(Length(F)) + ':' + F;
  end;
end;

function AllBlank(const Cs: TUniStringArray): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to High(Cs) do
    if MigStrip(Cs[I]) <> '' then
    begin
      Result := False;
      Exit;
    end;
end;

class function TTableCheck.FindDuplicates(const Table: TBizTable; const Keys: TUniStringArray;
  const Options: UnicodeString): TBizTable;
var
  O: TSpec;
  Header, Skip: Boolean;
  Fold: Int64;
  Kc, Rows: TIntList;
  Seen: TStrIndex;
  FirstRow: array of Integer;
  I, J, K, N: Integer;
  Cs: TUniStringArray;
  Added: Boolean;
begin
  try
    O := ParseSpec(Options, ['header', 'fold', 'skip_blank'], []);
    Header := MigOptInt(O, 'header', 0, 1, 0) = 1;
    Fold := MigOptInt(O, 'fold', 0, 7, 0);
    Skip := MigOptInt(O, 'skip_blank', 0, 1, 0) = 1;
    Kc := KeyCols(Keys);
    Rows := MigDataRows(Table, Header);
    Seen := TStrIndex.Create;
    try
      Result := nil;
      N := 0;
      for I := 0 to High(Rows) do
      begin
        SetLength(Cs, Length(Kc));
        for J := 0 to High(Kc) do
          Cs[J] := MigCell(Table[Rows[I]], Kc[J]);
        if Skip and AllBlank(Cs) then
          Continue;
        K := Seen.Add(TupleKey(Cs, Integer(Fold)), Added);
        if Added then
        begin
          SetLength(FirstRow, K + 1);
          FirstRow[K] := Rows[I] + 1;
        end
        else
        begin
          SetLength(Result, N + 1);
          SetLength(Result[N], 2 + Length(Cs));
          Result[N][0] := IntStr(Rows[I] + 1);
          Result[N][1] := IntStr(FirstRow[K]);
          for J := 0 to High(Cs) do
            Result[N][2 + J] := Cs[J];
          Inc(N);
        end;
      end;
    finally
      Seen.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TABLE_FIND_DUPLICATES, [LkCount(Length(Table)), LkCount(Length(Keys)), Options]);
      raise;
    end;
  end;
end;

function JoinInts(const L: TIntList; const Sep: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(L) do
  begin
    if I > 0 then
      Result := Result + Sep;
    Result := Result + IntStr(L[I]);
  end;
end;

function JoinStrs(const L: TUniStringArray; const Sep: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(L) do
  begin
    if I > 0 then
      Result := Result + Sep;
    Result := Result + L[I];
  end;
end;

class function TTableCheck.CheckRef(const Table: TBizTable; const Cols: TUniStringArray; const Ref: TBizTable;
  const RefCols: TUniStringArray; const Options: UnicodeString): TBizTable;
var
  O: TSpec;
  Header, RHeader, Skip: Boolean;
  Fold: Int64;
  Kc, Rc, Rows, RRows: TIntList;
  Keys: TStrIndex;
  I, J, N: Integer;
  Cs: TUniStringArray;
  Added: Boolean;
begin
  try
    O := ParseSpec(Options, ['header', 'ref_header', 'fold', 'skip_blank'], []);
    Header := MigOptInt(O, 'header', 0, 1, 0) = 1;
    RHeader := MigOptInt(O, 'ref_header', 0, 1, 0) = 1;
    Fold := MigOptInt(O, 'fold', 0, 7, 0);
    Skip := MigOptInt(O, 'skip_blank', 0, 1, 1) = 1;
    Kc := KeyCols(Cols);
    Rc := KeyCols(RefCols);
    if Length(Kc) <> Length(Rc) then
      RaiseInvalid('不正な値です', VALIDATE_E_KEY_COLUMN_COUNT_MISMATCH);
    Keys := TStrIndex.Create;
    try
      RRows := MigDataRows(Ref, RHeader);
      for I := 0 to High(RRows) do
      begin
        SetLength(Cs, Length(Rc));
        for J := 0 to High(Rc) do
          Cs[J] := MigCell(Ref[RRows[I]], Rc[J]);
        Keys.Add(TupleKey(Cs, Integer(Fold)), Added);
      end;
      Rows := MigDataRows(Table, Header);
      Result := nil;
      N := 0;
      for I := 0 to High(Rows) do
      begin
        SetLength(Cs, Length(Kc));
        for J := 0 to High(Kc) do
          Cs[J] := MigCell(Table[Rows[I]], Kc[J]);
        if Skip and AllBlank(Cs) then
          Continue;
        if Keys.Find(TupleKey(Cs, Integer(Fold))) < 0 then
        begin
          SetLength(Result, N + 1);
          SetLength(Result[N], 5);
          Result[N][0] := IntStr(Rows[I] + 1);
          Result[N][1] := JoinInts(Kc, '+');
          Result[N][2] := '191';
          Result[N][3] := ReasonOf(191);
          Result[N][4] := JoinStrs(Cs, ',');
          Inc(N);
        end;
      end;
    finally
      Keys.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TABLE_CHECK_REF, [LkCount(Length(Table)), LkCount(Length(Cols)), LkCount(Length(Ref)), LkCount(Length(RefCols)), Options]);
      raise;
    end;
  end;
end;

type
  TRowRule = record
    Kind: UnicodeString;
    Cols: TIntList;
    Extra: UnicodeString;
  end;
  TRowRules = array of TRowRule;

function PrepRowRules(const Rr: TBizTable): TRowRules;
var
  I, J: Integer;
  R: TUniStringArray;
  W, K: UnicodeString;
  Res: TRowRules;

  function Col(const X: UnicodeString): Integer;
  begin
    if (not IsAsciiDigits(X)) or (Length(X) > 4) or (X[1] = '0') or (DigitsToInt(X) > MIG_MAX_COLS) then
      RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
    Result := Integer(DigitsToInt(X));
  end;

  function IsKind(const S: UnicodeString): Boolean;
  begin
    Result := (S = 'le') or (S = 'lt') or (S = 'eq') or (S = 'ne') or (S = 'sumeq') or (S = 'prodeq') or
      (S = 'reqif') or (S = 'reqany');
  end;

begin
  if Length(Rr) > 10000 then
    RaiseRange('範囲の外です', VALIDATE_E_TOO_MANY_RULES);
  Res := nil;
  SetLength(Res, Length(Rr));
  for I := 1 to Length(Rr) do
  begin
    R := Rr[I - 1];
    W := 'rules:' + IntStr(I);
    if (Length(R) = 0) or not IsKind(R[0]) then
      RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
    K := R[0];
    Res[I - 1].Kind := K;
    Res[I - 1].Extra := '';
    if (K = 'le') or (K = 'lt') or (K = 'eq') or (K = 'ne') then
    begin
      if not ((Length(R) = 3) or (Length(R) = 4)) then
        RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
      if (Length(R) = 4) and (R[3] <> 'n') and (R[3] <> 'd') and (R[3] <> 's') then
        RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
      SetLength(Res[I - 1].Cols, 2);
      Res[I - 1].Cols[0] := Col(R[1]);
      Res[I - 1].Cols[1] := Col(R[2]);
      if Length(R) = 4 then
        Res[I - 1].Extra := R[3]
      else
        Res[I - 1].Extra := 'n';
    end
    else if K = 'sumeq' then
    begin
      if Length(R) < 3 then
        RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
      SetLength(Res[I - 1].Cols, Length(R) - 1);
      for J := 1 to High(R) do
        Res[I - 1].Cols[J - 1] := Col(R[J]);
    end
    else if K = 'prodeq' then
    begin
      if Length(R) <> 4 then
        RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
      SetLength(Res[I - 1].Cols, 3);
      for J := 1 to 3 do
        Res[I - 1].Cols[J - 1] := Col(R[J]);
    end
    else if K = 'reqif' then
    begin
      if Length(R) <> 4 then
        RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
      SetLength(Res[I - 1].Cols, 2);
      Res[I - 1].Cols[0] := Col(R[1]);
      Res[I - 1].Cols[1] := Col(R[3]);
      Res[I - 1].Extra := R[2];
    end
    else
    begin
      if Length(R) < 3 then
        RaiseInvalidAt(W, '不正な値です', VALIDATE_E_BAD_RULE_ROW);
      SetLength(Res[I - 1].Cols, Length(R) - 1);
      for J := 1 to High(R) do
        Res[I - 1].Cols[J - 1] := Col(R[J]);
    end;
  end;
  Result := Res;
end;

class function TTableCheck.CheckRows(const Table, Rr: TBizTable; const Options: UnicodeString): TBizTable;
var
  O: TSpec;
  Header, Trim: Boolean;
  Rules: TRowRules;
  Rows: TIntList;
  I, J, K, N, RN: Integer;
  Vals: TUniStringArray;
  Rl: TRowRule;
  A, B, Code: Integer;
  X, Y, Va, Vb, Tot, Sum: TBig;
  Sx, Sy, Sa, Sb, St, Ssum: Integer;
  Cmp: Integer;
  Xs, Ys: UnicodeString;
  Okx, Oky, Bad, Fail: Boolean;
  Parts: array of TBig;
  PScales: array of Integer;
  NP: Integer;
  Prod: TBig;

  procedure Err(C: Integer);
  begin
    SetLength(Result, N + 1);
    SetLength(Result[N], 5);
    Result[N][0] := IntStr(RN);
    Result[N][1] := JoinInts(Rl.Cols, '+');
    Result[N][2] := IntStr(C);
    Result[N][3] := ReasonOf(C);
    Result[N][4] := JoinStrs(Vals, ',');
    Inc(N);
  end;

begin
  try
    O := ParseSpec(Options, ['header', 'trim'], []);
    Header := MigOptInt(O, 'header', 0, 1, 0) = 1;
    Trim := MigOptInt(O, 'trim', 0, 1, 0) = 1;
    Rules := PrepRowRules(Rr);
    Rows := MigDataRows(Table, Header);
    Result := nil;
    N := 0;
    for I := 0 to High(Rows) do
    begin
      RN := Rows[I] + 1;
      for K := 0 to High(Rules) do
      begin
        Rl := Rules[K];
        SetLength(Vals, Length(Rl.Cols));
        for J := 0 to High(Rl.Cols) do
        begin
          Vals[J] := MigCell(Table[Rows[I]], Rl.Cols[J]);
          if Trim then
            Vals[J] := MigStrip(Vals[J]);
        end;
        if (Rl.Kind = 'le') or (Rl.Kind = 'lt') or (Rl.Kind = 'eq') or (Rl.Kind = 'ne') then
        begin
          if (MigStrip(Vals[0]) = '') or (MigStrip(Vals[1]) = '') then
            Continue;
          Okx := True;
          Oky := True;
          Cmp := 0;
          if Rl.Extra = 'n' then
          begin
            try
              MigReadNumber(Vals[0], 0, X, Sx);
            except
              on E: Exception do
                if MigIsCatch(E) then Okx := False else raise;
            end;
            try
              MigReadNumber(Vals[1], 0, Y, Sy);
            except
              on E: Exception do
                if MigIsCatch(E) then Oky := False else raise;
            end;
            if Okx and Oky then
              Cmp := MigDecCmp(X, Sx, Y, Sy);
          end
          else if Rl.Extra = 'd' then
          begin
            Okx := DateIso(Vals[0], Xs);
            Oky := DateIso(Vals[1], Ys);
            if Okx and Oky then
              Cmp := CmpStr(Xs, Ys);
          end
          else
            Cmp := CmpStr(Vals[0], Vals[1]);
          if not (Okx and Oky) then
          begin
            Err(185);
            Continue;
          end;
          if Rl.Kind = 'le' then
            Bad := Cmp > 0
          else if Rl.Kind = 'lt' then
            Bad := Cmp >= 0
          else if Rl.Kind = 'eq' then
            Bad := Cmp <> 0
          else
            Bad := Cmp = 0;
          if Bad then
          begin
            if Rl.Kind = 'le' then Code := 181
            else if Rl.Kind = 'lt' then Code := 182
            else if Rl.Kind = 'eq' then Code := 183
            else Code := 184;
            Err(Code);
          end;
        end
        else if Rl.Kind = 'sumeq' then
        begin
          if MigStrip(Vals[0]) = '' then
            Continue;
          Fail := False;
          Parts := nil;
          PScales := nil;
          NP := 0;
          try
            MigReadNumber(Vals[0], 0, Tot, St);
            SetLength(Parts, Length(Vals));
            SetLength(PScales, Length(Vals));
            for J := 1 to High(Vals) do
              if MigStrip(Vals[J]) <> '' then
              begin
                MigReadNumber(Vals[J], 0, Parts[NP], PScales[NP]);
                Inc(NP);
              end;
          except
            on E: Exception do
              if MigIsCatch(E) then Fail := True else raise;
          end;
          if Fail then
          begin
            Err(185);
            Continue;
          end;
          SetLength(Parts, NP + 1);
          SetLength(PScales, NP + 1);
          Parts[NP] := BigOf(0);
          PScales[NP] := 0;
          MigSumScaled(Parts, PScales, False, Sum, Ssum);
          if MigDecCmp(Tot, St, Sum, Ssum) <> 0 then
            Err(186);
        end
        else if Rl.Kind = 'prodeq' then
        begin
          Fail := False;
          for J := 0 to High(Vals) do
            if MigStrip(Vals[J]) = '' then
              Fail := True;
          if Fail then
            Continue;
          try
            MigReadNumber(Vals[0], 0, Tot, St);
            MigReadNumber(Vals[1], 0, Va, Sa);
            MigReadNumber(Vals[2], 0, Vb, Sb);
          except
            on E: Exception do
              if MigIsCatch(E) then Fail := True else raise;
          end;
          if Fail then
          begin
            Err(185);
            Continue;
          end;
          Prod := Va * Vb;
          if MigDecCmp(Tot, St, Prod, Sa + Sb) <> 0 then
            Err(187);
        end
        else if Rl.Kind = 'reqif' then
        begin
          if (Vals[0] = Rl.Extra) and (MigStrip(Vals[1]) = '') then
            Err(188);
        end
        else
        begin
          Fail := True;
          for J := 0 to High(Vals) do
            if MigStrip(Vals[J]) <> '' then
              Fail := False;
          if Fail then
            Err(189);
        end;
      end;
    end;
    A := 0;
    B := 0;
    if A + B = 1 then;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TABLE_CHECK_ROWS, [LkCount(Length(Table)), LkCount(Length(Rr)), Options]);
      raise;
    end;
  end;
end;

class function TTableCheck.CheckSum(const Detail, Totals: TBizTable; const Spec: UnicodeString): TBizTable;
var
  O: TSpec;
  Names: array[0..3] of UnicodeString;
  Cs: array[0..3] of Integer;
  I, J, K, N, KCol, VCol, TKCol, TVCol: Integer;
  V: UnicodeString;
  H, Th, Trim: Boolean;
  Sums: TStrIndex;
  SVals: array of array of TBig;
  SScales: array of array of Integer;
  BadRows: TIntList;
  Rows, TRows: TIntList;
  Tkeys: TStrIndex;
  Key, Tv: UnicodeString;
  Added, Fail: Boolean;
  Val, T, Sum: TBig;
  Sc, St, Ssum: Integer;
  Vs: array of TBig;
  Ss: array of Integer;
  E201, E202, O203, T203: TBizTable;

  function KeyOf(const R: TUniStringArray; C: Integer): UnicodeString;
  begin
    Result := MigCell(R, C);
    if Trim then
      Result := MigStrip(Result);
  end;

  procedure Push(var T: TBizTable; const Row: array of UnicodeString);
  var
    X: Integer;
  begin
    SetLength(T, Length(T) + 1);
    SetLength(T[High(T)], Length(Row));
    for X := 0 to High(Row) do
      T[High(T)][X] := Row[X];
  end;

begin
  try
    O := ParseSpec(Spec, ['key', 'value', 'tkey', 'tvalue', 'header', 'total_header', 'trim'],
      ['key', 'value', 'tkey', 'tvalue']);
    Names[0] := 'key'; Names[1] := 'value'; Names[2] := 'tkey'; Names[3] := 'tvalue';
    for I := 0 to 3 do
    begin
      V := SpecGet(O, Names[I]);
      if (not IsAsciiDigits(V)) or (Length(V) > 4) or (V[1] = '0') or (DigitsToInt(V) > MIG_MAX_COLS) then
        RaiseInvalidAt(Names[I], '不正な値です', VALIDATE_E_BAD_SUM_COLUMN);
      Cs[I] := Integer(DigitsToInt(V));
    end;
    KCol := Cs[0]; VCol := Cs[1]; TKCol := Cs[2]; TVCol := Cs[3];
    H := MigOptInt(O, 'header', 0, 1, 0) = 1;
    Th := MigOptInt(O, 'total_header', 0, 1, 0) = 1;
    Trim := MigOptInt(O, 'trim', 0, 1, 0) = 1;
    Sums := TStrIndex.Create;
    Tkeys := TStrIndex.Create;
    try
      BadRows := nil;
      Rows := MigDataRows(Detail, H);
      for I := 0 to High(Rows) do
      begin
        Key := KeyOf(Detail[Rows[I]], KCol);
        K := Sums.Add(Key, Added);
        if Added then
        begin
          SetLength(SVals, K + 1);
          SetLength(SScales, K + 1);
        end;
        V := MigCell(Detail[Rows[I]], VCol);
        if MigStrip(V) = '' then
          Continue;
        Fail := False;
        try
          MigReadNumber(V, 0, Val, Sc);
        except
          on E: Exception do
            if MigIsCatch(E) then Fail := True else raise;
        end;
        if Fail then
        begin
          SetLength(BadRows, Length(BadRows) + 1);
          BadRows[High(BadRows)] := Rows[I] + 1;
        end
        else
        begin
          SetLength(SVals[K], Length(SVals[K]) + 1);
          SetLength(SScales[K], Length(SScales[K]) + 1);
          SVals[K][High(SVals[K])] := Val;
          SScales[K][High(SScales[K])] := Sc;
        end;
      end;
      O203 := nil;
      for I := 0 to High(BadRows) do
        Push(O203, [IntStr(BadRows[I]), IntStr(VCol), '203', ReasonOf(203), MigCell(Detail[BadRows[I] - 1], VCol)]);
      E201 := nil;
      T203 := nil;
      TRows := MigDataRows(Totals, Th);
      for I := 0 to High(TRows) do
      begin
        Key := KeyOf(Totals[TRows[I]], TKCol);
        Tkeys.Add(Key, Added);
        Tv := MigCell(Totals[TRows[I]], TVCol);
        if MigStrip(Tv) = '' then
          Continue;
        Fail := False;
        try
          MigReadNumber(Tv, 0, T, St);
        except
          on E: Exception do
            if MigIsCatch(E) then Fail := True else raise;
        end;
        if Fail then
        begin
          Push(T203, [IntStr(TRows[I] + 1), IntStr(TVCol), '203', ReasonOf(203), Tv]);
          Continue;
        end;
        K := Sums.Find(Key);
        N := 0;
        if K >= 0 then
          N := Length(SVals[K]);
        SetLength(Vs, N + 1);
        SetLength(Ss, N + 1);
        for J := 0 to N - 1 do
        begin
          Vs[J] := SVals[K][J];
          Ss[J] := SScales[K][J];
        end;
        Vs[N] := BigOf(0);
        Ss[N] := 0;
        MigSumScaled(Vs, Ss, False, Sum, Ssum);
        if MigDecCmp(T, St, Sum, Ssum) <> 0 then
          Push(E201, [IntStr(TRows[I] + 1), IntStr(TVCol), '201', ReasonOf(201), Tv + '/' + MigFmtDec(Sum, Ssum)]);
      end;
      E202 := nil;
      for I := 0 to High(Rows) do
        if Tkeys.Find(KeyOf(Detail[Rows[I]], KCol)) < 0 then
          Push(E202, [IntStr(Rows[I] + 1), IntStr(KCol), '202', ReasonOf(202), MigCell(Detail[Rows[I]], KCol)]);
      Result := nil;
      for I := 0 to High(E201) do
        Push(Result, E201[I]);
      for I := 0 to High(E202) do
        Push(Result, E202[I]);
      for I := 0 to High(O203) do
        Push(Result, O203[I]);
      for I := 0 to High(T203) do
        Push(Result, T203[I]);
    finally
      Sums.Free;
      Tkeys.Free;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_TABLE_CHECK_SUM, [LkCount(Length(Detail)), LkCount(Length(Totals)), Spec]);
      raise;
    end;
  end;
end;

end.
