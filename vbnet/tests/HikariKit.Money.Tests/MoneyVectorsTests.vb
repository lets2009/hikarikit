Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.IO
Imports System.Text
Imports Xunit

Namespace MileageTechno.HikariKit.Money.Tests

    ''' <summary>全言語共通の正解表（tests/vectors/money_*.tsv）で照合する</summary>
    Public Class MoneyVectorsTests

        Private Shared Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "money_round.tsv")) Then Return p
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

        Private Shared Function Run(f As Func(Of Object)) As String
            Try
                Return Convert.ToString(f(), CultureInfo.InvariantCulture)
            Catch ex As HikariKitMoneyException
                Return "!INVALID"
            End Try
        End Function

        Private Shared Sub Check(ng As List(Of String), expect As String, got As String, label As String)
            If expect <> got Then ng.Add(label & " 期待=" & expect & " 結果=" & got)
        End Sub

        Private Shared Function L(s As String) As Long
            Return Long.Parse(s, CultureInfo.InvariantCulture)
        End Function

        Private Shared Function I(s As String) As Integer
            Return Integer.Parse(s, CultureInfo.InvariantCulture)
        End Function

        Private Shared Sub Empty(ng As List(Of String))
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        <Fact>
        Public Sub 端数処理()
            Dim ng As New List(Of String)()
            Dim rows As List(Of String()) = Read("money_round.tsv")
            Assert.NotEmpty(rows)
            For Each r As String() In rows
                Dim rr As String() = r
                For m As Integer = 0 To 3
                    Dim mode As Rounding = Tax.RoundingOfCode(m)
                    Check(ng, rr(2 + m), Run(Function() Tax.Round(L(rr(0)), L(rr(1)), mode)), "round " & rr(0) & "/" & rr(1) & " " & mode.ToString())
                Next
            Next
            Empty(ng)
        End Sub

        <Fact>
        Public Sub 外税()
            Dim ng As New List(Of String)()
            Dim rows As List(Of String()) = Read("money_tax.tsv")
            Assert.NotEmpty(rows)
            For Each r As String() In rows
                For m As Integer = 0 To 3
                    Dim mode As Rounding = Tax.RoundingOfCode(m)
                    Dim net As Long = L(r(0))
                    Dim rate As Integer = I(r(1))
                    Check(ng, r(2 + m), Run(Function() Tax.TaxOfNet(net, rate, mode)), "tax " & net & " " & rate & "% " & mode.ToString())
                    If Not r(2 + m).StartsWith("!", StringComparison.Ordinal) Then
                        Check(ng, (net + L(r(2 + m))).ToString(CultureInfo.InvariantCulture),
                              Run(Function() Tax.GrossOfNet(net, rate, mode)), "gross " & net)
                    End If
                Next
            Next
            Empty(ng)
        End Sub

        <Fact>
        Public Sub 内税()
            Dim ng As New List(Of String)()
            Dim rows As List(Of String()) = Read("money_tax_included.tsv")
            Assert.NotEmpty(rows)
            For Each r As String() In rows
                For m As Integer = 0 To 3
                    Dim mode As Rounding = Tax.RoundingOfCode(m)
                    Dim gross As Long = L(r(0))
                    Dim rate As Integer = I(r(1))
                    Check(ng, r(2 + m), Run(Function() Tax.TaxInGross(gross, rate, mode)), "taxIn " & gross & " " & rate & "% " & mode.ToString())
                    If Not r(2 + m).StartsWith("!", StringComparison.Ordinal) Then
                        Check(ng, (gross - L(r(2 + m))).ToString(CultureInfo.InvariantCulture),
                              Run(Function() Tax.NetOfGross(gross, rate, mode)), "net " & gross)
                    End If
                Next
            Next
            Empty(ng)
        End Sub

        <Fact>
        Public Sub インボイス()
            Dim ng As New List(Of String)()
            Dim rows As List(Of String()) = Read("money_invoice.tsv")
            Assert.NotEmpty(rows)
            For Each r As String() In rows
                Dim lines As New List(Of Tax.Line)()
                For Each p As String In r(0).Split(";"c)
                    If p.Length = 0 Then Continue For
                    Dim x As String() = p.Split(":"c)
                    lines.Add(New Tax.Line(I(x(0)), L(x(1))))
                Next
                Dim inclusive As Boolean = r(1) = "1"
                Dim mode As Rounding = Tax.RoundingOfCode(I(r(2)))
                Check(ng, r(3), Run(Function() As Object
                                        Dim parts As New List(Of String)()
                                        For Each t As Tax.RateTotal In Tax.Invoice(lines, inclusive, mode)
                                            parts.Add(t.Rate & ":" & t.Net & ":" & t.Tax & ":" & t.Gross)
                                        Next
                                        Return String.Join(";", parts)
                                    End Function), "invoice [" & r(0) & "] inclusive=" & r(1) & " mode=" & r(2))
            Next
            Empty(ng)
        End Sub

        <Fact>
        Public Sub 漢数字と大字()
            Dim ng As New List(Of String)()
            Dim rows As List(Of String()) = Read("money_kanji.tsv")
            Assert.NotEmpty(rows)
            For Each r As String() In rows
                Dim n As Long = L(r(0))
                Check(ng, r(1), Run(Function() KanjiNumbers.ToKanji(n)), "kanji " & n)
                Check(ng, r(2), Run(Function() KanjiNumbers.ToDaiji(n)), "daiji " & n)
                Check(ng, r(3), Run(Function() KanjiNumbers.ReceiptAmount(n)), "receipt " & n)
            Next
            Dim commas As List(Of String()) = Read("money_commas.tsv")
            Assert.NotEmpty(commas)
            For Each r As String() In commas
                Dim rr As String() = r
                Check(ng, rr(1), Run(Function() KanjiNumbers.WithCommas(L(rr(0)))), "commas " & rr(0))
            Next
            Empty(ng)
        End Sub

        <Fact>
        Public Sub その他()
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.RoundingOfCode(4))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.RoundingOfCode(-1))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.Round(1, 0, Rounding.Down))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.Round(1, 2, CType(9, Rounding)))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.Round(Long.MinValue, 2, Rounding.Down))
            Assert.Throws(Of HikariKitMoneyException)(Function() KanjiNumbers.WithCommas(Long.MinValue))
            Assert.Equal(-2L, Tax.Round(-3, 2, Rounding.HalfUp))
            Assert.Equal(-1L, Tax.Round(-3, 2, Rounding.Down))
            Assert.Equal(2L, Tax.Round(5, 2, Rounding.HalfEven))
            Assert.Equal(4L, Tax.Round(7, 2, Rounding.HalfEven))
            ' 端数処理の境目: 大きな数でも桁あふれしない
            Assert.Equal(Long.MaxValue \ 2L + 1L, Tax.Round(Long.MaxValue, 2, Rounding.HalfUp))
            ' 金額の上限
            Assert.Equal(0L, Tax.TaxOfNet(0, 10, Rounding.Down))
            Assert.Equal(Tax.Limit - 1L, Tax.NetOfGross(Tax.Limit - 1L, 0, Rounding.Down))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.TaxOfNet(Tax.Limit, 10, Rounding.Down))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.TaxOfNet(-Tax.Limit, 10, Rounding.Down))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.TaxOfNet(100, 101, Rounding.Down))
            Assert.Throws(Of HikariKitMoneyException)(Function() Tax.TaxInGross(100, -1, Rounding.Down))
            Assert.Equal("9,999,999,999,999,999", KanjiNumbers.WithCommas(9999999999999999L))
        End Sub
    End Class

End Namespace
