//! csv を、全言語共通の正解表（csv_cell.tsv・csv_line.tsv・csv_sheet.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_csv.rs"]
mod m_csv;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_csv::entries(),
        &["csv_cell.tsv", "csv_line.tsv", "csv_sheet.tsv"],
    );
    assert!(n > 0);
}
