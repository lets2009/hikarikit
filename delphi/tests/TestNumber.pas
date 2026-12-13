{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 番号モジュールのテスト（Java 版 NumberVectorsTest・PublicCodesTest と同じ内容）。
  全言語共通の正解表 tests/vectors の number_*.tsv・code_*.tsv で照合する。 }
unit TestNumber;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Number, HikariKit.TestKit;

function B(V: Boolean): UnicodeString;
begin
  if V then
    Result := '1'
  else
    Result := '0';
end;

function Valid(const Kind, S: UnicodeString): Boolean;
begin
  Result := False;
  if Kind = 'mynumber' then
    Result := TCheckDigits.IsValidMyNumber(S)
  else if Kind = 'corporate' then
    Result := TCheckDigits.IsValidCorporateNumber(S)
  else if Kind = 'invoice' then
    Result := TCheckDigits.IsValidInvoiceNumber(S)
  else if Kind = 'gtin' then
    Result := TCheckDigits.IsValidGtin(S)
  else if Kind = 'luhn' then
    Result := TCheckDigits.IsValidLuhn(S)
  else
    Check(False, '未知の kind: ' + Kind);
end;

function CheckOf(const Kind, Body: UnicodeString): UnicodeString;
begin
  try
    Result := '';
    if Kind = 'mynumber' then
      Result := IntStr(TCheckDigits.MyNumberCheckDigit(Body))
    else if Kind = 'corporate' then
      Result := IntStr(TCheckDigits.CorporateNumberCheckDigit(Body))
    else if Kind = 'gtin' then
      Result := IntStr(TCheckDigits.GtinCheckDigit(Body))
    else if Kind = 'luhn' then
      Result := IntStr(TCheckDigits.LuhnCheckDigit(Body))
    else
      Check(False, '未知の kind: ' + Kind);
  except
    on E: EHikariKitNumberError do
      Result := '!INVALID';
  end;
end;

