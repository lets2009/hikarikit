//! ranking: 順位づけ（順位・表の順位・上位 N 件・百分位順位・偏差値）と ABC 分析（区分けの判定・区分ごとの集計・パレート件数）。8 関数。
//!
//! 小数は共通の桁数にそろえた整数で計算し、浮動小数点は使わない。偏差値の途中の値は 128 ビットを超えるので多倍長 `Big` を使う。
//! 依存: `bizcore::scaled`・`bizcore::Big`・`bizcore::parse_spec`。
//! 手本: Python `python/hikarikit/ranking/rank.py`。設計書: `docs/analytics-design.md`・説明書: `docs/analytics.md`。

pub mod error_codes;
pub mod abc;
pub mod rank;

use crate::ranking::error_codes as ec;
use crate::bizcore::scaled::{parse_dec, rescale};
use crate::bizcore::{invalid, Res};

/// 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID
pub(crate) fn col_dec(rows: &[Vec<String>], c: usize) -> Res<(Vec<i64>, usize)> {
    let mut ps = Vec::with_capacity(rows.len());
    for r in rows {
        if r.len() <= c {
            return Err(invalid("行の列が足りません").with_code(ec::ROW_TOO_SHORT));
        }
        ps.push(parse_dec(&r[c])?);
    }
    if ps.is_empty() {
        return Ok((Vec::new(), 0));
    }
    let s = ps.iter().map(|p| p.1).max().unwrap_or(0);
    let mut out = Vec::with_capacity(ps.len());
    for (m, sc) in ps {
        out.push(rescale(m, sc, s)?);
    }
    Ok((out, s))
}
