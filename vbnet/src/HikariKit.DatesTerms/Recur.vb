Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesCalendar

Namespace MileageTechno.HikariKit.DatesTerms

    ''' <summary>繰り返しの予定（関数 id dates.terms.recur_next）</summary>
    Public NotInheritable Class Recur

        Private Sub New()
        End Sub

        Private Shared ReadOnly RecCommon As String() = New String() {"type", "include", "adjust"}
        Private Shared ReadOnly Wd As String() = New String() {"mon", "tue", "wed", "thu", "fri", "sat", "sun"}
        Private Const RecScanLimit As Integer = 200000
        Private Const RecBack As Integer = 62                 ' 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか

        ''' <summary>カレンダーを引く回数の上限（1 回の呼び出しで。超えたら !RANGE）</summary>
        Private Const RecBdBudget As Integer = 300000

        Private NotInheritable Class Rule
            Public Type As String
            Public Interval As Long
            Public Include As Long
            Public Adjust As Long
            Public [Short] As String
            Public Weekdays As List(Of Integer)
            Public Weekday As Integer
            Public Day As Long
            Public Month As Long
            Public Nth As Long
        End Class

        Private Shared Function KeysOf(typ As String) As String()
            Select Case typ
                Case "daily" : Return New String() {"interval"}
                Case "weekly" : Return New String() {"interval", "weekday"}
                Case "monthly_day" : Return New String() {"interval", "day", "short"}
                Case "monthly_end" : Return New String() {"interval"}
                Case "monthly_nth" : Return New String() {"interval", "nth", "weekday"}
                Case "monthly_bd" : Return New String() {"interval", "nth"}
                Case "yearly" : Return New String() {"interval", "month", "day", "short"}
            End Select
            Return Nothing
        End Function

        Private Shared Function IntervalMax(typ As String) As Long
            Select Case typ
                Case "daily" : Return 3700
                Case "weekly" : Return 520
                Case "yearly" : Return 100
            End Select
            Return 120
        End Function

        Private Shared Function ParseRule(rule As String) As Recur.Rule
            Dim allowed As New List(Of String)(RecCommon)
            allowed.AddRange(New String() {"interval", "weekday", "day", "short", "nth", "month"})
            Dim sp As MileageTechno.HikariKit.Bizcore.Spec = MileageTechno.HikariKit.Bizcore.Spec.Parse(rule, allowed)
            Dim typ As String = sp.Get("type")
            Dim keys As String() = If(typ Is Nothing, Nothing, KeysOf(typ))
            If keys Is Nothing Then Throw Fail.Invalid("type", "type", DatesTermsErrorCodes.BadRule)
            For Each k As String In sp.Names
                If Array.IndexOf(RecCommon, k) < 0 AndAlso Array.IndexOf(keys, k) < 0 Then Throw Fail.Invalid(k, "不正な値です", DatesTermsErrorCodes.SpecKeyNotAllowed)
            Next
            Dim r As New Recur.Rule()
            r.Type = typ
            r.Interval = sp.IntOr("interval", 1, 1, IntervalMax(typ))
            r.Include = sp.IntOr("include", 0, 0, 1)
            r.Adjust = sp.IntOr("adjust", 0, 0, 4)
            If Array.IndexOf(keys, "short") >= 0 Then
                Dim sh As String = If(sp.Has("short"), sp.Get("short"), "clip")
                If sh <> "clip" AndAlso sh <> "skip" Then Throw Fail.Invalid("short", "short", DatesTermsErrorCodes.BadRule)
                r.Short = sh
            End If
            If typ = "weekly" Then
                If Not sp.Has("weekday") Then Throw Fail.Invalid("weekday", "weekday", DatesTermsErrorCodes.BadRule)
                Dim items As String() = sp.Get("weekday").Split(","c)
                Dim wset As New SortedSet(Of Integer)()
                For Each t As String In items
                    Dim ix As Integer = Array.IndexOf(Wd, t)
                    If ix < 0 Then Throw Fail.Invalid("weekday", "weekday", DatesTermsErrorCodes.BadRule)
                    wset.Add(ix + 1)
                Next
                r.Weekdays = New List(Of Integer)(wset)
            End If
            If typ = "monthly_day" Then r.Day = sp.Int("day", 1, 31)
            If typ = "monthly_nth" Then
                Dim nth As Long = sp.Int("nth", -5, 5)
                If nth = 0 Then Throw Fail.Invalid("nth", "nth", DatesTermsErrorCodes.BadRule)
                r.Nth = nth
                Dim wdText As String = sp.Get("weekday")
                Dim ix As Integer = If(wdText Is Nothing, -1, Array.IndexOf(Wd, wdText))
                If ix < 0 Then Throw Fail.Invalid("weekday", "weekday", DatesTermsErrorCodes.BadRule)
                r.Weekday = ix + 1
            End If
            If typ = "monthly_bd" Then
                Dim nth As Long = sp.Int("nth", -23, 23)
                If nth = 0 Then Throw Fail.Invalid("nth", "nth", DatesTermsErrorCodes.BadRule)
                r.Nth = nth
            End If
            If typ = "yearly" Then
                r.Month = sp.Int("month", 1, 12)
                r.Day = sp.Int("day", 1, 31)
                If r.Day > DateCore.[Dim](2000, CInt(r.Month)) Then Throw Fail.Invalid("day", "day", DatesTermsErrorCodes.BadRule)
            End If
            Return r
        End Function

        ''' <summary>anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す。9999-12-31 を超えたら終わり（遅延評価。カレンダーを引く回数の数え方が Python と同じ順になる）</summary>
        Private Shared Iterator Function Candidates(r As Recur.Rule, anchor As Long, lo As Long, cal As Budget) As IEnumerable(Of Long)
            Dim typ As String = r.Type
            Dim itv As Long = r.Interval
            Dim scans As Long = 0
            If typ = "daily" Then
                Dim k As Long = Math.Max(0L, -DateCore.FloorDiv(anchor - lo, itv))
                While True
                    Dim c As Long = anchor + k * itv
                    If c > DateCore.MaxOrd Then Exit Function
                    Yield c
                    k += 1
                End While
            End If
            If typ = "weekly" Then
                Dim w0 As Long = anchor - (DateCore.IsoWd(anchor) - 1)
                Dim stp As Long = 7 * itv
                Dim k As Long = Math.Max(0L, DateCore.FloorDiv(lo - w0, stp))
                While True
                    Dim bs As Long = w0 + k * stp
                    If bs > DateCore.MaxOrd Then Exit Function
                    For Each wdv As Integer In r.Weekdays
                        Dim c As Long = bs + wdv - 1
                        If c >= anchor AndAlso c >= lo Then
                            If c > DateCore.MaxOrd Then Exit Function
                            Yield c
                        End If
                    Next
                    k += 1
                End While
            End If
            Dim ap As Ymd = DateCore.FromOrd(anchor)
            Dim ay As Integer = ap.Year
            Dim am As Integer = ap.Month
            If typ = "yearly" Then
                Dim k As Long = Math.Max(0L, DateCore.FloorDiv(DateCore.FromOrd(lo).Year - ay, itv))
                While True
                    Dim y As Long = ay + k * itv
                    If y > 9999 Then Exit Function
                    scans += 1
                    If scans > RecScanLimit Then Throw Fail.Range("探す範囲が広すぎます", DatesTermsErrorCodes.SearchTooWide)
                    Dim mo As Integer = CInt(r.Month)
                    Dim d As Long = r.Day
                    Dim c As Long = -1
                    If d <= DateCore.[Dim](y, mo) Then
                        c = DateCore.ToOrd(y, mo, CInt(d))
                    ElseIf r.Short = "clip" Then
                        c = DateCore.ToOrd(y, mo, DateCore.[Dim](y, mo))
                    End If
                    If c >= 0 AndAlso c >= anchor AndAlso c >= lo Then Yield c
                    k += 1
                End While
            End If
            Dim idx0 As Long = CLng(ay) * 12 + am - 1
            Dim lp As Ymd = DateCore.FromOrd(lo)
            Dim kk As Long = Math.Max(0L, DateCore.FloorDiv(CLng(lp.Year) * 12 + lp.Month - 1 - idx0, itv))
            While True
                Dim t As Long = idx0 + kk * itv
                Dim y As Long = DateCore.FloorDiv(t, 12)
                Dim m As Integer = CInt(DateCore.FloorMod(t, 12)) + 1
                If y > 9999 Then Exit Function
                scans += 1
                If scans > RecScanLimit Then Throw Fail.Range("探す範囲が広すぎます", DatesTermsErrorCodes.SearchTooWide)
                Dim dm As Integer = DateCore.[Dim](y, m)
                Dim c As Long = -1
                If typ = "monthly_day" Then
                    If r.Day <= dm Then
                        c = DateCore.ToOrd(y, m, CInt(r.Day))
                    ElseIf r.Short = "clip" Then
                        c = DateCore.ToOrd(y, m, dm)
                    End If
                ElseIf typ = "monthly_end" Then
                    c = DateCore.ToOrd(y, m, dm)
                ElseIf typ = "monthly_nth" Then
                    Dim nth As Long = r.Nth
                    Dim wd As Long = r.Weekday
                    Dim day As Long
                    If nth > 0 Then
                        Dim first As Long = DateCore.ToOrd(y, m, 1)
                        day = 1 + DateCore.FloorMod(wd - DateCore.IsoWd(first), 7) + (nth - 1) * 7
                    Else
                        Dim last As Long = DateCore.ToOrd(y, m, dm)
                        day = dm - DateCore.FloorMod(DateCore.IsoWd(last) - wd, 7) - (-nth - 1) * 7
                    End If
                    If day >= 1 AndAlso day <= dm Then c = DateCore.ToOrd(y, m, CInt(day))
                Else
                    Dim got As Long = -1
                    Dim ok As Boolean = True
                    Try
                        got = cal.NthBd(CInt(y), m, CInt(r.Nth))
                    Catch e As HikariKitDateException
                        If e.Kind <> HikariKitDateErrorKind.Invalid Then Throw
                        ok = False
                    End Try
                    If ok Then c = got
                End If
                If c >= 0 AndAlso c >= anchor AndAlso c >= lo Then Yield c
                kk += 1
            End While
        End Function

        ''' <summary>カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本の _Budget と同じ順で数える）</summary>
        Private NotInheritable Class Budget
            Private ReadOnly _cal As CompanyCalendar.Cal
            Private _n As Long

            Public Sub New(cal As CompanyCalendar.Cal)
                _cal = cal
            End Sub

            Private Function Bd(d As Long) As Boolean
                _n += 1
                If _n > RecBdBudget Then Throw Fail.Range("カレンダーを調べる回数が多すぎます", DatesTermsErrorCodes.SearchTooWide)
                Return CompanyCalendar.IsBd(_cal, d)
            End Function

            Private Function [Step](d As Long, direction As Integer) As Long
                Dim c As Long = d
                For i As Integer = 0 To DateCore.ListLimit - 1
                    c += direction
                    If c < DateCore.MinOrd OrElse c > DateCore.MaxOrd Then Throw Fail.Range("日付が範囲外です", DatesErrorCodes.DateOutOfRange)
                    If Bd(c) Then Return c
                Next
                Throw Fail.Range("3,700 日探しても営業日がありません", DatesCalendarErrorCodes.NoBusinessDayInLimit)
            End Function

            Private Shared Function SameMonth(a As Long, b As Long) As Boolean
                Dim p As Ymd = DateCore.FromOrd(a)
                Dim q As Ymd = DateCore.FromOrd(b)
                Return p.Year = q.Year AndAlso p.Month = q.Month
            End Function

            Public Function Adjust(d As Long, mode As Long) As Long
                If mode = 0 OrElse Bd(d) Then Return d
                If mode = 1 Then Return [Step](d, 1)
                If mode = 2 Then Return [Step](d, -1)
                If mode = 3 Then
                    Dim f As Long = [Step](d, 1)
                    Return If(SameMonth(f, d), f, [Step](d, -1))
                End If
                Dim p As Long = [Step](d, -1)
                Return If(SameMonth(p, d), p, [Step](d, 1))
            End Function

            Public Function NthBd(y As Integer, m As Integer, k As Integer) As Long
                If k = 0 Then Throw DateCore.InvalidError("n が 0 です", DatesErrorCodes.NotEnoughBusinessDays)
                Dim days As List(Of Long) = CompanyCalendar.MonthDays(y, m)
                If k < 0 Then days.Reverse()
                Dim target As Long = Math.Abs(CLng(k))
                Dim c As Long = 0
                For Each d As Long In days
                    If Bd(d) Then
                        c += 1
                        If c = target Then Return d
                    End If
                Next
                Throw DateCore.InvalidError("その月に無い営業日です", DatesErrorCodes.NotEnoughBusinessDays)
            End Function
        End Class

        ''' <summary>
        ''' 規則 rule（<c>type=monthly_nth;nth=2;weekday=tue</c> など）の予定を、起点 anchor から数えて fromDate より後（<c>include=1</c> ならその日も）の
        ''' n 件（1〜3700）返す。休みの日の寄せ方は規則の <c>adjust</c>。9999-12-31 までに n 件なければ !RANGE
        ''' </summary>
        Public Shared Function RecurNext(rule As String, anchor As DateTime, fromDate As DateTime, n As Integer, calendar As String) As List(Of DateTime)
            Try
                Dim r As Recur.Rule = ParseRule(rule)
                If n < 1 Then Throw Fail.Invalid(Nothing, "個数は 1 以上です", DatesTermsErrorCodes.BadCount)
                If n > TermsUtil.ListLimit Then Throw Fail.Range("個数は 3700 までです", BizcoreErrorCodes.TooManyItems)
                Dim cal As New Budget(CompanyCalendar.ParseCalendar(calendar))
                Dim a As Long = DateCore.OrdOf(anchor)
                Dim f As Long = DateCore.OrdOf(fromDate)
                Dim lo As Long = Math.Max(a, f + If(r.Include <> 0, 0L, 1L))
                Dim rawLo As Long = Math.Max(a, lo - RecBack)
                Dim outl As New List(Of DateTime)()
                Dim last As Long = 0
                For Each c As Long In Candidates(r, a, rawLo, cal)
                    Dim adj As Long = cal.Adjust(c, r.Adjust)
                    If adj <= last Then Continue For
                    last = adj
                    If adj >= lo Then
                        outl.Add(DateCore.DateOf(adj))
                        If outl.Count = n Then Return outl
                    End If
                Next
                Throw Fail.Range("予定が 9999-12-31 までに足りません", DatesErrorCodes.DateOutOfRange)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsRecurNext, New Object() {rule, anchor, fromDate, n, calendar})
                Throw
            End Try
        End Function
    End Class

End Namespace
