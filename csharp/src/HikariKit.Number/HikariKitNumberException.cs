using System;

namespace MileageTechno.HikariKit.Number
{
    /// <summary>検査用数字を計算できない入力、整形できない番号（桁数違い・数字以外を含む など）</summary>
    [Serializable]
    public class HikariKitNumberException : ArgumentException
    {
        /// <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く</summary>
        public string ErrorCode { get; }

        /// <summary>例外を作る（errorCode は省略できる）</summary>
        public HikariKitNumberException(string message, string errorCode = null) : base(errorCode != null ? "[" + errorCode + "] " + message : message)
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
