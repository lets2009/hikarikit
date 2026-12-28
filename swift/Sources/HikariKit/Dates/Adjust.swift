/// 休みの日を営業日に寄せる方法
public enum Adjust: Int, CaseIterable {
    /// 寄せない
    case none = 0
    /// 翌営業日
    case following
    /// 前営業日
    case preceding
    /// 翌営業日。ただし月をまたぐなら前営業日
    case modifiedFollowing
    /// 前営業日。ただし月をまたぐなら翌営業日
    case modifiedPreceding

    /// C 版などの番号（0〜4）から。範囲外は INVALID
    public init(code: Int) throws {
        guard let a = Adjust(rawValue: code) else {
            throw HikariKitDateError(.invalid, "寄せ方の番号が不正です: \(code)", errorCode: ComErrorCodes.badEnum)
        }
        self = a
    }
}
