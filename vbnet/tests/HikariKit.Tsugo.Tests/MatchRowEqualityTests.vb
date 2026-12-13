Option Strict On
Option Explicit On
Option Infer On

Imports Xunit

Namespace MileageTechno.HikariKit.Tsugo.Tests

    ''' <summary>突合の結果の行（MatchRow）の等価・ハッシュ・文字列表現</summary>
    Public Class MatchRowEqualityTests
        <Fact>
        Public Sub 等価とハッシュと文字列()
            Dim a As New MatchRow("DIFF", 1, 2, "1")
            Dim b As New MatchRow("DIFF", 1, 2, "1")
            Assert.True(a.Equals(CObj(b)))
            Assert.False(a.Equals(CObj("x")))
            Assert.False(a.Equals(Nothing))
            Assert.False(a.Equals(New MatchRow("DIFF", 1, 2, "2")))
            Assert.Equal(a.GetHashCode(), b.GetHashCode())
            Assert.Equal("MatchRow(DIFF, 1, 2, 1)", a.ToString())
            Assert.Equal("DIFF,1,2,1", a.Status & "," & a.LeftIndex & "," & a.RightIndex & "," & a.Columns)
            Assert.Equal(New MatchRow(Nothing, 0, 0, Nothing).GetHashCode(), New MatchRow(Nothing, 0, 0, Nothing).GetHashCode())
        End Sub
    End Class

End Namespace
