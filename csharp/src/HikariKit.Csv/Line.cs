using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Csv
{
    /// <summary>項目と 1 件（1 行）の読み書き。quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む</summary>
    public static class Line
    {
        /// <summary>項目を書く（区切り・<c>"</c>・CR・LF を含むときは <c>"</c> で囲み、中の <c>"</c> は 2 つにする）</summary>
        public static string QuoteField(string s, int delim, int mode)
        {
            try
            {
                return Core.Quote(s, Core.Delim(delim), mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookLineQuoteField, new object[] { s, delim, mode }))
            {
                throw;
            }
        }

        /// <summary>表計算で式として実行されうる先頭（<c>= + - @</c> タブ CR）の前に <c>'</c> を付ける。allowNumbers なら <c>-12.5</c> のような数はそのまま</summary>
        public static string NeutralizeFormula(string s, bool allowNumbers)
        {
            if (s.Length > 0 && "=+-@\t\r".IndexOf(s[0]) >= 0)
            {
                if (allowNumbers && Core.IsPlainNumber(s)) return s;
                return "'" + s;
            }
            return s;
        }

        /// <summary>1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE</summary>
        public static List<string[]> ParseRecord(string text, int delim)
        {
            try
            {
                char d = Core.Delim(delim);
                List<string[]> recs = Core.ParseRecords(text, d);
                if (recs.Count != 1) throw Fail.Parse("1 件ではありません", null, CsvErrorCodes.NotOneRecord);
                return recs;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookLineParseRecord, new object[] { text, delim }))
            {
                throw;
            }
        }

        /// <summary>1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）</summary>
        public static string FormatRecord(IList<string[]> table, int delim, int mode)
        {
            try
            {
                char d = Core.Delim(delim);
                if (table.Count != 1) throw Fail.Invalid(null, "1 行ではありません", CsvErrorCodes.NotOneRow);
                var sb = new StringBuilder();
                string[] row = table[0];
                for (int i = 0; i < row.Length; i++)
                {
                    if (i > 0) sb.Append(d);
                    sb.Append(Core.Quote(row[i], d, mode));
                }
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookLineFormatRecord, new object[] { table, delim, mode }))
            {
                throw;
            }
        }
    }
}
