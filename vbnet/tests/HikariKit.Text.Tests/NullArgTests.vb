Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports Xunit

Namespace MileageTechno.HikariKit.Text.Tests

    ''' <summary>null を渡したときの誤り</summary>
    Public Class NullArgTests
        <Fact>
        Public Sub 文字列がNothingなら誤り()
            Assert.Throws(Of ArgumentNullException)(Function() Cp932.FindNonCp932(Nothing))
            Assert.Throws(Of ArgumentNullException)(Function() Cp932.ToCp932Safe(Nothing))
            Assert.Throws(Of ArgumentNullException)(Function() Kana.ToHankaku(Nothing, KanaFlags.All))
            Assert.Throws(Of ArgumentNullException)(Function() Kana.ToZenkaku(Nothing, KanaFlags.All))
            Assert.Throws(Of ArgumentNullException)(Function() Kana.HiraganaToKatakana(Nothing))
            Assert.Throws(Of ArgumentNullException)(Function() Kana.KatakanaToHiragana(Nothing))
            Assert.Throws(Of ArgumentNullException)(Function() Zengin.ToZengin(Nothing, False))
            Assert.Throws(Of ArgumentNullException)(Function() Zengin.AccountName(Nothing, False))
        End Sub
    End Class

End Namespace
