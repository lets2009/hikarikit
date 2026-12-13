package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.number.CheckDigits;
import com.mileagetechno.hikarikit.number.PhoneNumbers;
import com.mileagetechno.hikarikit.number.PublicCodes;

/** number モジュールの関数。 */
public final class NumberFns {
    private NumberFns() {
    }

    public static void register(Reg r) {
        r.add("number.check_digits.is_valid_my_number", "string", "bool", a -> CheckDigits.isValidMyNumber(s(a, 0)));
        r.add("number.check_digits.is_valid_corporate_number", "string", "bool",
                a -> CheckDigits.isValidCorporateNumber(s(a, 0)));
        r.add("number.check_digits.is_valid_invoice_number", "string", "bool",
                a -> CheckDigits.isValidInvoiceNumber(s(a, 0)));
        r.add("number.check_digits.is_valid_gtin", "string", "bool", a -> CheckDigits.isValidGtin(s(a, 0)));
        r.add("number.check_digits.is_valid_luhn", "string", "bool", a -> CheckDigits.isValidLuhn(s(a, 0)));
        r.add("number.check_digits.my_number_check_digit", "string", "int",
                a -> CheckDigits.myNumberCheckDigit(s(a, 0)));
        r.add("number.check_digits.corporate_number_check_digit", "string", "int",
                a -> CheckDigits.corporateNumberCheckDigit(s(a, 0)));
        r.add("number.check_digits.gtin_check_digit", "string", "int", a -> CheckDigits.gtinCheckDigit(s(a, 0)));
        r.add("number.check_digits.luhn_check_digit", "string", "int", a -> CheckDigits.luhnCheckDigit(s(a, 0)));
        r.add("number.check_digits.normalize", "string", "string", a -> CheckDigits.normalize(s(a, 0)));
        r.add("number.phone_numbers.format_phone", "string", "string", a -> PhoneNumbers.formatPhone(s(a, 0)));
        r.add("number.phone_numbers.is_valid_phone", "string", "bool", a -> PhoneNumbers.isValidPhone(s(a, 0)));
        r.add("number.phone_numbers.format_postal_code", "string", "string",
                a -> PhoneNumbers.formatPostalCode(s(a, 0)));
        r.add("number.public_codes.prefecture_name", "string", "string", a -> PublicCodes.prefectureName(s(a, 0)));
        r.add("number.public_codes.is_valid_local_government_code", "string", "bool",
                a -> PublicCodes.isValidLocalGovernmentCode(s(a, 0)));
        r.add("number.public_codes.local_government_code_check_digit", "string", "int",
                a -> PublicCodes.localGovernmentCodeCheckDigit(s(a, 0)));
        r.add("number.public_codes.is_valid_school_code", "string bool", "bool",
                a -> PublicCodes.isValidSchoolCode(s(a, 0), b(a, 1)));
        r.add("number.public_codes.school_code_check_digit", "string", "int",
                a -> PublicCodes.schoolCodeCheckDigit(s(a, 0)));
        r.add("number.public_codes.is_valid_insurer_number", "string", "bool",
                a -> PublicCodes.isValidInsurerNumber(s(a, 0)));
        r.add("number.public_codes.insurer_number_check_digit", "string", "int",
                a -> PublicCodes.insurerNumberCheckDigit(s(a, 0)));
    }
}
