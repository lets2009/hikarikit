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

Namespace MileageTechno.HikariKit.Doitsu.Tests

    ''' <summary>全言語共通の正解表（tests/vectors/doitsu_*.tsv）で照合する</summary>
    Public Class DoitsuVectorsTests

        Private Shared Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "doitsu_score_pair.tsv")) Then Return p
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

        Private Shared Function FmtList(rows As IEnumerable(Of IReadOnlyList(Of String))) As String
            Dim rs As New List(Of String)()
            For Each r As IReadOnlyList(Of String) In rows
                rs.Add(String.Join("|", r))
            Next
            Return String.Join(";", rs)
        End Function

        ''' <summary>成功なら結果、HikariKitDoitsuException なら "!INVALID"</summary>
        Private Shared Function Run(f As Func(Of String)) As String
            Try
                Return f()
            Catch e As HikariKitDoitsuException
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

        ''' <summary>list（| 区切り。逃がしは \| と \\）を 1 件にする</summary>
        Private Shared Function ParseList(s As String) As IReadOnlyList(Of String)
            Dim l As New List(Of String)()
            For Each c As String In SplitEsc(s, "|"c)
                l.Add(Unesc(c))
            Next
            Return l
        End Function

        <Fact>
        Public Sub 点数()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("doitsu_score_pair.tsv")
                n += 1
                Dim c As String() = r
                Check(ng, c(3), Run(Function() Score.Pair(ParseList(c(0)), ParseList(c(1)), c(2)).ToString()), "pair spec=" & c(2))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 束ね()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("doitsu_cluster_group.tsv")
                n += 1
                Dim c As String() = r
                Check(ng, c(2), Run(Function() As String
                                        Dim rows As New List(Of IReadOnlyList(Of String))()
                                        For Each x As GroupRow In Cluster.Group(ParseTable(c(0)), c(1))
                                            rows.Add(x.ToList())
                                        Next
                                        Return FmtList(rows)
                                    End Function), "group spec=" & c(1))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 組()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("doitsu_cluster_pairs.tsv")
                n += 1
                Dim c As String() = r
                Check(ng, c(2), Run(Function() As String
                                        Dim rows As New List(Of IReadOnlyList(Of String))()
                                        For Each x As PairRow In Cluster.Pairs(ParseTable(c(0)), c(1))
                                            rows.Add(x.ToList())
                                        Next
                                        Return FmtList(rows)
                                    End Function), "pairs spec=" & c(1))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 結果の行()
            Dim a As String() = {"サンプル商事株式会社", "03-0000-1234"}
            Dim b As String() = {"株式会社サンプル商事", "0300001234"}
            Dim s As PairScore = Score.Pair(a, b, "fields=1:company:60,2:phone:40")
            Assert.Equal(100, s.Total)
            Assert.Equal(New Integer() {1, 2}, s.Columns)
            Assert.Equal("1:100,2:100", s.Detail())
            Assert.Equal("100|1:100,2:100", s.ToString())
            Assert.False(Score.Pair(New String() {"x"}, New String() {""}, "fields=1:exact:1").Points(0).HasValue)
            Dim rows As New List(Of IReadOnlyList(Of String)) From {a, b}
            Dim g As IReadOnlyList(Of GroupRow) = Cluster.Group(rows, "fields=1:company:60,2:phone:40")
            Assert.Equal(New GroupRow(2, 1, 1, 100, 1, 100), g(1))
            Dim ps As IReadOnlyList(Of PairRow) = Cluster.Pairs(rows, "fields=1:company:60,2:phone:40")
            Assert.Equal(1, ps.Count)
            Assert.Equal(New PairRow(1, 2, 100, "1:100,2:100"), ps(0))
            Assert.Empty(Cluster.Group(New List(Of IReadOnlyList(Of String))(), "fields=5:exact:1"))
            Assert.Throws(Of HikariKitDoitsuException)(Function() Cluster.Group(rows, "fields=3:exact:1"))
            Assert.Throws(Of HikariKitDoitsuException)(Function() Score.Pair(a, b, "fields=1:exact:1;threshold=80"))
        End Sub

    End Class

End Namespace
