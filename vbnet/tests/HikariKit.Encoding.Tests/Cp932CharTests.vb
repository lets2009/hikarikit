Option Strict On
Option Explicit On
Option Infer On

Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.CharEncoding
Imports Xunit

Namespace HikariKitTests

    ''' <summary>1 文字（文字列）の CP932 の部品</summary>
    Public Class Cp932CharTests
        <Fact>
        Public Sub 文字列の1文字のバイト列と幅()
            Assert.True(System.Linq.Enumerable.SequenceEqual(New Byte() {&H82, &HA0}, Cp932.EncodeChar("あ")))
            Assert.Equal(2, Cp932.CharWidth("あ").Value)
            Assert.Equal(1, Cp932.CharWidth("a").Value)
            Assert.False(Cp932.CharWidth(ChrW(&HD83D) & ChrW(&HDE00)).HasValue)
            Assert.Throws(Of HikariKitException)(Function() Cp932.EncodeChar("ab"))
            Assert.Throws(Of HikariKitException)(Sub() Cp932.CharWidth(""))
        End Sub
    End Class

End Namespace
