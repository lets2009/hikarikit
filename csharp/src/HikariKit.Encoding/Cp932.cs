using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.CharEncoding
{
    /// <summary><see cref="Cp932.DecodeAt"/> の結果（1 文字と使ったバイト数）</summary>
    public sealed class Cp932Char
    {
        /// <summary>読んだ 1 文字。読めないときは null</summary>
        public string Text { get; }

        /// <summary>使うバイト数（読めないときは読み飛ばす長さ）</summary>
        public int Length { get; }

        internal Cp932Char(string text, int length)
        {
            Text = text;
            Length = length;
        }
    }

    /// <summary>CP932（Windows の Shift_JIS）。同じ字が複数のコードに当たるときは Windows と同じ（髙=FBFC・①=8740）</summary>
    public static class Cp932
    {
        /// <summary>置き換えたあとの (元の位置, 文字) の並び</summary>
        private static void Pieces(int[] cps, Dictionary<int, int[]> mp, List<int> pos, List<int> chars)
        {
            for (int i = 0; i < cps.Length; i++)
            {
                int[] r;
                if (!mp.TryGetValue(cps[i], out r))
                {
                    pos.Add(i);
                    chars.Add(cps[i]);
                }
                else
                {
                    foreach (int rc in r)
                    {
                        pos.Add(i);
                        chars.Add(rc);
                    }
                }
            }
        }

        /// <summary>文字列 → CP932 のバイト列（置き換え表なし）</summary>
        public static byte[] Encode(string s, int onError)
        {
            return Encode(s, onError, "");
        }

        /// <summary>
        /// 文字列 → CP932 のバイト列。置き換え表を先に適用する。
        /// onError（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす
        /// </summary>
        public static byte[] Encode(string s, int onError, string replaceMap)
        {
            try
            {
                if (onError < 0 || onError > 3) throw Fail.Invalid(null, "変換できない文字の扱いが不正です", ComErrorCodes.BadEnum);
                Dictionary<int, int[]> mp = CharConvert.ParseMap(replaceMap);
                var pos = new List<int>();
                var chars = new List<int>();
                Pieces(CodePoints.ToArray(s), mp, pos, chars);
                var o = new List<byte>();
                for (int k = 0; k < chars.Count; k++)
                {
                    byte[] b = Cp932Table.EncodeChar(chars[k]);
                    if (b == null)
                    {
                        if (onError == 0) throw Fail.Invalid(Num.Str(pos[k]), "不正な値です", EncodingErrorCodes.CharNotConvertible);
                        if (onError == 1) b = new byte[] { (byte)'?' };
                        else if (onError == 2) b = Cp932Table.EncodeChar(0x3013);
                        else continue;
                    }
                    o.AddRange(b);
                }
                return o.ToArray();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookCp932Encode, new object[] { s, onError, replaceMap }))
            {
                throw;
            }
        }

        /// <summary>CP932 に変換できない最初の文字の位置（置き換え表なし）。無ければ −1</summary>
        public static long FindUnconvertible(string s)
        {
            return FindUnconvertible(s, "");
        }

        /// <summary>CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ −1</summary>
        public static long FindUnconvertible(string s, string replaceMap)
        {
            try
            {
                Dictionary<int, int[]> mp = CharConvert.ParseMap(replaceMap);
                var pos = new List<int>();
                var chars = new List<int>();
                Pieces(CodePoints.ToArray(s), mp, pos, chars);
                for (int k = 0; k < chars.Count; k++)
                {
                    if (Cp932Table.EncodeChar(chars[k]) == null) return pos[k];
                }
                return -1;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookCp932FindUnconvertible, new object[] { s, replaceMap }))
            {
                throw;
            }
        }

        /// <summary>CP932 のバイト列 → 文字列。onError（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす</summary>
        public static string Decode(byte[] data, int onError)
        {
            try
            {
                if (onError < 0 || onError > 2) throw Fail.Invalid(null, "読めないバイトの扱いが不正です", ComErrorCodes.BadEnum);
                var sb = new StringBuilder();
                int i = 0;
                while (i < data.Length)
                {
                    int n;
                    int c = Cp932Table.DecodeAt(data, i, out n);
                    if (c < 0)
                    {
                        if (onError == 0) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadBytes);
                        if (onError == 1) sb.Append('�');
                    }
                    else sb.Append((char)c);
                    i += n;
                }
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, EncodingErrorCodes.LookCp932Decode, new object[] { data, onError }))
            {
                throw;
            }
        }

        private static int OneChar(string ch)
        {
            int[] cps = CodePoints.ToArray(ch);
            if (cps.Length != 1) throw Fail.Invalid(null, "1 文字ではありません", EncodingErrorCodes.CharNotConvertible);
            return cps[0];
        }

        // ---- 固定長・文字の検査が使う 1 文字の部品

        /// <summary>1 文字 → CP932 のバイト列（表せなければ null）。ch は 1 文字（コードポイント）</summary>
        public static byte[] EncodeChar(string ch)
        {
            return Cp932Table.EncodeChar(OneChar(ch));
        }

        /// <summary>1 文字（コードポイント）→ CP932 のバイト列（表せなければ null）</summary>
        public static byte[] EncodeChar(int codePoint)
        {
            return Cp932Table.EncodeChar(codePoint);
        }

        /// <summary>1 文字の CP932 のバイト数（1 か 2）。表せない文字は null</summary>
        public static int? CharWidth(string ch)
        {
            return CharWidth(OneChar(ch));
        }

        /// <summary>1 文字（コードポイント）の CP932 のバイト数（1 か 2）。表せない文字は null</summary>
        public static int? CharWidth(int codePoint)
        {
            int w = Cp932Table.Width(codePoint);
            if (w == 0) return null;
            return w;
        }

        /// <summary>data[index..] の先頭の 1 文字。Text が null なら読めない（Length は読み飛ばす長さ）</summary>
        public static Cp932Char DecodeAt(byte[] data, int index)
        {
            if (index < 0 || index >= data.Length) throw Fail.Invalid(null, "位置が範囲の外です", EncodingErrorCodes.BadBytes);
            int n;
            int c = Cp932Table.DecodeAt(data, index, out n);
            return new Cp932Char(c < 0 ? null : ((char)c).ToString(), n);
        }
    }
}
