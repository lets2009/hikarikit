Option Strict On
Option Explicit On
Option Infer On

Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Report
Imports Xunit

Namespace HikariKitTests

    ''' <summary>列が 1 つも無い表</summary>
    Public Class ReportCoverageExtraTests
        <Fact>
        Public Sub 列の無い行だけの表は誤り()
            Assert.Throws(Of HikariKitException)(Function() Format.BlankRepeats(New String()() {New String() {}}, ""))
        End Sub
    End Class

End Namespace
