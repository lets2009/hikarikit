using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;
using Xunit;
using static MileageTechno.HikariKit.DatesText.Tests.Vectors;

namespace MileageTechno.HikariKit.DatesText.Tests
{
    public class DatesTextTests
    {
        private static readonly string[] Tables = { "dates_ext_text_parse.tsv", "dates_ext_text_format.tsv" };

        private static SortedDictionary<string, Func<string[], object>> Fns()
        {
            var f = new SortedDictionary<string, Func<string[], object>>(StringComparer.Ordinal);
            f["dates.text.parse_date"] = r => DateText.ParseDate(r[0]);
            f["dates.text.format_date"] = r => DateText.FormatDate(D(r[0]), r[1]);
            f["dates.text.format_range"] = r => DateText.FormatRange(D(r[0]), D(r[1]), I(r[2]));
            f["dates.text.parse_year_month"] = r => DateText.ParseYearMonth(r[0]);
            f["dates.text.format_year_month"] = r => DateText.FormatYearMonth(r[0], I(r[1]));
            return f;
        }

        [Fact]
        public void 全関数の正解表()
        {
            var fns = Fns();
            Assert.Equal(5, fns.Count);
            int n = Check(Tables, fns);
            Assert.True(n > 800, "照合した行数: " + n);
        }

        [Fact]
        public void 読み取りは日付型で返す()
        {
            Assert.Equal(new DateTime(2026, 1, 5), DateText.ParseDate("令和8年1月5日（月）"));
            Assert.Equal(new DateTime(2019, 5, 1), DateText.ParseDate("令和元年5月1日"));
        }

        [Fact]
        public void 誤りの種類()
        {
            var cases = new[]
            {
                new object[] { "1/5", HikariKitDateErrorKind.Parse },
                new object[] { "2026/2/30", HikariKitDateErrorKind.Invalid },
                new object[] { "2026年1月5日(火)", HikariKitDateErrorKind.Invalid },
                new object[] { "平成32年1月1日", HikariKitDateErrorKind.Invalid },
            };
            foreach (object[] c in cases)
            {
                var e = Assert.Throws<HikariKitDateException>(() => DateText.ParseDate((string)c[0]));
                Assert.True((HikariKitDateErrorKind)c[1] == e.Kind, (string)c[0]);
            }
        }

        [Fact]
        public void 書式()
        {
            Assert.Equal("令和8年12月10日(木)", DateText.FormatDate(new DateTime(2026, 12, 10), "ggge年m月d日(aaa)"));
            Assert.Equal("2026年4月1日〜30日",
                DateText.FormatRange(new DateTime(2026, 4, 1), new DateTime(2026, 4, 30), DateText.RangeSeirekiShort));
        }
    }
}
