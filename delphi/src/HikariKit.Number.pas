{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 番号モジュール（Java 版 com.mileagetechno.hikarikit.number の Object Pascal 版）。
  検査用数字（TCheckDigits）・電話番号と郵便番号の整形（TPhoneNumbers）・
  公的なコードの検査数字（TPublicCodes。全国地方公共団体コード・学校コード・保険者番号・都道府県コード）。
  文字列は UnicodeString。IsValid* は形式の検査だけ（実在するかは分からない）。 }
unit HikariKit.Number;

interface

uses
  SysUtils, HikariKit.Common;

type
  { 番号モジュールの例外（検査用数字を計算できない入力・整形できない番号）。Kind は INVALID。 }
  EHikariKitNumberError = class(EHikariKitError)
  public
    constructor CreateMsg(const AMessage: UnicodeString; const ACode: UnicodeString = '');
  end;

  { 番号の検査用数字（チェックデジット）。
    IsValid* は形式の検査だけを行う。桁数違い・数字以外を含む入力は False。
    入力の空白やハイフンは取り除かないので、必要なら先に Normalize を通す。
    *CheckDigit は検査用数字を除いた部分から検査用数字（0〜9）を計算する。不正な入力は EHikariKitNumberError。 }
  TCheckDigits = class
  public
    { 個人番号の検査用数字（番号法施行令 第 8 条）。Body は先頭 11 桁 }
    class function MyNumberCheckDigit(const Body: UnicodeString): Integer;
    { 個人番号（12 桁）として正しいか }
    class function IsValidMyNumber(const S: UnicodeString): Boolean;
    { 法人番号の検査用数字。Body は基礎番号 12 桁。法人番号では先頭の 1 桁になる }
    class function CorporateNumberCheckDigit(const Body: UnicodeString): Integer;
    { 法人番号（13 桁）として正しいか }
    class function IsValidCorporateNumber(const S: UnicodeString): Boolean;
    { 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ }
    class function IsValidInvoiceNumber(const S: UnicodeString): Boolean;
    { GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。Body は検査用数字を除いた 7・11・12・13 桁 }
    class function GtinCheckDigit(const Body: UnicodeString): Integer;
    { GTIN（8・12・13・14 桁）として正しいか }
    class function IsValidGtin(const S: UnicodeString): Boolean;
    { Luhn（クレジットカード番号など）の検査用数字。Body は 1 桁以上 }
    class function LuhnCheckDigit(const Body: UnicodeString): Integer;
    { Luhn で正しいか（2 桁以上） }
    class function IsValidLuhn(const S: UnicodeString): Boolean;
    { 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く }
    class function Normalize(const S: UnicodeString): UnicodeString;
  end;

  { 電話番号・郵便番号の整形。固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
    固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号はエラーにする。 }
  TPhoneNumbers = class
  public
    { 電話番号をハイフン区切りにする。
      受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
      （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）。
      固定電話（10 桁）: 市外局番-市内局番-加入者番号。携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678。
      0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567。
      どれにも当たらないものは EHikariKitNumberError。 }
    class function FormatPhone(const S: UnicodeString): UnicodeString;
    { 電話番号として整形できれば True }
    class function IsValidPhone(const S: UnicodeString): Boolean;
    { 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
      7 桁でなければ EHikariKitNumberError（実在するかは確かめない）。 }
    class function FormatPostalCode(const S: UnicodeString): UnicodeString;
  end;

  { 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
    IsValid* は形式の検査だけ（実在するかは分からない）。不正な入力は False。
    *CheckDigit は不正な入力に EHikariKitNumberError。 }
  TPublicCodes = class
  public
    { 都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら空文字列 }
    class function PrefectureName(const Code: UnicodeString): UnicodeString;
    { 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」）。Body は第 1〜5 桁 }
    class function LocalGovernmentCodeCheckDigit(const Body: UnicodeString): Integer;
    { 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか }
    class function IsValidLocalGovernmentCode(const Code: UnicodeString): Boolean;
    { 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
      Body は先頭 12 桁（例 "B14821234567"）。形（先頭が A〜H の英大文字、残り 11 桁が数字）だけを見る。 }
    class function SchoolCodeCheckDigit(const Body: UnicodeString): Integer;
    { 学校コード（13 桁）として正しいか（文部科学省の資料どおりの計算だけを正しいとする） }
    class function IsValidSchoolCode(const Code: UnicodeString): Boolean; overload;
    { Lenient が True なら「積の桁を足さない計算」の検査数字も正しいとする。
      文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある。 }
    class function IsValidSchoolCode(const Code: UnicodeString; Lenient: Boolean): Boolean; overload;
    { 保険者番号の検証番号。Body は検証番号を除いた 7 桁（国民健康保険は 5 桁） }
    class function InsurerNumberCheckDigit(const Body: UnicodeString): Integer;
    { 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか }
    class function IsValidInsurerNumber(const Code: UnicodeString): Boolean;
  end;

