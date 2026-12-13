#if HAS_NUMBER
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Number;

namespace HikariKitRunner
{
    internal static class NumberFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "number.check_digits.is_valid_my_number", "string", "bool", a => CheckDigits.IsValidMyNumber((string)a[0]));
            Program.Add(t, "number.check_digits.is_valid_corporate_number", "string", "bool", a => CheckDigits.IsValidCorporateNumber((string)a[0]));
            Program.Add(t, "number.check_digits.is_valid_invoice_number", "string", "bool", a => CheckDigits.IsValidInvoiceNumber((string)a[0]));
            Program.Add(t, "number.check_digits.is_valid_gtin", "string", "bool", a => CheckDigits.IsValidGtin((string)a[0]));
            Program.Add(t, "number.check_digits.is_valid_luhn", "string", "bool", a => CheckDigits.IsValidLuhn((string)a[0]));
            Program.Add(t, "number.check_digits.my_number_check_digit", "string", "int", a => CheckDigits.MyNumberCheckDigit((string)a[0]));
            Program.Add(t, "number.check_digits.corporate_number_check_digit", "string", "int", a => CheckDigits.CorporateNumberCheckDigit((string)a[0]));
            Program.Add(t, "number.check_digits.gtin_check_digit", "string", "int", a => CheckDigits.GtinCheckDigit((string)a[0]));
            Program.Add(t, "number.check_digits.luhn_check_digit", "string", "int", a => CheckDigits.LuhnCheckDigit((string)a[0]));
            Program.Add(t, "number.check_digits.normalize", "string", "string", a => CheckDigits.Normalize((string)a[0]));
            Program.Add(t, "number.phone_numbers.format_phone", "string", "string", a => PhoneNumbers.FormatPhone((string)a[0]));
            Program.Add(t, "number.phone_numbers.is_valid_phone", "string", "bool", a => PhoneNumbers.IsValidPhone((string)a[0]));
            Program.Add(t, "number.phone_numbers.format_postal_code", "string", "string", a => PhoneNumbers.FormatPostalCode((string)a[0]));
            Program.Add(t, "number.public_codes.prefecture_name", "string", "string", a => PublicCodes.PrefectureName((string)a[0]));
            Program.Add(t, "number.public_codes.is_valid_local_government_code", "string", "bool", a => PublicCodes.IsValidLocalGovernmentCode((string)a[0]));
            Program.Add(t, "number.public_codes.local_government_code_check_digit", "string", "int", a => PublicCodes.LocalGovernmentCodeCheckDigit((string)a[0]));
            Program.Add(t, "number.public_codes.is_valid_school_code", "string bool", "bool", a => PublicCodes.IsValidSchoolCode((string)a[0], (bool)a[1]));
            Program.Add(t, "number.public_codes.school_code_check_digit", "string", "int", a => PublicCodes.SchoolCodeCheckDigit((string)a[0]));
            Program.Add(t, "number.public_codes.is_valid_insurer_number", "string", "bool", a => PublicCodes.IsValidInsurerNumber((string)a[0]));
            Program.Add(t, "number.public_codes.insurer_number_check_digit", "string", "int", a => PublicCodes.InsurerNumberCheckDigit((string)a[0]));
        }
    }
}
#endif
