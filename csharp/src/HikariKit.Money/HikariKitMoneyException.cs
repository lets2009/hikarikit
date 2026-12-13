using System;

namespace MileageTechno.HikariKit.Money
{
    /// <summary>範囲外の金額・不正な税率や端数処理の指定</summary>
    [Serializable]
    public class HikariKitMoneyException : ArgumentException
    {
        /// <summary>例外を作る</summary>
        public HikariKitMoneyException(string message) : base(message)
        {
        }
    }
}
