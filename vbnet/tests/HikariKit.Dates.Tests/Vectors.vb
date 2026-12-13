Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.IO
Imports System.Linq
Imports System.Text
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.Dates.Tests

    ''' <summary>全言語共通の正解表（tests/vectors の CSV）を読む</summary>
    Friend Module Vectors

        Friend Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            ' テストの実行場所から上にたどって tests/vectors を探す
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "holidays.csv")) Then Return p
                d = d.Parent
            End While
            Throw New DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください")
        End Function

        ''' <summary>見出しとコメントを除いた行（末尾の空の列も残す）</summary>
        Friend Function Read(name As String) As List(Of String())
            Dim rows As New List(Of String())()
            Dim header As Boolean = True
            For Each line As String In File.ReadAllLines(Path.Combine(Dir(), name), Encoding.UTF8)
                If line.Length = 0 OrElse line.StartsWith("#", StringComparison.Ordinal) Then Continue For
                If header Then
                    header = False
                    Continue For
                End If
                rows.Add(line.Split(","c))
            Next
            Return rows
        End Function

        Friend Function D(s As String) As DateTime
            Return DateTime.ParseExact(s, "yyyy-MM-dd", CultureInfo.InvariantCulture)
        End Function

        Friend Function Iso(value As DateTime) As String
            Return value.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
        End Function

        Friend Function Calendar(flags As String, extra As String) As BusinessCalendar
            Dim days As DateTime() = If(extra.Length = 0, New DateTime() {}, extra.Split(";"c).Select(Function(x) D(x)).ToArray())
            Return BusinessCalendar.[Of](CType(Integer.Parse(flags, CultureInfo.InvariantCulture), OffDays)).WithClosedDays(days)
        End Function

        Friend Function I(s As String) As Integer
            Return Integer.Parse(s, CultureInfo.InvariantCulture)
        End Function

        Friend Function KindName(e As HikariKitDateException) As String
            Return e.Kind.ToString().ToUpperInvariant()
        End Function

    End Module

End Namespace
