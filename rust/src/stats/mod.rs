//! stats: 基本の統計（件数・合計・最小・最大・範囲・平均・中央値・最頻値・分位・四分位範囲・分散・標準偏差・共分散・加重平均・平方根・端数処理。17 関数）。
//!
//! 値の一覧は小数の文字列（空は 0 件）。小数は共通の桁数にそろえた整数で計算し、浮動小数点は使わない。
//! 依存: `bizcore::scaled`（小数の一覧の部品）・`bizcore::Big`（128 ビットを超える途中の値）。
//! 手本: Python `python/hikarikit/stats/basic.py`。設計書: `docs/analytics-design.md`・説明書: `docs/analytics.md`。

pub mod error_codes;
pub mod basic;