implementation

uses
  HikariKit.Number.PhoneAreaTable, HikariKit.Number.ErrorCodes;

constructor EHikariKitNumberError.CreateMsg(const AMessage: UnicodeString; const ACode: UnicodeString);
begin
  CreateCoded(ukInvalid, ACode, AMessage);
end;

{ 半角数字だけで、Len 桁（Len<0 なら 1 桁以上） }
function IsDigits(const S: UnicodeString; Len: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  if (Length(S) = 0) or ((Len >= 0) and (Length(S) <> Len)) then
    Exit;
  for I := 1 to Length(S) do
    if (S[I] < '0') or (S[I] > '9') then
      Exit;
  Result := True;
end;

function Dig(const S: UnicodeString; I: Integer): Integer;
begin
  Result := Ord(S[I]) - Ord('0');
end;

procedure RequireDigits(const S: UnicodeString; Len: Integer; const What: UnicodeString);
begin
  if not IsDigits(S, Len) then
    raise EHikariKitNumberError.CreateMsg(What + ' must be ASCII digits', NUMBER_E_BAD_DIGITS);
end;

// ---- TCheckDigits ------------------------------------------------------------

class function TCheckDigits.MyNumberCheckDigit(const Body: UnicodeString): Integer;
var
  N, P, Q, Sum, R: Integer;
begin
  try
    RequireDigits(Body, 11, 'First 11 digits of My Number');
    Sum := 0;
    for N := 1 to 11 do
    begin
      P := Dig(Body, 11 - N + 1);
      if N <= 6 then
        Q := N + 1
      else
        Q := N - 5;
      Sum := Sum + P * Q;
    end;
    R := Sum mod 11;
    if R <= 1 then
      Result := 0
    else
      Result := 11 - R;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, [Body]);
      raise;
    end;
  end;
end;

class function TCheckDigits.IsValidMyNumber(const S: UnicodeString): Boolean;
begin
  Result := IsDigits(S, 12) and (MyNumberCheckDigit(Copy(S, 1, 11)) = Dig(S, 12));
end;

class function TCheckDigits.CorporateNumberCheckDigit(const Body: UnicodeString): Integer;
var
  N, Sum: Integer;
begin
  try
    RequireDigits(Body, 12, 'Base number of Corporate Number (12 digits)');
    Sum := 0;
    for N := 1 to 12 do
      if N mod 2 = 1 then
        Sum := Sum + Dig(Body, 12 - N + 1)
      else
        Sum := Sum + Dig(Body, 12 - N + 1) * 2;
    Result := 9 - Sum mod 9;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, [Body]);
      raise;
    end;
  end;
end;

class function TCheckDigits.IsValidCorporateNumber(const S: UnicodeString): Boolean;
begin
  Result := IsDigits(S, 13) and (CorporateNumberCheckDigit(Copy(S, 2, 12)) = Dig(S, 1));
end;

class function TCheckDigits.IsValidInvoiceNumber(const S: UnicodeString): Boolean;
begin
  Result := (Length(S) = 14) and (S[1] = 'T') and IsValidCorporateNumber(Copy(S, 2, 13));
end;

class function TCheckDigits.GtinCheckDigit(const Body: UnicodeString): Integer;
var
  Len, N, Sum: Integer;
