using System;
using System.Collections.Generic;
using Xunit;

namespace MileageTechno.HikariKit.Doitsu.Tests
{
    /// <summary>null を渡したときの誤り</summary>
    public class NullArgTests
    {
        [Fact]
        public void 表やspecがnullなら誤り()
        {
            Assert.Throws<ArgumentNullException>(() => Cluster.Group(null, "fields=1:exact:1"));
            Assert.Throws<ArgumentNullException>(() => Cluster.Pairs(null, "fields=1:exact:1"));
            Assert.Throws<ArgumentNullException>(() => Score.Pair(null, new List<string>(), "fields=1:exact:1"));
            Assert.Throws<ArgumentNullException>(() => Score.Pair(new List<string>(), null, "fields=1:exact:1"));
            Assert.Throws<HikariKitDoitsuException>(() => Score.Pair(new List<string>(), new List<string>(), null));
        }

        [Fact]
        public void 補助面の文字を含む束ねのキーと短い行とnullの詳細()
        {
            var rows = new List<IReadOnlyList<string>>
            {
                new List<string> { "\U00020BB7田太郎", "a" },
                new List<string> { "\U00020BB7田花子" },
                new List<string> { null, "a" },
            };
            IReadOnlyList<GroupRow> g = Cluster.Group(rows, "fields=2:exact:1;threshold=1;block=1:exact:2");
            Assert.Equal(3, g.Count);
            Assert.Equal(new PairRow(1, 2, 3, null).GetHashCode(), new PairRow(1, 2, 3, null).GetHashCode());
        }
    }
}
