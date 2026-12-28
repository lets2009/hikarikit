//! tree: 親子の表（`子|親|…`）の診断・問い合わせ・深さ優先の並び・積み上げ。
//!
//! 依存: `bizcore`（エラー・`scaled`）。読み込みの部品 [`load`] は hiercode も使う。
//! 設計書: `docs/hierarchy-design.md`、説明書: `docs/hierarchy.md`。手本は Python 版 `python/hikarikit/tree/`。

pub mod error_codes;
pub mod load;
#[allow(clippy::module_inception)]
pub mod tree;
