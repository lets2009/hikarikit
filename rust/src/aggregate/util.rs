//! aggregate の内部の部品（日付・小数の列の読み取り）。

use crate::dates_calc::error_codes as cec;
use crate::aggregate::error_codes as ec;
use crate::bizcore::scaled::{parse_dec, rescale};
use crate::bizcore::{invalid, Res};
use crate::dates_calc::base::parse_iso;

/// `YYYY-MM-DD`（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID
pub(crate) fn pdate(s: &str) -> Res<i64> {
    let b = s.as_bytes();
    let shaped = b.len() == 10
        && b.iter().enumerate().all(|(i, c)| if i == 4 || i == 7 { *c == b'-' } else { c.is_ascii_digit() });
    parse_iso(s).map_err(|_| {
        if shaped {
            invalid("存在しない日付です").with_code(crate::com_error_codes::NO_SUCH_DATE)
        } else {
            invalid("日付の形が不正です").with_code(cec::DATE_FORMAT)
        }
    })
}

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

/// 日付・カレンダーの部品のエラーを、種類（と場所）を変えずに bizcore のエラーにする（`.bz()?`）
pub(crate) trait Bz<T> {
    /// bizcore のエラーにする
    fn bz(self) -> crate::bizcore::Res<T>;
}

impl<T> Bz<T> for Result<T, crate::dates_calc::DateError> {
    fn bz(self) -> crate::bizcore::Res<T> {
        self.map_err(|e| crate::bizcore::Error::from_kind_name(e.kind().name(), e.message(), None))
    }
}
