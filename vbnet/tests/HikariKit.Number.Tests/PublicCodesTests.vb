Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.IO
Imports System.Text
Imports Xunit

Namespace MileageTechno.HikariKit.Number.Tests

    ''' <summary>全言語共通の正解表（tests/vectors/code_*.tsv）で照合する</summary>
    Public Class PublicCodesTests

        Private Shared Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "code_lg.tsv")) Then Return p
                d = d.Parent
            End While
            Throw New DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください")
        End Function

        ''' <summary>コメント（#）と見出しを除いた行。タブで分け、末尾の空の列も残す</summary>
        Private Shared Function Read(name As String) As List(Of String())
            Dim rows As New List(Of String())()
            Dim header As Boolean = True
            For Each line As String In File.ReadAllLines(Path.Combine(Dir(), name), Encoding.UTF8)
                If line.StartsWith("#", StringComparison.Ordinal) Then Continue For
                If header Then
                    header = False
                    Continue For
                End If
                rows.Add(line.Split(ChrW(9)))
            Next
            Return rows
        End Function

        Private Shared Function Run(f As Func(Of Integer)) As String
            Try
                Return f().ToString(CultureInfo.InvariantCulture)
            Catch ex As HikariKitNumberException
                Return "!INVALID"
            End Try
        End Function

        Private Shared Function B(v As Boolean) As String
            Return If(v, "1", "0")
        End Function

        Private Shared Sub Check(ng As List(Of String), expect As String, got As String, label As String)
            If expect <> got Then ng.Add(label & " 期待=" & expect & " 結果=" & got)
        End Sub

        Private Shared Sub AssertNone(ng As List(Of String))
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 地方公共団体コード()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("code_lg.tsv")
                Check(ng, r(1), B(PublicCodes.IsValidLocalGovernmentCode(r(0))), "lg [" & r(0) & "]")
                n += 1
            Next
            For Each r As String() In Read("code_lg_check.tsv")
                Dim body As String = r(0)
                Check(ng, r(1), Run(Function() PublicCodes.LocalGovernmentCodeCheckDigit(body)), "lg cd [" & body & "]")
            Next
            Assert.True(n > 1900)
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub 学校コード()
            Dim ng As New List(Of String)()
            For Each r As String() In Read("code_school.tsv")
                Check(ng, r(1), B(PublicCodes.IsValidSchoolCode(r(0))), "school strict [" & r(0) & "]")
                Check(ng, r(2), B(PublicCodes.IsValidSchoolCode(r(0), True)), "school lenient [" & r(0) & "]")
            Next
            For Each r As String() In Read("code_school_check.tsv")
                Dim body As String = r(0)
                Check(ng, r(1), Run(Function() PublicCodes.SchoolCodeCheckDigit(body)), "school cd [" & body & "]")
            Next
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub 保険者番号と都道府県()
            Dim ng As New List(Of String)()
            For Each r As String() In Read("code_insurer.tsv")
                Check(ng, r(1), B(PublicCodes.IsValidInsurerNumber(r(0))), "insurer [" & r(0) & "]")
            Next
            For Each r As String() In Read("code_prefecture.tsv")
                Dim got As String = PublicCodes.PrefectureName(r(0))
                Check(ng, r(1), If(got, "!INVALID"), "pref [" & r(0) & "]")
            Next
            Check(ng, "!INVALID", Run(Function() PublicCodes.InsurerNumberCheckDigit("011300")), "insurer cd 6")
            Check(ng, "2", Run(Function() PublicCodes.InsurerNumberCheckDigit("0113001")), "insurer cd")
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub Nullは偽または例外()
            Assert.Null(PublicCodes.PrefectureName(Nothing))
            Assert.False(PublicCodes.IsValidLocalGovernmentCode(Nothing))
            Assert.False(PublicCodes.IsValidSchoolCode(Nothing, True))
            Assert.False(PublicCodes.IsValidInsurerNumber(Nothing))
            Assert.Throws(Of HikariKitNumberException)(Sub() PublicCodes.LocalGovernmentCodeCheckDigit(Nothing))
            Assert.Throws(Of HikariKitNumberException)(Sub() PublicCodes.SchoolCodeCheckDigit(Nothing))
            Assert.Throws(Of HikariKitNumberException)(Sub() PublicCodes.InsurerNumberCheckDigit(Nothing))
            ' 検査数字の計算は形だけを見る（都道府県番号 48 の資料の例も計算できる）
            Assert.InRange(PublicCodes.SchoolCodeCheckDigit("B14821234567"), 0, 9)
        End Sub

    End Class

End Namespace
