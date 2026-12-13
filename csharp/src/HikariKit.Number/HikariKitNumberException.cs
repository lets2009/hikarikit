using System;

namespace MileageTechno.HikariKit.Number
{
    /// <summary>検査用数字を計算できない入力、整形できない番号（桁数違い・数字以外を含む など）</summary>
    [Serializable]
    public class HikariKitNumberException : ArgumentException
    {
        /// <summary>例外を作る</summary>
        public HikariKitNumberException(string message) : base(message)
        {
        }
    }
}
