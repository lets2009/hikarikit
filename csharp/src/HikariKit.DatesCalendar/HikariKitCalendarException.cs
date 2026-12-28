using System;
using MileageTechno.HikariKit.DatesCalc;

namespace MileageTechno.HikariKit.DatesCalendar
{
    /// <summary>
    /// カレンダーの定義の誤り。<see cref="HikariKitLocatedDateException.Where"/> に場所（<c>yearly:2</c> や <c>weekly</c> など）が入る（無ければ null）。
    /// 実行役の取り決めでは <c>!INVALID@yearly:2</c> と書く。
    /// </summary>
    [Serializable]
    public class HikariKitCalendarException : HikariKitLocatedDateException
    {
        /// <summary>種類が Invalid の例外を作る</summary>
        public HikariKitCalendarException(string message, string where, string errorCode = null) : base(message, where, errorCode)
        {
        }
    }
}
