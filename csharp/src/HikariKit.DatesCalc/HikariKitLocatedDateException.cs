using System;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.DatesCalc
{
    /// <summary>
    /// 場所（定義のどの部分か）つきの日付の誤り。<see cref="HikariKitDateException"/> の一種で、<see cref="Where"/> に場所が入る。
    /// 会社のカレンダーの定義の誤り（<c>HikariKitCalendarException</c>）の土台。
    /// </summary>
    [Serializable]
    public class HikariKitLocatedDateException : HikariKitDateException
    {
        /// <summary>誤りの場所（<c>yearly:2</c> や <c>weekly</c> など）。無ければ null</summary>
        public string Where { get; }

        /// <summary>例外を作る</summary>
        public HikariKitLocatedDateException(HikariKitDateErrorKind kind, string message, string where, string errorCode = null) : base(kind, message, errorCode)
        {
            Where = where;
        }

        /// <summary>種類が Invalid の例外を作る</summary>
        public HikariKitLocatedDateException(string message, string where, string errorCode = null) : this(HikariKitDateErrorKind.Invalid, message, where, errorCode)
        {
        }
    }
}
