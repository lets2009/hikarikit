Option Strict On
Option Explicit On
Option Infer On

Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore
Imports Xunit

Namespace HikariKitTests

    ''' <summary>共通の部品（Bizcore）の誤りの分岐と並べ替えの順</summary>
    Public Class BizcoreBranchTests
        <Fact>
        Public Sub コードポイントの順()
            Dim astral As String = ChrW(&HD83D) & ChrW(&HDE00)   ' サロゲートの組（U+1F600）
            Assert.True(CodePointOrder.Compare(astral, ChrW(&HFF21)) > 0)   ' 補助面は U+FF21 より後
            Assert.True(CodePointOrder.Compare(ChrW(&HFF21), astral) < 0)
            Assert.True(CodePointOrder.Compare("a", "b") < 0)
            Assert.True(CodePointOrder.Compare("b", "a") > 0)
            Assert.Equal(0, CodePointOrder.Compare("ab", "ab"))
            Assert.True(CodePointOrder.Compare("a", "ab") < 0)
            Assert.True(CodePointOrder.Compare("ab", "a") > 0)
        End Sub

        <Fact>
        Public Sub 小数の読み取りの誤り()
            Assert.Throws(Of HikariKitException)(Function() Decimals.Parse(Nothing, 2))
            Assert.Throws(Of HikariKitException)(Function() Decimals.Parse("-1.5", 2))
            Assert.Equal(New BigInteger(-150), Decimals.Parse("-1.5", 2, True))
        End Sub

        <Fact>
        Public Sub 整数と端数処理の誤り()
            Assert.Throws(Of HikariKitException)(Function() Num.CheckRoundMode(4))
            Assert.Throws(Of HikariKitException)(Function() Num.CheckRoundMode(5, True))
            Assert.Equal(4, Num.CheckRoundMode(4, True))
            Assert.Throws(Of HikariKitException)(Function() Num.RoundDiv(BigInteger.One, BigInteger.Zero, 0))
            Assert.Throws(Of HikariKitException)(Function() Num.RoundDiv(BigInteger.One, BigInteger.One, 5))
            Assert.Throws(Of HikariKitException)(Function() Num.RoundDiv(BigInteger.One, BigInteger.One, -1))
            Assert.Throws(Of HikariKitException)(Function() Num.Isqrt(BigInteger.MinusOne))
            Assert.Throws(Of HikariKitException)(Function() Num.ParseAsciiInt(Nothing))
            Assert.Throws(Of HikariKitException)(Function() Num.ParseAsciiInt("5", Nothing, 4))
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Num.ParseAsciiInt("5", Nothing, 4, Nothing, True))
            Assert.Equal(HikariKitErrorKind.Range, e.Kind)
        End Sub

        <Fact>
        Public Sub べき乗の範囲()
            Assert.Throws(Of HikariKitException)(Function() Scaled.Pow10(-1))
            Assert.Throws(Of HikariKitException)(Function() Scaled.Pow10(19))
            Assert.Equal(New BigInteger(100000), Scaled.Pow10(5))
        End Sub

        <Fact>
        Public Sub 正の値の読み取りと平方根()
            Assert.Equal(New BigInteger(150), Decimals.Parse("1.5", 2))
            Assert.Equal(New BigInteger(150), Decimals.Parse("1.5", 2, True))
            Assert.Equal(New BigInteger(3), Num.Isqrt(New BigInteger(10)))
            Assert.Equal(BigInteger.Zero, Num.Isqrt(BigInteger.Zero))
        End Sub
    End Class

End Namespace
