//! 業務計算の共通部品（内部）。拡充の新しいモジュール（時刻・勤怠・按分・地方税など）が共有する。
//!
//! エラー（種類と場所）・端数処理・`muldiv`・小さな多倍長（[`Big`]）・ASCII の数の読み取り・spec・表・小数。
//! 利用者が直接呼ぶ関数は持たない。手本は Python 版 `python/hikarikit/bizcore/`。浮動小数点は使わない。
//! 外部クレートなし（128 ビットまでは `i128`・`u128`、それを超える計算は自前の [`Big`]）。

pub mod error_codes;
mod big;
mod decimal;
mod error;
mod num;
pub mod scaled;
mod spec;
mod table;

pub use big::Big;
pub use decimal::*;
pub use error::*;
pub use num::*;
pub use spec::*;
pub use table::*;
