using System;

namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>拡充の新しいモジュールのエラーの種類（実行役では <c>!RANGE</c> などと書く）</summary>
    public enum HikariKitErrorKind
    {
        /// <summary>扱える範囲の外（金額・件数・日付など）</summary>
        Range,
        /// <summary>値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など）</summary>
        Invalid,
        /// <summary>文字列を読み取れない（書き方の誤り）</summary>
        Parse,
        /// <summary>表（table）の行の列の数が、関数の決まった形と違う（実行役では !PROTOCOL）</summary>
        Protocol,
    }

    /// <summary>拡充の新しいモジュールの例外。<see cref="Kind"/> が種類、<see cref="Where"/> が場所（無ければ null。空文字と区別する）</summary>
    [Serializable]
    public class HikariKitException : Exception
    {
        /// <summary>エラーの種類</summary>
        public HikariKitErrorKind Kind { get; }

        /// <summary>場所（<c>!INVALID@場所</c> の場所）。無ければ null</summary>
        public string Where { get; }

        /// <summary>例外を作る</summary>
        public HikariKitException(HikariKitErrorKind kind, string message, string where, string errorCode = null)
            : base(errorCode != null ? "[" + errorCode + "] " + message : message)
        {
            Kind = kind;
            Where = where;
            ErrorCode = errorCode;
        }

        /// <summary>エラー番号（<c>HK-CSV-0001</c> など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く</summary>
        public string ErrorCode { get; }

        /// <summary>実行役の書き方（<c>!RANGE</c>・<c>!INVALID@spec</c> など）</summary>
        public string Code
        {
            get { return "!" + Kind.ToString().ToUpperInvariant() + (Where != null ? "@" + Where : ""); }
        }

        /// <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        public override string Message
        {
            get { return ErrorLook.Text(this, base.Message); }
        }
    }

    /// <summary>例外を作る小さな部品</summary>
    public static class Fail
    {
        /// <summary>範囲の外（場所は付けない）</summary>
        public static HikariKitException Range(string message = "範囲の外です", string errorCode = null)
        {
            return new HikariKitException(HikariKitErrorKind.Range, message, null, errorCode);
        }

        /// <summary>不正な値（場所は null か文字列）</summary>
        public static HikariKitException Invalid(string where = null, string message = "不正な値です", string errorCode = null)
        {
            return new HikariKitException(HikariKitErrorKind.Invalid,
                message + (!string.IsNullOrEmpty(where) ? "（" + where + "）" : ""), where, errorCode);
        }

        /// <summary>読み取れない</summary>
        public static HikariKitException Parse(string message = "読み取れません", string where = null, string errorCode = null)
        {
            return new HikariKitException(HikariKitErrorKind.Parse, message, where, errorCode);
        }

        /// <summary>表の列の数が違う（!PROTOCOL）</summary>
        public static HikariKitException Shape(string message = "表の列の数が違います")
        {
            return new HikariKitException(HikariKitErrorKind.Protocol, message, null);
        }
    }
}
