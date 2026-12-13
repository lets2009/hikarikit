{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: number モジュール（HikariKit.Number）の関数。 }
unit RunnerNumber;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Number, RunnerCore;

function FIsValidMyNumber(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TCheckDigits.IsValidMyNumber(ArgStr(A, 0)));
end;

function FIsValidCorporate(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TCheckDigits.IsValidCorporateNumber(ArgStr(A, 0)));
end;

function FIsValidInvoice(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TCheckDigits.IsValidInvoiceNumber(ArgStr(A, 0)));
end;

function FIsValidGtin(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TCheckDigits.IsValidGtin(ArgStr(A, 0)));
end;

function FIsValidLuhn(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TCheckDigits.IsValidLuhn(ArgStr(A, 0)));
end;

function FMyNumberCd(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCheckDigits.MyNumberCheckDigit(ArgStr(A, 0)));
end;

function FCorporateCd(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCheckDigits.CorporateNumberCheckDigit(ArgStr(A, 0)));
end;

function FGtinCd(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCheckDigits.GtinCheckDigit(ArgStr(A, 0)));
end;

function FLuhnCd(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCheckDigits.LuhnCheckDigit(ArgStr(A, 0)));
end;

function FNormalize(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCheckDigits.Normalize(ArgStr(A, 0)));
end;

function FFormatPhone(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TPhoneNumbers.FormatPhone(ArgStr(A, 0)));
end;

function FIsValidPhone(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TPhoneNumbers.IsValidPhone(ArgStr(A, 0)));
end;

function FFormatPostal(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TPhoneNumbers.FormatPostalCode(ArgStr(A, 0)));
end;

function FPrefectureName(const A: TRunArgs): TRunValue;
var
  N: UnicodeString;
begin
  N := TPublicCodes.PrefectureName(ArgStr(A, 0));
  if N = '' then
    Result := RvNull
  else
    Result := RvStr(N);
end;

function FIsValidLocalGov(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TPublicCodes.IsValidLocalGovernmentCode(ArgStr(A, 0)));
end;

function FLocalGovCd(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPublicCodes.LocalGovernmentCodeCheckDigit(ArgStr(A, 0)));
end;

function FIsValidSchool(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TPublicCodes.IsValidSchoolCode(ArgStr(A, 0), ArgBool(A, 1)));
end;

function FSchoolCd(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPublicCodes.SchoolCodeCheckDigit(ArgStr(A, 0)));
end;

function FIsValidInsurer(const A: TRunArgs): TRunValue;
begin
  Result := RvBool(TPublicCodes.IsValidInsurerNumber(ArgStr(A, 0)));
end;

function FInsurerCd(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TPublicCodes.InsurerNumberCheckDigit(ArgStr(A, 0)));
end;

initialization
  RegisterFn('number.check_digits.is_valid_my_number', 'string', 'bool', FIsValidMyNumber);
  RegisterFn('number.check_digits.is_valid_corporate_number', 'string', 'bool', FIsValidCorporate);
  RegisterFn('number.check_digits.is_valid_invoice_number', 'string', 'bool', FIsValidInvoice);
  RegisterFn('number.check_digits.is_valid_gtin', 'string', 'bool', FIsValidGtin);
  RegisterFn('number.check_digits.is_valid_luhn', 'string', 'bool', FIsValidLuhn);
  RegisterFn('number.check_digits.my_number_check_digit', 'string', 'int', FMyNumberCd);
  RegisterFn('number.check_digits.corporate_number_check_digit', 'string', 'int', FCorporateCd);
  RegisterFn('number.check_digits.gtin_check_digit', 'string', 'int', FGtinCd);
  RegisterFn('number.check_digits.luhn_check_digit', 'string', 'int', FLuhnCd);
  RegisterFn('number.check_digits.normalize', 'string', 'string', FNormalize);
  RegisterFn('number.phone_numbers.format_phone', 'string', 'string', FFormatPhone);
  RegisterFn('number.phone_numbers.is_valid_phone', 'string', 'bool', FIsValidPhone);
  RegisterFn('number.phone_numbers.format_postal_code', 'string', 'string', FFormatPostal);
  RegisterFn('number.public_codes.prefecture_name', 'string', 'string', FPrefectureName);
  RegisterFn('number.public_codes.is_valid_local_government_code', 'string', 'bool', FIsValidLocalGov);
  RegisterFn('number.public_codes.local_government_code_check_digit', 'string', 'int', FLocalGovCd);
  RegisterFn('number.public_codes.is_valid_school_code', 'string bool', 'bool', FIsValidSchool);
  RegisterFn('number.public_codes.school_code_check_digit', 'string', 'int', FSchoolCd);
  RegisterFn('number.public_codes.is_valid_insurer_number', 'string', 'bool', FIsValidInsurer);
  RegisterFn('number.public_codes.insurer_number_check_digit', 'string', 'int', FInsurerCd);

end.
