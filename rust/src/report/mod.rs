//! report: 帳票の部品（キーが変わる所の小計・合計、改ページ、表示の整え）。
//!
//! - `break_`: キーが変わる所（小計・合計の行の差し込み、切れ目の段、累計）
//! - `page`: 改ページ（ページの先頭行・ページ番号・ページごとの繰越）
//! - `format`: 表示の整え（同じ値の空白化・表示幅・桁そろえ・金額の書式）
//!
//! 依存: `crate::bizcore`（エラー・spec・小数の部品 `scaled`）。浮動小数点は使わない。
//! 設計書: `docs/report-design.md`、説明書: `docs/report.md`。手本は Python 版 `python/hikarikit/report/report.py`。

pub mod error_codes;
pub mod break_;
pub mod format;
pub mod page;
mod util;
