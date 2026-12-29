Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Globalization
Imports System.Runtime.InteropServices
Imports System.Text

Namespace MileageTechno.HikariKit.Dates

    ''' <summary>和暦の書式。数値は C 版と同じ。</summary>
    Public Enum WarekiStyle
        ''' <summary>令和元年5月1日</summary>
        Kanji = 0
        ''' <summary>令和1年5月1日</summary>
        KanjiNum = 1
        ''' <summary>R1.5.1</summary>
        Alpha = 2
        ''' <summary>R01.05.01</summary>
        AlphaPad = 3
    End Enum

    ''' <summary>
    ''' 和暦（元号）の変換。対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
    ''' 標準の JapaneseCalendar と違い、OS の設定に左右されず、「元年」表記・英字表記・
    ''' 全角入力の読み取り・元号の期間外の厳密なエラーに対応する。時刻は無視する。
    ''' </summary>
    Public NotInheritable Class Wareki

        Private Sub New()
        End Sub

        ''' <summary>扱う最初の日</summary>
        Public Shared ReadOnly MinDate As DateTime = New DateTime(1873, 1, 1)

        Private Shared ReadOnly ShortKanji As String() = {Nothing, "明", "大", "昭", "平", "令"}

        ''' <summary>日付の元号。範囲外は <see cref="HikariKitDateException"/>（Range）</summary>
        Public Shared Function EraOf([date] As DateTime) As Era
            [date] = [date].Date
            If [date] < MinDate Then
                Throw New HikariKitDateException(HikariKitDateErrorKind.Range, "1873-01-01 より前は扱えません", DatesErrorCodes.WarekiOutOfRange)
            End If
            For e As Integer = 5 To 2 Step -1
                If [date] >= CType(e, Era).Start() Then
                    Return CType(e, Era)
                End If
            Next
            Return Era.Meiji   ' MinDate（1873-01-01）以後はどの日付も明治以降
        End Function

        ''' <summary>和暦の年（元年は 1）</summary>
        Public Shared Function EraYear([date] As DateTime) As Integer
            Return [date].Year - EraOf([date]).Start().Year + 1
        End Function

        ''' <summary>元号・和暦年・月・日 → 日付。その元号の期間に無い日付は Invalid</summary>
        Public Shared Function ToDate(era As Era, eraYear As Integer, month As Integer, day As Integer) As DateTime
            Dim startYear As Integer = era.Start().Year
            If eraYear < 1 OrElse eraYear > 9999 - startYear + 1 Then
                Throw Invalid("和暦の年が不正です", DatesErrorCodes.BadEraYear)
            End If
            Dim y As Integer = startYear + eraYear - 1
            If month < 1 OrElse month > 12 OrElse day < 1 OrElse day > DateTime.DaysInMonth(y, month) Then
                Throw Invalid("存在しない日付です", ComErrorCodes.NoSuchDate)
            End If
            Dim d As New DateTime(y, month, day)
            If d < MinDate Then
                Throw New HikariKitDateException(HikariKitDateErrorKind.Range, "1873-01-01 より前は扱えません", DatesErrorCodes.WarekiOutOfRange)
            End If
            If EraOf(d) <> era Then
                Throw Invalid(era.Kanji() & "の期間外です", DatesErrorCodes.OutsideEra)
            End If
            Return d
        End Function

        ''' <summary>和暦の文字列にする</summary>
        Public Shared Function Format([date] As DateTime, Optional style As WarekiStyle = WarekiStyle.Kanji) As String
            Try
                Dim era As Era = EraOf([date])
                Dim ey As Integer = EraYear([date])
                Dim m As Integer = [date].Month
                Dim d As Integer = [date].Day
                Dim ci As CultureInfo = CultureInfo.InvariantCulture
                Select Case style
                    Case WarekiStyle.Kanji
                        Return era.Kanji() & If(ey = 1, "元", ey.ToString(ci)) & "年" & m.ToString(ci) & "月" & d.ToString(ci) & "日"
                    Case WarekiStyle.KanjiNum
                        Return era.Kanji() & ey.ToString(ci) & "年" & m.ToString(ci) & "月" & d.ToString(ci) & "日"
                    Case WarekiStyle.Alpha
                        Return era.Letter().ToString() & ey.ToString(ci) & "." & m.ToString(ci) & "." & d.ToString(ci)
                    Case WarekiStyle.AlphaPad
                        Return era.Letter().ToString() & ey.ToString("00", ci) & "." & m.ToString("00", ci) & "." & d.ToString("00", ci)
                    Case Else
                        Throw Invalid("書式が不正です: " & CInt(style), ComErrorCodes.BadEnum)
                End Select
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookWarekiFormat, New Object() {[date], style})
                Throw
            End Try
        End Function

        ''' <summary>和暦の文字列を読む。読めなければ false（元号の期間外・存在しない日付も false）</summary>
        Public Shared Function TryParse(text As String, <Out> ByRef result As DateTime) As Boolean
            Try
                result = Parse(text)
                Return True
            Catch ex As HikariKitDateException
                result = Nothing
                Return False
            End Try
        End Function

        ''' <summary>
        ''' 和暦の文字列を読む。
        ''' 令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日 / R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 /
        ''' Ｒ１．５．１（全角も可・空白は無視）。
        ''' 読めない形は Parse、元号の期間外・存在しない日付は Invalid、範囲外は Range。
        ''' </summary>
        Public Shared Function Parse(text As String) As DateTime
            Try
                If text Is Nothing Then
                    Throw ParseError(Nothing, DatesErrorCodes.WarekiUnreadable)
                End If
                Dim s As String = Normalize(text)
                If System.Text.RegularExpressions.Regex.IsMatch(s, "\A[1-5][0-9]{6}\z") Then
                    ' 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
                    s = CType(AscW(s(0)) - AscW("0"c), Era).Letter() & s.Substring(1, 2) & "." & s.Substring(3, 2) & "." & s.Substring(5, 2)
                End If
                Dim pos As Integer = 0
                Dim era As Era? = Nothing

                For e As Integer = 1 To 5
                    If s.StartsWith(CType(e, Era).Kanji(), StringComparison.Ordinal) Then
                        era = CType(e, Era)
                        pos = 2
                        Exit For
                    End If
                Next
                If Not era.HasValue Then
                    For e As Integer = 1 To 5
                        If s.StartsWith(ShortKanji(e), StringComparison.Ordinal) Then
                            era = CType(e, Era)
                            pos = 1
                            Exit For
                        End If
                    Next
                End If
                If Not era.HasValue AndAlso s.Length > 0 AndAlso AscW(s(0)) < &H80 Then
                    Dim c As Char = Char.ToUpperInvariant(s(0))
                    For e As Integer = 1 To 5
                        If c = CType(e, Era).Letter() Then
                            era = CType(e, Era)
                            pos = 1
                            Exit For
                        End If
                    Next
                End If
                If Not era.HasValue Then
                    Throw ParseError(text, DatesErrorCodes.WarekiUnreadable)
                End If

                Dim ey As Integer
                If pos < s.Length AndAlso s(pos) = "元"c Then
                    ey = 1
                    pos += 1
                Else
                    ey = ReadNumber(s, pos, text)
                End If
                Dim sep1 As Integer = ReadSeparator(s, pos, "年"c)
                If sep1 = 0 Then
                    Throw ParseError(text, DatesErrorCodes.WarekiUnreadable)
                End If
                Dim m As Integer = ReadNumber(s, pos, text)
                Dim sep2 As Integer = ReadSeparator(s, pos, "月"c)
                If sep2 = 0 OrElse sep1 <> sep2 Then
                    Throw ParseError(text, DatesErrorCodes.WarekiUnreadable)
                End If
                Dim d As Integer = ReadNumber(s, pos, text)
                If sep1 = 1 AndAlso pos < s.Length AndAlso s(pos) = "日"c Then
                    pos += 1
                End If
                If pos <> s.Length Then
                    Throw ParseError(text, DatesErrorCodes.WarekiUnreadable)
                End If
                Return ToDate(era.Value, ey, m, d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookWarekiParse, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>全角英数記号→半角、空白を除く</summary>
        Private Shared Function Normalize(text As String) As String
            Dim sb As New StringBuilder(text.Length)
            For Each ch As Char In text
                Dim c As Char = ch
                If c = " "c OrElse c = ChrW(9) OrElse c = ChrW(13) OrElse c = ChrW(10) OrElse c = "　"c Then
                    Continue For
                End If
                If c >= "！"c AndAlso c <= "～"c Then
                    c = ChrW(AscW(c) - &HFF01 + &H21)
                End If
                sb.Append(c)
            Next
            Return sb.ToString()
        End Function

        Private Shared Function ReadNumber(s As String, ByRef pos As Integer, original As String) As Integer
            Dim v As Integer = 0
            Dim n As Integer = 0
            While pos < s.Length AndAlso s(pos) >= "0"c AndAlso s(pos) <= "9"c
                If n >= 4 Then
                    Throw ParseError(original, DatesErrorCodes.WarekiUnreadable)
                End If
                v = v * 10 + (AscW(s(pos)) - AscW("0"c))
                pos += 1
                n += 1
            End While
            If n = 0 Then
                Throw ParseError(original, DatesErrorCodes.WarekiUnreadable)
            End If
            Return v
        End Function

        ''' <summary>1=漢字, 2=記号, 0=なし</summary>
        Private Shared Function ReadSeparator(s As String, ByRef pos As Integer, kanji As Char) As Integer
            If pos >= s.Length Then
                Return 0
            End If
            Dim c As Char = s(pos)
            If c = kanji Then
                pos += 1
                Return 1
            End If
            If c = "."c OrElse c = "/"c OrElse c = "-"c Then
                pos += 1
                Return 2
            End If
            Return 0
        End Function

        Friend Shared Function Iso(d As DateTime) As String
            Return d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
        End Function

        Private Shared Function ParseError(text As String, Optional errorCode As String = Nothing) As HikariKitDateException
            Return New HikariKitDateException(HikariKitDateErrorKind.Parse, "和暦として読めません", errorCode)
        End Function

        Private Shared Function Invalid(message As String, Optional errorCode As String = Nothing) As HikariKitDateException
            Return New HikariKitDateException(HikariKitDateErrorKind.Invalid, message, errorCode)
        End Function

    End Class

End Namespace
