Option Strict On
Option Explicit On
Option Infer On

' 実行役の list 型の引数（List(Of Object)）を、モジュールの関数が受ける型の一覧にする小さな部品。
Imports System
Imports System.Collections.Generic

Namespace HikariKitRunner

    Friend Module ListArgs

        Friend Function Longs(v As Object) As List(Of Long)
            Dim r As New List(Of Long)()
            For Each x As Object In DirectCast(v, List(Of Object))
                r.Add(CLng(x))
            Next
            Return r
        End Function

        Friend Function Ints(v As Object) As List(Of Integer)
            Dim r As New List(Of Integer)()
            For Each x As Object In DirectCast(v, List(Of Object))
                r.Add(CInt(x))
            Next
            Return r
        End Function

        Friend Function Strings(v As Object) As List(Of String)
            Dim r As New List(Of String)()
            For Each x As Object In DirectCast(v, List(Of Object))
                r.Add(CStr(x))
            Next
            Return r
        End Function

        Friend Function Bools(v As Object) As List(Of Boolean)
            Dim r As New List(Of Boolean)()
            For Each x As Object In DirectCast(v, List(Of Object))
                r.Add(CBool(x))
            Next
            Return r
        End Function

        Friend Function Dates(v As Object) As List(Of DateTime)
            Dim r As New List(Of DateTime)()
            For Each x As Object In DirectCast(v, List(Of Object))
                r.Add(CDate(x))
            Next
            Return r
        End Function

        ''' <summary>table 型の引数（List(Of String())）</summary>
        Friend Function Table(v As Object) As List(Of String())
            Return DirectCast(v, List(Of String()))
        End Function

    End Module

End Namespace
