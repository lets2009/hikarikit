Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Runtime.InteropServices
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesCalendar
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.DatesTerms

    ''' <summary>
    ''' 締めと支払い（締めの期間と月度・支払日・手形のサイト）。締め日 closingDay は 0〜31（0 と 31 は月末）。
    ''' カレンダー calendar は dates_calendar の定義の文字列。休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・
    ''' 3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）。月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）。
    ''' </summary>
    Public NotInheritable Class Terms

        Private Sub New()
        End Sub

        ''' <summary>締めと支払いの読み取り結果。Close は締め日（0 は月末）。After と Pay は締めの月から何か月後の何日（0 は月末）か。Days は締め日から何日後か（どちらか一方）</summary>
        Friend NotInheritable Class TermRule
            Public Close As Long
            Public After As Long
            Public Pay As Long
            Public Days As Long
            Public HasDays As Boolean

            Public Function Spec() As String
                If HasDays Then Return "close=" & Num.Str(Close) & ";days=" & Num.Str(Days)
                Return "close=" & Num.Str(Close) & ";after=" & Num.Str(After) & ";pay=" & Num.Str(Pay)
            End Function

            Public Function Japanese() As String
                Dim c As String = If(Close = 0, "月末", Num.Str(Close) & "日")
                If HasDays Then Return c & "締め" & Num.Str(Days) & "日後払い"
                Dim p As String = If(Pay = 0, "末", Num.Str(Pay) & "日")
                Dim a As String
                If After = 0 Then
                    a = "当月"
                ElseIf After = 1 Then
                    a = "翌月"
                ElseIf After = 2 Then
                    a = "翌々月"
                Else
                    a = Num.Str(After) & "か月後の"
                End If
                Return c & "締め" & a & p & "払い"
            End Function
        End Class

        Private Const Ka As String = "かヶケカヵ箇"
        Private Shared ReadOnly PaySuffix As String() = New String() {"", "お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込"}

        Private Shared Function Day31(v As Long) As Long
            Return If(v = 31, 0L, v)
        End Function

        Private Shared Function SpecTerms(text As String) As TermRule
            Dim sp As MileageTechno.HikariKit.Bizcore.Spec = MileageTechno.HikariKit.Bizcore.Spec.Parse(text, New String() {"close", "after", "pay", "days"})
            Dim close As Long = sp.Int("close", 0, 31)
            Dim t As New TermRule()
            If sp.Has("days") Then
                For Each k As String In New String() {"after", "pay"}
                    If sp.Has(k) Then Throw Fail.Invalid(k, "不正な値です", DatesTermsErrorCodes.SpecKeyNotAllowed)
                Next
                t.Close = Day31(close)
                t.Days = sp.Int("days", 1, TermsUtil.SiteDaysMax)
                t.HasDays = True
                Return t
            End If
            Dim after As Long = sp.Int("after", 0, 120)
            Dim pay As Long = sp.Int("pay", 0, 31)
            t.Close = Day31(close)
            t.After = after
            t.Pay = Day31(pay)
            Return t
        End Function

        Private Shared Function InSuffix(rest As String) As Boolean
            For Each w As String In PaySuffix
                If rest = w Then Return True
            Next
            Return False
        End Function

        ''' <summary><c>月末日</c> <c>月末</c> <c>末日</c> <c>末</c> <c>N日</c> を読む。読めなければ false</summary>
        Private Shared Function DayAt(s As String, i As Integer, <Out> ByRef day As Long, <Out> ByRef [next] As Integer) As Boolean
            day = 0
            [next] = i
            For Each w As String In New String() {"月末日", "月末", "末日", "末"}
                If TermsUtil.StartsAt(s, i, w) Then
                    day = 0
                    [next] = i + w.Length
                    Return True
                End If
            Next
            If i < s.Length AndAlso s(i) >= "0"c AndAlso s(i) <= "9"c Then
                Dim j As Integer
                Dim n As Long = TermsUtil.DigitsAt(s, i, 3, j)
                If j < s.Length AndAlso s(j) = "日"c Then
                    If n < 1 OrElse n > 31 Then Throw Fail.Invalid(Nothing, "日は 1〜31 です", DatesTermsErrorCodes.BadClosingDay)
                    day = Day31(n)
                    [next] = j + 1
                    Return True
                End If
            End If
            Return False
        End Function

        Private Shared Function PhrasePay(s As String, i As Integer, close As Long, after As Long) As TermRule
            Dim pay As Long
            Dim j As Integer
            If Not DayAt(s, i, pay, j) Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
            If Not InSuffix(s.Substring(j)) Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
            Dim t As New TermRule()
            t.Close = close
            t.After = after
            t.Pay = pay
            Return t
        End Function

        Private Shared Function PhraseTerms(text As String) As TermRule
            Dim s As String = TermsUtil.Squash(text).Replace("〆", "締め")
            If s.StartsWith("毎月", StringComparison.Ordinal) Then s = s.Substring(2)
            Dim close As Long
            Dim i As Integer
            If Not DayAt(s, 0, close, i) Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
            If TermsUtil.StartsAt(s, i, "締め") Then
                i += 2
            ElseIf TermsUtil.StartsAt(s, i, "締") Then
                i += 1
            Else
                Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
            End If
            If i < s.Length AndAlso s(i) >= "0"c AndAlso s(i) <= "9"c Then
                Dim j As Integer
                Dim n As Long = TermsUtil.DigitsAt(s, i, 4, j)
                If j < s.Length AndAlso s(j) = "日"c AndAlso (TermsUtil.StartsAt(s, j + 1, "後") OrElse TermsUtil.StartsAt(s, j + 1, "サイト")) Then
                    If n < 1 OrElse n > TermsUtil.SiteDaysMax Then Throw Fail.Invalid(Nothing, "日数は 1〜3650 です", DatesTermsErrorCodes.BadTermLength)
                    j = If(TermsUtil.StartsAt(s, j + 1, "後"), j + 2, j + 4)
                    If Not InSuffix(s.Substring(j)) Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
                    Dim t As New TermRule()
                    t.Close = close
                    t.Days = n
                    t.HasDays = True
                    Return t
                End If
                If j < s.Length AndAlso Ka.IndexOf(s(j)) >= 0 AndAlso TermsUtil.StartsAt(s, j + 1, "月後") Then
                    If n < 1 OrElse n > 120 Then Throw Fail.Invalid(Nothing, "月数は 1〜120 です", DatesTermsErrorCodes.BadTermLength)
                    Dim after As Long = n
                    i = j + 3
                    If TermsUtil.StartsAt(s, i, "の") Then i += 1
                    Return PhrasePay(s, i, close, after)
                End If
            End If
            Dim words As String() = New String() {"翌々月", "翌翌月", "翌月", "当月"}
            Dim afters As Long() = New Long() {2, 2, 1, 0}
            For k As Integer = 0 To words.Length - 1
                If TermsUtil.StartsAt(s, i, words(k)) Then Return PhrasePay(s, i + words(k).Length, close, afters(k))
            Next
            Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
        End Function

        ''' <summary>締めと支払いの書き方（日本語か <c>close=…;after=…;pay=…</c> の spec）を読む</summary>
        Friend Shared Function ReadTerms(text As String) As TermRule
            Return If(text.IndexOf("="c) >= 0, SpecTerms(text), PhraseTerms(text))
        End Function

        Private Shared Sub NeedClose(c As Long)
            If c < 0 OrElse c > 31 Then Throw Fail.Invalid(Nothing, "締め日は 0〜31 です（0 と 31 は月末）", DatesTermsErrorCodes.BadClosingDay)
        End Sub

        ''' <summary>y 年 m 月の締めの期間の初日（前の月の締め日の翌日）</summary>
        Private Shared Function PrevCloseNextDay(y As Long, m As Integer, c As Long) As Long
            If y = 1 AndAlso m = 1 Then
                If c = 0 OrElse c >= 31 Then Return 1
                Throw Fail.Range("0001-01 より前の締め日は扱えません", DatesErrorCodes.DateOutOfRange)
            End If
            Dim p As Ymd = DateCore.YmAdd(CInt(y), m, -1)
            Return TermsUtil.CloseOf(p.Year, p.Month, c) + 1
        End Function

        Private Shared Function PayOrd(n As Long, t As TermRule) As Long
            Dim e As Long = TermsUtil.ClosingOrd(n, t.Close)
            If t.HasDays Then Return DateCore.Chk(e + t.Days)
            Dim p As Ymd = DateCore.FromOrd(e)
            Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, t.After)
            Return TermsUtil.CloseOf(q.Year, q.Month, t.Pay)
        End Function

        Private Shared Sub NeedNaming(c As Long, naming As Long)
            If naming = 1 AndAlso c > 28 Then Throw Fail.Invalid(Nothing, "期間の始まりの月で名づけるのは締め日 0〜28 だけです", DatesTermsErrorCodes.NamingClosingDay)
        End Sub

        ''' <summary>締めと支払いの書き方を spec（<c>close=20;after=1;pay=10</c>）にする</summary>
        Public Shared Function Parse(text As String) As String
            Try
                Return ReadTerms(text).Spec()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsParse, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>書き方か spec を日本語の書き方（<c>20日締め翌月10日払い</c>）にする</summary>
        Public Shared Function Format(text As String) As String
            Try
                Return ReadTerms(text).Japanese()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsFormat, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>date を含む締めの期間の締め日</summary>
        Public Shared Function ClosingDate([date] As DateTime, closingDay As Long) As DateTime
            Try
                NeedClose(closingDay)
                Return DateCore.DateOf(TermsUtil.ClosingOrd(DateCore.OrdOf([date]), closingDay))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsClosingDate, New Object() {[date], closingDay})
                Throw
            End Try
        End Function

        ''' <summary>date を含む締めの期間 [初日, 締め日]</summary>
        Public Shared Function ClosingPeriod([date] As DateTime, closingDay As Long) As List(Of DateTime)
            Try
                NeedClose(closingDay)
                Dim e As Long = TermsUtil.ClosingOrd(DateCore.OrdOf([date]), closingDay)
                Dim p As Ymd = DateCore.FromOrd(e)
                Return New List(Of DateTime) From {DateCore.DateOf(PrevCloseNextDay(p.Year, p.Month, closingDay)), DateCore.DateOf(e)}
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsClosingPeriod, New Object() {[date], closingDay})
                Throw
            End Try
        End Function

        ''' <summary>年月 fromYm〜toYm（<c>YYYY-MM</c>）の月ごとの締め日の一覧。1,200 か月まで</summary>
        Public Shared Function ClosingDates(fromYm As String, toYm As String, closingDay As Integer) As List(Of DateTime)
            Try
                Dim a As Ymd = DateCore.ParseYm(fromYm)
                Dim b As Ymd = DateCore.ParseYm(toYm)
                NeedClose(closingDay)
                Dim cnt As Long = (CLng(b.Year) * 12 + b.Month) - (CLng(a.Year) * 12 + a.Month) + 1
                If cnt > TermsUtil.MonthLimit Then Throw Fail.Range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TooManyMonths)
                Dim outl As New List(Of DateTime)()
                For k As Long = 0 To cnt - 1
                    Dim p As Ymd = DateCore.YmAdd(a.Year, a.Month, k)
                    outl.Add(DateCore.DateOf(TermsUtil.CloseOf(p.Year, p.Month, closingDay)))
                Next
                Return outl
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsClosingDates, New Object() {fromYm, toYm, closingDay})
                Throw
            End Try
        End Function

        ''' <summary>date の月度（<c>YYYY-MM</c>）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）</summary>
        Public Shared Function FiscalMonth([date] As DateTime, closingDay As Integer, naming As Integer) As String
            Try
                TermsUtil.NeedEnum(naming, 0, 1)
                NeedClose(closingDay)
                NeedNaming(closingDay, naming)
                Dim p As Ymd = DateCore.FromOrd(TermsUtil.ClosingOrd(DateCore.OrdOf([date]), closingDay))
                If naming = 1 AndAlso closingDay <> 0 Then p = DateCore.YmAdd(p.Year, p.Month, -1)
                Return DateCore.FmtYm(p.Year, p.Month)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsFiscalMonth, New Object() {[date], closingDay, naming})
                Throw
            End Try
        End Function

        ''' <summary>月度 ym（<c>YYYY-MM</c>）の期間 [初日, 末日]</summary>
        Public Shared Function FiscalMonthRange(ym As String, closingDay As Integer, naming As Integer) As List(Of DateTime)
            Try
                TermsUtil.NeedEnum(naming, 0, 1)
                Dim p As Ymd = DateCore.ParseYm(ym)
                NeedClose(closingDay)
                NeedNaming(closingDay, naming)
                If naming = 1 AndAlso closingDay <> 0 Then
                    Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, 1)
                    Return New List(Of DateTime) From {
                        DateCore.DateOf(TermsUtil.CloseOf(p.Year, p.Month, closingDay) + 1),
                        DateCore.DateOf(TermsUtil.CloseOf(q.Year, q.Month, closingDay))
                    }
                End If
                Return New List(Of DateTime) From {
                    DateCore.DateOf(PrevCloseNextDay(p.Year, p.Month, closingDay)),
                    DateCore.DateOf(TermsUtil.CloseOf(p.Year, p.Month, closingDay))
                }
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsFiscalMonthRange, New Object() {ym, closingDay, naming})
                Throw
            End Try
        End Function

        ''' <summary>取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）</summary>
        Public Shared Function PaymentDate([date] As DateTime, terms As String, calendar As String, adjust As Integer) As DateTime
            Try
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4)
                Dim t As TermRule = ReadTerms(terms)
                Dim cal As CompanyCalendar.Cal = CompanyCalendar.ParseCalendar(calendar)
                Return DateCore.DateOf(TermsUtil.AdjustDay(cal, PayOrd(DateCore.OrdOf([date]), t), adjust))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsPaymentDate, New Object() {[date], terms, calendar, adjust})
                Throw
            End Try
        End Function

        ''' <summary>年月 fromYm〜toYm の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで</summary>
        Public Shared Function PaymentDates(fromYm As String, toYm As String, terms As String, calendar As String, adjust As Integer) As List(Of DateTime)
            Try
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4)
                Dim a As Ymd = DateCore.ParseYm(fromYm)
                Dim b As Ymd = DateCore.ParseYm(toYm)
                Dim t As TermRule = ReadTerms(terms)
                Dim cal As CompanyCalendar.Cal = CompanyCalendar.ParseCalendar(calendar)
                Dim cnt As Long = (CLng(b.Year) * 12 + b.Month) - (CLng(a.Year) * 12 + a.Month) + 1
                If cnt > TermsUtil.MonthLimit Then Throw Fail.Range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TooManyMonths)
                Dim outl As New List(Of DateTime)()
                For k As Long = 0 To cnt - 1
                    Dim p As Ymd = DateCore.YmAdd(a.Year, a.Month, k)
                    outl.Add(DateCore.DateOf(TermsUtil.AdjustDay(cal, PayOrd(TermsUtil.CloseOf(p.Year, p.Month, t.Close), t), adjust)))
                Next
                Return outl
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsPaymentDates, New Object() {fromYm, toYm, terms, calendar, adjust})
                Throw
            End Try
        End Function

        ''' <summary>手形のサイト（<c>90日</c>・<c>3か月</c>・<c>90d</c>・<c>3m</c>）の満期日。休みの日は adjust で寄せる</summary>
        Public Shared Function BillDueDate([date] As DateTime, site As String, calendar As String, adjust As Integer) As DateTime
            Try
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4)
                Dim s As String = TermsUtil.Squash(site)
                If s.Length = 0 Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
                Dim j As Integer
                Dim v As Long = TermsUtil.DigitsAt(s, 0, 6, j)
                Dim rest As String = s.Substring(j)
                Dim kind As Char
                If rest = "日" OrElse rest = "d" OrElse rest = "日間" Then
                    kind = "d"c
                ElseIf Array.IndexOf(New String() {"m", "か月", "ヶ月", "ケ月", "カ月", "ヵ月", "箇月", "月"}, rest) >= 0 Then
                    kind = "m"c
                Else
                    Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
                End If
                If v < 1 Then Throw Fail.Invalid(Nothing, "サイトは 1 以上です", DatesTermsErrorCodes.BadTermLength)
                Dim cal As CompanyCalendar.Cal = CompanyCalendar.ParseCalendar(calendar)
                Dim b As Long = DateCore.OrdOf([date])
                Dim d As Long
                If kind = "d"c Then
                    If v > TermsUtil.SiteDaysMax Then Throw Fail.Range("日数は 3650 までです", DatesTermsErrorCodes.TermTooLong)
                    d = DateCore.Chk(b + v)
                Else
                    If v > TermsUtil.SiteMonthsMax Then Throw Fail.Range("月数は 120 までです", DatesTermsErrorCodes.TermTooLong)
                    d = DateCalc.AddMonthsOrd(b, v, 0)
                End If
                Return DateCore.DateOf(TermsUtil.AdjustDay(cal, d, adjust))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsBillDueDate, New Object() {[date], site, calendar, adjust})
                Throw
            End Try
        End Function
    End Class

End Namespace
