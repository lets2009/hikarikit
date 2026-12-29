Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic

Namespace MileageTechno.HikariKit.Dates

    ''' <summary>休みにする日（組み合わせて使う）。数値は C 版の UF_OFF_* と同じ。</summary>
    <Flags>
    Public Enum OffDays
        ''' <summary>休みなし</summary>
        None = 0
        ''' <summary>土曜</summary>
        Saturday = &H1
        ''' <summary>日曜</summary>
        Sunday = &H2
        ''' <summary>祝日・休日</summary>
        Holiday = &H4
        ''' <summary>12/29〜1/3（官公庁・多くの会社）</summary>
        YearEnd = &H8
        ''' <summary>12/31〜1/3（銀行）</summary>
        BankYearEnd = &H10
        ''' <summary>土日祝</summary>
        Standard = Saturday Or Sunday Or Holiday
        ''' <summary>土日祝＋12/29〜1/3</summary>
        Government = Standard Or YearEnd
        ''' <summary>土日祝＋12/31〜1/3</summary>
        Bank = Standard Or BankYearEnd
    End Enum

    ''' <summary>休みの日を営業日に寄せる方法。数値は C 版と同じ。</summary>
    Public Enum Adjust
        ''' <summary>寄せない</summary>
        None = 0
        ''' <summary>翌営業日</summary>
        Following = 1
        ''' <summary>前営業日</summary>
        Preceding = 2
        ''' <summary>翌営業日。ただし月をまたぐなら前営業日</summary>
        ModifiedFollowing = 3
        ''' <summary>前営業日。ただし月をまたぐなら翌営業日</summary>
        ModifiedPreceding = 4
    End Enum

    ''' <summary>
    ''' 営業日のカレンダー。変更できない（スレッド安全）。時刻は無視する。
    ''' VB では Of が予約語なので、作成は <c>BusinessCalendar.[Of](OffDays.Standard)</c> と書く。
    ''' </summary>
    Public NotInheritable Class BusinessCalendar

        ''' <summary>休みが続きすぎる設定で止まらないための上限</summary>
        Private Const MaxConsecutiveOff As Integer = 366

        ''' <summary>土日祝休み</summary>
        Public Shared ReadOnly Standard As BusinessCalendar = [Of](OffDays.Standard)
        ''' <summary>土日祝と 12/29〜1/3 が休み</summary>
        Public Shared ReadOnly Government As BusinessCalendar = [Of](OffDays.Government)
        ''' <summary>土日祝と 12/31〜1/3 が休み（銀行）</summary>
        Public Shared ReadOnly Bank As BusinessCalendar = [Of](OffDays.Bank)

        Private ReadOnly _offDays As OffDays
        Private ReadOnly _closedDays As HashSet(Of DateTime)

        Private Sub New(offDays As OffDays, closedDays As HashSet(Of DateTime))
            _offDays = offDays
            _closedDays = closedDays
        End Sub

        ''' <summary>休みにする日</summary>
        Public ReadOnly Property OffDays As OffDays
            Get
                Return _offDays
            End Get
        End Property

        ''' <summary>休みの組み合わせから作る</summary>
        Public Shared Function [Of](offDays As OffDays) As BusinessCalendar
            Return New BusinessCalendar(offDays, New HashSet(Of DateTime)())
        End Function

        ''' <summary>会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す</summary>
        Public Function WithClosedDays(days As IEnumerable(Of DateTime)) As BusinessCalendar
            If days Is Nothing Then Throw New ArgumentNullException(NameOf(days))
            Dim s As New HashSet(Of DateTime)(_closedDays)
            For Each d As DateTime In days
                s.Add(d.Date)
            Next
            Return New BusinessCalendar(_offDays, s)
        End Function

        ''' <summary>営業日なら true。祝日を見る設定で範囲外の年は <see cref="HikariKitDateException"/>（Range）</summary>
        Public Function IsBusinessDay([date] As DateTime) As Boolean
            Dim lookDate = [date]
            Try
                [date] = [date].Date
                Dim w As DayOfWeek = [date].DayOfWeek
                Dim m As Integer = [date].Month
                Dim d As Integer = [date].Day
                If (_offDays And OffDays.Saturday) <> OffDays.None AndAlso w = DayOfWeek.Saturday Then Return False
                If (_offDays And OffDays.Sunday) <> OffDays.None AndAlso w = DayOfWeek.Sunday Then Return False
                If (_offDays And OffDays.YearEnd) <> OffDays.None AndAlso ((m = 12 AndAlso d >= 29) OrElse (m = 1 AndAlso d <= 3)) Then Return False
                If (_offDays And OffDays.BankYearEnd) <> OffDays.None AndAlso ((m = 12 AndAlso d = 31) OrElse (m = 1 AndAlso d <= 3)) Then Return False
                If (_offDays And OffDays.Holiday) <> OffDays.None AndAlso Holidays.IsHoliday([date]) Then Return False
                Return Not _closedDays.Contains([date])
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarIsBusinessDay, New Object() {lookDate})
                Throw
            End Try
        End Function

        Private Function StepDay(d As DateTime, stepSize As Integer) As DateTime
            For i As Integer = 0 To MaxConsecutiveOff - 1
                If (stepSize > 0 AndAlso d.Date = DateTime.MaxValue.Date) OrElse (stepSize < 0 AndAlso d.Date = DateTime.MinValue.Date) Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Range, "日付が範囲外になりました", DatesErrorCodes.DateOutOfRange)
                End If
                d = d.AddDays(stepSize)
                If IsBusinessDay(d) Then
                    Return d
                End If
            Next
            Throw New HikariKitDateException(HikariKitDateErrorKind.Invalid, "営業日が見つかりません（休みが続きすぎます）", DatesErrorCodes.NoBusinessDay)
        End Function

        ''' <summary>n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）</summary>
        Public Function AddBusinessDays([date] As DateTime, n As Integer) As DateTime
            Try
                Dim d As DateTime = [date].Date
                Dim stepSize As Integer = If(n >= 0, 1, -1)
                Dim count As Long = Math.Abs(CLng(n))
                For i As Long = 0 To count - 1
                    d = StepDay(d, stepSize)
                Next
                Return d
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarAddBusinessDays, New Object() {[date], n})
                Throw
            End Try
        End Function

        ''' <summary>休みの日を営業日に寄せる。営業日ならそのまま</summary>
        Public Function AdjustDate([date] As DateTime, mode As Adjust) As DateTime
            Dim lookDate = [date]
            Try
                [date] = [date].Date
                If mode < Adjust.None OrElse mode > Adjust.ModifiedPreceding Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Invalid, "寄せ方が不正です: " & CInt(mode), ComErrorCodes.BadEnum)
                End If
                If mode = Adjust.None OrElse IsBusinessDay([date]) Then
                    Return [date]
                End If
                Select Case mode
                    Case Adjust.Following
                        Return StepDay([date], 1)
                    Case Adjust.Preceding
                        Return StepDay([date], -1)
                    Case Adjust.ModifiedFollowing
                        Dim f As DateTime = StepDay([date], 1)
                        Return If(f.Month = [date].Month, f, StepDay([date], -1))
                    Case Else ' ModifiedPreceding
                        Dim p As DateTime = StepDay([date], -1)
                        Return If(p.Month = [date].Month, p, StepDay([date], 1))
                End Select
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarAdjust, New Object() {lookDate, mode})
                Throw
            End Try
        End Function

        ''' <summary>from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）</summary>
        Public Function CountBusinessDays([from] As DateTime, [to] As DateTime) As Long
            Try
                Dim a As DateTime = [from].Date
                Dim b As DateTime = [to].Date
                Dim sign As Long = 1
                If a > b Then
                    Dim t As DateTime = a
                    a = b
                    b = t
                    sign = -1
                End If
                Dim c As Long = 0
                Dim d As DateTime = a
                Do
                    If IsBusinessDay(d) Then c += 1
                    If d = b Then Exit Do
                    d = d.AddDays(1)
                Loop
                Return c * sign
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarCountBusinessDays, New Object() {[from], [to]})
                Throw
            End Try
        End Function

        ''' <summary>締め日・支払日の計算（例: 20日締め翌月10日払い）</summary>
        ''' <param name="date">取引日（納品日・請求日など）</param>
        ''' <param name="closingDay">締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）</param>
        ''' <param name="monthsAfter">締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）</param>
        ''' <param name="payDay">支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）</param>
        ''' <param name="mode">支払日が休みのときの寄せ方</param>
        Public Function PaymentDate([date] As DateTime, closingDay As Integer, monthsAfter As Integer, payDay As Integer, mode As Adjust) As DateTime
            Dim lookDate = [date]
            Try
                [date] = [date].Date
                If closingDay < 0 OrElse (closingDay > 31 AndAlso closingDay <> 99) OrElse payDay < 0 OrElse (payDay > 31 AndAlso payDay <> 99) OrElse monthsAfter < 0 OrElse monthsAfter > 120 Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Invalid, "締め日・支払日の指定が不正です", DatesErrorCodes.BadPaymentTerms)
                End If
                Dim dim1 As Integer = DateTime.DaysInMonth([date].Year, [date].Month)
                Dim close As Integer = If(closingDay = 0 OrElse closingDay > dim1, dim1, closingDay)
                Dim idx As Integer = [date].Year * 12 + ([date].Month - 1) + monthsAfter + If([date].Day > close, 1, 0)
                Dim y As Integer = idx \ 12
                Dim m As Integer = (idx Mod 12) + 1
                If y > 9999 Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Range, "日付が範囲外になりました", DatesErrorCodes.DateOutOfRange)
                End If
                dim1 = DateTime.DaysInMonth(y, m)
                Dim pd As Integer = If(payDay = 0 OrElse payDay > dim1, dim1, payDay)
                Return AdjustDate(New DateTime(y, m, pd), mode)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarPaymentDate, New Object() {lookDate, closingDay, monthsAfter, payDay, mode})
                Throw
            End Try
        End Function

        ''' <summary>
        ''' その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
        ''' n=0 や、その月の営業日の数を超える n は <see cref="HikariKitDateException"/>（Invalid）。
        ''' </summary>
        Public Function NthBusinessDayOfMonth(year As Integer, month As Integer, n As Integer) As DateTime
            Try
                If n = 0 OrElse month < 1 OrElse month > 12 Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Invalid, "n または月が不正です", DatesErrorCodes.BadNthOrMonth)
                End If
                If year < 1 OrElse year > 9999 Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Range, "年は 1〜9999 だけ扱えます", DatesErrorCodes.YearOutOfRange)
                End If
                Dim dim1 As Integer = DateTime.DaysInMonth(year, month)
                Dim count As Integer = 0
                Dim target As Long = Math.Abs(CLng(n))
                For i As Integer = 1 To dim1
                    Dim d As New DateTime(year, month, If(n > 0, i, dim1 + 1 - i))
                    If IsBusinessDay(d) Then
                        count += 1
                        If count = target Then
                            Return d
                        End If
                    End If
                Next
                Throw New HikariKitDateException(HikariKitDateErrorKind.Invalid,
                    year & "年" & month & "月の営業日は " & count & " 日しかありません", DatesErrorCodes.NotEnoughBusinessDays)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarNthBusinessDayOfMonth, New Object() {year, month, n})
                Throw
            End Try
        End Function

        ''' <summary>その月の最初の営業日</summary>
        Public Function FirstBusinessDayOfMonth(year As Integer, month As Integer) As DateTime
            Return NthBusinessDayOfMonth(year, month, 1)
        End Function

        ''' <summary>その月の最後の営業日（月末の営業日）</summary>
        Public Function LastBusinessDayOfMonth(year As Integer, month As Integer) As DateTime
            Return NthBusinessDayOfMonth(year, month, -1)
        End Function

    End Class

End Namespace
