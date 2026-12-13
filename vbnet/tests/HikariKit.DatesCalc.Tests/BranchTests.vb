Option Strict On
Option Explicit On
Option Infer On

Imports Xunit

Namespace MileageTechno.HikariKit.DatesCalc.Tests

    ''' <summary>分岐の網羅（共通の部品の両側）</summary>
    Public Class BranchTests
        <Fact>
        Public Sub 日付の文字列の検査()
            Assert.False(DateCalc.IsValidDate(Nothing))
            Assert.False(DateCalc.IsValidDate("2026-02-30"))
            Assert.True(DateCalc.IsValidDate("2026-12-12"))
        End Sub

        <Fact>
        Public Sub 数字だけの検査と値()
            Assert.False(DateCore.IsDig(""))
            Assert.False(DateCore.IsDig("12a"))
            Assert.True(DateCore.IsDig("0123"))
            Assert.Equal(123L, DateCore.DigVal("0123"))
            Assert.Equal(1000000000000000L, DateCore.DigVal("99999999999999999999"))
        End Sub
    End Class

End Namespace
