//! time を、全言語共通の正解表（time_clock.tsv・time_datetime.tsv・time_duration.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_time.rs"]
mod m_time;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_time::entries(),
        &["time_clock.tsv", "time_datetime.tsv", "time_duration.tsv"],
    );
    assert!(n > 0);
}
