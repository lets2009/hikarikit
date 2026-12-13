//! report を、全言語共通の正解表（report_break.tsv・report_format.tsv・report_page.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_out.rs"]
mod m_out;
#[path = "../runner/m_report.rs"]
mod m_report;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_report::entries(),
        &["report_break.tsv", "report_format.tsv", "report_page.tsv"],
    );
    assert!(n > 0);
}
