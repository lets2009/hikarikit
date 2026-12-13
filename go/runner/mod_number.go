//go:build hikarikitrunner

package main

import (
	"errors"

	"mileage-techno.com/hikarikit/number"
)

func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var e *number.Error
		if errors.As(err, &e) {
			return "!INVALID", true
		}
		return "", false
	})

	// 文字列を受けて bool を返す関数・整数を返す関数をまとめて登録する。
	valid := func(id string, f func(string) bool) {
		add(id, "string", "bool", func(a args) (any, error) { return f(a.s(0)), nil })
	}
	digit := func(id string, f func(string) (int, error)) {
		add(id, "string", "int", func(a args) (any, error) { return f(a.s(0)) })
	}
	valid("number.check_digits.is_valid_my_number", number.IsValidMyNumber)
	valid("number.check_digits.is_valid_corporate_number", number.IsValidCorporateNumber)
	valid("number.check_digits.is_valid_invoice_number", number.IsValidInvoiceNumber)
	valid("number.check_digits.is_valid_gtin", number.IsValidGtin)
	valid("number.check_digits.is_valid_luhn", number.IsValidLuhn)
	digit("number.check_digits.my_number_check_digit", number.MyNumberCheckDigit)
	digit("number.check_digits.corporate_number_check_digit", number.CorporateNumberCheckDigit)
	digit("number.check_digits.gtin_check_digit", number.GtinCheckDigit)
	digit("number.check_digits.luhn_check_digit", number.LuhnCheckDigit)
	add("number.check_digits.normalize", "string", "string", func(a args) (any, error) {
		return number.Normalize(a.s(0)), nil
	})
	add("number.phone_numbers.format_phone", "string", "string", func(a args) (any, error) {
		return number.FormatPhone(a.s(0))
	})
	valid("number.phone_numbers.is_valid_phone", number.IsValidPhone)
	add("number.phone_numbers.format_postal_code", "string", "string", func(a args) (any, error) {
		return number.FormatPostalCode(a.s(0))
	})
	add("number.public_codes.prefecture_name", "string", "string", func(a args) (any, error) {
		n, ok := number.PrefectureName(a.s(0))
		if !ok {
			return nil, nil
		}
		return n, nil
	})
	valid("number.public_codes.is_valid_local_government_code", number.IsValidLocalGovernmentCode)
	digit("number.public_codes.local_government_code_check_digit", number.LocalGovernmentCodeCheckDigit)
	add("number.public_codes.is_valid_school_code", "string bool", "bool", func(a args) (any, error) {
		return number.IsValidSchoolCodeLenient(a.s(0), a.b(1)), nil
	})
	digit("number.public_codes.school_code_check_digit", number.SchoolCodeCheckDigit)
	valid("number.public_codes.is_valid_insurer_number", number.IsValidInsurerNumber)
	digit("number.public_codes.insurer_number_check_digit", number.InsurerNumberCheckDigit)
}
