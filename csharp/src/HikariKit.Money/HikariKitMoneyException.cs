using System;

namespace MileageTechno.HikariKit.Money
{
    /// <summary>範囲外の金額・不正な税率や端数処理の指定</summary>
    [Serializable]
    public class HikariKitMoneyException : ArgumentException
    {
        /// <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く</summary>
        public string ErrorCode { get; }

        /// <summary>例外を作る（errorCode は省略できる）</summary>
        public HikariKitMoneyException(string message, string errorCode = null) : base(errorCode != null ? "[" + errorCode + "] " + message : message)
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
