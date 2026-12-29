use crate::com_error_codes as com;
use super::error::DateError;

/// 休みの日を営業日に寄せる方法
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum Adjust {
    /// 寄せない
    None,
    /// 翌営業日
    Following,
    /// 前営業日
    Preceding,
    /// 翌営業日。ただし月をまたぐなら前営業日
    ModifiedFollowing,
    /// 前営業日。ただし月をまたぐなら翌営業日
    ModifiedPreceding,
}

crate::com_error_detail::shape_enum!(Adjust);

impl Adjust {
    /// C 版などの番号（0〜4）から。範囲外は INVALID。
    pub fn of_code(code: i32) -> Result<Adjust, DateError> {
        match code {
            0 => Ok(Adjust::None),
            1 => Ok(Adjust::Following),
            2 => Ok(Adjust::Preceding),
            3 => Ok(Adjust::ModifiedFollowing),
            4 => Ok(Adjust::ModifiedPreceding),
            _ => Err(DateError::invalid(format!("寄せ方の番号が不正です: {}", code)).with_code(com::BAD_ENUM)),
        }
    }
}
