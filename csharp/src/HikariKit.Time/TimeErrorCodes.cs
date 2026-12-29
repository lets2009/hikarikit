namespace MileageTechno.HikariKit.Time
{
    /// <summary>時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class TimeErrorCodes
    {
        /// <summary>時刻が HH:MM の形ではありません</summary>
        public const string ClockFormat = "HK-TIME-0001";

        /// <summary>分・秒が 00〜59 の外です</summary>
        public const string MinuteOver59 = "HK-TIME-0002";

        /// <summary>時が 00〜47 の外です</summary>
        public const string ClockHourOutOfRange = "HK-TIME-0003";

        /// <summary>時刻・時間の書き方が読み取れません</summary>
        public const string Unreadable = "HK-TIME-0004";

        /// <summary>午前・午後の時が 0〜11 の外です</summary>
        public const string BadAmpmHour = "HK-TIME-0005";

        /// <summary>24 時以上は午前・午後で表せません</summary>
        public const string AmpmNotAllowed = "HK-TIME-0006";

        /// <summary>小数点以下の桁数が 0〜4 の外です</summary>
        public const string BadDecimalDigits = "HK-TIME-0007";

        /// <summary>丸める単位が 1〜1440 分の外です</summary>
        public const string BadRoundUnit = "HK-TIME-0008";

        /// <summary>分・結果が 00:00〜47:59 の外です</summary>
        public const string ClockResultOutOfRange = "HK-TIME-0009";

        /// <summary>足す分の絶対値が大きすぎます</summary>
        public const string AddMinutesTooLarge = "HK-TIME-0010";

        /// <summary>終了が開始より前です</summary>
        public const string TimePeriodReversed = "HK-TIME-0011";

        /// <summary>時間が 99999 時間 59 分の外です</summary>
        public const string DurationOutOfRange = "HK-TIME-0012";

        /// <summary>小数の時間が分で割り切れません</summary>
        public const string NotWholeMinute = "HK-TIME-0013";

        /// <summary>日時が YYYY-MM-DD HH:MM の形ではありません</summary>
        public const string DatetimeFormat = "HK-TIME-0014";

        /// <summary>日時の時刻が不正です</summary>
        public const string BadDatetimeTime = "HK-TIME-0015";

        /// <summary>日時が範囲の外です</summary>
        public const string DatetimeOutOfRange = "HK-TIME-0016";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookClockParse = "text|HK-TIME-0004=0";
        internal const string LookClockFormat = "time,style=|HK-COM-0001=1 HK-TIME-0001=0";
        internal const string LookClockToMinutes = "time|HK-TIME-0001=0";
        internal const string LookClockFromMinutes = "minutes|HK-COM-0005=0 HK-TIME-0009=0";
        internal const string LookClockDiffMinutes = "from,to,overnight=|HK-TIME-0001=0.1";
        internal const string LookClockAddMinutes = "time,minutes|HK-COM-0005=1 HK-TIME-0001=0 HK-TIME-0009=1 HK-TIME-0010=1";
        internal const string LookClockOverlapMinutes = "a_from,a_to,b_from,b_to|HK-TIME-0001=0.1.2.3";
        internal const string LookDurationParse = "text|HK-TIME-0004=0";
        internal const string LookDurationFormat = "minutes,style=|HK-COM-0001=1 HK-COM-0005=0 HK-TIME-0012=0";
        internal const string LookDurationToDecimal = "minutes,digits=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0007=1 HK-TIME-0012=0";
        internal const string LookDurationFromDecimal = "text,mode=|HK-COM-0001=1 HK-TIME-0004=0 HK-TIME-0012=0";
        internal const string LookDurationHmsToSeconds = "text|HK-TIME-0004=0";
        internal const string LookDurationSecondsToHms = "seconds|HK-COM-0005=0 HK-TIME-0012=0";
        internal const string LookDurationRoundMinutes = "minutes,unit=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0008=1 HK-TIME-0012=0";
        internal const string LookDatetimeAddMinutes = "datetime,minutes|HK-COM-0005=1 HK-TIME-0010=1 HK-TIME-0014=0";
        internal const string LookDatetimeDiffMinutes = "from,to|HK-TIME-0014=0.1";
    }
}
