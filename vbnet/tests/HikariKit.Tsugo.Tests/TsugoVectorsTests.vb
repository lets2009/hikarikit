Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.IO
Imports System.Linq
Imports System.Text
Imports Xunit

Namespace MileageTechno.HikariKit.Tsugo.Tests

    ''' <summary>全言語共通の正解表（tests/vectors/tsugo_*.tsv）で照合する</summary>
    Public Class TsugoVectorsTests

        Private Shared Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "tsugo_find.tsv")) Then Return p
                d = d.Parent
            End While
            Throw New DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください")
        End Function

        ''' <summary>コメント（#）・空行・見出しを除いた行。タブで分け、末尾の空の列も残す</summary>
        Private Shared Function Read(name As String) As List(Of String())
            Dim rows As New List(Of String())()
            Dim header As Boolean = True
            For Each line As String In File.ReadAllLines(Path.Combine(Dir(), name), Encoding.UTF8)
                If line.StartsWith("#", StringComparison.Ordinal) OrElse line.Length = 0 Then Continue For
                If header Then
                    header = False
                    Continue For
                End If
                rows.Add(line.Split(ChrW(9)))
            Next
            Return rows
        End Function

        ''' <summary>表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う。</summary>
        Private Shared Function SplitEsc(s As String, sep As Char) As List(Of String)
            Dim parts As New List(Of String)()
            Dim cur As New StringBuilder()
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If c = "\"c AndAlso i + 1 < s.Length Then
                    cur.Append(s, i, 2)
                    i += 2
                ElseIf c = sep Then
                    parts.Add(cur.ToString())
                    cur.Length = 0
                    i += 1
                Else
                    cur.Append(c)
                    i += 1
                End If
            End While
            parts.Add(cur.ToString())
            Return parts
        End Function

        Private Shared Function Unesc(s As String) As String
            Dim o As New StringBuilder()
            Dim i As Integer = 0
            While i < s.Length
                If s(i) = "\"c AndAlso i + 1 < s.Length Then
                    o.Append(s(i + 1))
                    i += 2
                Else
                    o.Append(s(i))
                    i += 1
                End If
            End While
            Return o.ToString()
        End Function

        Private Shared Function ParseTable(s As String) As List(Of IReadOnlyList(Of String))
            Dim rows As New List(Of IReadOnlyList(Of String))()
            If s.Length = 0 Then Return rows
            For Each r As String In SplitEsc(s, ";"c)
                Dim cols As New List(Of String)()
                For Each c As String In SplitEsc(r, "|"c)
                    cols.Add(Unesc(c))
                Next
                rows.Add(cols)
            Next
            Return rows
        End Function

        Private Shared Function Fmt(result As IReadOnlyList(Of MatchRow)) As String
            Dim rs As New List(Of String)()
            For Each r As MatchRow In result
                rs.Add(String.Join("|", r.ToList()))
            Next
            Return String.Join(";", rs)
        End Function

        ''' <summary>成功なら結果、HikariKitTsugoException なら "!INVALID"</summary>
        Private Shared Function Run(f As Func(Of String)) As String
            Try
                Return f()
            Catch e As HikariKitTsugoException
                Return "!INVALID"
            End Try
        End Function

        Private Shared Sub Check(ng As List(Of String), expect As String, got As String, label As String)
            If expect <> got Then
                ng.Add(label & vbLf & "  期待=[" & expect & "]" & vbLf & "  結果=[" & got & "]")
            End If
        End Sub

        Private Shared Sub Done(ng As List(Of String), count As Integer)
            Assert.True(count > 0)
            Assert.True(ng.Count = 0, ng.Count.ToString(CultureInfo.InvariantCulture) & " 件の不一致" & vbLf & String.Join(vbLf, ng.Take(10)))
        End Sub

        <Fact>
        Public Sub 突合()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("tsugo_reconcile.tsv")
                n += 1
                Dim c As String() = r
                Check(ng, c(3), Run(Function() Fmt(Match.Reconcile(ParseTable(c(0)), ParseTable(c(1)), c(2)))), "reconcile spec=" & c(2))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 件数()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("tsugo_summary.tsv")
                n += 1
                Dim c As String() = r
                Check(ng, c(1), Run(Function() As String
                                        Dim rows As New List(Of MatchRow)()
                                        For Each x As IReadOnlyList(Of String) In ParseTable(c(0))
                                            rows.Add(New MatchRow(x(0), 0, 0, ""))
                                        Next
                                        Return Match.Summary(rows)
                                    End Function), "summary [" & c(0) & "]")
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 合算()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("tsugo_find.tsv")
                n += 1
                Dim c As String() = r
                Check(ng, c(3), Run(Function() As String
                                        Dim amounts As New List(Of Long)()
                                        If c(0).Length > 0 Then
                                            For Each x As String In c(0).Split("|"c)
                                                amounts.Add(Long.Parse(x, CultureInfo.InvariantCulture))
                                            Next
                                        End If
                                        Return String.Join("|", Combination.Find(amounts, Long.Parse(c(1), CultureInfo.InvariantCulture), c(2)))
                                    End Function), "find " & c(0) & " -> " & c(1) & " spec=" & c(2))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 結果の行()
            Dim l As New List(Of IReadOnlyList(Of String)) From {New String() {"A", "1"}}
            Dim r As New List(Of IReadOnlyList(Of String)) From {New String() {"A", "2"}, New String() {"B", "1"}}
            Dim res As IReadOnlyList(Of MatchRow) = Match.Reconcile(l, r, "key=1:1;cmp=2:2:amount:0")
            Assert.Equal(2, res.Count)
            Assert.Equal(New MatchRow("DIFF", 1, 1, "1"), res(0))
            Assert.Equal(New MatchRow("RIGHT", 0, 2, ""), res(1))
            Assert.Equal("DIFF", res(0).Status)
            Assert.Equal(New String() {"DIFF", "1", "1", "1"}, res(0).ToList())
            Assert.Throws(Of HikariKitTsugoException)(Function() Match.Reconcile(l, r, "key=3:1"))
        End Sub

    End Class

End Namespace
