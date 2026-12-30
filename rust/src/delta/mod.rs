//! 差分の抽出（delta）: 移行の前後の表を、キーの列で突き合わせて 追加・変更・削除 を出す。
//! 説明書_データ移行モジュール.md。依存は bizcore・migrate。関数 id `delta.diff.diff` → [`diff::diff`]。

pub mod error_codes;
pub mod diff;
