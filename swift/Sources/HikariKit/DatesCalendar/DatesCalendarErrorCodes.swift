// 会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 会社のカレンダーのエラー番号
public enum DatesCalendarErrorCodes {
    /// 定義の項目の名前が不正です
    public static let unknownOrDuplicateName = "HK-CAL-0001"

    /// 定義の項目に「=」がありません
    public static let missingEquals = "HK-CAL-0002"

    /// base か holiday の値が不正です
    public static let badBaseOrHoliday = "HK-CAL-0003"

    /// 毎週・第何曜日の指定が不正です
    public static let badWeeklyOrNth = "HK-CAL-0004"

    /// 毎年の休みの日付が不正です
    public static let badYearlyItem = "HK-CAL-0005"

    /// dates・work の日付の指定が不正です
    public static let badDateItem = "HK-CAL-0006"

    /// 営業時間の指定が不正です
    public static let badHours = "HK-CAL-0007"

    /// 日時が YYYY-MM-DD HH:MM の形ではありません
    public static let badDatetime = "HK-CAL-0008"

    /// 分に負の数は渡せません
    public static let negativeMinutes = "HK-CAL-0009"

    /// 3,700 日探しても営業日がありません
    public static let noBusinessDayInLimit = "HK-CAL-0010"
}
