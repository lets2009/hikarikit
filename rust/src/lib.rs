//! JP Hikari Kit Rust 版。外部クレートに依存しない（標準ライブラリだけ）。
//!
//! - [`dates`] 日付: 和暦・祝日・営業日・締め日／支払日・年齢
//! - [`text`] 文字: 全角⇔半角・ひらがな⇔カタカナ・全銀カナ・CP932 の検査
//! - [`number`] 番号: 検査用数字・電話番号・郵便番号・公的コード
//! - [`money`] 金額: 端数処理・消費税・インボイス・漢数字・大字
//! - [`nayose`] 名寄せ: 名寄せ・突合・入金消込の土台になる正規化（全半角・互換文字・旧字体・法人格・カナ・住所のゆれをそろえる）
//! - [`doitsu`] 同一判定: 2 件の似ている度合いの点数・表の中の「同じ」の束ね
//! - [`tsugo`] 突合: 2 つの表の突き合わせ・合算の組み合わせ探し
//! - [`dates_calc`] 日付の計算: 曜日・足し引き・差・月と年・週・年度と四半期・期間・干支・学年
//! - [`dates_text`] 日付の読み書き: いろいろな書き方の日付を読む・Excel の表示形式の記号で書く
//! - [`dates_calendar`] 会社のカレンダー: 文字で書いた定義から営業日・営業時間・祝日の一覧
//! - [`bizcore`] 業務計算の共通部品（内部）: エラー・端数処理・muldiv・小さな多倍長・小数・spec・表
//!
//! 動作は Java 版と同じで、同じ正解表（`tests/vectors/`）で照合している。
//! 対応する Rust は 1.70 以上（edition 2021）。

// 網羅率の測定（cargo llvm-cov・nightly）のときだけ、測れない守りの関数を測定から外す印（#[coverage(off)]）を使う。
// 通常のビルド（stable・1.70 以上）では何も起きない。外した場所の一覧は build/verify/coverage_exclusions_rust.txt
#![cfg_attr(coverage_nightly, feature(coverage_attribute))]

pub mod aggregate;
pub mod allocate;
pub mod bizcore;
pub mod codemap;
pub mod com_error_codes;
mod com_error_detail; // エラーの文に「見る引数」を足す部品（内部用）
pub mod csv;
pub mod dates;
pub mod dates_calc;
pub mod dates_calendar;
pub mod dates_terms;
pub mod dates_text;
pub mod decimal_format;
pub mod delta;
pub mod doitsu;
pub mod encoding;
pub mod fixed;
pub mod hiercode;
pub mod migrate;
pub mod money;
pub mod nayose;
pub mod number;
pub mod numtext;
pub mod ranking;
pub mod ratio;
pub mod reconcile_totals;
pub mod report;
pub mod stats;
pub mod text;
pub mod text_check;
pub mod time;
pub mod tree;
pub mod tsugo;
pub mod validate;

// 内部の部品（クレートの外から呼べない関数）の単体テスト。正解表では作れない入力を確かめる。
// 多くのモジュールをまたぐので、全部のモジュールを選んだときだけ入る（組み立てツールが印 @all-only の行を消す）。
