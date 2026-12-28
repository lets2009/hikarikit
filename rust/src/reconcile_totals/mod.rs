//! 移行の照合（reconcile_totals）: 移行の前後でデータが変わっていないことを、件数・合計・ハッシュで確かめる。
//! 設計書 docs/migrate-design.md・説明書 docs/migrate.md。依存は bizcore・migrate。SHA-256 は自前（`sha256`）。
//! 関数 id `reconcile_totals.total.column_sum` → [`total::column_sum`]。

pub mod error_codes;
mod sha256;
pub mod total;
