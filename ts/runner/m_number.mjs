// 番号モジュールの関数の表
export default function number({ CheckDigits: C, PhoneNumbers: P, PublicCodes: K }) {
  return {
    'number.check_digits.is_valid_my_number': ['string', 'bool', (s) => C.isValidMyNumber(s)],
    'number.check_digits.is_valid_corporate_number': ['string', 'bool', (s) => C.isValidCorporateNumber(s)],
    'number.check_digits.is_valid_invoice_number': ['string', 'bool', (s) => C.isValidInvoiceNumber(s)],
    'number.check_digits.is_valid_gtin': ['string', 'bool', (s) => C.isValidGtin(s)],
    'number.check_digits.is_valid_luhn': ['string', 'bool', (s) => C.isValidLuhn(s)],
    'number.check_digits.my_number_check_digit': ['string', 'int', (s) => C.myNumberCheckDigit(s)],
    'number.check_digits.corporate_number_check_digit': ['string', 'int', (s) => C.corporateNumberCheckDigit(s)],
    'number.check_digits.gtin_check_digit': ['string', 'int', (s) => C.gtinCheckDigit(s)],
    'number.check_digits.luhn_check_digit': ['string', 'int', (s) => C.luhnCheckDigit(s)],
    'number.check_digits.normalize': ['string', 'string', (s) => C.normalize(s)],
    'number.phone_numbers.format_phone': ['string', 'string', (s) => P.formatPhone(s)],
    'number.phone_numbers.is_valid_phone': ['string', 'bool', (s) => P.isValidPhone(s)],
    'number.phone_numbers.format_postal_code': ['string', 'string', (s) => P.formatPostalCode(s)],
    'number.public_codes.prefecture_name': ['string', 'string', (s) => K.prefectureName(s)],
    'number.public_codes.is_valid_local_government_code': [
      'string', 'bool', (s) => K.isValidLocalGovernmentCode(s)],
    'number.public_codes.local_government_code_check_digit': [
      'string', 'int', (s) => K.localGovernmentCodeCheckDigit(s)],
    'number.public_codes.is_valid_school_code': ['string bool', 'bool', (s, l) => K.isValidSchoolCode(s, l)],
    'number.public_codes.school_code_check_digit': ['string', 'int', (s) => K.schoolCodeCheckDigit(s)],
    'number.public_codes.is_valid_insurer_number': ['string', 'bool', (s) => K.isValidInsurerNumber(s)],
    'number.public_codes.insurer_number_check_digit': ['string', 'int', (s) => K.insurerNumberCheckDigit(s)],
  };
}
