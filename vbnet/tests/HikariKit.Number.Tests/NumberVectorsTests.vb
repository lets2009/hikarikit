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

    ''' <summary>全言語共通の正解表（tests/vectors/number_*.tsv）で照合する</summary>
    Public Class NumberVectorsTests

        Private Shared Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "number_valid.tsv")) Then Return p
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

        Private Shared Function Valid(kind As String, s As String) As Boolean
            Select Case kind
                Case "mynumber" : Return CheckDigits.IsValidMyNumber(s)
                Case "corporate" : Return CheckDigits.IsValidCorporateNumber(s)
                Case "invoice" : Return CheckDigits.IsValidInvoiceNumber(s)
                Case "gtin" : Return CheckDigits.IsValidGtin(s)
                Case "luhn" : Return CheckDigits.IsValidLuhn(s)
                Case Else : Throw New ArgumentException(kind)
            End Select
        End Function

        Private Shared Function CheckOf(kind As String, body As String) As String
            Try
                Dim v As Integer
                Select Case kind
                    Case "mynumber" : v = CheckDigits.MyNumberCheckDigit(body)
                    Case "corporate" : v = CheckDigits.CorporateNumberCheckDigit(body)
                    Case "gtin" : v = CheckDigits.GtinCheckDigit(body)
                    Case "luhn" : v = CheckDigits.LuhnCheckDigit(body)
                    Case Else : Throw New ArgumentException(kind)
                End Select
                Return v.ToString(CultureInfo.InvariantCulture)
            Catch ex As HikariKitNumberException
                Return "!INVALID"
            End Try
        End Function

        Private Shared Function Fmt(f As Func(Of String)) As String
            Try
                Return f()
            Catch ex As HikariKitNumberException
                Return "!INVALID"
            End Try
        End Function

        Private Shared Sub AssertNone(ng As List(Of String))
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 番号の検査()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("number_valid.tsv")
                Dim got As String = If(Valid(r(0), r(1)), "1", "0")
                If got <> r(2) Then ng.Add(r(0) & " [" & r(1) & "] 期待=" & r(2) & " 結果=" & got)
                n += 1
            Next
            Assert.True(n > 0)
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub 検査用数字の計算()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("number_check.tsv")
                Dim got As String = CheckOf(r(0), r(1))
                If got <> r(2) Then ng.Add(r(0) & " [" & r(1) & "] 期待=" & r(2) & " 結果=" & got)
                n += 1
            Next
            Assert.True(n > 0)
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub 正規化()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("number_normalize.tsv")
                Dim got As String = CheckDigits.Normalize(r(0))
                If got <> r(1) Then ng.Add("[" & r(0) & "] 期待=" & r(1) & " 結果=" & got)
                n += 1
            Next
            Assert.True(n > 0)
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub 電話番号()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("number_phone.tsv")
                Dim row As String() = r
                Dim got As String = Fmt(Function() PhoneNumbers.FormatPhone(row(0)))
                If got <> row(1) Then ng.Add("[" & row(0) & "] 期待=" & row(1) & " 結果=" & got)
                If PhoneNumbers.IsValidPhone(row(0)) = row(1).StartsWith("!", StringComparison.Ordinal) Then
                    ng.Add("IsValidPhone [" & row(0) & "]")
                End If
                n += 1
            Next
            Assert.True(n > 400)
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub 郵便番号()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("number_postal.tsv")
                Dim row As String() = r
                Dim got As String = Fmt(Function() PhoneNumbers.FormatPostalCode(row(0)))
                If got <> row(1) Then ng.Add("[" & row(0) & "] 期待=" & row(1) & " 結果=" & got)
                n += 1
            Next
            Assert.True(n > 0)
            AssertNone(ng)
        End Sub

        <Fact>
        Public Sub Nullは偽()
            Assert.False(CheckDigits.IsValidMyNumber(Nothing))
            Assert.False(CheckDigits.IsValidCorporateNumber(Nothing))
            Assert.False(CheckDigits.IsValidInvoiceNumber(Nothing))
            Assert.False(CheckDigits.IsValidGtin(Nothing))
            Assert.False(CheckDigits.IsValidLuhn(Nothing))
            Assert.Null(CheckDigits.Normalize(Nothing))
            Assert.False(PhoneNumbers.IsValidPhone(Nothing))
            Assert.Throws(Of HikariKitNumberException)(Sub() PhoneNumbers.FormatPostalCode(Nothing))
            Assert.True(CheckDigits.IsValidInvoiceNumber(CheckDigits.Normalize("Ｔ７０００－０１２０－５０００２")))
        End Sub

    End Class

End Namespace