begin
  try
    RequireDigits(Body, -1, 'GTIN');
    Len := Length(Body);
    if (Len <> 7) and (Len <> 11) and (Len <> 12) and (Len <> 13) then
      raise EHikariKitNumberError.CreateMsg('Invalid GTIN length (7, 11, 12 or 13 without the check digit)', NUMBER_E_BAD_GTIN_LENGTH);
    Sum := 0;
    for N := 1 to Len do
      if N mod 2 = 1 then
        Sum := Sum + Dig(Body, Len - N + 1) * 3
      else
        Sum := Sum + Dig(Body, Len - N + 1);
    Result := (10 - Sum mod 10) mod 10;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, [Body]);
      raise;
    end;
  end;
end;

class function TCheckDigits.IsValidGtin(const S: UnicodeString): Boolean;
var
  Len: Integer;
begin
  Result := False;
  if not IsDigits(S, -1) then
    Exit;
  Len := Length(S);
  if (Len <> 8) and (Len <> 12) and (Len <> 13) and (Len <> 14) then
    Exit;
  Result := GtinCheckDigit(Copy(S, 1, Len - 1)) = Dig(S, Len);
end;

class function TCheckDigits.LuhnCheckDigit(const Body: UnicodeString): Integer;
var
  Len, N, X, Sum: Integer;
begin
  try
    RequireDigits(Body, -1, 'Luhn');
    Len := Length(Body);
    Sum := 0;
    for N := 1 to Len do
    begin
      X := Dig(Body, Len - N + 1);
      if N mod 2 = 1 then
      begin
        X := X * 2;
        if X > 9 then
          X := X - 9;
      end;
      Sum := Sum + X;
    end;
    Result := (10 - Sum mod 10) mod 10;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, [Body]);
      raise;
    end;
  end;
end;

class function TCheckDigits.IsValidLuhn(const S: UnicodeString): Boolean;
begin
  Result := IsDigits(S, -1) and (Length(S) >= 2)
    and (LuhnCheckDigit(Copy(S, 1, Length(S) - 1)) = Dig(S, Length(S)));
end;

class function TCheckDigits.Normalize(const S: UnicodeString): UnicodeString;
var
  I: Integer;
  C: WideChar;
