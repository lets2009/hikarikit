Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports System.Linq
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DecimalFormat
Imports Xunit

Namespace HikariKitTests

    Public Class DecimalFormatTests

        Private Shared Sub EqBytes(expected As Byte(), actual As Byte())
            Assert.True(expected.SequenceEqual(actual), "バイト列が違います")
        End Sub

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerDecimalFormat.Register(t)
            Assert.Equal(9, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"decimal_format_packed.tsv", "decimal_format_zoned.tsv", "decimal_format_binary.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 変換の例()
            EqBytes(New Byte() {&H12, &H34, &H5D}, Packed.Encode(-12345, 5, True, 0, 0))
            Assert.Equal(-12345L, Packed.Decode(New Byte() {&H12, &H34, &H5D}, 0, True))
            Assert.False(Packed.IsValid(New Byte() {&H1A, &H3C}, 0, True))
            EqBytes(New Byte() {&HF1, &HF2, &HD3}, Zoned.Encode(-123, 3, True, 0, 0, 0))
            EqBytes(New Byte() {&H0, &H1}, Binary.Encode(1, 4, False, 0, 0, 0))
            EqBytes(New Byte() {&H1, &H0}, Binary.Encode(1, 4, False, 1, 0, 0))
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Binary.Decode(New Byte(0) {}, 4, True, 0, 0, False))
            Assert.Equal(HikariKitErrorKind.Parse, e.Kind)
        End Sub
    End Class

End Namespace
