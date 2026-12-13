using System;
using Xunit;

namespace MileageTechno.HikariKit.DatesTerms.Tests
{
    /// <summary>休みの日の寄せ方 3・4（月をまたぐなら逆向き）</summary>
    public class PaymentAdjustTests
    {
        [Fact]
        public void 月末払いが日曜なら前の営業日へ()
        {
            // 2026-05-31 は日曜（土日休み）。翌営業日 6/1 は月をまたぐので、前営業日の 5/29（金）
            Assert.Equal(new DateTime(2026, 5, 29), Terms.PaymentDate(new DateTime(2026, 4, 15), "月末締め翌月末払い", "weekly=sat,sun", 3));
            Assert.Equal(new DateTime(2026, 5, 29), Terms.PaymentDate(new DateTime(2026, 4, 15), "月末締め翌月末払い", "weekly=sat,sun", 4));
            // 2028-12-31 は日曜。翌営業日 2029-01-01 は年をまたぐので 12/29（金）
            Assert.Equal(new DateTime(2028, 12, 29), Terms.PaymentDate(new DateTime(2028, 11, 15), "月末締め翌月末払い", "weekly=sat,sun", 3));
        }
    }
}
