using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Csv
{
    /// <summary>CSV 全体の読み書き</summary>
    public static class Sheet
    {
        /// <summary>CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE</summary>
        public static List<string[]> Parse(string text, int delim, bool bom)
        {
            try
            {
                return Core.SheetParse(text, delim, bom);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetParse, new object[] { text, delim, bom }))
            {
                throw;
            }
        }

        /// <summary>表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）</summary>
        public static string Format(IList<string[]> table, int delim, int newline, int mode, int flags)
        {
            try
            {
                char d = Core.Delim(delim);
                string nl = Core.Newline(newline);
                if (flags < 0 || flags > 3) throw Fail.Invalid(null, "flags が不正です", CsvErrorCodes.BadFlags);
                var sb = new StringBuilder();
                if ((flags & 1) != 0) sb.Append(Core.Bom);
                for (int r = 0; r < table.Count; r++)
                {
                    if (r > 0) sb.Append(nl);
                    string[] row = table[r];
                    for (int i = 0; i < row.Length; i++)
                    {
                        if (i > 0) sb.Append(d);
                        sb.Append(Core.Quote(row[i], d, mode));
                    }
                }
                if ((flags & 2) != 0 && table.Count > 0) sb.Append(nl);
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetFormat, new object[] { table, delim, newline, mode, flags }))
            {
                throw;
            }
        }

        /// <summary>区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）</summary>
        public static int DetectDelimiter(string text)
        {
            if (text.Length > 0 && text[0] == Core.Bom) text = text.Substring(1);
            var counts = new int[4];
            bool inq = false;
            int i = 0;
            while (i < text.Length)
            {
                char c = text[i];
                if (c == '"')
                {
                    if (inq && i + 1 < text.Length && text[i + 1] == '"')
                    {
                        i += 2;
                        continue;
                    }
                    inq = !inq;
                }
                else if (!inq)
                {
                    if (c == '\r' || c == '\n')
                    {
                        if (counts[0] + counts[1] + counts[2] + counts[3] != 0) break;
                    }
                    else
                    {
                        for (int k = 0; k < 4; k++) if (c == Core.DelimAt(k)) counts[k]++;
                    }
                }
                i++;
            }
            int best = 0, bc = counts[0];
            for (int k = 1; k < 4; k++)
            {
                if (counts[k] > bc)
                {
                    best = k;
                    bc = counts[k];
                }
            }
            return best;
        }

        /// <summary>件数（BOM は読み飛ばす）</summary>
        public static long RecordCount(string text, int delim)
        {
            try
            {
                return Core.SheetParse(text, delim, true).Count;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetRecordCount, new object[] { text, delim }))
            {
                throw;
            }
        }

        /// <summary>各行の項目の数</summary>
        public static List<int> ColumnCounts(string text, int delim)
        {
            try
            {
                var o = new List<int>();
                foreach (string[] r in Core.SheetParse(text, delim, true)) o.Add(r.Length);
                return o;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetColumnCounts, new object[] { text, delim }))
            {
                throw;
            }
        }

        /// <summary>項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID</summary>
        public static long CheckColumns(string text, int delim, long expected)
        {
            try
            {
                if (expected < 0) throw Fail.Invalid(null, "項目の数が負です", CsvErrorCodes.NegativeColumnCount);
                List<int> counts = ColumnCounts(text, delim);
                if (counts.Count == 0) return 0;
                long want = expected == 0 ? counts[0] : expected;
                for (int i = 0; i < counts.Count; i++)
                {
                    if (counts[i] != want) return i + 1;
                }
                return 0;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetCheckColumns, new object[] { text, delim, expected }))
            {
                throw;
            }
        }

        /// <summary>row 行目（1 始まり）・col 列目の項目。範囲の外は null。row・col が 1 未満は !INVALID</summary>
        public static string GetCell(string text, int delim, long row, long col)
        {
            try
            {
                if (row < 1 || col < 1) throw Fail.Invalid(null, "行・列は 1 以上です", CsvErrorCodes.RowColTooSmall);
                List<string[]> recs = Core.SheetParse(text, delim, true);
                if (row > recs.Count || col > recs[(int)(row - 1)].Length) return null;
                return recs[(int)(row - 1)][(int)(col - 1)];
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookSheetGetCell, new object[] { text, delim, row, col }))
            {
                throw;
            }
        }
    }
}
