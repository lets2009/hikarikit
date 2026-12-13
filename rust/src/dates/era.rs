use super::date::Date;

/// 元号
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Era {
    /// 明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う）
    Meiji,
    /// 大正
    Taisho,
    /// 昭和
    Showa,
    /// 平成
    Heisei,
    /// 令和
    Reiwa,
}

impl Era {
    /// 古い順の全元号
    pub const ALL: [Era; 5] = [Era::Meiji, Era::Taisho, Era::Showa, Era::Heisei, Era::Reiwa];

    /// `"令和"`
    pub fn kanji(self) -> &'static str {
        match self {
            Era::Meiji => "明治",
            Era::Taisho => "大正",
            Era::Showa => "昭和",
            Era::Heisei => "平成",
            Era::Reiwa => "令和",
        }
    }

    /// `'R'`
    pub fn letter(self) -> char {
        match self {
            Era::Meiji => 'M',
            Era::Taisho => 'T',
            Era::Showa => 'S',
            Era::Heisei => 'H',
            Era::Reiwa => 'R',
        }
    }

    /// 元号の始まりの日
    pub fn start(self) -> Date {
        match self {
            Era::Meiji => Date::ymd(1868, 1, 25),
            Era::Taisho => Date::ymd(1912, 7, 30),
            Era::Showa => Date::ymd(1926, 12, 25),
            Era::Heisei => Date::ymd(1989, 1, 8),
            Era::Reiwa => Date::ymd(2019, 5, 1),
        }
    }

    /// C 版の元号番号（明治=1 … 令和=5）
    pub fn code(self) -> i32 {
        self.index() as i32 + 1
    }

    pub(crate) fn index(self) -> usize {
        match self {
            Era::Meiji => 0,
            Era::Taisho => 1,
            Era::Showa => 2,
            Era::Heisei => 3,
            Era::Reiwa => 4,
        }
    }
}