procedure TestValid;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('number_valid.tsv', #9, False);
  Check(Length(Rows) > 50, 'number_valid.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 2), B(Valid(Rows[R][0], Rows[R][1])), Rows[R][0] + ' [' + Rows[R][1] + ']');
end;

procedure TestCheck;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('number_check.tsv', #9, False);
  Check(Length(Rows) > 10, 'number_check.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 2), CheckOf(Rows[R][0], Rows[R][1]), Rows[R][0] + ' [' + Rows[R][1] + ']');
end;

procedure TestNormalize;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('number_normalize.tsv', #9, False);
  Check(Length(Rows) > 5, 'number_normalize.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 1), TCheckDigits.Normalize(Rows[R][0]), '[' + Rows[R][0] + ']');
end;

function PhoneOrError(const S: UnicodeString): UnicodeString;
begin
  try
    Result := TPhoneNumbers.FormatPhone(S);
  except
    on E: EHikariKitNumberError do
      Result := '!INVALID';
  end;
end;

procedure TestPhone;
var
  Rows: TVectorRows;
  R: Integer;
  Expect: UnicodeString;
begin
  Rows := ReadVectors('number_phone.tsv', #9, False);
  Check(Length(Rows) > 400, 'number_phone.tsv の行数 ' + IntStr(Length(Rows)));
  for R := 0 to High(Rows) do
  begin
    Expect := Col(Rows[R], 1);
    CheckEq(Expect, PhoneOrError(Rows[R][0]), '[' + Rows[R][0] + ']');
    Check(TPhoneNumbers.IsValidPhone(Rows[R][0]) = (Copy(Expect, 1, 1) <> '!'), 'IsValidPhone [' + Rows[R][0] + ']');
  end;
end;

procedure TestPostal;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('number_postal.tsv', #9, False);
  Check(Length(Rows) > 5, 'number_postal.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    try
      Got := TPhoneNumbers.FormatPostalCode(Rows[R][0]);
    except
      on E: EHikariKitNumberError do
        Got := '!INVALID';
    end;
    CheckEq(Col(Rows[R], 1), Got, '[' + Rows[R][0] + ']');
  end;
end;

procedure TestNumberMisc;
begin
  Check(TCheckDigits.IsValidInvoiceNumber(TCheckDigits.Normalize('Ｔ７０００－０１２０－５０００２')),
    '全角の登録番号を正規化して検査');
  Check(not TCheckDigits.IsValidMyNumber(''), '空文字列は偽');
  Check(not TPhoneNumbers.IsValidPhone(''), '空の電話番号は偽');
end;

function RunCd(const Kind, Body: UnicodeString): UnicodeString;
begin
  try
    Result := '';
    if Kind = 'lg' then
      Result := IntStr(TPublicCodes.LocalGovernmentCodeCheckDigit(Body))
    else if Kind = 'school' then
      Result := IntStr(TPublicCodes.SchoolCodeCheckDigit(Body))
    else
      Result := IntStr(TPublicCodes.InsurerNumberCheckDigit(Body));
  except
    on E: EHikariKitNumberError do
      Result := '!INVALID';
  end;
end;

procedure TestLocalGov;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('code_lg.tsv', #9, False);
  Check(Length(Rows) > 1900, 'code_lg.tsv の行数 ' + IntStr(Length(Rows)));
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 1), B(TPublicCodes.IsValidLocalGovernmentCode(Rows[R][0])), 'lg [' + Rows[R][0] + ']');
  Rows := ReadVectors('code_lg_check.tsv', #9, False);
  Check(Length(Rows) > 50, 'code_lg_check.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 1), RunCd('lg', Rows[R][0]), 'lg cd [' + Rows[R][0] + ']');
end;

procedure TestSchool;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('code_school.tsv', #9, False);
  Check(Length(Rows) > 1000, 'code_school.tsv の行数 ' + IntStr(Length(Rows)));
  for R := 0 to High(Rows) do
  begin
    CheckEq(Col(Rows[R], 1), B(TPublicCodes.IsValidSchoolCode(Rows[R][0])), 'school strict [' + Rows[R][0] + ']');
    CheckEq(Col(Rows[R], 2), B(TPublicCodes.IsValidSchoolCode(Rows[R][0], True)), 'school lenient [' + Rows[R][0] + ']');
  end;
  Rows := ReadVectors('code_school_check.tsv', #9, False);
  Check(Length(Rows) > 100, 'code_school_check.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 1), RunCd('school', Rows[R][0]), 'school cd [' + Rows[R][0] + ']');
end;

procedure TestInsurerPrefecture;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('code_insurer.tsv', #9, False);
  Check(Length(Rows) > 20, 'code_insurer.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 1), B(TPublicCodes.IsValidInsurerNumber(Rows[R][0])), 'insurer [' + Rows[R][0] + ']');
  Rows := ReadVectors('code_prefecture.tsv', #9, False);
  Check(Length(Rows) > 40, 'code_prefecture.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    Got := TPublicCodes.PrefectureName(Rows[R][0]);
    if Got = '' then
      Got := '!INVALID';
    CheckEq(Col(Rows[R], 1), Got, 'pref [' + Rows[R][0] + ']');
  end;
  CheckEq('!INVALID', RunCd('insurer', '011300'), 'insurer cd 6 桁');
  CheckEq('2', RunCd('insurer', '0113001'), 'insurer cd');
end;

initialization
  RegisterTest('番号: 番号の検査', TestValid);
  RegisterTest('番号: 検査用数字の計算', TestCheck);
  RegisterTest('番号: 正規化', TestNormalize);
  RegisterTest('番号: 電話番号', TestPhone);
  RegisterTest('番号: 郵便番号', TestPostal);
  RegisterTest('番号: 空文字列は偽', TestNumberMisc);
  RegisterTest('番号: 地方公共団体コード', TestLocalGov);
  RegisterTest('番号: 学校コード', TestSchool);
  RegisterTest('番号: 保険者番号と都道府県', TestInsurerPrefecture);

end.
