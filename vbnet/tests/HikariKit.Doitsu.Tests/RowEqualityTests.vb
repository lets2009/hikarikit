Option Strict On
Option Explicit On
Option Infer On

Imports Xunit

Namespace MileageTechno.HikariKit.Doitsu.Tests

    ''' <summary>結果の行（GroupRow・PairRow・PairScore）の等価・ハッシュ・文字列表現</summary>
    Public Class RowEqualityTests
        <Fact>
        Public Sub 束ねの行の等価とハッシュと文字列()
            Dim a As New GroupRow(1, 1, 1, 100, 2, 90)
            Dim b As New GroupRow(1, 1, 1, 100, 2, 90)
            Assert.True(a.Equals(CObj(b)))
            Assert.False(a.Equals(CObj("x")))
            Assert.False(a.Equals(Nothing))
            Assert.False(a.Equals(New GroupRow(1, 1, 1, 100, 2, 91)))
            Assert.Equal(a.GetHashCode(), b.GetHashCode())
            Assert.Equal("GroupRow(1, 1, 1, 100, 2, 90)", a.ToString())
        End Sub

        <Fact>
        Public Sub 組の行の等価とハッシュと文字列()
            Dim a As New PairRow(1, 2, 100, "1:100")
            Dim b As New PairRow(1, 2, 100, "1:100")
            Assert.True(a.Equals(CObj(b)))
            Assert.False(a.Equals(CObj("x")))
            Assert.False(a.Equals(Nothing))
            Assert.False(a.Equals(New PairRow(1, 2, 99, "1:100")))
            Assert.Equal(a.GetHashCode(), b.GetHashCode())
            Assert.Equal("PairRow(1, 2, 100, 1:100)", a.ToString())
        End Sub

        <Fact>
        Public Sub 電話番号の先頭の空白と国番号は読み飛ばす()
            Dim s As PairScore = Score.Pair(New String() {" +81 3-1234-5678"}, New String() {"03-1234-5678"}, "fields=1:phone:100")
            Assert.Equal(100, s.Total)
            Assert.Equal("100|1:100", s.ToString())
        End Sub

        <Fact>
        Public Sub 行の値の読み取り()
            Dim g As New GroupRow(1, 2, 3, 4, 5, 6)
            Assert.Equal("1,2,3,4,5,6", g.Index & "," & g.Cluster & "," & g.Representative & "," & g.RepresentativeScore & "," & g.Partner & "," & g.PartnerScore)
            Dim p As New PairRow(1, 2, 3, "d")
            Assert.Equal("1,2,3,d", p.A & "," & p.B & "," & p.Score & "," & p.Detail)
        End Sub

        <Fact>
        Public Sub 点数の等価とハッシュ()
            Dim x As String() = {"サンプル商事株式会社", "03-0000-1234"}
            Dim y As String() = {"株式会社サンプル商事", "0300001234"}
            Const spec As String = "fields=1:company:60,2:phone:40"
            Dim a As PairScore = Score.Pair(x, y, spec)
            Dim b As PairScore = Score.Pair(x, y, spec)
            Assert.True(a.Equals(b))
            Assert.True(a.Equals(CObj(b)))
            Assert.False(a.Equals(CObj("x")))
            Assert.False(a.Equals(Nothing))
            Assert.Equal(a.GetHashCode(), b.GetHashCode())
            Dim c As PairScore = Score.Pair(New String() {"x", "03"}, New String() {"", "03"}, spec)
            Assert.False(a.Equals(c))
            Assert.Equal(c.GetHashCode(), Score.Pair(New String() {"x", "03"}, New String() {"", "03"}, spec).GetHashCode())
        End Sub
    End Class

End Namespace
