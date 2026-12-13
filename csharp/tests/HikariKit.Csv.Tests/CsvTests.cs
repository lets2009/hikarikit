using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Csv;
using Xunit;

namespace HikariKitTests
{
    public class CsvTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            CsvFuncs.Register(t);
            Assert.Equal(16, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "csv_cell.tsv", "csv_line.tsv", "csv_sheet.tsv" }) > 100);
        }

        [Fact]
        public void 読み書き()
        {
            List<string[]> r = Sheet.Parse("a,\"b,\"\"c\"\"\"\r\n1,2", 0, false);
            Assert.Equal(2, r.Count);
            Assert.Equal("b,\"c\"", r[0][1]);
            Assert.Equal("a,\"b,\"\"c\"\"\"\n1,2", Sheet.Format(r, 0, 1, 0, 0));
            Assert.Equal(1, Sheet.DetectDelimiter("a\tb\tc"));
            Assert.Null(Sheet.GetCell("a,b", 0, 2, 1));
        }

        [Fact]
        public void セル番地とエラー()
        {
            Assert.Equal(16384, Cell.ColumnToNumber("XFD"));
            Assert.Equal("$B$2", Cell.FormatRef(2, 2, 1));
            Assert.Equal(new[] { 1, 1, 3, 3 }, Cell.ParseRange("C3:A1").ToArray());
            Assert.Equal("!PARSE", Assert.Throws<HikariKitException>(() => Sheet.Parse("\"a", 0, false)).Code);
            Assert.Equal("!RANGE", Assert.Throws<HikariKitException>(() => Cell.ColumnToNumber("XFE")).Code);
        }
    }
}
