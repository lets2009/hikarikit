Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.IO
Imports System.Text
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.DatesCalc
Imports Xunit

Namespace MileageTechno.HikariKit.DatesCalendar.Tests

    ''' <summary>引数が YYYY-MM-DD の形だが存在しない日（実行役の取り決めでは !INVALID）</summary>
    Friend NotInheritable Class ArgInvalid
        Inherits Exception
    End Class

    ''' <summary>全言語共通の正解表（tests/vectors の dates_ext_*.tsv・koyomi_*.tsv）を、関数 id ごとに引いて全件照合する</summary>
    Friend Module Vectors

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

        ''' <summary>関数 fn の行 {a, b, c, d, e, expected}（見出しとコメントを除く）</summary>
        Friend Function FnRows(table As String, fn As String) As List(Of String())
            Dim rows As New List(Of String())()
            Dim header As Boolean = True
            For Each line As String In File.ReadAllLines(Path.Combine(Dir(), table), Encoding.UTF8)
                If line.StartsWith("#", StringComparison.Ordinal) Then Continue For
                If header Then
                    header = False
                    Continue For
                End If
                Dim c As String() = line.Split(ChrW(9))
                If c.Length = 0 OrElse c(0) <> fn Then Continue For
                Dim r As String() = New String(5) {}
                For i As Integer = 0 To 5
                    r(i) = If(i + 1 < c.Length, c(i + 1), "")
                Next
                rows.Add(r)
            Next
            Return rows
        End Function

        ''' <summary>日付の引数。存在しない日（2100-02-29・0000-01-01）は ArgInvalid</summary>
        Friend Function D(s As String) As DateTime
            Dim y, m, dd As Integer
            If s.Length <> 10 OrElse s(4) <> "-"c OrElse s(7) <> "-"c _
                OrElse Not Integer.TryParse(s.Substring(0, 4), NumberStyles.None, CultureInfo.InvariantCulture, y) _
                OrElse Not Integer.TryParse(s.Substring(5, 2), NumberStyles.None, CultureInfo.InvariantCulture, m) _
                OrElse Not Integer.TryParse(s.Substring(8, 2), NumberStyles.None, CultureInfo.InvariantCulture, dd) Then
                Throw New ArgumentException("日付の形ではありません: " & s)
            End If
            If y < 1 OrElse m < 1 OrElse m > 12 OrElse dd < 1 OrElse dd > DateTime.DaysInMonth(y, m) Then Throw New ArgInvalid()
            Return New DateTime(y, m, dd)
        End Function

        Friend Function I(s As String) As Integer
            Return Integer.Parse(s, CultureInfo.InvariantCulture)
        End Function

        Private Function CellEscape(s As String) As String
            Return s.Replace("\", "\\").Replace(";", "\;").Replace("|", "\|").Replace(ChrW(9), "\t").Replace(ChrW(10), "\n")
        End Function

        ''' <summary>戻り値を実行役の取り決めと同じ書き方の文字列にする</summary>
        Friend Function Wire(v As Object) As String
            If v Is Nothing Then Return "!NULL"
            If TypeOf v Is Boolean Then Return If(CBool(v), "true", "false")
            If TypeOf v Is DateTime Then Return CType(v, DateTime).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
            If TypeOf v Is String Then Return CStr(v)
            Dim table As List(Of String()) = TryCast(v, List(Of String()))
            If table IsNot Nothing Then
                Dim rows As New List(Of String)()
                For Each r As String() In table
                    Dim cells As New List(Of String)()
                    For Each c As String In r
                        cells.Add(CellEscape(c))
                    Next
                    rows.Add(String.Join("|", cells.ToArray()))
                Next
                Return String.Join(";", rows.ToArray())
            End If
            Dim en As System.Collections.IEnumerable = TryCast(v, System.Collections.IEnumerable)
            If en IsNot Nothing Then
                Dim parts As New List(Of String)()
                For Each x As Object In en
                    parts.Add(Wire(x))
                Next
                Return String.Join("|", parts.ToArray())
            End If
            Return Convert.ToString(v, CultureInfo.InvariantCulture)
        End Function

        ''' <summary>f() の結果を Wire の書き方で返す。日付モジュールの例外は !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）</summary>
        Friend Function Outcome(f As Func(Of Object)) As String
            Try
                Return Wire(f())
            Catch ex As ArgInvalid
                Return "!INVALID"
            Catch ex As HikariKitDateException
                Dim code As String = "!" & ex.Kind.ToString().ToUpperInvariant()
                Dim located As HikariKitLocatedDateException = TryCast(ex, HikariKitLocatedDateException)
                If located IsNot Nothing AndAlso located.Where IsNot Nothing Then code &= "@" & located.Where
                Return code
            End Try
        End Function

        ''' <summary>
        ''' fns（関数 id → 引数の文字列 a〜e を受ける関数）を、正解表 tables の行で全件照合する。どの関数にも 1 行以上あること、
        ''' 不一致が無いことを確かめる。照合した行数を返す。
        ''' </summary>
        Friend Function Check(tables As String(), fns As SortedDictionary(Of String, Func(Of String(), Object))) As Integer
            Dim count As Integer = 0
            For Each kv As KeyValuePair(Of String, Func(Of String(), Object)) In fns
                Dim rows As New List(Of String())()
                For Each t As String In tables
                    rows.AddRange(FnRows(t, kv.Key))
                Next
                Assert.True(rows.Count > 0, "正解表に行がありません: " & kv.Key)
                Dim ng As New List(Of String)()
                For Each r As String() In rows
                    Dim args As String() = r
                    Dim fn As Func(Of String(), Object) = kv.Value
                    Dim got As String = Outcome(Function() fn(args))
                    If got <> r(5) Then
                        ng.Add(kv.Key & " [" & String.Join(", ", r, 0, 5) & "]" & vbLf & "  期待=[" & r(5) & "]" & vbLf & "  結果=[" & got & "]")
                    End If
                Next
                Assert.True(ng.Count = 0, kv.Key & ": " & ng.Count & " 件の不一致（" & rows.Count & " 件中）" & vbLf _
                    & String.Join(vbLf, ng.GetRange(0, Math.Min(10, ng.Count)).ToArray()))
                count += rows.Count
            Next
            Return count
        End Function

    End Module

End Namespace
