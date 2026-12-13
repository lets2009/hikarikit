//! encoding を、全言語共通の正解表（encoding_cp932.tsv・encoding_custom.tsv・encoding_ebcdic.tsv・encoding_utf.tsv）で全件照合する（実行役の関数の表を通す。tests/wire_common）。

#[path = "../runner/m_bizcore.rs"]
mod m_bizcore;
#[path = "../runner/m_encoding.rs"]
mod m_encoding;
#[path = "../runner/proto.rs"]
mod proto;
mod wire_common;

#[test]
fn 全関数の正解表() {
    let n = wire_common::check_tables(
        m_encoding::entries(),
        &["encoding_cp932.tsv", "encoding_custom.tsv", "encoding_ebcdic.tsv", "encoding_utf.tsv"],
    );
    assert!(n > 0);
}
