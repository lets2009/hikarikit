Option Strict On
Option Explicit On
Option Infer On

Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Time
Imports Xunit

Namespace HikariKitTests

    ''' <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    Public Class TimeBranchTests
        <Fact>
        Public Sub 時間の書き方が大きすぎると範囲の外()
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Duration.Parse("6000000分"))
            Assert.Equal(HikariKitErrorKind.Range, e.Kind)
            Assert.Equal(5999999L, Duration.Parse("5999999分"))
        End Sub
    End Class

End Namespace
