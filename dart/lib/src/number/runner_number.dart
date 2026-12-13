// 実行役（runner/runner.dart）が呼ぶ「番号」モジュールの関数の表。公開 API の一部ではない。
import 'check_digits.dart';
import 'phone_numbers.dart';
import 'public_codes.dart';
import 'hikarikit_number_exception.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitNumberException catch (e) {
          throw ('!INVALID', e.message);
        }
      }
    );

String _s(Object? o) => o as String;

Map<String, _F> numberFunctions() => {
      'number.check_digits.is_valid_my_number': _f('string', 'bool', (a) => CheckDigits.isValidMyNumber(_s(a[0]))),
      'number.check_digits.is_valid_corporate_number':
          _f('string', 'bool', (a) => CheckDigits.isValidCorporateNumber(_s(a[0]))),
      'number.check_digits.is_valid_invoice_number':
          _f('string', 'bool', (a) => CheckDigits.isValidInvoiceNumber(_s(a[0]))),
      'number.check_digits.is_valid_gtin': _f('string', 'bool', (a) => CheckDigits.isValidGtin(_s(a[0]))),
      'number.check_digits.is_valid_luhn': _f('string', 'bool', (a) => CheckDigits.isValidLuhn(_s(a[0]))),
      'number.check_digits.my_number_check_digit':
          _f('string', 'int', (a) => CheckDigits.myNumberCheckDigit(_s(a[0]))),
      'number.check_digits.corporate_number_check_digit':
          _f('string', 'int', (a) => CheckDigits.corporateNumberCheckDigit(_s(a[0]))),
      'number.check_digits.gtin_check_digit': _f('string', 'int', (a) => CheckDigits.gtinCheckDigit(_s(a[0]))),
      'number.check_digits.luhn_check_digit': _f('string', 'int', (a) => CheckDigits.luhnCheckDigit(_s(a[0]))),
      'number.check_digits.normalize': _f('string', 'string', (a) => CheckDigits.normalize(_s(a[0]))),
      'number.phone_numbers.format_phone': _f('string', 'string', (a) => PhoneNumbers.formatPhone(_s(a[0]))),
      'number.phone_numbers.is_valid_phone': _f('string', 'bool', (a) => PhoneNumbers.isValidPhone(_s(a[0]))),
      'number.phone_numbers.format_postal_code':
          _f('string', 'string', (a) => PhoneNumbers.formatPostalCode(_s(a[0]))),
      'number.public_codes.prefecture_name': _f('string', 'string', (a) => PublicCodes.prefectureName(_s(a[0]))),
      'number.public_codes.is_valid_local_government_code':
          _f('string', 'bool', (a) => PublicCodes.isValidLocalGovernmentCode(_s(a[0]))),
      'number.public_codes.local_government_code_check_digit':
          _f('string', 'int', (a) => PublicCodes.localGovernmentCodeCheckDigit(_s(a[0]))),
      'number.public_codes.is_valid_school_code': _f(
          'string bool', 'bool', (a) => PublicCodes.isValidSchoolCode(_s(a[0]), lenient: a[1] as bool)),
      'number.public_codes.school_code_check_digit':
          _f('string', 'int', (a) => PublicCodes.schoolCodeCheckDigit(_s(a[0]))),
      'number.public_codes.is_valid_insurer_number':
          _f('string', 'bool', (a) => PublicCodes.isValidInsurerNumber(_s(a[0]))),
      'number.public_codes.insurer_number_check_digit':
          _f('string', 'int', (a) => PublicCodes.insurerNumberCheckDigit(_s(a[0]))),
    };
