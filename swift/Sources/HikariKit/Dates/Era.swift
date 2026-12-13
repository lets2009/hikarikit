/// 元号
public enum Era: Int, CaseIterable {
    /// 明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う）
    case meiji = 0
    case taisho
    case showa
    case heisei
    case reiwa

    /// "令和"
    public var kanji: String {
        switch self {
        case .meiji: return "明治"
        case .taisho: return "大正"
        case .showa: return "昭和"
        case .heisei: return "平成"
        case .reiwa: return "令和"
        }
    }

    /// "R"
    public var letter: String {
        switch self {
        case .meiji: return "M"
        case .taisho: return "T"
        case .showa: return "S"
        case .heisei: return "H"
        case .reiwa: return "R"
        }
    }

    /// 元号の始まりの日
    public var start: CalendarDate {
        switch self {
        case .meiji: return CalendarDate(unchecked: 1868, 1, 25)
        case .taisho: return CalendarDate(unchecked: 1912, 7, 30)
        case .showa: return CalendarDate(unchecked: 1926, 12, 25)
        case .heisei: return CalendarDate(unchecked: 1989, 1, 8)
        case .reiwa: return CalendarDate(unchecked: 2019, 5, 1)
        }
    }

    /// C 版の元号番号（明治 = 1 … 令和 = 5）
    public var code: Int { rawValue + 1 }
}
