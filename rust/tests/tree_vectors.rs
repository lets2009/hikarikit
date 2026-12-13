//! tree を、全言語共通の正解表（tree_diag.tsv・tree_order.tsv・tree_query.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_out.rs"]
mod m_out;
#[path = "../runner/m_tree.rs"]
mod m_tree;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_tree::entries(),
        &["tree_diag.tsv", "tree_order.tsv", "tree_query.tsv"],
    );
    assert!(n > 0);
}
