Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Doitsu

Namespace HikariKitRunner

    Friend Module RunnerDoitsu

        Private Function Table(v As Object) As IReadOnlyList(Of IReadOnlyList(Of String))
            Dim rows As New List(Of IReadOnlyList(Of String))()
            For Each r As String() In DirectCast(v, List(Of String()))
                rows.Add(r)
            Next
            Return rows
        End Function

        Private Function Row(v As Object) As IReadOnlyList(Of String)
            Dim cells As New List(Of String)()
            For Each x As Object In DirectCast(v, List(Of Object))
                cells.Add(CStr(x))
            Next
            Return cells
        End Function

        Private Function Pair(a As Object()) As Object
            Return Score.Pair(Row(a(0)), Row(a(1)), CStr(a(2))).ToString()
        End Function

        Private Function Group(a As Object()) As Object
            Dim r As New List(Of String())()
            For Each x As GroupRow In Cluster.Group(Table(a(0)), CStr(a(1)))
                r.Add(New List(Of String)(x.ToList()).ToArray())
            Next
            Return r
        End Function

        Private Function Pairs(a As Object()) As Object
            Dim r As New List(Of String())()
            For Each x As PairRow In Cluster.Pairs(Table(a(0)), CStr(a(1)))
                r.Add(New List(Of String)(x.ToList()).ToArray())
            Next
            Return r
        End Function

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "doitsu.score.pair", "list:string list:string string", "string", AddressOf Pair)
            Add(t, "doitsu.cluster.group", "table string", "table", AddressOf Group)
            Add(t, "doitsu.cluster.pairs", "table string", "table", AddressOf Pairs)
        End Sub

    End Module

End Namespace
