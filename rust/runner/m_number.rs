//! 番号モジュール（hikarikit::number）の関数の表。

use crate::proto::{escape, Entry, E, NULL};
use hikarikit::number::check_digits as cd;
use hikarikit::number::phone;
use hikarikit::number::public_codes as pc;
use hikarikit::number::NumberError;

impl From<NumberError> for E {
    fn from(e: NumberError) -> E {
        E::invalid(e.message().to_string())
    }
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("number.check_digits.is_valid_my_number", "string", |a| Ok(cd::is_valid_my_number(a[0].str()).to_string())),
        e("number.check_digits.is_valid_corporate_number", "string", |a| {
            Ok(cd::is_valid_corporate_number(a[0].str()).to_string())
        }),
        e("number.check_digits.is_valid_invoice_number", "string", |a| {
            Ok(cd::is_valid_invoice_number(a[0].str()).to_string())
        }),
        e("number.check_digits.is_valid_gtin", "string", |a| Ok(cd::is_valid_gtin(a[0].str()).to_string())),
        e("number.check_digits.is_valid_luhn", "string", |a| Ok(cd::is_valid_luhn(a[0].str()).to_string())),
        e("number.check_digits.my_number_check_digit", "string", |a| {
            Ok(cd::my_number_check_digit(a[0].str())?.to_string())
        }),
        e("number.check_digits.corporate_number_check_digit", "string", |a| {
            Ok(cd::corporate_number_check_digit(a[0].str())?.to_string())
        }),
        e("number.check_digits.gtin_check_digit", "string", |a| Ok(cd::gtin_check_digit(a[0].str())?.to_string())),
        e("number.check_digits.luhn_check_digit", "string", |a| Ok(cd::luhn_check_digit(a[0].str())?.to_string())),
        e("number.check_digits.normalize", "string", |a| Ok(escape(&cd::normalize(a[0].str())))),
        e("number.phone_numbers.format_phone", "string", |a| Ok(escape(&phone::format_phone(a[0].str())?))),
        e("number.phone_numbers.is_valid_phone", "string", |a| Ok(phone::is_valid_phone(a[0].str()).to_string())),
        e("number.phone_numbers.format_postal_code", "string", |a| {
            Ok(escape(&phone::format_postal_code(a[0].str())?))
        }),
        e("number.public_codes.prefecture_name", "string", |a| {
            Ok(pc::prefecture_name(a[0].str()).map_or_else(|| NULL.to_string(), escape))
        }),
        e("number.public_codes.is_valid_local_government_code", "string", |a| {
            Ok(pc::is_valid_local_government_code(a[0].str()).to_string())
        }),
        e("number.public_codes.local_government_code_check_digit", "string", |a| {
            Ok(pc::local_government_code_check_digit(a[0].str())?.to_string())
        }),
        e("number.public_codes.is_valid_school_code", "string bool", |a| {
            Ok(pc::is_valid_school_code_lenient(a[0].str(), a[1].bool()).to_string())
        }),
        e("number.public_codes.school_code_check_digit", "string", |a| {
            Ok(pc::school_code_check_digit(a[0].str())?.to_string())
        }),
        e("number.public_codes.is_valid_insurer_number", "string", |a| {
            Ok(pc::is_valid_insurer_number(a[0].str()).to_string())
        }),
        e("number.public_codes.insurer_number_check_digit", "string", |a| {
            Ok(pc::insurer_number_check_digit(a[0].str())?.to_string())
        }),
    ]
}
