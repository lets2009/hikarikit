using System;
using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesTerms;
using Xunit;

namespace HikariKitTests
{
    public class DatesTermsTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            DatesTermsFuncs.Register(t);
            Assert.Equal(18, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[]
            {
                "dates_terms_terms.tsv", "dates_terms_closing.tsv", "dates_terms_payment.tsv",
                "dates_terms_contract.tsv", "dates_terms_prorate.tsv", "dates_terms_recur.tsv"
            }) > 1000);
        }

        [Fact]
        public void 締めと支払いの書き方()
        {
            Assert.Equal("close=20;after=1;pay=10", Terms.Parse("20日締め翌月10日払い"));
            Assert.Equal("月末締め翌月末払い", Terms.Format("close=0;after=1;pay=0"));
        }

        [Fact]
        public void 契約と日割り()
        {
            Assert.Equal(new DateTime(2027, 3, 31), Contract.ContractEnd(new DateTime(2026, 4, 1), "1年", 0));
            Assert.Equal(HikariKitErrorKind.Invalid, Assert.Throws<HikariKitException>(() => Terms.Parse("close=40")).Kind);
        }
    }
}
