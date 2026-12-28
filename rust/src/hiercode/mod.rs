//! hiercode: 階層コード（段ごとの桁数・区切り・0 埋め・文字の種類で決まるコード）の検査・分解・親子・並べ替え・採番。
//!
//! 依存: `bizcore`（エラー・spec・`scaled`）と `tree::load`（親子の表の読み込み）。
//! 設計書: `docs/catalog-hierarchy-design.md`。手本は Python 版 `python/hikarikit/hiercode/`。

pub mod error_codes;
pub mod code;
