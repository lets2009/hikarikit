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
Imports Cp932Api = MileageTechno.HikariKit.Text.Cp932

Namespace MileageTechno.HikariKit.Text.Tests

    ''' <summary>全言語共通の正解表（tests/vectors/text_*.tsv）で照合する</summary>
    Public Class TextVectorsTests

        Private Shared Function Dir() As String
            Dim env As String = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS")
            If Not String.IsNullOrEmpty(env) Then Return env
            Dim d As DirectoryInfo = New DirectoryInfo(AppContext.BaseDirectory)
            While d IsNot Nothing
                Dim p As String = Path.Combine(d.FullName, "tests", "vectors")
                If File.Exists(Path.Combine(p, "text_kana.tsv")) Then Return p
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

        ''' <summary>成功なら結果、HikariKitTextException なら "!INVALID@位置"</summary>
        Private Shared Function Run(f As Func(Of String)) As String
            Try
                Return f()
            Catch e As HikariKitTextException
                Return "!INVALID@" & e.Index.ToString(CultureInfo.InvariantCulture)
            End Try
        End Function

        Private Shared Sub Check(ng As List(Of String), expect As String, got As String, label As String)
            If expect <> got Then
                ng.Add(label & vbLf & "  期待=[" & expect & "]" & vbLf & "  結果=[" & got & "]")
            End If
        End Sub

        Private Shared Sub AssertNone(ng As List(Of String), rows As Integer)
            Assert.True(rows > 0, "正解表が空です")
            Assert.True(ng.Count = 0, String.Join(vbLf, ng))
        End Sub

        Private Shared Function Hex(b As Byte()) As String
            Return String.Concat(b.Select(Function(x) x.ToString("X2", CultureInfo.InvariantCulture)))
        End Function

        Private Shared Function F(s As String) As KanaFlags
            Return CType(Integer.Parse(s, CultureInfo.InvariantCulture), KanaFlags)
        End Function

        <Fact>
        Public Sub 全角から半角()
            Dim ng As New List(Of String)()
            Dim rows = Read("text_hankaku.tsv")
            For Each r In rows
                Check(ng, r(2), Kana.ToHankaku(r(0), F(r(1))), "hankaku [" & r(0) & "] flags=" & r(1))
            Next
            AssertNone(ng, rows.Count)
        End Sub

        <Fact>
        Public Sub 半角から全角()
            Dim ng As New List(Of String)()
            Dim rows = Read("text_zenkaku.tsv")
            For Each r In rows
                Check(ng, r(2), Kana.ToZenkaku(r(0), F(r(1))), "zenkaku [" & r(0) & "] flags=" & r(1))
            Next
            AssertNone(ng, rows.Count)
        End Sub

        <Fact>
        Public Sub ひらがなとカタカナ()
            Dim ng As New List(Of String)()
            Dim rows = Read("text_kana.tsv")
            For Each r In rows
                Check(ng, r(1), Kana.HiraganaToKatakana(r(0)), "hira→kata [" & r(0) & "]")
                Check(ng, r(2), Kana.KatakanaToHiragana(r(0)), "kata→hira [" & r(0) & "]")
            Next
            AssertNone(ng, rows.Count)
        End Sub

        <Fact>
        Public Sub 全銀カナ()
            Dim ng As New List(Of String)()
            Dim rows = Read("text_zengin.tsv")
            For Each r In rows
                Dim row As String() = r
                Dim ext As Boolean = (row(1) = "1")
                Check(ng, row(2), Run(Function() Zengin.ToZengin(row(0), ext)), "zengin [" & row(0) & "] ext=" & row(1))
                Check(ng, row(3), Run(Function() Hex(Zengin.ToZenginBytes(row(0), ext))), "zenginBytes [" & row(0) & "]")
            Next
            AssertNone(ng, rows.Count)
        End Sub

        <Fact>
        Public Sub 口座名義の略語()
            Dim ng As New List(Of String)()
            Dim rows = Read("text_zengin_name.tsv")
            For Each r In rows
                Dim row As String() = r
                Check(ng, row(2), Run(Function() Zengin.AccountName(row(0), row(1) = "1")), "accountName [" & row(0) & "] ext=" & row(1))
            Next
            AssertNone(ng, rows.Count)
        End Sub

        <Fact>
        Public Sub CP932()
            Dim ng As New List(Of String)()
            Dim rows = Read("text_cp932.tsv")
            For Each r In rows
                Check(ng, r(1), Cp932Api.FindNonCp932(r(0)).ToString(CultureInfo.InvariantCulture), "find [" & r(0) & "]")
                Check(ng, r(2), Cp932Api.ToCp932Safe(r(0)), "safe [" & r(0) & "]")
                Check(ng, r(3), Cp932Api.FindNonCp932(Cp932Api.ToCp932Safe(r(0))).ToString(CultureInfo.InvariantCulture), "safe→find [" & r(0) & "]")
                Check(ng, (r(1) = "-1").ToString(), Cp932Api.IsCp932(r(0)).ToString(), "is [" & r(0) & "]")
            Next
            AssertNone(ng, rows.Count)
        End Sub

        <Fact>
        Public Sub CP932の表は_NETのCP932と一致する()
            ' .NET の CP932（コードページ 932）で「変換して読み戻して同じ」になる BMP の文字と、表が一致するか。
            ' 差が出るのは .NET だけが 1 バイトをそのまま通す 5 文字（U+0080 と U+F8F0〜U+F8F3）のみ。
            ' Java の MS932 とは差が無く、表は変えない。差が増減したらこのテストが落ちる。
            Const 既知の差 As String = "U+0080 U+F8F0 U+F8F1 U+F8F2 U+F8F3"
            Encoding.RegisterProvider(CodePagesEncodingProvider.Instance)
            Dim enc As Encoding = Encoding.GetEncoding(932, EncoderFallback.ExceptionFallback, DecoderFallback.ExceptionFallback)
            Dim ng As New List(Of String)()
            For c As Integer = 0 To &HFFFF
                If c >= &HD800 AndAlso c <= &HDFFF Then
                    Assert.False(Cp932Api.IsCp932Char(c))
                    Continue For
                End If
                Dim s As String = ChrW(c).ToString()
                Dim roundTrip As Boolean
                Try
                    roundTrip = (enc.GetString(enc.GetBytes(s)) = s)
                Catch ex As EncoderFallbackException
                    roundTrip = False
                Catch ex As DecoderFallbackException
                    roundTrip = False
                End Try
                If roundTrip <> Cp932Api.IsCp932Char(c) Then
                    ng.Add(String.Format(CultureInfo.InvariantCulture, "U+{0:X4}", c))
                End If
            Next
            Assert.Equal(既知の差, String.Join(" ", ng))
        End Sub

        <Fact>
        Public Sub その他()
            ' タブは TSV に書けないのでここで
            Assert.Equal(5, Assert.Throws(Of HikariKitTextException)(Sub() Zengin.ToZengin("ﾔﾏﾀﾞ " & ChrW(9) & "ﾀﾛｳ", False)).Index)
            ' サロゲートペアを壊さない・位置はコードポイントで数える
            Assert.Equal("𠮷ABC", Kana.ToHankaku("𠮷ＡＢＣ", KanaFlags.All))
            Assert.Equal(2, Assert.Throws(Of HikariKitTextException)(Sub() Zengin.ToZengin("ヤマ𠮷", False)).Index)
            Assert.Equal(2, Cp932Api.FindNonCp932("あい𠮷う"))
            ' 略語表
            Assert.Equal("ｶ", Zengin.FindAbbreviation("株式会社").Kana)
            Assert.Equal(Zengin.Category.Business, Zengin.FindAbbreviation("生命保険").Category)
            Assert.Null(Zengin.FindAbbreviation("株式"))
            Assert.Equal(64, Zengin.Abbreviations.Count)
            ' 全銀の結果は必ず 1 バイト文字（\ は円記号の位置 0x5C）
            Dim b As Byte() = Zengin.ToZenginBytes("ヤマダ￥タロウ", True)
            Assert.Equal(8, b.Length)
            Assert.Equal(&H5C, CInt(b(4)))
            Assert.NotNull(Kana.ToZenkaku("", KanaFlags.All))
        End Sub

    End Class

End Namespace
