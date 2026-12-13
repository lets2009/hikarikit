#if HAS_NUMBER
import HikariKit

func numberErrorCode(_ e: Error) -> (String, String)? {
    if e is HikariKitNumberError { return ("!INVALID", "\(e)") }
    return nil
}

func numberFunctions() -> [String: Entry] {
    [
        "number.check_digits.is_valid_my_number": entry("string", "bool") { a in .bool(CheckDigits.isValidMyNumber(try a.string(0))) },
        "number.check_digits.is_valid_corporate_number": entry("string", "bool") { a in .bool(CheckDigits.isValidCorporateNumber(try a.string(0))) },
        "number.check_digits.is_valid_invoice_number": entry("string", "bool") { a in .bool(CheckDigits.isValidInvoiceNumber(try a.string(0))) },
        "number.check_digits.is_valid_gtin": entry("string", "bool") { a in .bool(CheckDigits.isValidGtin(try a.string(0))) },
        "number.check_digits.is_valid_luhn": entry("string", "bool") { a in .bool(CheckDigits.isValidLuhn(try a.string(0))) },
        "number.check_digits.my_number_check_digit": entry("string", "int") { a in .int(try CheckDigits.myNumberCheckDigit(try a.string(0))) },
        "number.check_digits.corporate_number_check_digit": entry("string", "int") { a in .int(try CheckDigits.corporateNumberCheckDigit(try a.string(0))) },
        "number.check_digits.gtin_check_digit": entry("string", "int") { a in .int(try CheckDigits.gtinCheckDigit(try a.string(0))) },
        "number.check_digits.luhn_check_digit": entry("string", "int") { a in .int(try CheckDigits.luhnCheckDigit(try a.string(0))) },
        "number.check_digits.normalize": entry("string", "string") { a in .string(CheckDigits.normalize(try a.string(0))) },
        "number.phone_numbers.format_phone": entry("string", "string") { a in .string(try PhoneNumbers.formatPhone(try a.string(0))) },
        "number.phone_numbers.is_valid_phone": entry("string", "bool") { a in .bool(PhoneNumbers.isValidPhone(try a.string(0))) },
        "number.phone_numbers.format_postal_code": entry("string", "string") { a in .string(try PhoneNumbers.formatPostalCode(try a.string(0))) },
        "number.public_codes.prefecture_name": entry("string", "string") { a in
            if let n = PublicCodes.prefectureName(try a.string(0)) { return .string(n) }
            return .null
        },
        "number.public_codes.is_valid_local_government_code": entry("string", "bool") { a in .bool(PublicCodes.isValidLocalGovernmentCode(try a.string(0))) },
        "number.public_codes.local_government_code_check_digit": entry("string", "int") { a in .int(try PublicCodes.localGovernmentCodeCheckDigit(try a.string(0))) },
        "number.public_codes.is_valid_school_code": entry("string bool", "bool") { a in .bool(PublicCodes.isValidSchoolCode(try a.string(0), lenient: try a.bool(1))) },
        "number.public_codes.school_code_check_digit": entry("string", "int") { a in .int(try PublicCodes.schoolCodeCheckDigit(try a.string(0))) },
        "number.public_codes.is_valid_insurer_number": entry("string", "bool") { a in .bool(PublicCodes.isValidInsurerNumber(try a.string(0))) },
        "number.public_codes.insurer_number_check_digit": entry("string", "int") { a in .int(try PublicCodes.insurerNumberCheckDigit(try a.string(0))) },
    ]
}
#endif
