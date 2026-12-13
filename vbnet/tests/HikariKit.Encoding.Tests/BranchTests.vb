Option Strict On
Option Explicit On
Option Infer On

Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.CharEncoding
Imports Xunit

Namespace HikariKitTests

    ''' <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    Public Class BranchTests
        <Fact>
        Public Sub 変換表の項目が多すぎると範囲の外()
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Custom.CheckTable(New String(";"c, 100000)))
            Assert.Equal(HikariKitErrorKind.Range, e.Kind)
        End Sub

        <Fact>
        Public Sub 位置の指定の範囲()
            Dim d As Byte() = {&H82, &HA0, &H41}
            Assert.Throws(Of HikariKitException)(Function() Cp932.DecodeAt(d, -1))
            Assert.Throws(Of HikariKitException)(Function() Cp932.DecodeAt(d, 3))
            Assert.Equal("あ", Cp932.DecodeAt(d, 0).Text)
            Assert.Equal("A", Cp932.DecodeAt(d, 2).Text)
            Assert.Null(Cp932.DecodeAt(New Byte() {&H82}, 0).Text)
        End Sub
    End Class

End Namespace
