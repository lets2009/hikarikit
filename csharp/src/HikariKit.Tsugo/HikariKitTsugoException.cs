using System;

namespace MileageTechno.HikariKit.Tsugo
{
    /// <summary>JP Hikari Kit 突合モジュールの例外。spec が不正・列が範囲外・金額が範囲外のときに投げる。</summary>
    [Serializable]
    public class HikariKitTsugoException : ArgumentException
    {
        /// <summary>例外を作る</summary>
        public HikariKitTsugoException(string message) : base(message)
        {
        }
    }
}
