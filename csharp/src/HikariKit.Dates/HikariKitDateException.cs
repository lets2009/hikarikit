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

        /// <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く</summary>
        public string ErrorCode { get; }

        /// <summary>例外を作る（errorCode は省略できる）</summary>
        public HikariKitDateException(HikariKitDateErrorKind kind, string message, string errorCode = null) : base(errorCode != null ? "[" + errorCode + "] " + message : message)
        {
            Kind = kind;
            ErrorCode = errorCode;
        }

        /// <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        public override string Message
        {
            get { return ErrorLook.Text(this, base.Message); }
        }
    }
}
