Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesCalendar

Namespace MileageTechno.HikariKit.DatesTerms

    ''' <summary>
    ''' 契約の期間・保証・更新・通知の期限。期間 term は <c>1年</c>・<c>6か月</c>・<c>90日</c>・<c>2週間</c>・<c>1年6か月</c> など。
    ''' first_day（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
    ''' </summary>
    Public NotInheritable Class Contract

        Private Sub New()
        End Sub

        Private Const Ka As String = "かヶケカヵ箇"

        ''' <summary>期間の読み取りの結果（kind は 'm' か 'd'）</summary>
        Friend NotInheritable Class Period
            Public Kind As Char
            Public N As Long
        End Class

        Friend Shared Function ParsePeriod(text As String) As Period
            Dim s As String = TermsUtil.Squash(text)
            If s.Length = 0 Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
            Dim i As Integer = 0
            Dim hasM As Boolean = False
            Dim hasD As Boolean = False
            Dim months As Long = 0
            Dim days As Long = 0
            Dim lastM As Integer = -1
            Dim lastD As Integer = -1
            While i < s.Length
                If Not (s(i) >= "0"c AndAlso s(i) <= "9"c) Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
                Dim j As Integer
                Dim v As Long = TermsUtil.DigitsAt(s, i, 7, j)
                If j >= s.Length Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
                Dim grpM As Boolean
                Dim rank As Integer
                Dim mult As Long
                Dim c As Char = s(j)
                If c = "年"c OrElse c = "y"c Then
                    grpM = True : rank = 0 : mult = 12 : j += 1
                ElseIf Ka.IndexOf(c) >= 0 AndAlso TermsUtil.StartsAt(s, j + 1, "月") Then
                    grpM = True : rank = 1 : mult = 1 : j += 2
                ElseIf c = "月"c OrElse c = "m"c Then
                    grpM = True : rank = 1 : mult = 1 : j += 1
                ElseIf TermsUtil.StartsAt(s, j, "週間") Then
                    grpM = False : rank = 0 : mult = 7 : j += 2
                ElseIf c = "週"c OrElse c = "w"c Then
                    grpM = False : rank = 0 : mult = 7 : j += 1
                ElseIf c = "日"c OrElse c = "d"c Then
                    grpM = False : rank = 1 : mult = 1 : j += 1
                Else
                    Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
                End If
                If rank <= (If(grpM, lastM, lastD)) Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
                If grpM Then
                    lastM = rank
                Else
                    lastD = rank
                End If
                If j < s.Length AndAlso s(j) = "間"c AndAlso Not (rank = 0 AndAlso Not grpM) Then j += 1
                If grpM Then
                    hasM = True
                    months += v * mult
                Else
                    hasD = True
                    days += v * mult
                End If
                i = j
            End While
            If hasM AndAlso hasD Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
            Dim p As New Period()
            If hasM Then
                If months = 0 Then Throw Fail.Invalid(Nothing, "期間が 0 です", DatesTermsErrorCodes.BadTermLength)
                If months > TermsUtil.TermMonthsMax Then Throw Fail.Range("期間が長すぎます", DatesTermsErrorCodes.TermTooLong)
                p.Kind = "m"c
                p.N = months
                Return p
            End If
            If days = 0 Then Throw Fail.Invalid(Nothing, "期間が 0 です", DatesTermsErrorCodes.BadTermLength)
            If days > TermsUtil.TermDaysMax Then Throw Fail.Range("期間が長すぎます", DatesTermsErrorCodes.TermTooLong)
            p.Kind = "d"c
            p.N = days
            Return p
        End Function

        ''' <summary>base 日（通日）を起算日として n か月・n 日の期間が満了する日（通日）。月は応当日の前日、応当日がなければその月の末日（民法 143 条）</summary>
        Public Shared Function PeriodEnd(b As Long, kind As Char, n As Long) As Long
            If kind = "d"c Then Return DateCore.Chk(b + n - 1)
            Dim p As Ymd = DateCore.FromOrd(b)
            Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, n)
            If p.Day <= DateCore.[Dim](q.Year, q.Month) Then Return DateCore.ToOrd(q.Year, q.Month, p.Day) - 1
            Return DateCore.ToOrd(q.Year, q.Month, DateCore.[Dim](q.Year, q.Month))
        End Function

        Private Shared Sub NeedFirstDay(firstDay As Long)
            TermsUtil.NeedEnum(firstDay, 0, 1)
        End Sub

        Private Shared Function FirstBase(start As Long, firstDay As Long) As Long
            Return If(firstDay = 0, start, CLng(DateCore.Chk(start + 1)))
        End Function

        ''' <summary>開始日 start から期間 term の契約が満了する日</summary>
        Public Shared Function ContractEnd(start As DateTime, term As String, firstDay As Integer) As DateTime
            Try
                NeedFirstDay(firstDay)
                Dim p As Period = ParsePeriod(term)
                Return DateCore.DateOf(PeriodEnd(FirstBase(DateCore.OrdOf(start), firstDay), p.Kind, p.N))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsContractEnd, New Object() {start, term, firstDay})
                Throw
            End Try
        End Function

        ''' <summary>引渡日 delivery の翌日から数えた保証期間の満了日</summary>
        Public Shared Function WarrantyEnd(delivery As DateTime, term As String) As DateTime
            Try
                Dim p As Period = ParsePeriod(term)
                Return DateCore.DateOf(PeriodEnd(DateCore.Chk(DateCore.OrdOf(delivery) + 1), p.Kind, p.N))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsWarrantyEnd, New Object() {delivery, term})
                Throw
            End Try
        End Function

        ''' <summary>更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）</summary>
        Public Shared Function RenewalEnd(start As DateTime, term As String, n As Integer, firstDay As Integer) As DateTime
            Try
                NeedFirstDay(firstDay)
                Dim p As Period = ParsePeriod(term)
                If n < 0 Then Throw Fail.Invalid(Nothing, "更新の回数が負です", DatesTermsErrorCodes.BadCount)
                If n > TermsUtil.RenewLimit Then Throw Fail.Range("更新の回数は 10000 までです", DatesTermsErrorCodes.TooManyRenewals)
                Dim e As Long = PeriodEnd(FirstBase(DateCore.OrdOf(start), firstDay), p.Kind, p.N)
                For k As Integer = 0 To n - 1
                    e = PeriodEnd(DateCore.Chk(e + 1), p.Kind, p.N)
                Next
                Return DateCore.DateOf(e)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsRenewalEnd, New Object() {start, term, n, firstDay})
                Throw
            End Try
        End Function

        ''' <summary>日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら !INVALID</summary>
        Public Shared Function CurrentTerm(start As DateTime, term As String, [on] As DateTime, firstDay As Integer) As List(Of DateTime)
            Try
                NeedFirstDay(firstDay)
                Dim p As Period = ParsePeriod(term)
                Dim s As Long = DateCore.OrdOf(start)
                Dim o As Long = DateCore.OrdOf([on])
                Dim b As Long = FirstBase(s, firstDay)
                If o < s Then Throw Fail.Invalid(Nothing, "調べる日が開始日より前です", DatesTermsErrorCodes.OnBeforeStart)
                Dim frm As Long = s
                Dim e As Long = PeriodEnd(b, p.Kind, p.N)
                Dim cnt As Integer = 0
                While e < o
                    frm = DateCore.Chk(e + 1)
                    e = PeriodEnd(frm, p.Kind, p.N)
                    cnt += 1
                    If cnt > TermsUtil.RenewLimit Then Throw Fail.Range("更新の回数が 10000 を超えます", DatesTermsErrorCodes.TooManyRenewals)
                End While
                Return New List(Of DateTime) From {DateCore.DateOf(frm), DateCore.DateOf(e)}
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsCurrentTerm, New Object() {start, term, [on], firstDay})
                Throw
            End Try
        End Function

        ''' <summary>
        ''' 基準の日 baseDate（満了日など）から notice（<c>60日</c>・<c>3か月</c>）さかのぼった通知の期限。
        ''' endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
        ''' </summary>
        Public Shared Function NoticeDeadline(baseDate As DateTime, notice As String, endMode As Integer, calendar As String, adjust As Integer) As DateTime
            Try
                TermsUtil.NeedEnum(endMode, 0, 1, 2)
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4)
                Dim p As Period = ParsePeriod(notice)
                Dim cal As CompanyCalendar.Cal = CompanyCalendar.ParseCalendar(calendar)
                Dim b As Long = DateCore.OrdOf(baseDate)
                Dim d As Long = If(p.Kind = "d"c, CLng(DateCore.Chk(b - p.N)), DateCalc.AddMonthsOrd(b, -p.N, endMode))
                Return DateCore.DateOf(TermsUtil.AdjustDay(cal, d, adjust))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsNoticeDeadline, New Object() {baseDate, notice, endMode, calendar, adjust})
                Throw
            End Try
        End Function
    End Class

End Namespace
