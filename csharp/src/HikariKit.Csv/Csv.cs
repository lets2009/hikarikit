using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Csv
{
    /// <summary>
    /// CSV・TSV の共通の部品。標準ライブラリの CSV の機能も浮動小数点も使わない。
    /// 表は「行 × 文字列の列」。区切り delim: 0 <c>,</c>・1 タブ・2 <c>;</c>・3 <c>|</c>
    /// </summary>
    internal static class Core
    {
        internal const int MaxCol = 16384;           // Excel の列の数（XFD）
        internal const int MaxRow = 1048576;         // Excel の行の数
        internal const int MaxRecords = 1000000;
        internal const char Bom = '﻿';
        private static readonly char[] Delims = { ',', '\t', ';', '|' };
        private static readonly string[] Newlines = { "\r\n", "\n", "\r" };

        internal static char Delim(int d)
        {
            if (d < 0 || d > 3) throw Fail.Invalid(null, "区切りの番号が不正です", ComErrorCodes.BadEnum);
            return Delims[d];
        }

        internal static char DelimAt(int k)
        {
            return Delims[k];
        }

        internal static string Newline(int n)
        {
            if (n < 0 || n > 2) throw Fail.Invalid(null, "改行の番号が不正です", ComErrorCodes.BadEnum);
            return Newlines[n];
        }

        internal static bool Digits(string t)
        {
            if (t.Length == 0) return false;
            foreach (char c in t) if (c < '0' || c > '9') return false;
            return true;
        }

        internal static bool IsPlainNumber(string s)
        {
            string t = s.Length > 0 && s[0] == '-' ? s.Substring(1) : s;
            if (t.Length == 0) return false;
            int dot = t.IndexOf('.');
            if (dot >= 0) return Digits(t.Substring(0, dot)) && Digits(t.Substring(dot + 1));
            return Digits(t);
        }

        internal static string Quote(string s, char d, int mode)
        {
            if (mode < 0 || mode > 2) throw Fail.Invalid(null, "引用の番号が不正です", ComErrorCodes.BadEnum);
            bool need = s.IndexOf(d) >= 0 || s.IndexOf('"') >= 0 || s.IndexOf('\r') >= 0 || s.IndexOf('\n') >= 0;
            if (mode == 1) need = true;
            else if (mode == 2) need = need || !(s.Length == 0 || IsPlainNumber(s));
            return need ? "\"" + s.Replace("\"", "\"\"") + "\"" : s;
        }

        /// <summary>text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字</summary>
        internal static List<string[]> ParseRecords(string text, char d)
        {
            var recs = new List<string[]>();
            int i = 0, n = text.Length;
            while (i < n)
            {
                var row = new List<string>();
                while (true)
                {
                    if (i < n && text[i] == '"')
                    {
                        i++;
                        var buf = new StringBuilder();
                        while (true)
                        {
                            if (i >= n) throw Fail.Parse("引用符が閉じていません", null, CsvErrorCodes.UnclosedQuote);
                            char c = text[i];
                            if (c == '"')
                            {
                                if (i + 1 < n && text[i + 1] == '"')
                                {
                                    buf.Append('"');
                                    i += 2;
                                    continue;
                                }
                                i++;
                                break;
                            }
                            buf.Append(c);
                            i++;
                        }
                        row.Add(buf.ToString());
                        if (i < n && text[i] != d && text[i] != '\r' && text[i] != '\n')
                            throw Fail.Parse("閉じ引用符のあとに余計な文字があります", null, CsvErrorCodes.TextAfterQuote);
                    }
                    else
                    {
                        int j = i;
                        while (j < n && text[j] != d && text[j] != '\r' && text[j] != '\n') j++;
                        row.Add(text.Substring(i, j - i));
                        i = j;
                    }
                    if (i < n && text[i] == d)
                    {
                        i++;
                        if (i >= n)
                        {
                            row.Add("");
                            break;
                        }
                        continue;
                    }
                    break;
                }
                recs.Add(row.ToArray());
                if (recs.Count > MaxRecords) throw Fail.Range("行が多すぎます", CsvErrorCodes.TooManyRecords);
                if (i < n)
                {
                    if (text[i] == '\r') i += (i + 1 < n && text[i + 1] == '\n') ? 2 : 1;
                    else i++;
                }
            }
            return recs;
        }

        internal static List<string[]> SheetParse(string text, int delim, bool bom)
        {
            char d = Delim(delim);
            if (bom && text.Length > 0 && text[0] == Bom) text = text.Substring(1);
            return ParseRecords(text, d);
        }

        // ---------------------------------------------------------------- Excel の列名・セル番地
        internal static int ColNum(string letters)
        {
            int v = 0;
            foreach (char c in letters)
            {
                v = v * 26 + ((c >= 'a' && c <= 'z') ? c - 'a' + 1 : c - 'A' + 1);
                if (v > MaxCol) throw Fail.Range("列が XFD を超えています", CsvErrorCodes.ColumnBeyondXfd);
            }
            return v;
        }

        internal static bool IsLetters(string s)
        {
            if (s.Length == 0) return false;
            foreach (char c in s) if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z'))) return false;
            return true;
        }

        internal static string ColName(long n)
        {
            if (n < 1) throw Fail.Invalid(null, "列番号は 1 以上です", CsvErrorCodes.ColumnNumberTooSmall);
            if (n > MaxCol) throw Fail.Range("列番号が 16384 を超えています", CsvErrorCodes.ColumnBeyondXfd);
            var o = new StringBuilder();
            while (n > 0)
            {
                long r = (n - 1) % 26;
                n = (n - 1) / 26;
                o.Insert(0, (char)(65 + r));
            }
            return o.ToString();
        }

        internal static void ParseRef(string s, out int col, out int row)
        {
            int i = 0;
            if (s.Length > 0 && s[0] == '$') i = 1;
            int j = i;
            while (j < s.Length && ((s[j] >= 'A' && s[j] <= 'Z') || (s[j] >= 'a' && s[j] <= 'z'))) j++;
            string letters = s.Substring(i, j - i);
            if (letters.Length == 0) throw Fail.Invalid(null, "列の英字がありません", CsvErrorCodes.BadColumnName);
            if (j < s.Length && s[j] == '$') j++;
            string digits = s.Substring(j);
            if (digits.Length == 0 || !Digits(digits) || digits[0] == '0') throw Fail.Invalid(null, "行番号が不正です", CsvErrorCodes.BadRowNumber);
            col = ColNum(letters);
            if (digits.Length > 7 || long.Parse(digits, System.Globalization.CultureInfo.InvariantCulture) > MaxRow)
                throw Fail.Range("行が 1048576 を超えています", CsvErrorCodes.RowBeyondLimit);
            row = int.Parse(digits, System.Globalization.CultureInfo.InvariantCulture);
        }
    }
}
