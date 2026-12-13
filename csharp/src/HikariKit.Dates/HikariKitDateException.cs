using System;

namespace MileageTechno.HikariKit.Dates
{
    /// <summary>原因の種類（C 版のエラー番号と対応）</summary>
    public enum HikariKitDateErrorKind
    {
        /// <summary>対応範囲の外（C 版 UF_ERR_RANGE）</summary>
        Range,
        /// <summary>存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID）</summary>
        Invalid,
        /// <summary>文字列を読み取れない（C 版 UF_ERR_PARSE）</summary>
        Parse
    }

    /// <summary>JP Hikari Kit 日付モジュールの例外。<see cref="Kind"/> で原因の種類が分かる。</summary>
    [Serializable]
    public class HikariKitDateException : ArgumentException
    {
        /// <summary>原因の種類</summary>
        public HikariKitDateErrorKind Kind { get; }

        /// <summary>例外を作る</summary>
        public HikariKitDateException(HikariKitDateErrorKind kind, string message) : base(message)
        {
            Kind = kind;
        }
    }
}
