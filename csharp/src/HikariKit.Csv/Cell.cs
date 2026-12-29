using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Csv
{
    /// <summary>Excel の列名（A〜XFD）・セル番地（<c>B2</c>・<c>$B$2</c>）・範囲（<c>A1:C3</c>）</summary>
    public static class Cell
    {
        /// <summary>列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE</summary>
        public static int ColumnToNumber(string letters)
        {
            try
            {
                if (!Core.IsLetters(letters)) throw Fail.Invalid(null, "列名ではありません", CsvErrorCodes.BadColumnName);
                return Core.ColNum(letters);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookCellColumnToNumber, new object[] { letters }))
            {
                throw;
            }
        }

        /// <summary>列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE</summary>
        public static string NumberToColumn(long n)
        {
            try
            {
                return Core.ColName(n);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookCellNumberToColumn, new object[] { n }))
            {
                throw;
            }
        }

        /// <summary>セル番地（<c>B2</c>・<c>$B$2</c>・<c>$B2</c>・<c>B$2</c>）→ [列番号, 行番号]</summary>
        public static List<int> ParseRef(string reference)
        {
            try
            {
                int c, r;
                Core.ParseRef(reference, out c, out r);
                return new List<int> { c, r };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookCellParseRef, new object[] { reference }))
            {
                throw;
            }
        }

        /// <summary>列番号・行番号 → セル番地。absolute 0 <c>B2</c>・1 <c>$B$2</c>・2 <c>$B2</c>・3 <c>B$2</c></summary>
        public static string FormatRef(long col, long row, int absolute)
        {
            try
            {
                if (absolute < 0 || absolute > 3) throw Fail.Invalid(null, "絶対参照の番号が不正です", ComErrorCodes.BadEnum);
                string name = Core.ColName(col);
                if (row < 1) throw Fail.Invalid(null, "行番号は 1 以上です", CsvErrorCodes.BadRowNumber);
                if (row > Core.MaxRow) throw Fail.Range("行が 1048576 を超えています", CsvErrorCodes.RowBeyondLimit);
                string ca = absolute == 1 || absolute == 2 ? "$" : "";
                string ra = absolute == 1 || absolute == 3 ? "$" : "";
                return ca + name + ra + Num.Str(row);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookCellFormatRef, new object[] { col, row, absolute }))
            {
                throw;
            }
        }

        /// <summary>範囲（<c>A1:C3</c>・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]</summary>
        public static List<int> ParseRange(string reference)
        {
            try
            {
                int colons = 0;
                foreach (char ch in reference) if (ch == ':') colons++;
                if (colons > 1) throw Fail.Invalid(null, "範囲の書き方が不正です", CsvErrorCodes.BadRange);
                string a = reference, b = reference;
                int p = reference.IndexOf(':');
                if (p >= 0)
                {
                    a = reference.Substring(0, p);
                    b = reference.Substring(p + 1);
                }
                int c1, r1, c2, r2;
                Core.ParseRef(a, out c1, out r1);
                Core.ParseRef(b, out c2, out r2);
                return new List<int> { Math.Min(c1, c2), Math.Min(r1, r2), Math.Max(c1, c2), Math.Max(r1, r2) };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, CsvErrorCodes.LookCellParseRange, new object[] { reference }))
            {
                throw;
            }
        }
    }
}
