using System;

namespace MileageTechno.HikariKit.Nayose
{
    /// <summary>JP Hikari Kit 名寄せモジュールの例外。flags・corpMode が範囲外のときに投げる。</summary>
    [Serializable]
    public class HikariKitNayoseException : ArgumentException
    {
        /// <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く</summary>
        public string ErrorCode { get; }

        /// <summary>例外を作る（errorCode は省略できる）</summary>
        public HikariKitNayoseException(string message, string errorCode = null) : base(errorCode != null ? "[" + errorCode + "] " + message : message)
        {
            ErrorCode = errorCode;
        }
    }
}
