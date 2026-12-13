//! reconcile_totals を、全言語共通の正解表（reconcile_totals_hash.tsv・reconcile_totals_totals.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_reconcile_totals.rs"]
mod m_reconcile_totals;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_reconcile_totals::entries(),
        &["reconcile_totals_hash.tsv", "reconcile_totals_totals.tsv"],
    );
    assert!(n > 0);
}
