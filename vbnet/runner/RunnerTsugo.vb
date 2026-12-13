Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Tsugo

Namespace HikariKitRunner

    Friend Module RunnerTsugo

        Private Function Table(v As Object) As IReadOnlyList(Of IReadOnlyList(Of String))
            Dim rows As New List(Of IReadOnlyList(Of String))()
            For Each r As String() In DirectCast(v, List(Of String()))
                rows.Add(r)
            Next
            Return rows
        End Function

        Private Function Reconcile(a As Object()) As Object
            Dim r As New List(Of String())()
            For Each x As MatchRow In Match.Reconcile(Table(a(0)), Table(a(1)), CStr(a(2)))
                r.Add(New List(Of String)(x.ToList()).ToArray())
            Next
            Return r
        End Function

        Private Function Summary(a As Object()) As Object
            Dim rows As New List(Of MatchRow)()
            For Each r As String() In DirectCast(a(0), List(Of String()))
                rows.Add(New MatchRow(r(0), 0, 0, ""))
            Next
            Return Match.Summary(rows)
        End Function

        Private Function Find(a As Object()) As Object
            Dim amounts As New List(Of Long)()
            For Each x As Object In DirectCast(a(0), List(Of Object))
                amounts.Add(CLng(x))
            Next
            Return String.Join("|", Combination.Find(amounts, CLng(a(1)), CStr(a(2))))
        End Function

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "tsugo.match.reconcile", "table table string", "table", AddressOf Reconcile)
            Add(t, "tsugo.match.summary", "table", "string", AddressOf Summary)
            Add(t, "tsugo.combination.find", "list:long long string", "string", AddressOf Find)
        End Sub

    End Module

End Namespace
