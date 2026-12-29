using System;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.CharEncoding
{
    /// <summary>
    /// IBM の EBCDIC。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。
    /// 漢字混在の表はシフトコード（0E で入り 0F で戻る）。表は埋め込み（実行時に data/ は読まない）
    /// </summary>
    public static class Ebcdic
    {
        /// <summary>文字列 → EBCDIC のバイト列。onError 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす</summary>
        public static byte[] Encode(string s, int ccsid, int onError)
        {
            try
            {
                Codec c = Codec.Ebcdic(ccsid);
                if (onError < 0 || onError > 2) throw Fail.Invalid(null, "変換できない文字の扱いが不正です", ComErrorCodes.BadEnum);
                return c.Encode(CodePoints.ToArray(s), onError);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicEncode, new object[] { s, ccsid, onError }))
            {
                throw;
            }
        }

        /// <summary>EBCDIC のバイト列 → 文字列。onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす</summary>
        public static string Decode(byte[] data, int ccsid, int onError)
        {
            try
            {
                Codec c = Codec.Ebcdic(ccsid);
                if (onError < 0 || onError > 2) throw Fail.Invalid(null, "読めないバイトの扱いが不正です", ComErrorCodes.BadEnum);
                return c.Decode(data, onError);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicDecode, new object[] { data, ccsid, onError }))
            {
                throw;
            }
        }

        /// <summary>変換できない最初の文字の位置。無ければ −1</summary>
        public static long FindUnconvertible(string s, int ccsid)
        {
            try
            {
                return Codec.Ebcdic(ccsid).FindUnconvertible(CodePoints.ToArray(s));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicFindUnconvertible, new object[] { s, ccsid }))
            {
                throw;
            }
        }

        /// <summary>EBCDIC として読めるか（シフトの閉じ忘れも誤り）</summary>
        public static bool IsValid(byte[] data, int ccsid)
        {
            try
            {
                Codec c = Codec.Ebcdic(ccsid);
                try
                {
                    c.Decode(data, 0);
                    return true;
                }
                catch (HikariKitException)
                {
                    return false;
                }
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicIsValid, new object[] { data, ccsid }))
            {
                throw;
            }
        }
    }

    /// <summary>
    /// 利用者の変換表（JEF・KEIS・JIPS などを利用者が渡す）。書き方: <c>so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1</c>
    /// （s: は 1 バイト・d: は 2 バイト。<c>|1</c> は Unicode→バイトだけ・<c>|3</c> はバイト→Unicode だけ。省略は往復）。誤りは !INVALID@table:何番目
    /// </summary>
    public static class Custom
    {
        /// <summary>表を読んで検査し、変換の項目数（so・si を除く）を返す</summary>
        public static long CheckTable(string table)
        {
            try
            {
                Codec.ParseCustom(table);
                long n = 0;
                if (table.Length != 0)
                {
                    foreach (string it in table.Split(';'))
                    {
                        if (!it.StartsWith("so=", StringComparison.Ordinal) && !it.StartsWith("si=", StringComparison.Ordinal)) n++;
                    }
                }
                return n;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookCustomCheckTable, new object[] { table }))
            {
                throw;
            }
        }

        /// <summary>文字列 → バイト列。onError 0 エラー・1 代わりの文字（3F）・2 読み飛ばす</summary>
        public static byte[] Encode(string s, string table, int onError)
        {
            try
            {
                Codec c = Codec.ParseCustom(table);
                if (onError < 0 || onError > 2) throw Fail.Invalid(null, "変換できない文字の扱いが不正です", ComErrorCodes.BadEnum);
                return c.Encode(CodePoints.ToArray(s), onError);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookCustomEncode, new object[] { s, table, onError }))
            {
                throw;
            }
        }

        /// <summary>バイト列 → 文字列。onError 0 エラー・1 U+FFFD・2 読み飛ばす</summary>
        public static string Decode(byte[] data, string table, int onError)
        {
            try
            {
                Codec c = Codec.ParseCustom(table);
                if (onError < 0 || onError > 2) throw Fail.Invalid(null, "読めないバイトの扱いが不正です", ComErrorCodes.BadEnum);
                return c.Decode(data, onError);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookCustomDecode, new object[] { data, table, onError }))
            {
                throw;
            }
        }
    }
}
