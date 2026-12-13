Option Strict On
Option Explicit On
Option Infer On

Imports Xunit

Namespace MileageTechno.HikariKit.Number.Tests

    ''' <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    Public Class BranchTests
        <Fact>
        Public Sub 学校番号の先頭が0や数字でないと不正()
            Assert.False(PublicCodes.IsValidSchoolCode("A113101234560"))
            Assert.False(PublicCodes.IsValidSchoolCode("A1131ABCDEFG0"))
        End Sub

        <Fact>
        Public Sub 全角を半角にする範囲の外側の文字()
            ' 取り除く記号（スペース・ハイフン類）の前後の文字は残る
            Dim keep As String = ChrW(1) & "z" & ChrW(&H2011) & ChrW(&H2016) & ChrW(&H2213) & ChrW(&H30FD) & ChrW(&H3001) & ChrW(&HFF0E) & ChrW(&HFFFF)
            Dim removed As String = ChrW(&H3000) & ChrW(&H2010) & ChrW(&H2015) & ChrW(&H2212) & ChrW(&H30FC) & ChrW(&HFF0D)
            Assert.Equal(keep, CheckDigits.Normalize(ChrW(1) & " z-" & ChrW(&H2011) & ChrW(&H2016) & ChrW(&H2213) & ChrW(&H30FD) & ChrW(&H3001) & ChrW(&HFF0E) & ChrW(&HFFFF) & removed))
            Assert.Equal(ChrW(&HFF0F) & "09" & ChrW(&HFF1A) & ChrW(&HFF20) & "AZ" & ChrW(&HFF3B) & ChrW(&HFF40) & "az" & ChrW(&HFF5B) & ChrW(&H3042),
                CheckDigits.Normalize(ChrW(&HFF0F) & ChrW(&HFF10) & ChrW(&HFF19) & ChrW(&HFF1A) & ChrW(&HFF20) & ChrW(&HFF21) & ChrW(&HFF3A) & ChrW(&HFF3B) & ChrW(&HFF40) & ChrW(&HFF41) & ChrW(&HFF5A) & ChrW(&HFF5B) & ChrW(&H3042)))
        End Sub
    End Class

End Namespace
