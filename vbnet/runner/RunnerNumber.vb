Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Number

Namespace HikariKitRunner

    Friend Module RunnerNumber

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "number.check_digits.is_valid_my_number", "string", "bool", Function(a) CheckDigits.IsValidMyNumber(CStr(a(0))))
            Add(t, "number.check_digits.is_valid_corporate_number", "string", "bool", Function(a) CheckDigits.IsValidCorporateNumber(CStr(a(0))))
            Add(t, "number.check_digits.is_valid_invoice_number", "string", "bool", Function(a) CheckDigits.IsValidInvoiceNumber(CStr(a(0))))
            Add(t, "number.check_digits.is_valid_gtin", "string", "bool", Function(a) CheckDigits.IsValidGtin(CStr(a(0))))
            Add(t, "number.check_digits.is_valid_luhn", "string", "bool", Function(a) CheckDigits.IsValidLuhn(CStr(a(0))))
            Add(t, "number.check_digits.my_number_check_digit", "string", "int", Function(a) CheckDigits.MyNumberCheckDigit(CStr(a(0))))
            Add(t, "number.check_digits.corporate_number_check_digit", "string", "int", Function(a) CheckDigits.CorporateNumberCheckDigit(CStr(a(0))))
            Add(t, "number.check_digits.gtin_check_digit", "string", "int", Function(a) CheckDigits.GtinCheckDigit(CStr(a(0))))
            Add(t, "number.check_digits.luhn_check_digit", "string", "int", Function(a) CheckDigits.LuhnCheckDigit(CStr(a(0))))
            Add(t, "number.check_digits.normalize", "string", "string", Function(a) CheckDigits.Normalize(CStr(a(0))))
            Add(t, "number.phone_numbers.format_phone", "string", "string", Function(a) PhoneNumbers.FormatPhone(CStr(a(0))))
            Add(t, "number.phone_numbers.is_valid_phone", "string", "bool", Function(a) PhoneNumbers.IsValidPhone(CStr(a(0))))
            Add(t, "number.phone_numbers.format_postal_code", "string", "string", Function(a) PhoneNumbers.FormatPostalCode(CStr(a(0))))
            Add(t, "number.public_codes.prefecture_name", "string", "string", Function(a) PublicCodes.PrefectureName(CStr(a(0))))
            Add(t, "number.public_codes.is_valid_local_government_code", "string", "bool", Function(a) PublicCodes.IsValidLocalGovernmentCode(CStr(a(0))))
            Add(t, "number.public_codes.local_government_code_check_digit", "string", "int", Function(a) PublicCodes.LocalGovernmentCodeCheckDigit(CStr(a(0))))
            Add(t, "number.public_codes.is_valid_school_code", "string bool", "bool", Function(a) PublicCodes.IsValidSchoolCode(CStr(a(0)), CBool(a(1))))
            Add(t, "number.public_codes.school_code_check_digit", "string", "int", Function(a) PublicCodes.SchoolCodeCheckDigit(CStr(a(0))))
            Add(t, "number.public_codes.is_valid_insurer_number", "string", "bool", Function(a) PublicCodes.IsValidInsurerNumber(CStr(a(0))))
            Add(t, "number.public_codes.insurer_number_check_digit", "string", "int", Function(a) PublicCodes.InsurerNumberCheckDigit(CStr(a(0))))
        End Sub

    End Module

End Namespace
