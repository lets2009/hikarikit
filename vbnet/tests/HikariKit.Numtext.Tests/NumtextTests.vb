Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Numtext
Imports Xunit

Namespace HikariKitTests

    Public Class NumtextTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerNumtext.Register(t)
            Assert.Equal(10, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"numtext_parse.tsv", "numtext_kanji.tsv", "numtext_format.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 読み書きの例()
            Assert.Equal(123457L, Parse.Fixed("¥1,234.567", 2, 1))
            Assert.Equal(15000L, Parse.Amount("1.5万", 1))
            Assert.Equal(12000L, Kanji.Parse("壱万弐千"))
            Assert.Equal("二〇二六", Kanji.ToPositional(2026))
            Assert.Equal("-1,234.50", Format.Fixed(-123450, 2, True))
            Assert.Equal("3億5,000万円", Format.ManOku(350000000, 1))
            Dim e As HikariKitException = Assert.Throws(Of HikariKitException)(Function() Parse.Amount("abc", 1))
            Assert.Equal(HikariKitErrorKind.Parse, e.Kind)
        End Sub
    End Class

End Namespace
