using System;

namespace MileageTechno.HikariKit.Nayose
{
    /// <summary>JP Hikari Kit 名寄せモジュールの例外。flags・corpMode が範囲外のときに投げる。</summary>
    [Serializable]
    public class HikariKitNayoseException : ArgumentException
    {
        /// <summary>例外を作る</summary>
        public HikariKitNayoseException(string message) : base(message)
        {
        }
    }
}
