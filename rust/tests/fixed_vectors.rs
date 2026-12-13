//! fixed を、全言語共通の正解表（fixed_pad.tsv・fixed_record.tsv・fixed_width.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_fixed.rs"]
mod m_fixed;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_fixed::entries(),
        &["fixed_pad.tsv", "fixed_record.tsv", "fixed_width.tsv"],
    );
    assert!(n > 0);
}
