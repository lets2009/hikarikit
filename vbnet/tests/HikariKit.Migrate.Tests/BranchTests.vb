Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.Migrate
Imports Xunit

Namespace HikariKitTests

    ''' <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    Public Class MigrateBranchTests
        <Fact>
        Public Sub 限度の表の数字が数字でないか長すぎると誤り()
            Dim table As New List(Of String()) From {New String() {"x"}}
            Assert.Throws(Of HikariKitException)(Function() MigrateConvert.FindOverflow(table, New List(Of String()) From {New String() {"1", "chars", "a"}}, ""))
            Assert.Throws(Of HikariKitException)(Function() MigrateConvert.FindOverflow(table, New List(Of String()) From {New String() {"1", "chars", "1234567890"}}, ""))
            Assert.Empty(MigrateConvert.FindOverflow(table, New List(Of String()) From {New String() {"1", "chars", "5"}}, ""))
        End Sub

        <Fact>
        Public Sub 誤りの種類と場所の書き方()
            Assert.Equal("!RANGE", MigrateCore.CodeOf(New HikariKitDateException(HikariKitDateErrorKind.Range, "r")))
            Assert.Equal("!PARSE", MigrateCore.CodeOf(New HikariKitDateException(HikariKitDateErrorKind.Parse, "p")))
            Assert.Equal("!INVALID", MigrateCore.CodeOf(New HikariKitDateException(HikariKitDateErrorKind.Invalid, "i")))
            Assert.Equal("!INVALID", MigrateCore.CodeOf(New HikariKitException(HikariKitErrorKind.Invalid, "i", Nothing)))
            Assert.Equal("!INVALID@2:3", MigrateCore.CodeOf(New HikariKitException(HikariKitErrorKind.Invalid, "i", "2:3")))
            Assert.Equal(HikariKitErrorKind.Range, MigrateCore.At(New HikariKitDateException(HikariKitDateErrorKind.Range, "r"), "1:1").Kind)
            Assert.Equal(HikariKitErrorKind.Invalid, MigrateCore.At(New HikariKitDateException(HikariKitDateErrorKind.Parse, "p"), "1:1").Kind)
            Assert.Equal(HikariKitErrorKind.Invalid, MigrateCore.At(New HikariKitDateException(HikariKitDateErrorKind.Invalid, "i"), "1:1").Kind)
            Assert.Equal("1:1", MigrateCore.At(New HikariKitException(HikariKitErrorKind.Protocol, "x", Nothing), "1:1").Where)
            Assert.Equal(HikariKitErrorKind.Protocol, MigrateCore.At(New HikariKitException(HikariKitErrorKind.Protocol, "x", Nothing), "1:1").Kind)
        End Sub

        <Fact>
        Public Sub コードポイント順の比べ方()
            Dim astral As String = ChrW(&HD83D) & ChrW(&HDE00)
            Assert.True(MigrateCore.CompareCp(astral, ChrW(&HFF21)) > 0)
            Assert.True(MigrateCore.CompareCp(ChrW(&HFF21), astral) < 0)
            Assert.True(MigrateCore.CompareCp("a", "b") < 0)
            Assert.True(MigrateCore.CompareCp("b", "a") > 0)
            Assert.Equal(0, MigrateCore.CompareCp("ab", "ab"))
            Assert.True(MigrateCore.CompareCp("a", "ab") < 0)
            Assert.True(MigrateCore.CompareCp("ab", "a") > 0)
        End Sub

        <Fact>
        Public Sub 数の読み取りの3桁区切りの誤りとサロゲート()
            Assert.Throws(Of HikariKitException)(Function() MigrateCore.ReadNumber("1,abc"))
            Assert.Throws(Of HikariKitException)(Function() MigrateCore.ReadNumber("1,23"))
            MigrateCore.ReadNumber("1,234")
            MigrateCore.SurrogateFree("a" & ChrW(&HD83D) & ChrW(&HDE00) & "b")
            Assert.Throws(Of HikariKitException)(Sub() MigrateCore.SurrogateFree(ChrW(&HD83D) & "x"))
            Assert.Throws(Of HikariKitException)(Sub() MigrateCore.SurrogateFree(ChrW(&HDE00)))
        End Sub
    End Class

End Namespace
