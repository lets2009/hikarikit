Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.CharEncoding
Imports Xunit

Namespace HikariKitTests

    Public Class EncodingTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerEncoding.Register(t)
            Assert.Equal(18, t.Count)
            Dim n As Integer = WireVectors.CheckAll(t, New String() {"encoding_utf.tsv", "encoding_cp932.tsv", "encoding_ebcdic.tsv", "encoding_custom.tsv"})
            Assert.True(n > 100)
            System.Console.WriteLine("encoding 照合 " & n.ToString() & " 行")
        End Sub

        <Fact>
        Public Sub CP932の変換()
            Assert.Equal("FB-FC", System.BitConverter.ToString(Cp932.Encode("髙", 0)))
            Assert.Equal("87-40", System.BitConverter.ToString(Cp932.Encode("①", 0)))
            Assert.Equal("あ", Cp932.Decode(New Byte() {&H82, &HA0}, 0))
            Assert.Equal(1L, Cp932.FindUnconvertible("a" & ChrW(&HD83D) & ChrW(&HDE00)))
        End Sub

        <Fact>
        Public Sub 不正な入力のエラー()
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Utf8.Decode(New Byte() {&H61, &HFF}))
            Assert.Equal(HikariKitErrorKind.Invalid, e.Kind)
            Assert.Equal("1", e.Where)
            Assert.Equal("!INVALID@map:1", Assert.Throws(Of HikariKitException)(Function() CharConvert.ApplyReplaceTable("a", "x")).Code)
            Assert.Equal("!INVALID", Assert.Throws(Of HikariKitException)(Function() Ebcdic.Encode("a", 1, 0)).Code)
        End Sub

        <Fact>
        Public Sub EBCDICとBOM()
            Assert.Equal("C1", System.BitConverter.ToString(Ebcdic.Encode("A", 37, 0)))
            Assert.Equal("utf8", Bom.Detect(New Byte() {&HEF, &HBB, &HBF, &H61}))
            Assert.Equal("61", System.BitConverter.ToString(Bom.Strip(New Byte() {&HEF, &HBB, &HBF, &H61})))
            Assert.Equal(1L, Custom.CheckTable("so=0E;si=0F;s:41=U+0041"))
        End Sub
    End Class

End Namespace
