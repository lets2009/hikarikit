Option Strict On
Option Explicit On
Option Infer On

' 全言語共通の正解表（tests/vectors）を、実行役と同じ読み方で全件照合する補助（拡充の新しいモジュール）。
' 正解表の見出しは fn・a〜h（引数の数だけ）・expected。値は実行役の書き方のまま。
' 実行役の 1 行の処理（HikariKitRunner.Dispatch.Handle）に流すので、引数の読み取り・エラーの書き方まで実行役と同じになる。
Imports System
Imports System.Collections.Generic
Imports System.IO
Imports System.Text
Imports HikariKitRunner
Imports Xunit

Namespace HikariKitTests

    Friend NotInheritable Class WireRow
        Public Fn As String = ""
        ''' <summary>a〜h（見出しにある列だけ。空の列も含む）</summary>
        Public Args As String() = New String() {}
        Public Expected As String = ""
    End Class

    Friend Module WireVectors

        Friend Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If Directory.Exists(p) Then Return p
                d = d.Parent
            End While
            Throw New DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください")
        End Function

        Friend Function Rows(table As String) As List(Of WireRow)
            Dim res As New List(Of WireRow)()
            Dim header As String() = Nothing
            Dim text As String = File.ReadAllText(Path.Combine(Dir(), table), New UTF8Encoding(False))
            For Each raw As String In text.Split(ChrW(10))
                Dim line As String = raw.TrimEnd(ChrW(13))
                If line.StartsWith("#", StringComparison.Ordinal) Then Continue For
                If line.Length = 0 AndAlso header IsNot Nothing Then Continue For
                Dim c As String() = line.Split(ChrW(9))
                If header Is Nothing Then
                    header = c
                    Continue For
                End If
                Dim args As New List(Of String)()
                Dim fn As String = ""
                Dim expected As String = ""
                For i As Integer = 0 To header.Length - 1
                    Dim v As String = If(i < c.Length, c(i), "")
                    If header(i) = "fn" Then
                        fn = v
                    ElseIf header(i) = "expected" Then
                        expected = v
                    ElseIf header(i).Length = 1 AndAlso header(i)(0) >= "a"c AndAlso header(i)(0) <= "h"c Then
                        args.Add(v)
                    End If
                Next
                Dim r As New WireRow()
                r.Fn = fn
                r.Args = args.ToArray()
                r.Expected = expected
                res.Add(r)
            Next
            Return res
        End Function

        ''' <summary>実行役の応答（OK TAB 値 / ERR TAB !エラー TAB メッセージ）を、正解表の期待値の書き方にする</summary>
        Friend Function Answer(resp As String) As String
            Dim p As String() = resp.Split(ChrW(9))
            If p(0) = "OK" Then Return If(p.Length > 1, resp.Substring(3), "")
            Return If(p.Length > 1, p(1), resp)
        End Function

        ''' <summary>
        ''' funcs（関数 id → 表。モジュールの Register で作る）を、正解表 tables の行で全件照合する。
        ''' どの関数にも minimum 行以上あること、正解表に funcs に無い関数の行が無いこと、不一致が無いことを確かめる。照合した行の数を返す。
        ''' </summary>
        Friend Function CheckAll(funcs As Dictionary(Of String, Entry), tables As String(), Optional minimum As Integer = 1) As Integer
            Dim byFn As New Dictionary(Of String, List(Of WireRow))()
            For Each t As String In tables
                For Each r As WireRow In Rows(t)
                    Dim l As List(Of WireRow) = Nothing
                    If Not byFn.TryGetValue(r.Fn, l) Then
                        l = New List(Of WireRow)()
                        byFn(r.Fn) = l
                    End If
                    l.Add(r)
                Next
            Next
            Dim extra As New List(Of String)()
            For Each k As String In byFn.Keys
                If Not funcs.ContainsKey(k) Then extra.Add(k)
            Next
            extra.Sort(StringComparer.Ordinal)
            Assert.Empty(extra)
            Dim count As Integer = 0
            Dim ids As New List(Of String)(funcs.Keys)
            ids.Sort(StringComparer.Ordinal)
            Dim missing As New List(Of String)()
            Dim ng As New List(Of String)()
            For Each id As String In ids
                Dim rs As List(Of WireRow) = Nothing
                If Not byFn.TryGetValue(id, rs) OrElse rs.Count < minimum Then
                    missing.Add(id)
                    Continue For
                End If
                Dim nargs As Integer = funcs(id).Types.Length
                For Each r As WireRow In rs
                    Dim sb As New StringBuilder(id)
                    For i As Integer = 0 To nargs - 1
                        sb.Append(ChrW(9)).Append(If(i < r.Args.Length, r.Args(i), ""))
                    Next
                    Dim got As String = Answer(Dispatch.Handle(sb.ToString(), funcs))
                    If got <> r.Expected Then
                        ng.Add(id & " " & String.Join(" | ", r.Args) & vbLf & "  期待=[" & r.Expected & "]" & vbLf & "  結果=[" & got & "]")
                    End If
                    count += 1
                Next
            Next
            Assert.Empty(missing)
            Assert.True(ng.Count = 0, ng.Count.ToString() & " 件の不一致" & vbLf & String.Join(vbLf, ng.GetRange(0, Math.Min(10, ng.Count)).ToArray()))
            Return count
        End Function
    End Module

End Namespace
