Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports MileageTechno.HikariKit.Dates
Imports Xunit

Namespace MileageTechno.HikariKit.Dates.Tests

    ''' <summary>null を渡したときの誤り</summary>
    Public Class NullArgTests
        <Fact>
        Public Sub 休みの日の一覧がNothingなら誤り()
            Assert.Throws(Of ArgumentNullException)(Function() BusinessCalendar.Standard.WithClosedDays(Nothing))
        End Sub
    End Class

End Namespace
