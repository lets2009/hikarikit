using System;

namespace MileageTechno.HikariKit.Tsugo
{
    /// <summary>JP Hikari Kit 突合モジュールの例外。spec が不正・列が範囲外・金額が範囲外のときに投げる。</summary>
    [Serializable]
    public class HikariKitTsugoException : ArgumentException
    {
        /// <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く</summary>
        public string ErrorCode { get; }

        /// <summary>例外を作る（errorCode は省略できる）</summary>
        public HikariKitTsugoException(string message, string errorCode = null) : base(errorCode != null ? "[" + errorCode + "] " + message : message)
        {
            ErrorCode = errorCode;
        }

        /// <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        public override string Message
        {
            get { return ErrorLook.Text(this, base.Message); }
        }
    }
}
