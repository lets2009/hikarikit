using System;
using MileageTechno.HikariKit.Dates;
using Xunit;

namespace MileageTechno.HikariKit.Dates.Tests
{
    public class AgesTests
    {
        [Fact]
        public void 満年齢()
        {
            foreach (var r in Vectors.Read("age.csv"))
            {
                Assert.True(Vectors.I(r[2]) == Ages.Age(Vectors.D(r[0]), Vectors.D(r[1])), r[0] + " " + r[1]);
            }
            Assert.Throws<HikariKitDateException>(() => Ages.Age(new DateTime(2026, 12, 9), new DateTime(2026, 12, 8)));
        }

        [Fact]
        public void 入学年()
        {
            foreach (var r in Vectors.Read("school_entry.csv"))
            {
                Assert.True(Vectors.I(r[1]) == Ages.SchoolEntryYear(Vectors.D(r[0])), r[0]);
            }
        }
    }
}
