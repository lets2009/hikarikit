Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports Xunit

Namespace MileageTechno.HikariKit.Dates.Tests

    ''' <summary>元号の列挙の範囲外の値は日付の誤り（Invalid）</summary>
    Public Class EraRangeTests
        <Fact>
        Public Sub 範囲外の元号は誤り()
            Dim e As HikariKitDateException = Assert.Throws(Of HikariKitDateException)(Function() CType(9, Era).Start())
            Assert.Equal(HikariKitDateErrorKind.Invalid, e.Kind)
            Assert.Throws(Of HikariKitDateException)(Function() CType(0, Era).Kanji())
            Assert.Throws(Of HikariKitDateException)(Function() CType(6, Era).Letter())
        End Sub

        <Fact>
        Public Sub 休みの種類を読み取れる()
            Assert.Equal(OffDays.Bank, BusinessCalendar.Bank.OffDays)
            Assert.Equal(OffDays.Standard, BusinessCalendar.Standard.OffDays)
        End Sub
    End Class

End Namespace
