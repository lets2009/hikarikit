//! 差分の抽出（delta）: 移行の前後の表を、キーの列で突き合わせて 追加・変更・削除 を出す。
//! 設計書 docs/migrate-design.md・説明書 docs/migrate.md。依存は bizcore・migrate。関数 id `delta.diff.diff` → [`diff::diff`]。

pub mod error_codes;
pub mod diff;
