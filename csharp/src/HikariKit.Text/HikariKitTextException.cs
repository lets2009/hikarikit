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

        /// <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く</summary>
        public string ErrorCode { get; }

        /// <summary>例外を作る（errorCode は省略できる）</summary>
        public HikariKitTextException(int index, string message, string errorCode = null) : base(errorCode != null ? "[" + errorCode + "] " + message : message)
        {
            Index = index;
            ErrorCode = errorCode;
        }

        /// <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        public override string Message
        {
            get { return ErrorLook.Text(this, base.Message); }
        }
    }
}
