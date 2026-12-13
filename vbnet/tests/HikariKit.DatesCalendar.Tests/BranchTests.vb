Option Strict On
Option Explicit On
Option Infer On

Imports MileageTechno.HikariKit.Dates
Imports Xunit

Namespace MileageTechno.HikariKit.DatesCalendar.Tests

    ''' <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    Public Class BranchTests
        <Fact>
        Public Sub 日付の範囲の終わりが日付でなければ誤り()
            Dim e As HikariKitCalendarException = Assert.Throws(Of HikariKitCalendarException)(Function() CompanyCalendar.Normalize("base=std;dates=2026-01-01..2026-13-01"))
            Assert.Equal("dates:1", e.Where)
            Assert.Equal("base=std;dates=2026-01-01..2026-01-03", CompanyCalendar.Normalize("base=std;dates=2026-01-01..2026-01-03"))
        End Sub
    End Class

End Namespace
