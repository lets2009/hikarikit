<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Number\CheckDigits as C;
use MileageTechno\HikariKit\Number\PhoneNumbers as P;
use MileageTechno\HikariKit\Number\PublicCodes as K;

return [
    'number.check_digits.is_valid_my_number' => ['string', 'bool', function ($s) {
        return C::isValidMyNumber($s);
    }],
    'number.check_digits.is_valid_corporate_number' => ['string', 'bool', function ($s) {
        return C::isValidCorporateNumber($s);
    }],
    'number.check_digits.is_valid_invoice_number' => ['string', 'bool', function ($s) {
        return C::isValidInvoiceNumber($s);
    }],
    'number.check_digits.is_valid_gtin' => ['string', 'bool', function ($s) {
        return C::isValidGtin($s);
    }],
    'number.check_digits.is_valid_luhn' => ['string', 'bool', function ($s) {
        return C::isValidLuhn($s);
    }],
    'number.check_digits.my_number_check_digit' => ['string', 'int', function ($s) {
        return C::myNumberCheckDigit($s);
    }],
    'number.check_digits.corporate_number_check_digit' => ['string', 'int', function ($s) {
        return C::corporateNumberCheckDigit($s);
    }],
    'number.check_digits.gtin_check_digit' => ['string', 'int', function ($s) {
        return C::gtinCheckDigit($s);
    }],
    'number.check_digits.luhn_check_digit' => ['string', 'int', function ($s) {
        return C::luhnCheckDigit($s);
    }],
    'number.check_digits.normalize' => ['string', 'string', function ($s) {
        return C::normalize($s);
    }],
    'number.phone_numbers.format_phone' => ['string', 'string', function ($s) {
        return P::formatPhone($s);
    }],
    'number.phone_numbers.is_valid_phone' => ['string', 'bool', function ($s) {
        return P::isValidPhone($s);
    }],
    'number.phone_numbers.format_postal_code' => ['string', 'string', function ($s) {
        return P::formatPostalCode($s);
    }],
    'number.public_codes.prefecture_name' => ['string', 'string', function ($s) {
        return K::prefectureName($s);
    }],
    'number.public_codes.is_valid_local_government_code' => ['string', 'bool', function ($s) {
        return K::isValidLocalGovernmentCode($s);
    }],
    'number.public_codes.local_government_code_check_digit' => ['string', 'int', function ($s) {
        return K::localGovernmentCodeCheckDigit($s);
    }],
    'number.public_codes.is_valid_school_code' => ['string bool', 'bool', function ($s, $l) {
        return K::isValidSchoolCode($s, $l);
    }],
    'number.public_codes.school_code_check_digit' => ['string', 'int', function ($s) {
        return K::schoolCodeCheckDigit($s);
    }],
    'number.public_codes.is_valid_insurer_number' => ['string', 'bool', function ($s) {
        return K::isValidInsurerNumber($s);
    }],
    'number.public_codes.insurer_number_check_digit' => ['string', 'int', function ($s) {
        return K::insurerNumberCheckDigit($s);
    }],
];
