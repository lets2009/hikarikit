using System;

namespace MileageTechno.HikariKit.Doitsu
{
    /// <summary>JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が範囲外・比べる組が多すぎるときに投げる。</summary>
    [Serializable]
    public class HikariKitDoitsuException : ArgumentException
    {
        /// <summary>例外を作る</summary>
        public HikariKitDoitsuException(string message) : base(message)
        {
        }
    }
}
