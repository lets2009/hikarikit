package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.number.CheckDigits
import com.mileagetechno.hikarikit.number.PhoneNumbers
import com.mileagetechno.hikarikit.number.PublicCodes

/** number モジュールの関数。 */
object NumberFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("number.check_digits.is_valid_my_number", "string", "bool") { a -> CheckDigits.isValidMyNumber(argS(a, 0)) }
        r.add("number.check_digits.is_valid_corporate_number", "string", "bool") { a -> CheckDigits.isValidCorporateNumber(argS(a, 0)) }
        r.add("number.check_digits.is_valid_invoice_number", "string", "bool") { a -> CheckDigits.isValidInvoiceNumber(argS(a, 0)) }
        r.add("number.check_digits.is_valid_gtin", "string", "bool") { a -> CheckDigits.isValidGtin(argS(a, 0)) }
        r.add("number.check_digits.is_valid_luhn", "string", "bool") { a -> CheckDigits.isValidLuhn(argS(a, 0)) }
        r.add("number.check_digits.my_number_check_digit", "string", "int") { a -> CheckDigits.myNumberCheckDigit(argS(a, 0)) }
        r.add("number.check_digits.corporate_number_check_digit", "string", "int") { a -> CheckDigits.corporateNumberCheckDigit(argS(a, 0)) }
        r.add("number.check_digits.gtin_check_digit", "string", "int") { a -> CheckDigits.gtinCheckDigit(argS(a, 0)) }
        r.add("number.check_digits.luhn_check_digit", "string", "int") { a -> CheckDigits.luhnCheckDigit(argS(a, 0)) }
        r.add("number.check_digits.normalize", "string", "string") { a -> CheckDigits.normalize(argS(a, 0)) }
        r.add("number.phone_numbers.format_phone", "string", "string") { a -> PhoneNumbers.formatPhone(argS(a, 0)) }
        r.add("number.phone_numbers.is_valid_phone", "string", "bool") { a -> PhoneNumbers.isValidPhone(argS(a, 0)) }
        r.add("number.phone_numbers.format_postal_code", "string", "string") { a -> PhoneNumbers.formatPostalCode(argS(a, 0)) }
        r.add("number.public_codes.prefecture_name", "string", "string") { a -> PublicCodes.prefectureName(argS(a, 0)) }
        r.add("number.public_codes.is_valid_local_government_code", "string", "bool") { a ->
            PublicCodes.isValidLocalGovernmentCode(argS(a, 0))
        }
        r.add("number.public_codes.local_government_code_check_digit", "string", "int") { a ->
            PublicCodes.localGovernmentCodeCheckDigit(argS(a, 0))
        }
        r.add("number.public_codes.is_valid_school_code", "string bool", "bool") { a -> PublicCodes.isValidSchoolCode(argS(a, 0), argB(a, 1)) }
        r.add("number.public_codes.school_code_check_digit", "string", "int") { a -> PublicCodes.schoolCodeCheckDigit(argS(a, 0)) }
        r.add("number.public_codes.is_valid_insurer_number", "string", "bool") { a -> PublicCodes.isValidInsurerNumber(argS(a, 0)) }
        r.add("number.public_codes.insurer_number_check_digit", "string", "int") { a -> PublicCodes.insurerNumberCheckDigit(argS(a, 0)) }
    }
}
