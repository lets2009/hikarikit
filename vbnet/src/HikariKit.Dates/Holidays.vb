Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Dates

    ''' <summary>
    ''' 日本の祝日・休日。対応範囲 1955-01-01〜2099-12-31。
    ''' 1955 年から内閣府の公表済みの年までは内閣府「国民の祝日」CSV と全日照合済み。
    ''' それより先は現行法と春分・秋分の近似式による予測。
    ''' 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。時刻は無視する。
    ''' </summary>
    Public NotInheritable Class Holidays

        Private Sub New()
        End Sub

        ''' <summary>扱う最初の年</summary>
        Public Const MinYear As Integer = 1955
        ''' <summary>扱う最後の年</summary>
        Public Const MaxYear As Integer = 2099

        Private Shared ReadOnly FurikaeStart As DateTime = New DateTime(1973, 4, 12)
        Private Shared ReadOnly KokuminStart As DateTime = New DateTime(1985, 12, 27)
        Private Shared ReadOnly Law2007 As DateTime = New DateTime(2007, 1, 1)

        ''' <summary>祝日・休日の名称。祝日でなければ null（Nothing）。範囲外は <see cref="HikariKitDateException"/>（Range）</summary>
        Public Shared Function [NameOf]([date] As DateTime) As String
            Dim lookDate = [date]
            Try
                [date] = [date].Date
                If [date].Year < MinYear OrElse [date].Year > MaxYear Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Range,
                        "祝日は " & MinYear & "〜" & MaxYear & " 年だけ扱えます", DatesErrorCodes.HolidayYearOutOfRange)
                End If
                Dim name As String = National([date])
                If name IsNot Nothing Then
                    Return name
                End If
                ' 振替休日（2007 年以降）: 日曜の祝日のあと、最初の「祝日でない日」
                If [date] > Law2007 Then
                    Dim k As DateTime = [date].AddDays(-1)
                    While National(k) IsNot Nothing
                        If k.DayOfWeek = DayOfWeek.Sunday AndAlso k >= Law2007 Then
                            Return "休日"
                        End If
                        k = k.AddDays(-1)
                    End While
                End If
                ' 振替休日（2006 年まで）: 日曜の祝日の翌日
                Dim prev As DateTime = [date].AddDays(-1)
                If prev >= FurikaeStart AndAlso prev < Law2007 AndAlso prev.DayOfWeek = DayOfWeek.Sunday AndAlso National(prev) IsNot Nothing Then
                    Return "休日"
                End If
                ' 国民の休日: 前日と翌日がともに祝日
                If [date] >= KokuminStart AndAlso National(prev) IsNot Nothing AndAlso National([date].AddDays(1)) IsNot Nothing Then
                    If [date] >= Law2007 OrElse [date].DayOfWeek <> DayOfWeek.Sunday Then
                        Return "休日"
                    End If
                End If
                Return Nothing
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookHolidaysNameOf, New Object() {lookDate})
                Throw
            End Try
        End Function

        ''' <summary>祝日・休日なら true。範囲外は <see cref="HikariKitDateException"/>（Range）</summary>
        Public Shared Function IsHoliday([date] As DateTime) As Boolean
            Try
                Return [NameOf]([date]) IsNot Nothing
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookHolidaysIsHoliday, New Object() {[date]})
                Throw
            End Try
        End Function

        Private Shared Function NthMonday(y As Integer, m As Integer, n As Integer) As Integer
            Dim w1 As Integer = CInt(New DateTime(y, m, 1).DayOfWeek) ' 0=日 1=月
            Dim first As Integer = 1 + ((8 - w1) Mod 7)
            Return first + (n - 1) * 7
        End Function

        ''' <summary>春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。浮動小数点を使わず 100 万倍の整数で計算する</summary>
        Friend Shared Function VernalEquinox(y As Integer) As Integer
            If y <= 1979 Then
                Return CInt((20835700L + 242194L * (y - 1980) - 1000000L * ((y - 1983) \ 4)) \ 1000000L)
            End If
            Return CInt((20843100L + 242194L * (y - 1980) - 1000000L * ((y - 1980) \ 4)) \ 1000000L)
        End Function

        ''' <summary>秋分日</summary>
        Friend Shared Function AutumnalEquinox(y As Integer) As Integer
            If y <= 1979 Then
                Return CInt((23258800L + 242194L * (y - 1980) - 1000000L * ((y - 1983) \ 4)) \ 1000000L)
            End If
            Return CInt((23248800L + 242194L * (y - 1980) - 1000000L * ((y - 1980) \ 4)) \ 1000000L)
        End Function

        ''' <summary>国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null（Nothing）</summary>
        Private Shared Function National([date] As DateTime) As String
            Dim y As Integer = [date].Year
            If y < MinYear OrElse y > MaxYear Then
                Return Nothing
            End If
            Dim d As Integer = [date].Day
            Select Case [date].Month
                Case 1
                    If d = 1 Then Return "元日"
                    If If(y <= 1999, d = 15, d = NthMonday(y, 1, 2)) Then Return "成人の日"
                Case 2
                    If d = 11 AndAlso y >= 1967 Then Return "建国記念の日"
                    If d = 23 AndAlso y >= 2020 Then Return "天皇誕生日"
                    If y = 1989 AndAlso d = 24 Then Return "大喪の礼"
                Case 3
                    If d = VernalEquinox(y) Then Return "春分の日"
                Case 4
                    If d = 29 Then Return If(y <= 1988, "天皇誕生日", If(y <= 2006, "みどりの日", "昭和の日"))
                    If y = 1959 AndAlso d = 10 Then Return "結婚の儀"
                Case 5
                    If d = 3 Then Return "憲法記念日"
                    If d = 4 AndAlso y >= 2007 Then Return "みどりの日"
                    If d = 5 Then Return "こどもの日"
                    If y = 2019 AndAlso d = 1 Then Return "休日（祝日扱い）"
                Case 6
                    If y = 1993 AndAlso d = 9 Then Return "結婚の儀"
                Case 7
                    If y = 2020 Then Return If(d = 23, "海の日", If(d = 24, "スポーツの日", Nothing))
                    If y = 2021 Then Return If(d = 22, "海の日", If(d = 23, "スポーツの日", Nothing))
                    If y >= 1996 AndAlso y <= 2002 AndAlso d = 20 Then Return "海の日"
                    If y >= 2003 AndAlso d = NthMonday(y, 7, 3) Then Return "海の日"
                Case 8
                    If y = 2020 Then Return If(d = 10, "山の日", Nothing)
                    If y = 2021 Then Return If(d = 8, "山の日", Nothing)
                    If y >= 2016 AndAlso d = 11 Then Return "山の日"
                Case 9
                    If d = AutumnalEquinox(y) Then Return "秋分の日"
                    If y >= 1966 AndAlso y <= 2002 AndAlso d = 15 Then Return "敬老の日"
                    If y >= 2003 AndAlso d = NthMonday(y, 9, 3) Then Return "敬老の日"
                Case 10
                    If y = 2020 OrElse y = 2021 Then Exit Select ' 五輪の年は 7 月へ移動
                    If y >= 1966 AndAlso y <= 1999 AndAlso d = 10 Then Return "体育の日"
                    If y >= 2000 AndAlso d = NthMonday(y, 10, 2) Then
                        Return If(y <= 2018, "体育の日", If(y = 2019, "体育の日（スポーツの日）", "スポーツの日"))
                    End If
                    If y = 2019 AndAlso d = 22 Then Return "休日（祝日扱い）"
                Case 11
                    If d = 3 Then Return "文化の日"
                    If d = 23 Then Return "勤労感謝の日"
                    If y = 1990 AndAlso d = 12 Then Return "即位礼正殿の儀"
                Case Else          ' 12 月
                    If d = 23 AndAlso y >= 1989 AndAlso y <= 2018 Then Return "天皇誕生日"
            End Select
            Return Nothing
        End Function

    End Class

End Namespace
