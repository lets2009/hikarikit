Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Delta
Imports Xunit

Namespace HikariKitTests

    Public Class DeltaTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerDelta.Register(t)
            Assert.Equal(7, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"delta_diff.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 追加変更削除()
            Dim before As New List(Of String())() From {New String() {"1", "a", "10"}, New String() {"2", "b", "20"}, New String() {"3", "c", "30"}}
            Dim after As New List(Of String())() From {New String() {"1", "a", "10.0"}, New String() {"2", "B", "20"}, New String() {"4", "d", "40"}}
            Assert.Equal("1,1,1,1", String.Join(",", DeltaDiff.Summary(before, after, "key=1;num=3")))
            Assert.Equal("1,2,1,0", String.Join(",", DeltaDiff.Summary(before, after, "key=1")))
            Dim d As List(Of String()) = DeltaDiff.Diff(before, after, "key=1;num=3")
            Assert.Equal("C|2|b|B|2", String.Join("|", d(0)))
            Assert.False(DeltaDiff.IsSame(before, after, "key=1"))
        End Sub

        <Fact>
        Public Sub 同じキーと指定の誤り()
            Dim t As New List(Of String())() From {New String() {"1", "a"}, New String() {"1", "b"}}
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Sub() DeltaDiff.Summary(t, t, "key=1"))
            Assert.Equal("before:2", e.Where)
            e = Assert.Throws(Of HikariKitException)(Sub() DeltaDiff.Summary(t, t, ""))
            Assert.Equal("key", e.Where)
        End Sub
    End Class

End Namespace
