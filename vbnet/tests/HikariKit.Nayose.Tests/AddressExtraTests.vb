Option Strict On
Option Explicit On
Option Infer On

Imports Xunit

Namespace MileageTechno.HikariKit.Nayose.Tests

    ''' <summary>住所の正規化の端（補助面の文字・号の扱い）</summary>
    Public Class AddressExtraTests
        <Fact>
        Public Sub 補助面の文字と号()
            Dim astral As String = ChrW(&HD83D) & ChrW(&HDE00)
            Assert.Equal(astral, Nayose.NormalizeAddress(astral, Nayose.Standard))
            Assert.Equal("12号館", Nayose.NormalizeAddress("12号館", Nayose.Standard))
            Assert.Equal("1-2-3館", Nayose.NormalizeAddress("1-2-3号館", Nayose.Standard))
        End Sub

        <Fact>
        Public Sub 漢字の範囲の境目の前後の文字()
            Dim s As String = "a" & ChrW(&H3400) & ChrW(&H4DC0) & ChrW(&H4E00) & ChrW(&HA000) & ChrW(&HF900) & ChrW(&HFB00) & ChrW(&HD840) & ChrW(&HDC00) & ChrW(&HD880) & ChrW(&HDC00) & ChrW(&H3005) & "x"
            Assert.NotNull(Nayose.NormalizeAddress(s, Nayose.Standard))
        End Sub

        <Fact>
        Public Sub 番や丁目や番地のあとの漢数字()
            Dim f As Integer = Nayose.Standard
            For Each s As String In New String() {"番の二", "丁目の二", "番地の二", "地の二", "ABの二", "丁Xの二", "番Xの二", "の二", "X二", "二"}
                Assert.NotNull(Nayose.NormalizeAddress(s, f))
            Next
        End Sub
    End Class

End Namespace
