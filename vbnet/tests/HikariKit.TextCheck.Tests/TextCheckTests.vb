Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.TextCheck
Imports Xunit

Namespace HikariKitTests

    Public Class TextCheckTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerTextCheck.Register(t)
            Assert.Equal(22, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"text_check_kind.tsv", "text_check_clean.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 文字の検査()
            Assert.True(Kind.IsZenkakuKana("カタカナ", 0))
            Assert.False(Kind.IsZenkakuKana("", 0))
            Assert.Equal(1L, Kind.FindNonbmp("a𠮷"))
            Assert.Equal(2, Kind.JisLevel("亜"))
            Assert.True(Kind.IsEmail("a@example.com", False))
            Assert.Equal("123-4567", Kind.FormatPostalCode("1234567", True))
        End Sub

        <Fact>
        Public Sub 文字の整えとエラー()
            Assert.Equal("a b", Clean.SqueezeSpaces("a   b", 0, 0))
            Assert.Equal(ChrW(&HFEFF) & "x", Clean.AddBom("x"))
            Assert.Equal("!INVALID", Assert.Throws(Of HikariKitException)(Function() Kind.IsAlnum("a", 3)).Code)
            Assert.Equal("!INVALID", Assert.Throws(Of HikariKitException)(Function() Kind.JisLevel("ab")).Code)
        End Sub
    End Class

End Namespace