begin
  Result := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if (C = ' ') or (C = #$3000) or (C = '-') or (C = #$2010) or (C = #$2212) or (C = #$30FC)
      or (C = #$FF0D) or (C = #$2015) then
      Continue;
    if ((C >= #$FF10) and (C <= #$FF19)) or ((C >= #$FF21) and (C <= #$FF3A))
      or ((C >= #$FF41) and (C <= #$FF5A)) then
      C := WideChar(Ord(C) - $FEE0);
    Result := Result + C;
  end;
end;

// ---- TPhoneNumbers -----------------------------------------------------------

var
  { 市外局番の規則。キー = 先頭の数字に "1" を付けた整数（先頭の 0 と桁数を区別するため）。キーの昇順 }
  GRuleKeys: array of Int64;
  GRuleLens: array of Integer;

function RuleKey(const Prefix: UnicodeString): Int64;
var
  I: Integer;
begin
  Result := 1;
  for I := 1 to Length(Prefix) do
    Result := Result * 10 + Dig(Prefix, I);
end;

procedure InitPhoneRules;
var
  Rules: UnicodeString;
  Items: TUniStringArray;
  I, J, Eq, N: Integer;
  K: Int64;
  L: Integer;
begin
  Rules := UnicodeString(PhoneAreaRules);
  Items := SplitChar(Rules, ';');
  SetLength(GRuleKeys, Length(Items));
  SetLength(GRuleLens, Length(Items));
  N := 0;
  for I := 0 to High(Items) do
  begin
    Eq := IndexOfChar(Items[I], '=');
    if Eq <= 1 then
      Continue;
    K := RuleKey(Copy(Items[I], 1, Eq - 1));
    L := Dig(Items[I], Eq + 1);
    // 挿入ソート（既に昇順で来るので実質は末尾追加）
    J := N - 1;
    while (J >= 0) and (GRuleKeys[J] > K) do
    begin
      GRuleKeys[J + 1] := GRuleKeys[J];
      GRuleLens[J + 1] := GRuleLens[J];
      Dec(J);
    end;
    GRuleKeys[J + 1] := K;
    GRuleLens[J + 1] := L;
    Inc(N);
  end;
  SetLength(GRuleKeys, N);
  SetLength(GRuleLens, N);
end;

{ 先頭 Prefix の市外局番の桁数。無ければ 0 }
function LookupRule(const Prefix: UnicodeString): Integer;
var
  Lo, Hi, Mid: Integer;
  K: Int64;
begin
  Result := 0;
  K := RuleKey(Prefix);
  Lo := 0;
  Hi := High(GRuleKeys);
  while Lo <= Hi do
  begin
    Mid := (Lo + Hi) div 2;
    if GRuleKeys[Mid] = K then
    begin
      Result := GRuleLens[Mid];
      Exit;
    end;
    if GRuleKeys[Mid] < K then
      Lo := Mid + 1
    else
      Hi := Mid - 1;
  end;
end;

function IsPhoneSeparator(C: WideChar): Boolean;
begin
  Result := (C = ' ') or (C = #$3000) or (C = '-') or (C = #$2010) or (C = #$2212) or (C = #$30FC)
    or (C = #$FF0D) or (C = #$2015) or (C = '(') or (C = ')') or (C = #$FF08) or (C = #$FF09)
    or (C = '.');
end;

{ 数字だけにする（+81 は 0 に）。使えない文字があれば False }
function PhoneDigits(const S: UnicodeString; out D: UnicodeString): Boolean;
var
  I: Integer;
  C: WideChar;
begin
  Result := False;
  D := '';
  for I := 1 to Length(S) do
  begin
    C := S[I];
    if (C >= #$FF10) and (C <= #$FF19) then
      C := WideChar(Ord(C) - $FEE0)
    else if C = #$FF0B then
      C := '+';
    if ((C >= '0') and (C <= '9')) or (C = '+') then
      D := D + C
    else if not IsPhoneSeparator(C) then
      Exit;
  end;
  if Copy(D, 1, 3) = '+81' then
    D := '0' + Copy(D, 4, Length(D));
  Result := IndexOfChar(D, '+') = 0;
end;

procedure RaisePhoneInvalid(const S: UnicodeString);
begin
  raise EHikariKitNumberError.CreateMsg('Cannot format the number', NUMBER_E_CANNOT_FORMAT_PHONE);
end;

class function TPhoneNumbers.FormatPhone(const S: UnicodeString): UnicodeString;
var
  D, P3, P4: UnicodeString;
  N, K, Len: Integer;
begin
  try
    if (not PhoneDigits(S, D)) or (Copy(D, 1, 1) <> '0') then
      RaisePhoneInvalid(S);
    N := Length(D);
    if (N = 11) and (Copy(D, 1, 4) = '0800') then
    begin
      Result := Copy(D, 1, 4) + '-' + Copy(D, 5, 3) + '-' + Copy(D, 8, MaxInt);
      Exit;
    end;
    if N = 11 then
    begin
      P3 := Copy(D, 1, 3);
      if (P3 = '070') or (P3 = '080') or (P3 = '090') or (P3 = '060') or (P3 = '050') or (P3 = '020') then
      begin
        Result := P3 + '-' + Copy(D, 4, 4) + '-' + Copy(D, 8, MaxInt);
        Exit;
      end;
    end;
    if N = 10 then
    begin
      P4 := Copy(D, 1, 4);
      if (P4 = '0120') or (P4 = '0570') or (P4 = '0990') or (P4 = '0180') then
      begin
        Result := P4 + '-' + Copy(D, 5, 3) + '-' + Copy(D, 8, MaxInt);
        Exit;
      end;
      if D[2] <> '0' then
        for K := 6 downto 2 do
        begin
          Len := LookupRule(Copy(D, 1, K));
          if Len > 0 then
          begin
            Result := Copy(D, 1, Len) + '-' + Copy(D, Len + 1, 6 - Len) + '-' + Copy(D, 7, MaxInt);
            Exit;
          end;
        end;
    end;
    RaisePhoneInvalid(S);
    Result := '';
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PHONE_NUMBERS_FORMAT_PHONE, [S]);
      raise;
    end;
  end;
end;

class function TPhoneNumbers.IsValidPhone(const S: UnicodeString): Boolean;
begin
  try
    FormatPhone(S);
    Result := True;
  except
    on EHikariKitNumberError do
      Result := False;
  end;
end;

class function TPhoneNumbers.FormatPostalCode(const S: UnicodeString): UnicodeString;
var
  A, B, I: Integer;
  T: UnicodeString;
begin
  try
    A := 1;
    B := Length(S);
    while (A <= B) and ((S[A] = ' ') or (S[A] = #$3000)) do
      Inc(A);
    while (B >= A) and ((S[B] = ' ') or (S[B] = #$3000)) do
      Dec(B);
    T := Copy(S, A, B - A + 1);
    if Copy(T, 1, 1) = #$3012 then
      T := Copy(T, 2, MaxInt);
    T := TCheckDigits.Normalize(T);
    if Length(T) <> 7 then
      raise EHikariKitNumberError.CreateMsg('Cannot format the postal code', NUMBER_E_CANNOT_FORMAT_POSTAL);
    for I := 1 to 7 do
      if (T[I] < '0') or (T[I] > '9') then
        raise EHikariKitNumberError.CreateMsg('Cannot format the postal code', NUMBER_E_CANNOT_FORMAT_POSTAL);
    Result := Copy(T, 1, 3) + '-' + Copy(T, 4, 4);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, [S]);
      raise;
    end;
  end;
end;

// ---- TPublicCodes ------------------------------------------------------------

const
  PREFECTURES: array[1..47] of UnicodeString = (
    '北海道', '青森県', '岩手県', '宮城県', '秋田県', '山形県', '福島県', '茨城県', '栃木県', '群馬県',
    '埼玉県', '千葉県', '東京都', '神奈川県', '新潟県', '富山県', '石川県', '福井県', '山梨県', '長野県',
    '岐阜県', '静岡県', '愛知県', '三重県', '滋賀県', '京都府', '大阪府', '兵庫県', '奈良県', '和歌山県',
    '鳥取県', '島根県', '岡山県', '広島県', '山口県', '徳島県', '香川県', '愛媛県', '高知県', '福岡県',
    '佐賀県', '長崎県', '熊本県', '大分県', '宮崎県', '鹿児島県', '沖縄県');
  SCHOOL_KINDS = 'A1A2B1C1C2D1D2E1F1F2G1H1H2';

class function TPublicCodes.PrefectureName(const Code: UnicodeString): UnicodeString;
var
  N: Integer;
begin
  Result := '';
  if not IsDigits(Code, 2) then
    Exit;
  N := Dig(Code, 1) * 10 + Dig(Code, 2);
  if (N >= 1) and (N <= 47) then
    Result := PREFECTURES[N];
end;

class function TPublicCodes.LocalGovernmentCodeCheckDigit(const Body: UnicodeString): Integer;
var
  I, Sum: Integer;
begin
  try
    if not IsDigits(Body, 5) then
      raise EHikariKitNumberError.CreateMsg('First 5 digits of the local government code must be ASCII digits', NUMBER_E_BAD_PUBLIC_CODE_BODY);
    Sum := 0;
    for I := 1 to 5 do
      Sum := Sum + Dig(Body, I) * (7 - I);   // 重みは 6 5 4 3 2
    Result := (11 - Sum mod 11) mod 10;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, [Body]);
      raise;
    end;
  end;
end;

class function TPublicCodes.IsValidLocalGovernmentCode(const Code: UnicodeString): Boolean;
begin
  Result := IsDigits(Code, 6) and (PrefectureName(Copy(Code, 1, 2)) <> '')
    and (LocalGovernmentCodeCheckDigit(Copy(Code, 1, 5)) = Dig(Code, 6));
end;

{ 学校コードの検査数字の計算。Split が True なら積の桁を足す }
function SchoolCd(const Code: UnicodeString; Split: Boolean): Integer;
var
  Digits: UnicodeString;
  I, P, Sum: Integer;
begin
  Digits := PadInt(Ord(Code[1]) - Ord('A') + 1, 2) + Copy(Code, 2, 11);
  Sum := 0;
  for I := 0 to Length(Digits) - 1 do
  begin
    if I mod 2 = 0 then
      P := Dig(Digits, I + 1)
    else
      P := Dig(Digits, I + 1) * 2;
    if Split then
      Sum := Sum + P div 10 + P mod 10
    else
      Sum := Sum + P;
  end;
  Result := (10 - Sum mod 10) mod 10;
end;

class function TPublicCodes.SchoolCodeCheckDigit(const Body: UnicodeString): Integer;
begin
  try
    if (Length(Body) <> 12) or (Body[1] < 'A') or (Body[1] > 'H') or (not IsDigits(Copy(Body, 2, 11), 11)) then
      raise EHikariKitNumberError.CreateMsg('Invalid first 12 characters of the school code', NUMBER_E_BAD_PUBLIC_CODE_BODY);
    Result := SchoolCd(Body, True);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, [Body]);
      raise;
    end;
  end;
end;

{ 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁） }
function SchoolBodyOk(const B: UnicodeString): Boolean;
var
  Kind: UnicodeString;
  K, Div_: Integer;
begin
  Result := False;
  if Length(B) <> 12 then
    Exit;
  Kind := Copy(B, 1, 2);
  K := Pos(Kind, SCHOOL_KINDS);   // 1 始まり。Java の indexOf + 1
  if (K = 0) or ((K - 1) mod 2 <> 0) then
    Exit;
  if TPublicCodes.PrefectureName(Copy(B, 3, 2)) = '' then
    Exit;
  Div_ := Ord(B[5]);
  if (Div_ < Ord('1')) or (Div_ > Ord('3')) then
    Exit;
  Result := IsDigits(Copy(B, 6, 7), 7) and (B[6] <> '0');
end;

class function TPublicCodes.IsValidSchoolCode(const Code: UnicodeString): Boolean;
begin
  Result := IsValidSchoolCode(Code, False);
end;

class function TPublicCodes.IsValidSchoolCode(const Code: UnicodeString; Lenient: Boolean): Boolean;
var
  Cd: Integer;
begin
  Result := False;
  if (Length(Code) <> 13) or (not SchoolBodyOk(Copy(Code, 1, 12))) then
    Exit;
  if (Code[13] < '0') or (Code[13] > '9') then
    Exit;
  Cd := Dig(Code, 13);
  Result := (Cd = SchoolCd(Code, True)) or (Lenient and (Cd = SchoolCd(Code, False)));
end;

class function TPublicCodes.InsurerNumberCheckDigit(const Body: UnicodeString): Integer;
var
  N, P, Sum: Integer;
begin
  try
    if (not IsDigits(Body, 7)) and (not IsDigits(Body, 5)) then
      raise EHikariKitNumberError.CreateMsg(
        'Insurer number must be 7 digits without the check digit (5 for National Health Insurance)',
        NUMBER_E_BAD_PUBLIC_CODE_BODY);
    Sum := 0;
    for N := 1 to Length(Body) do
    begin
      P := Dig(Body, Length(Body) - N + 1);
      if N mod 2 = 1 then
        P := P * 2;
      Sum := Sum + P div 10 + P mod 10;
    end;
    Result := (10 - Sum mod 10) mod 10;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, [Body]);
      raise;
    end;
  end;
end;

class function TPublicCodes.IsValidInsurerNumber(const Code: UnicodeString): Boolean;
begin
  Result := False;
  if (not IsDigits(Code, 8)) and (not IsDigits(Code, 6)) then
    Exit;
  Result := InsurerNumberCheckDigit(Copy(Code, 1, Length(Code) - 1)) = Dig(Code, Length(Code));
end;

initialization
  InitPhoneRules;

end.
