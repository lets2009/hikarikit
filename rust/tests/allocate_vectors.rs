//! allocate を、全言語共通の正解表（allocate_average.tsv・allocate_price.tsv・allocate_split.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_allocate.rs"]
mod m_allocate;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_allocate::entries(),
        &["allocate_average.tsv", "allocate_price.tsv", "allocate_split.tsv"],
    );
    assert!(n > 0);
}
