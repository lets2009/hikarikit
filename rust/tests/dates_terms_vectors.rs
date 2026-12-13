//! dates_terms を、全言語共通の正解表（dates_terms_closing.tsv・dates_terms_contract.tsv・dates_terms_payment.tsv・dates_terms_prorate.tsv・dates_terms_recur.tsv・dates_terms_terms.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_dates_terms.rs"]
mod m_dates_terms;
#[path = "../runner/m_xdate.rs"]
mod m_xdate;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_dates_terms::entries(),
        &["dates_terms_closing.tsv", "dates_terms_contract.tsv", "dates_terms_payment.tsv", "dates_terms_prorate.tsv", "dates_terms_recur.tsv", "dates_terms_terms.tsv"],
    );
    assert!(n > 0);
}
