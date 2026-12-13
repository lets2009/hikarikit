Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Codemap
Imports Xunit

Namespace HikariKitTests

    Public Class CodemapTests

        Private Shared Function Map(ParamArray pairs As String()) As List(Of String())
            Dim m As New List(Of String())()
            For i As Integer = 0 To pairs.Length - 1 Step 2
                m.Add(New String() {pairs(i), pairs(i + 1)})
            Next
            Return m
        End Function

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerCodemap.Register(t)
            Assert.Equal(12, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"codemap_apply.tsv", "codemap_check.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 適用と見つからないとき()
            Dim m As List(Of String()) = Map("A", "1", "B", "2")
            Assert.Equal("1", CodeMap.Apply("a", m, "fold=4"))
            Assert.Equal("Z", CodeMap.Apply("Z", m, "missing=1"))
            Assert.Equal("?", CodeMap.Apply("Z", m, "missing=3;default=?"))
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Sub() CodeMap.Apply("Z", m, ""))
            Assert.Equal(HikariKitErrorKind.Invalid, e.Kind)
        End Sub

        <Fact>
        Public Sub 変換表の検査と循環()
            Dim m As List(Of String()) = Map("A", "B", "B", "A", "C", "D")
            Assert.Equal(2, CodeMap.FindCycles(m, "").Count)
            Assert.Equal("6", CodeMap.Check(m, "")(0)(3))
            Assert.Equal("B|A", String.Join("|", CodeMap.Invert(Map("A", "B", "X", "Y"), "")(0)))
        End Sub
    End Class

End Namespace
