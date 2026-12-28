//! 金額モジュール（hikarikit::money）の関数の表。

use crate::proto::{escape, format_table, Entry, Val, E};
use hikarikit::money::kanji;
use hikarikit::money::tax::{self, Line};
use hikarikit::money::{MoneyError, Rounding};

impl From<MoneyError> for E {
    fn from(e: MoneyError) -> E {
        E::invalid(e.message().to_string())
    }
}

fn mode(v: &Val) -> Result<Rounding, E> {
    Ok(Rounding::of_code(v.i32()?)?)
}

/// 表の欄の整数: 引数の int・long と同じ書き方（ASCII の -?[0-9]+・64 ビットに入る）。読めなければ !INVALID
fn cell(s: &str) -> Result<i64, E> {
    let digits = s.strip_prefix('-').unwrap_or(s);
    if digits.is_empty() || !digits.bytes().all(|b| b.is_ascii_digit()) {
        return Err(E::invalid_code(hikarikit::money::error_codes::CELL_NOT_INTEGER, format!("税率・金額が整数ではありません: {}", s)));
    }
    s.parse::<i64>()
        .map_err(|_| E::invalid_code(hikarikit::money::error_codes::CELL_NOT_INTEGER, format!("税率・金額が整数ではありません: {}", s)))
}

fn invoice(a: &[Val]) -> Result<String, E> {
    let md = mode(&a[2])?; // 列挙の番号が先（docs/boundary-rules.md の 4）
    let mut lines = Vec::new();
    for r in a[0].table() {
        // 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
        if r.len() != 2 {
            return Err(E::proto("行は 税率|金額 の 2 列です"));
        }
        let rate = cell(&r[0])?;
        let amount = cell(&r[1])?;
        // 税率は 0〜100 だけ受ける。32 ビットに入らない値は、どのみち範囲外なので外れた値のまま渡す
        let rate = i32::try_from(rate).unwrap_or(if rate < 0 { i32::MIN } else { i32::MAX });
        lines.push(Line::new(rate, amount));
    }
    let totals = tax::invoice(&lines, a[1].bool(), md)?;
    let rows: Vec<Vec<String>> = totals
        .iter()
        .map(|t| vec![t.rate.to_string(), t.net.to_string(), t.tax.to_string(), t.gross.to_string()])
        .collect();
    Ok(format_table(&rows))
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("money.tax.round", "long long enum", |a| {
            Ok(tax::round(a[0].int(), a[1].int(), mode(&a[2])?)?.to_string())
        }),
        e("money.tax.tax_of_net", "long int enum", |a| {
            Ok(tax::tax_of_net(a[0].int(), a[1].i32()?, mode(&a[2])?)?.to_string())
        }),
        e("money.tax.gross_of_net", "long int enum", |a| {
            Ok(tax::gross_of_net(a[0].int(), a[1].i32()?, mode(&a[2])?)?.to_string())
        }),
        e("money.tax.tax_in_gross", "long int enum", |a| {
            Ok(tax::tax_in_gross(a[0].int(), a[1].i32()?, mode(&a[2])?)?.to_string())
        }),
        e("money.tax.net_of_gross", "long int enum", |a| {
            Ok(tax::net_of_gross(a[0].int(), a[1].i32()?, mode(&a[2])?)?.to_string())
        }),
        e("money.tax.invoice", "table bool enum", invoice),
        e("money.kanji_numbers.to_kanji", "long", |a| Ok(escape(&kanji::to_kanji(a[0].int())?))),
        e("money.kanji_numbers.to_daiji", "long", |a| Ok(escape(&kanji::to_daiji(a[0].int())?))),
        e("money.kanji_numbers.receipt_amount", "long", |a| {
            Ok(escape(&kanji::receipt_amount(a[0].int())?))
        }),
        e("money.kanji_numbers.with_commas", "long", |a| Ok(escape(&kanji::with_commas(a[0].int())?))),
    ]
}
