using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.Dates.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors の CSV）を読む</summary>
    internal static class Vectors
    {
        internal static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            // テストの実行場所から上にたどって tests/vectors を探す
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "holidays.csv"))) return p;
                dir = dir.Parent;
            }
            throw new DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください");
        }

        /// <summary>見出しとコメントを除いた行（末尾の空の列も残す）</summary>
        internal static List<string[]> Read(string name)
        {
            var rows = new List<string[]>();
            bool header = true;
            foreach (string line in File.ReadAllLines(Path.Combine(Dir(), name), Encoding.UTF8))
            {
                if (line.Length == 0 || line.StartsWith("#", StringComparison.Ordinal)) continue;
                if (header) { header = false; continue; }
                rows.Add(line.Split(','));
            }
            return rows;
        }

        internal static DateTime D(string s)
        {
            return DateTime.ParseExact(s, "yyyy-MM-dd", CultureInfo.InvariantCulture);
        }

        internal static string Iso(DateTime d)
        {
            return d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        }

        internal static BusinessCalendar Calendar(string flags, string extra)
        {
            var days = extra.Length == 0 ? new DateTime[0] : extra.Split(';').Select(D).ToArray();
            return BusinessCalendar.Of((OffDays)int.Parse(flags, CultureInfo.InvariantCulture)).WithClosedDays(days);
        }

        internal static int I(string s)
        {
            return int.Parse(s, CultureInfo.InvariantCulture);
        }

        internal static string KindName(HikariKitDateException e)
        {
            return e.Kind.ToString().ToUpperInvariant();
        }
    }
}
