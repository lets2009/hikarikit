Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesTerms
Imports Xunit

Namespace HikariKitTests

    Public Class DatesTermsTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerDatesTerms.Register(t)
            Assert.Equal(18, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {
                "dates_terms_terms.tsv", "dates_terms_closing.tsv", "dates_terms_payment.tsv",
                "dates_terms_contract.tsv", "dates_terms_prorate.tsv", "dates_terms_recur.tsv"
            }) > 1000)
        End Sub

        <Fact>
        Public Sub 締めと支払いの書き方()
            Assert.Equal("close=20;after=1;pay=10", Terms.Parse("20日締め翌月10日払い"))
            Assert.Equal("月末締め翌月末払い", Terms.Format("close=0;after=1;pay=0"))
        End Sub

        <Fact>
        Public Sub 契約と日割り()
            Assert.Equal(New DateTime(2027, 3, 31), Contract.ContractEnd(New DateTime(2026, 4, 1), "1年", 0))
            Assert.Equal(HikariKitErrorKind.Invalid, Assert.Throws(Of HikariKitException)(Function() Terms.Parse("close=40")).Kind)
        End Sub
    End Class

End Namespace
