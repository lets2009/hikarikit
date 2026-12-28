Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Runtime.CompilerServices

Namespace MileageTechno.HikariKit.Dates

    ''' <summary>元号。数値は C 版の元号番号と同じ。</summary>
    Public Enum Era
        ''' <summary>明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う）</summary>
        Meiji = 1
        ''' <summary>大正</summary>
        Taisho = 2
        ''' <summary>昭和</summary>
        Showa = 3
        ''' <summary>平成</summary>
        Heisei = 4
        ''' <summary>令和</summary>
        Reiwa = 5
    End Enum

    ''' <summary>元号の名前・英字・開始日</summary>
    Public Module EraExtensions

        Private ReadOnly KanjiNames As String() = {Nothing, "明治", "大正", "昭和", "平成", "令和"}
        Private ReadOnly Letters As Char() = {ChrW(0), "M"c, "T"c, "S"c, "H"c, "R"c}
        Private ReadOnly Starts As DateTime() = {
            DateTime.MinValue,
            New DateTime(1868, 1, 25),
            New DateTime(1912, 7, 30),
            New DateTime(1926, 12, 25),
            New DateTime(1989, 1, 8),
            New DateTime(2019, 5, 1)
        }

        Private Function Index(era As Era) As Integer
            Dim i As Integer = CInt(era)
            If i < 1 OrElse i > 5 Then
                Throw New HikariKitDateException(HikariKitDateErrorKind.Invalid, "元号が不正です: " & i, ComErrorCodes.BadEnum)
            End If
            Return i
        End Function

        ''' <summary>"令和"</summary>
        <Extension>
        Public Function Kanji(era As Era) As String
            Return KanjiNames(Index(era))
        End Function

        ''' <summary>'R'</summary>
        <Extension>
        Public Function Letter(era As Era) As Char
            Return Letters(Index(era))
        End Function

        ''' <summary>元号の始まりの日</summary>
        <Extension>
        Public Function Start(era As Era) As DateTime
            Return Starts(Index(era))
        End Function

    End Module

End Namespace
