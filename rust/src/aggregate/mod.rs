//! aggregate: 集計の部品（期間の名前・年齢階級・度数分布・クロス集計・キーごとの集計）。
//!
//! - `period`: 期間の名前（日・週・月・四半期・半期・年度・年・月度）と期間ごとの集計
//! - `age`: 年齢階級
//! - `histogram`: 度数分布
//! - `cross`: クロス集計
//! - `group`: キーごとの集計
//!
//! 依存: `crate::bizcore`（エラー・spec・小数の部品 `scaled`）・`crate::dates_calc::base`（通日の計算）。
//! 月度の名前だけは `dates_terms` の機能が要るため、仮の `fiscal_shim` を経由する（dates_terms の完成後に差し替える）。
//! 設計書: `docs/analytics-design.md`、説明書: `docs/analytics.md`。手本は Python 版 `python/hikarikit/aggregate/aggregate.py`。

pub mod error_codes;
pub mod age;
pub mod cross;
pub mod group;
pub mod histogram;
pub mod period;
mod util;
