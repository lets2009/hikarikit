using System;

namespace MileageTechno.HikariKit.Text
{
    /// <summary>
    /// JP Hikari Kit 文字モジュールの例外。
    /// <see cref="Index"/> で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
    /// </summary>
    [Serializable]
    public class HikariKitTextException : ArgumentException
    {
        /// <summary>変換できなかった文字の位置（コードポイント単位・0 始まり）</summary>
        public int Index { get; }

        /// <summary>例外を作る</summary>
        public HikariKitTextException(int index, string message) : base(message)
        {
            Index = index;
        }
    }
}
