//! decimal_format を、全言語共通の正解表（decimal_format_binary.tsv・decimal_format_packed.tsv・decimal_format_zoned.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_decimal_format.rs"]
mod m_decimal_format;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_decimal_format::entries(),
        &["decimal_format_binary.tsv", "decimal_format_packed.tsv", "decimal_format_zoned.tsv"],
    );
    assert!(n > 0);
}
