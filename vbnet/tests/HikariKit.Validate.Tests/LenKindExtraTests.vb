Option Strict On
Option Explicit On
Option Infer On

Imports MileageTechno.HikariKit.Validate
Imports Xunit

Namespace HikariKitTests

    ''' <summary>CP932 で数えられない文字は長さの検査（minlen・len）で外れる</summary>
    Public Class LenKindExtraTests
        <Fact>
        Public Sub CP932に無い文字は長さの規則で不合格()
            Dim emoji As String = ChrW(&HD83D) & ChrW(&HDE00)
            Assert.Equal(142, RuleCheck.CheckValue(emoji, "minlen", New String() {"1", "1"}))
            Assert.Equal(143, RuleCheck.CheckValue(emoji, "len", New String() {"1", "1"}))
            Assert.Equal(141, RuleCheck.CheckValue(emoji, "maxlen", New String() {"9", "1"}))
            Assert.Equal(0, RuleCheck.CheckValue("あ", "len", New String() {"2", "1"}))
        End Sub
    End Class

End Namespace
