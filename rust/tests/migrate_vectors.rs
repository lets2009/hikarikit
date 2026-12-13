//! migrate を、全言語共通の正解表（migrate_blank_bool.tsv・migrate_convert_table.tsv・migrate_convert_value.tsv・migrate_number.tsv・migrate_text.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_migrate.rs"]
mod m_migrate;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_migrate::entries(),
        &["migrate_blank_bool.tsv", "migrate_convert_table.tsv", "migrate_convert_value.tsv", "migrate_number.tsv", "migrate_text.tsv"],
    );
    assert!(n > 0);
}
