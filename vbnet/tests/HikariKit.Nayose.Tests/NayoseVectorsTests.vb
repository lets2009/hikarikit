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

Namespace MileageTechno.HikariKit.Nayose.Tests

    ''' <summary>全言語共通の正解表（tests/vectors/nayose_*.tsv）で照合する</summary>
    Public Class NayoseVectorsTests

        Private Shared Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "nayose_text.tsv")) Then Return p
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

        ''' <summary>成功なら結果、HikariKitNayoseException なら "!INVALID"</summary>
        Private Shared Function Run(f As Func(Of String)) As String
            Try
                Return f()
            Catch e As HikariKitNayoseException
                Return "!INVALID"
            End Try
        End Function

        Private Shared Function Num(s As String) As Integer
            Return Integer.Parse(s, CultureInfo.InvariantCulture)
        End Function

        Private Shared Sub Check(ng As List(Of String), expect As String, got As String, label As String)
            If expect <> got Then
                ng.Add(label & vbLf & "  期待=[" & expect & "]" & vbLf & "  結果=[" & got & "]")
            End If
        End Sub

        Private Shared Sub Done(ng As List(Of String), count As Integer)
            Assert.True(count > 0)
            Assert.True(ng.Count = 0, ng.Count.ToString(CultureInfo.InvariantCulture) & " 件の不一致" & vbLf & String.Join(vbLf, ng.Take(20)))
        End Sub

        <Fact>
        Public Sub 定数()
            Assert.Equal(63, Nayose.Standard)
            Assert.Equal(255, Nayose.Loose)
            Assert.Equal(Nayose.Width Or Nayose.Compat Or Nayose.Kanji Or Nayose.Space Or Nayose.[Case] Or Nayose.Hyphen, Nayose.Standard)
            Assert.Equal(Nayose.Standard Or Nayose.Symbol Or Nayose.KanaLoose, Nayose.Loose)
        End Sub

        <Fact>
        Public Sub テキストのそろえ()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each file As String In New String() {"nayose_text.tsv", "nayose_text_table.tsv"}
                For Each r As String() In Read(file)
                    n += 1
                    Dim row As String() = r
                    Check(ng, row(2), Run(Function() Nayose.NormalizeText(row(0), Num(row(1)))), file & " [" & row(0) & "] flags=" & row(1))
                Next
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 標準の漢字()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("nayose_kanji.tsv")
                n += 1
                Check(ng, r(1), Nayose.StandardKanji(r(0)), "kanji [" & r(0) & "]")
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 会社名()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("nayose_company.tsv")
                n += 1
                Dim row As String() = r
                Check(ng, row(3), Run(Function() Nayose.NormalizeCompany(row(0), Num(row(1)), Num(row(2)))),
                      "company [" & row(0) & "] flags=" & row(1) & " mode=" & row(2))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 法人格の分解()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("nayose_company_parts.tsv")
                n += 1
                Dim p As CompanyParts = Nayose.CompanyParts(r(0))
                Check(ng, r(1) & ChrW(9) & r(2) & ChrW(9) & r(3),
                      p.Type.ToString(CultureInfo.InvariantCulture) & ChrW(9) & p.Position.ToString(CultureInfo.InvariantCulture) & ChrW(9) & p.Body,
                      "parts [" & r(0) & "]")
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 氏名()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("nayose_person.tsv")
                n += 1
                Dim row As String() = r
                Check(ng, row(2), Run(Function() Nayose.NormalizePerson(row(0), Num(row(1)))), "person [" & row(0) & "] flags=" & row(1))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 読みのカナ()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("nayose_kana.tsv")
                n += 1
                Dim row As String() = r
                Check(ng, row(2), Run(Function() Nayose.NormalizeKana(row(0), Num(row(1)))), "kana [" & row(0) & "] flags=" & row(1))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 住所()
            Dim ng As New List(Of String)()
            Dim n As Integer = 0
            For Each r As String() In Read("nayose_address.tsv")
                n += 1
                Dim row As String() = r
                Check(ng, row(2), Run(Function() Nayose.NormalizeAddress(row(0), Num(row(1)))), "address [" & row(0) & "] flags=" & row(1))
            Next
            Done(ng, n)
        End Sub

        <Fact>
        Public Sub 範囲外はエラー()
            Assert.Throws(Of HikariKitNayoseException)(Function() Nayose.NormalizeText("a", -1))
            Assert.Throws(Of HikariKitNayoseException)(Function() Nayose.NormalizeText("a", 256))
            Assert.Throws(Of HikariKitNayoseException)(Function() Nayose.NormalizeCompany("a", 0, 3))
            Assert.Throws(Of HikariKitNayoseException)(Function() Nayose.NormalizeCompany("a", 0, -1))
            Assert.Equal("", Nayose.NormalizeText("", 255))
        End Sub

        <Fact>
        Public Sub タブと改行も空白として取り除く()
            Assert.Equal("山田太郎花子", Nayose.NormalizeText("山田" & vbTab & "太郎" & vbLf & "花子", Nayose.Space))
            Assert.Equal("山田 太郎", Nayose.NormalizePerson(vbTab & "山田 太郎" & vbCr & vbLf, 0))
        End Sub

        <Fact>
        Public Sub 非BMPの字は1文字として扱う()
            Dim yoshi As String = Char.ConvertFromUtf32(&H20BB7)
            Assert.Equal(yoshi & "野家", Nayose.NormalizeText(yoshi & " 野家", Nayose.Space))
            Assert.Equal("吉", Nayose.StandardKanji(yoshi))
            Assert.Equal("吉田", Nayose.StandardKanji(yoshi & "田"))
            ' 対になっていないサロゲートは壊さずに通す
            Dim lone As String = "a" & ChrW(&HD842) & "b"
            Assert.Equal("A" & ChrW(&HD842) & "B", Nayose.NormalizeText(lone, Nayose.[Case]))
        End Sub

        <Fact>
        Public Sub 法人格の公開の値()
            Dim p As CompanyParts = Nayose.CompanyParts("株式会社サンプル")
            Assert.Equal(1, p.Type)
            Assert.Equal(CompanyParts.PositionFront, p.Position)
            Assert.Equal("サンプル", p.Body)
            Assert.Equal(CompanyParts.PositionBack, Nayose.CompanyParts("サンプル株式会社").Position)
            Assert.Equal(CompanyParts.PositionNone, Nayose.CompanyParts("サンプル").Position)
        End Sub
    End Class

End Namespace
