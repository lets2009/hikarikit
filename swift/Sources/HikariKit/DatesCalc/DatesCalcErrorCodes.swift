// 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付の計算のエラー番号
public enum DatesCalcErrorCodes {
    /// 日付が YYYY-MM-DD の形ではありません
    public static let dateFormat = "HK-CALC-0001"

    /// 年月が YYYY-MM の形ではありません
    public static let yearMonthFormat = "HK-CALC-0002"

    /// 月が 1〜12 の外です
    public static let badMonth = "HK-CALC-0003"

    /// 年度の始まりの月が 1〜12 の外です
    public static let badFiscalStartMonth = "HK-CALC-0004"

    /// 何番目か、曜日の指定が不正です
    public static let badNthOrWeekday = "HK-CALC-0005"

    /// その月に該当の曜日がありません
    public static let noSuchWeekdayInMonth = "HK-CALC-0006"

    /// 終了日が開始日より前です
    public static let endBeforeStart = "HK-CALC-0007"

    /// 期間の始めが終わりより後です
    public static let periodReversed = "HK-CALC-0008"

    /// 一覧が 3,700 個を超えます
    public static let listTooLong = "HK-CALC-0009"

    /// 曜日の組み合わせが 1〜127 の外です
    public static let badWeekdayMask = "HK-CALC-0010"

    /// 元号の名前か年が不正です
    public static let badEraNameOrYear = "HK-CALC-0011"

    /// その元号にない年です
    public static let noSuchEraYear = "HK-CALC-0012"

    /// 決まった桁数の半角数字ではありません
    public static let codeDigits = "HK-CALC-0013"

    /// 元号の番号か年が不正です
    public static let badEraNumberOrYear = "HK-CALC-0014"
}
