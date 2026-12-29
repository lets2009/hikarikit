use crate::com_error_codes as com;
use super::error::MoneyError;

/// 端数処理の方法。番号（[`Rounding::code`]）は C 版・COBOL 版などと同じ。
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Rounding {
    /// 切り捨て（0 に近いほうへ。-1.5 → -1）
    Down,
    /// 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
    HalfUp,
    /// 切り上げ（0 から遠いほうへ。-1.2 → -2）
    Up,
    /// 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
    HalfEven,
}

crate::com_error_detail::shape_enum!(Rounding);

impl Rounding {
    /// 番号（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型）
    pub fn code(self) -> i32 {
        match self {
            Rounding::Down => 0,
            Rounding::HalfUp => 1,
            Rounding::Up => 2,
            Rounding::HalfEven => 3,
        }
    }

    /// 番号から端数処理を得る。0〜3 以外はエラー
    pub fn of_code(code: i32) -> Result<Rounding, MoneyError> {
        match code {
            0 => Ok(Rounding::Down),
            1 => Ok(Rounding::HalfUp),
            2 => Ok(Rounding::Up),
            3 => Ok(Rounding::HalfEven),
            _ => Err(MoneyError::new(format!("端数処理の番号が不正です: {}", code)).with_code(com::BAD_ENUM)),
        }
    }
}
