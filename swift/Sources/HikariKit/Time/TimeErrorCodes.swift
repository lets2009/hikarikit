// 時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 時刻のエラー番号
public enum TimeErrorCodes {
    /// 時刻が HH:MM の形ではありません
    public static let clockFormat = "HK-TIME-0001"

    /// 分・秒が 00〜59 の外です
    public static let minuteOver59 = "HK-TIME-0002"

    /// 時が 00〜47 の外です
    public static let clockHourOutOfRange = "HK-TIME-0003"

    /// 時刻・時間の書き方が読み取れません
    public static let unreadable = "HK-TIME-0004"

    /// 午前・午後の時が 0〜11 の外です
    public static let badAmpmHour = "HK-TIME-0005"

    /// 24 時以上は午前・午後で表せません
    public static let ampmNotAllowed = "HK-TIME-0006"

    /// 小数点以下の桁数が 0〜4 の外です
    public static let badDecimalDigits = "HK-TIME-0007"

    /// 丸める単位が 1〜1440 分の外です
    public static let badRoundUnit = "HK-TIME-0008"

    /// 分・結果が 00:00〜47:59 の外です
    public static let clockResultOutOfRange = "HK-TIME-0009"

    /// 足す分の絶対値が大きすぎます
    public static let addMinutesTooLarge = "HK-TIME-0010"

    /// 終了が開始より前です
    public static let timePeriodReversed = "HK-TIME-0011"

    /// 時間が 99999 時間 59 分の外です
    public static let durationOutOfRange = "HK-TIME-0012"

    /// 小数の時間が分で割り切れません
    public static let notWholeMinute = "HK-TIME-0013"

    /// 日時が YYYY-MM-DD HH:MM の形ではありません
    public static let datetimeFormat = "HK-TIME-0014"

    /// 日時の時刻が不正です
    public static let badDatetimeTime = "HK-TIME-0015"

    /// 日時が範囲の外です
    public static let datetimeOutOfRange = "HK-TIME-0016"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_CLOCK_PARSE = "text|HK-TIME-0004=0"
    static let LOOK_CLOCK_FORMAT = "time,style=|HK-COM-0001=1 HK-TIME-0001=0"
    static let LOOK_CLOCK_TO_MINUTES = "time|HK-TIME-0001=0"
    static let LOOK_CLOCK_FROM_MINUTES = "minutes|HK-COM-0005=0 HK-TIME-0009=0"
    static let LOOK_CLOCK_DIFF_MINUTES = "from,to,overnight=|HK-TIME-0001=0.1"
    static let LOOK_CLOCK_ADD_MINUTES = "time,minutes|HK-COM-0005=1 HK-TIME-0001=0 HK-TIME-0009=1 HK-TIME-0010=1"
    static let LOOK_CLOCK_OVERLAP_MINUTES = "a_from,a_to,b_from,b_to|HK-TIME-0001=0.1.2.3"
    static let LOOK_DURATION_PARSE = "text|HK-TIME-0004=0"
    static let LOOK_DURATION_FORMAT = "minutes,style=|HK-COM-0001=1 HK-COM-0005=0 HK-TIME-0012=0"
    static let LOOK_DURATION_TO_DECIMAL = "minutes,digits=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0007=1 HK-TIME-0012=0"
    static let LOOK_DURATION_FROM_DECIMAL = "text,mode=|HK-COM-0001=1 HK-TIME-0004=0 HK-TIME-0012=0"
    static let LOOK_DURATION_HMS_TO_SECONDS = "text|HK-TIME-0004=0"
    static let LOOK_DURATION_SECONDS_TO_HMS = "seconds|HK-COM-0005=0 HK-TIME-0012=0"
    static let LOOK_DURATION_ROUND_MINUTES = "minutes,unit=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0008=1 HK-TIME-0012=0"
    static let LOOK_DATETIME_ADD_MINUTES = "datetime,minutes|HK-COM-0005=1 HK-TIME-0010=1 HK-TIME-0014=0"
    static let LOOK_DATETIME_DIFF_MINUTES = "from,to|HK-TIME-0014=0.1"
}
