Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.DatesCalc

    ''' <summary>
    ''' 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
    ''' 日付は <see cref="DateTime"/> で受け渡す（時刻は無視）。範囲は 0001-01-01〜9999-12-31（外は Range）。
    ''' 列挙の番号（曜日の番号・月末の扱いなど）の誤りは Invalid。エラーは <c>HikariKitDateException</c>。
    ''' 関数 id は <c>dates.calc.*</c>・<c>dates.wareki.era_*</c>・<c>dates.ages.school_grade</c>。
    ''' </summary>
    Public NotInheritable Class DateCalc

        Private Sub New()
        End Sub

        ''' <summary>曜日の番号: 1=月 … 7=日</summary>
        Public Const WeekdayIso As Integer = 0
        ''' <summary>曜日の番号: 0=日 … 6=土</summary>
        Public Const WeekdaySun0 As Integer = 1
        ''' <summary>曜日の名前: 月</summary>
        Public Const NameShort As Integer = 0
        ''' <summary>曜日の名前: 月曜日</summary>
        Public Const NameLong As Integer = 1
        ''' <summary>曜日の名前: Mon</summary>
        Public Const NameEn3 As Integer = 2
        ''' <summary>曜日の名前: Monday</summary>
        Public Const NameEn As Integer = 3
        ''' <summary>月末の扱い: 丸める（1/31 + 1 か月 → 2/28）</summary>
        Public Const EndClamp As Integer = 0
        ''' <summary>月末の扱い: あふれる（1/31 + 1 か月 → 3/3）</summary>
        Public Const EndOverflow As Integer = 1
        ''' <summary>月末の扱い: 月末を保つ（2/28 + 1 か月 → 3/31）</summary>
        Public Const EndKeep As Integer = 2
        ''' <summary>2/29 の扱い: 2/28</summary>
        Public Const LeapFeb28 As Integer = 0
        ''' <summary>2/29 の扱い: 3/1</summary>
        Public Const LeapMar1 As Integer = 1
        ''' <summary>週の始まり: 月曜</summary>
        Public Const WeekMon As Integer = 0
        ''' <summary>週の始まり: 日曜</summary>
        Public Const WeekSun As Integer = 1

        Private Const Stems As String = "甲乙丙丁戊己庚辛壬癸"
        Private Const Branches As String = "子丑寅卯辰巳午未申酉戌亥"

        ' ---------------------------------------------------------------- 内部の計算

        ''' <summary>通日に k か月を足す（mode 0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）</summary>
        Public Shared Function AddMonthsOrd(n As Long, k As Long, mode As Integer) As Long
            If mode < 0 OrElse mode > 2 Then Throw DateCore.InvalidError("月末の扱いは 0・1・2 です", ComErrorCodes.BadEnum)
            Dim p As Ymd = DateCore.FromOrd(n)
            Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, k)
            Dim dm As Integer = DateCore.[Dim](q.Year, q.Month)
            If mode = 1 AndAlso p.Day > dm Then
                Return DateCore.ToOrd(q.Year, q.Month, dm) + (p.Day - dm)   ' あふれた日数を翌月へ（9999-12 では起きない）
            End If
            If mode = 2 AndAlso p.Day = DateCore.[Dim](p.Year, p.Month) Then
                Return DateCore.ToOrd(q.Year, q.Month, dm)
            End If
            Return DateCore.ToOrd(q.Year, q.Month, Math.Min(p.Day, dm))
        End Function

        Private Shared Function DiffMonthsOrd(a As Long, b As Long) As Long
            If b < a Then Return -DiffMonthsOrd(b, a)
            Dim f As Ymd = DateCore.FromOrd(a)
            Dim t As Ymd = DateCore.FromOrd(b)
            Dim m0 As Long = (CLng(t.Year) * 12 + t.Month) - (CLng(f.Year) * 12 + f.Month)
            Return If(AddMonthsOrd(a, m0, 0) <= b, m0, m0 - 1)
        End Function

        ''' <summary>週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）</summary>
        Private Shared Function WeekOffset(n As Long, start As Integer) As Integer
            If start = 0 Then Return DateCore.IsoWd(n) - 1
            If start = 1 Then Return DateCore.IsoWd(n) Mod 7
            Throw DateCore.InvalidError("週の始まりは 0（月曜）か 1（日曜）です", ComErrorCodes.BadEnum)
        End Function

        Private Shared Sub NeedStart(sm As Integer)
            If sm < 1 OrElse sm > 12 Then Throw DateCore.InvalidError("年度の始まりの月は 1〜12 です", DatesCalcErrorCodes.BadFiscalStartMonth)
        End Sub

        ''' <summary>年度の最初の月から何か月目か（0〜11）</summary>
        Private Shared Function FiscalK(month As Integer, sm As Integer) As Integer
            Return CInt(DateCore.FloorMod(month - sm, 12))
        End Function

        Private Shared Function EraByName(tok As String) As EraRow
            For Each e As EraRow In DateCore.EraTable
                If tok = e.Name OrElse tok = e.Kanji1 Then Return e
                If tok.Length = 1 AndAlso AscW(tok(0)) < 128 Then
                    Dim u As Char = tok(0)
                    If u >= "a"c AndAlso u <= "z"c Then u = ChrW(AscW(u) - 32)
                    If u >= "A"c AndAlso u <= "Z"c AndAlso u.ToString() = e.Letter Then Return e
                End If
            Next
            Return Nothing
        End Function

        ' 元号の番号（1 明治〜5 令和）は EraTable の並び順 + 1。

        ''' <summary>半角数字 width けたを確かめ、元号の番号と年を返す</summary>
        Private Shared Sub SplitCode(text As String, width As Integer, ByRef g As Integer, ByRef yy As Integer)
            If text Is Nothing OrElse text.Length <> width OrElse Not DateCore.IsDig(text) Then
                Throw DateCore.ParseError("半角数字 " & width.ToString() & " けたで書いてください", DatesCalcErrorCodes.CodeDigits)
            End If
            g = AscW(text(0)) - AscW("0"c)
            yy = (AscW(text(1)) - AscW("0"c)) * 10 + (AscW(text(2)) - AscW("0"c))
            If g < 1 OrElse g > 5 OrElse yy < 1 Then Throw DateCore.InvalidError("元号の番号（1〜5）か年が不正です", DatesCalcErrorCodes.BadEraNumberOrYear)
        End Sub

        Private Shared Function NeedRule(rule As Integer) As Integer
            If rule <> 0 AndAlso rule <> 1 Then Throw DateCore.InvalidError("rule は 0（法律どおり）か 1（年度で切り替え）です", ComErrorCodes.BadEnum)
            Return rule
        End Function

        ''' <summary>改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）</summary>
        Private Shared Function FiscalFirstYear(start As Integer) As Integer
            Dim p As Ymd = DateCore.FromOrd(start)
            Return If(p.Month * 100 + p.Day <= 401, p.Year, p.Year + 1)
        End Function

        ''' <summary>元号 g の、ルールでの最初の年と最後の年（最後が無ければ Integer.MaxValue）</summary>
        Private Shared Sub EraYears(g As Integer, rule As Integer, ByRef first As Integer, ByRef last As Integer)
            Dim e As EraRow = DateCore.EraTable(g - 1)
            If rule = 0 Then
                first = DateCore.FromOrd(e.Start).Year
                last = If(e.End = EraRow.NoEnd, Integer.MaxValue, DateCore.FromOrd(e.End).Year)
                Return
            End If
            first = FiscalFirstYear(e.Start)
            last = If(g = DateCore.EraTable.Length, Integer.MaxValue, FiscalFirstYear(DateCore.EraTable(g).Start))
        End Sub

        Private Shared Function CodeYear(g As Integer, yy As Integer, rule As Integer) As Integer
            Dim first, last As Integer
            EraYears(g, rule, first, last)
            Dim gy As Integer = DateCore.FromOrd(DateCore.EraTable(g - 1).Start).Year + yy - 1
            If gy < first OrElse gy > last Then Throw DateCore.InvalidError("その元号にない年です", DatesCalcErrorCodes.NoSuchEraYear)
            If gy < DateCore.WarekiMinYear OrElse gy > DateCore.WarekiMaxYear Then Throw DateCore.RangeError("和暦は 1873〜2099 年だけです", DatesErrorCodes.WarekiOutOfRange)
            Return gy
        End Function

        ''' <summary>通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は Range</summary>
        Private Shared Function EraIndex(n As Integer, rule As Integer) As Integer
            DateCore.EraOfOrd(n)                                  ' 範囲の確かめ
            If rule = 1 Then
                Dim p As Ymd = DateCore.FromOrd(n)
                n = CInt(DateCore.ToOrd(If(p.Month >= 4, p.Year, p.Year - 1), 4, 1))   ' 年度の初日
            End If
            Dim g As Integer = 1
            For k As Integer = 0 To DateCore.EraTable.Length - 1
                If n >= DateCore.EraTable(k).Start Then g = k + 1
            Next
            Return g
        End Function

        Private Shared Sub EraIndexYear(n As Integer, rule As Integer, ByRef g As Integer, ByRef ey As Integer)
            g = EraIndex(n, rule)
            ey = DateCore.FromOrd(n).Year - DateCore.FromOrd(DateCore.EraTable(g - 1).Start).Year + 1
        End Sub

        ' ---------------------------------------------------------------- 曜日

        ''' <summary>曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土</summary>
        Public Shared Function Weekday([date] As DateTime, Optional style As Integer = 0) As Integer
            Try
                Dim w As Integer = DateCore.IsoWd(DateCore.OrdOf([date]))
                If style = 0 Then Return w
                If style = 1 Then Return w Mod 7
                Throw DateCore.InvalidError("style は 0 か 1 です", ComErrorCodes.BadEnum)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekday, New Object() {[date], style})
                Throw
            End Try
        End Function

        ''' <summary>曜日の名前。style 0 「月」・1 「月曜日」・2 「Mon」・3 「Monday」</summary>
        Public Shared Function WeekdayName([date] As DateTime, Optional style As Integer = 0) As String
            Try
                Dim w As Integer = DateCore.IsoWd(DateCore.OrdOf([date])) - 1
                If style = 0 Then Return DateCore.WdKanji.Substring(w, 1)
                If style = 1 Then Return DateCore.WdKanji.Substring(w, 1) & "曜日"
                If style = 2 Then Return DateCore.WdEn3(w)
                If style = 3 Then Return DateCore.WdEn(w)
                Throw DateCore.InvalidError("style は 0〜3 です", ComErrorCodes.BadEnum)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekdayName, New Object() {[date], style})
                Throw
            End Try
        End Function

        ''' <summary>土曜か日曜か</summary>
        Public Shared Function IsWeekend([date] As DateTime) As Boolean
            Try
                Return DateCore.IsoWd(DateCore.OrdOf([date])) >= 6
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsWeekend, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める</summary>
        Public Shared Function NextWeekday([date] As DateTime, weekday As Integer, Optional include As Boolean = False) As DateTime
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                If weekday < 1 OrElse weekday > 7 Then Throw DateCore.InvalidError("曜日は 1〜7 です", ComErrorCodes.BadEnum)
                Dim delta As Long = DateCore.FloorMod(weekday - DateCore.IsoWd(n), 7)
                If delta = 0 AndAlso Not include Then delta = 7
                Return DateCore.DateOf(n + delta)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcNextWeekday, New Object() {[date], weekday, include})
                Throw
            End Try
        End Function

        ''' <summary>その日より前の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める</summary>
        Public Shared Function PrevWeekday([date] As DateTime, weekday As Integer, Optional include As Boolean = False) As DateTime
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                If weekday < 1 OrElse weekday > 7 Then Throw DateCore.InvalidError("曜日は 1〜7 です", ComErrorCodes.BadEnum)
                Dim delta As Long = DateCore.FloorMod(DateCore.IsoWd(n) - weekday, 7)
                If delta = 0 AndAlso Not include Then delta = 7
                Return DateCore.DateOf(n - delta)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcPrevWeekday, New Object() {[date], weekday, include})
                Throw
            End Try
        End Function

        ''' <summary>第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ Invalid</summary>
        Public Shared Function NthWeekday(year As Integer, month As Integer, n As Integer, weekday As Integer) As DateTime
            Try
                DateCore.NeedMonth(month)
                If weekday < 1 OrElse weekday > 7 OrElse n = 0 OrElse n > 5 OrElse n < -5 Then Throw DateCore.InvalidError("n か曜日が範囲外です", DatesCalcErrorCodes.BadNthOrWeekday)
                DateCore.NeedYear(year)
                Dim first As Long = DateCore.ToOrd(year, month, 1)
                Dim dm As Integer = DateCore.[Dim](year, month)
                Dim dayNo As Long
                If n > 0 Then
                    dayNo = 1 + DateCore.FloorMod(weekday - DateCore.IsoWd(first), 7) + 7 * (n - 1)
                Else
                    dayNo = dm - DateCore.FloorMod(DateCore.IsoWd(first + dm - 1) - weekday, 7) - 7 * (-n - 1)
                End If
                If dayNo < 1 OrElse dayNo > dm Then Throw DateCore.InvalidError("その月に該当の日がありません", DatesCalcErrorCodes.NoSuchWeekdayInMonth)
                Return DateCore.DateOf(first + dayNo - 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcNthWeekday, New Object() {year, month, n, weekday})
                Throw
            End Try
        End Function

        ' ---------------------------------------------------------------- 足し引き

        ''' <summary>n 日後（負なら前）</summary>
        Public Shared Function AddDays([date] As DateTime, n As Integer) As DateTime
            Try
                Return DateCore.DateOf(DateCore.OrdOf([date]) + CLng(n))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddDays, New Object() {[date], n})
                Throw
            End Try
        End Function

        ''' <summary>n 週間後（負なら前）</summary>
        Public Shared Function AddWeeks([date] As DateTime, n As Integer) As DateTime
            Try
                Return DateCore.DateOf(DateCore.OrdOf([date]) + 7L * n)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddWeeks, New Object() {[date], n})
                Throw
            End Try
        End Function

        ''' <summary>n か月後（負なら前）。月末の扱いは endMode（0 丸める・1 あふれる・2 月末を保つ）</summary>
        Public Shared Function AddMonths([date] As DateTime, n As Integer, Optional endMode As Integer = 0) As DateTime
            Try
                Return DateCore.DateOf(AddMonthsOrd(DateCore.OrdOf([date]), n, endMode))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddMonths, New Object() {[date], n, endMode})
                Throw
            End Try
        End Function

        ''' <summary>n 年後（負なら前）。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う</summary>
        Public Shared Function AddYears([date] As DateTime, n As Integer, Optional leapMode As Integer = 0) As DateTime
            Try
                If leapMode <> 0 AndAlso leapMode <> 1 Then Throw DateCore.InvalidError("leap_mode は 0 か 1 です", ComErrorCodes.BadEnum)
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Dim y2 As Long = CLng(p.Year) + n
                DateCore.NeedYear(y2)
                If p.Month = 2 AndAlso p.Day = 29 AndAlso Not DateCore.IsLeap(y2) Then
                    Return DateCore.DateOf(If(leapMode = 0, DateCore.ToOrd(y2, 2, 28), DateCore.ToOrd(y2, 3, 1)))
                End If
                Return DateCore.DateOf(DateCore.ToOrd(y2, p.Month, p.Day))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddYears, New Object() {[date], n, leapMode})
                Throw
            End Try
        End Function

        ''' <summary>年・月・日をまとめて足す（年と月を先に足し、最後に日を足す）</summary>
        Public Shared Function AddYmd([date] As DateTime, years As Integer, months As Integer, days As Integer, Optional endMode As Integer = 0) As DateTime
            Try
                Dim r As Long = AddMonthsOrd(DateCore.OrdOf([date]), CLng(years) * 12 + months, endMode)
                Return DateCore.DateOf(r + days)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddYmd, New Object() {[date], years, months, days, endMode})
                Throw
            End Try
        End Function

        ' ---------------------------------------------------------------- 差

        ''' <summary>to − from の日数</summary>
        Public Shared Function DiffDays(fromDate As DateTime, toDate As DateTime) As Integer
            Try
                Return DateCore.OrdOf(toDate) - DateCore.OrdOf(fromDate)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffDays, New Object() {fromDate, toDate})
                Throw
            End Try
        End Function

        ''' <summary>満の週数（0 の方へ切り捨て）</summary>
        Public Shared Function DiffWeeks(fromDate As DateTime, toDate As DateTime) As Integer
            Try
                Return (DateCore.OrdOf(toDate) - DateCore.OrdOf(fromDate)) \ 7
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffWeeks, New Object() {fromDate, toDate})
                Throw
            End Try
        End Function

        ''' <summary>満の月数（AddMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）</summary>
        Public Shared Function DiffMonths(fromDate As DateTime, toDate As DateTime) As Integer
            Try
                Return CInt(DiffMonthsOrd(DateCore.OrdOf(fromDate), DateCore.OrdOf(toDate)))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffMonths, New Object() {fromDate, toDate})
                Throw
            End Try
        End Function

        ''' <summary>満の年数（0 の方へ切り捨て）</summary>
        Public Shared Function DiffYears(fromDate As DateTime, toDate As DateTime) As Integer
            Try
                Return CInt(DiffMonthsOrd(DateCore.OrdOf(fromDate), DateCore.OrdOf(toDate)) \ 12)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffYears, New Object() {fromDate, toDate})
                Throw
            End Try
        End Function

        ''' <summary>[年, 月, 日] の 3 要素。to が from より前なら Invalid</summary>
        Public Shared Function DiffYmd(fromDate As DateTime, toDate As DateTime) As Integer()
            Try
                Dim a As Integer = DateCore.OrdOf(fromDate)
                Dim b As Integer = DateCore.OrdOf(toDate)
                If b < a Then Throw DateCore.InvalidError("終了日が開始日より前です", DatesCalcErrorCodes.EndBeforeStart)
                Dim m As Long = DiffMonthsOrd(a, b)
                Dim baseOrd As Long = AddMonthsOrd(a, m, 0)
                Return New Integer() {CInt(m \ 12), CInt(m Mod 12), CInt(b - baseOrd)}
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffYmd, New Object() {fromDate, toDate})
                Throw
            End Try
        End Function

        ' ---------------------------------------------------------------- 月・年

        ''' <summary>月の初日</summary>
        Public Shared Function FirstOfMonth([date] As DateTime) As DateTime
            Try
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Return DateCore.DateOf(DateCore.ToOrd(p.Year, p.Month, 1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFirstOfMonth, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>月末日</summary>
        Public Shared Function EndOfMonth([date] As DateTime) As DateTime
            Try
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Return DateCore.DateOf(DateCore.ToOrd(p.Year, p.Month, DateCore.[Dim](p.Year, p.Month)))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcEndOfMonth, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>月の日数</summary>
        Public Shared Function DaysInMonth(year As Integer, month As Integer) As Integer
            Try
                DateCore.NeedMonth(month)
                DateCore.NeedYear(year)
                Return DateCore.[Dim](year, month)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDaysInMonth, New Object() {year, month})
                Throw
            End Try
        End Function

        ''' <summary>うるう年か</summary>
        Public Shared Function IsLeapYear(year As Integer) As Boolean
            Try
                DateCore.NeedYear(year)
                Return DateCore.IsLeap(year)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsLeapYear, New Object() {year})
                Throw
            End Try
        End Function

        ''' <summary>年の何日目か（1 月 1 日が 1）</summary>
        Public Shared Function DayOfYear([date] As DateTime) As Integer
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                Dim p As Ymd = DateCore.FromOrd(n)
                Return n - CInt(DateCore.ToOrd(p.Year, 1, 1)) + 1
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDayOfYear, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>年月（YYYY-MM）に n か月を足す</summary>
        Public Shared Function AddYearMonth(ym As String, n As Integer) As String
            Try
                Dim p As Ymd = DateCore.ParseYm(ym)
                Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, n)
                Return DateCore.FmtYm(q.Year, q.Month)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddYearMonth, New Object() {ym, n})
                Throw
            End Try
        End Function

        ''' <summary>2 つの年月（YYYY-MM）の月数の差（to − from）</summary>
        Public Shared Function DiffYearMonth(fromYm As String, toYm As String) As Integer
            Try
                Dim f As Ymd = DateCore.ParseYm(fromYm)
                Dim t As Ymd = DateCore.ParseYm(toYm)
                Return (t.Year * 12 + t.Month) - (f.Year * 12 + f.Month)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffYearMonth, New Object() {fromYm, toYm})
                Throw
            End Try
        End Function

        ''' <summary>両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると Range</summary>
        Public Shared Function ListYearMonths(fromYm As String, toYm As String) As List(Of String)
            Try
                Dim f As Ymd = DateCore.ParseYm(fromYm)
                Dim t As Ymd = DateCore.ParseYm(toYm)
                Dim cnt As Long = (CLng(t.Year) * 12 + t.Month) - (CLng(f.Year) * 12 + f.Month) + 1
                Dim res As New List(Of String)()
                If cnt <= 0 Then Return res
                If cnt > DateCore.ListLimit Then Throw DateCore.RangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.ListTooLong)
                For i As Integer = 0 To CInt(cnt) - 1
                    Dim q As Ymd = DateCore.YmAdd(f.Year, f.Month, i)
                    res.Add(DateCore.FmtYm(q.Year, q.Month))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcListYearMonths, New Object() {fromYm, toYm})
                Throw
            End Try
        End Function

        ' ---------------------------------------------------------------- 週

        ''' <summary>その日を含む週の初日（start 0=月曜始まり、1=日曜始まり）</summary>
        Public Shared Function WeekStart([date] As DateTime, Optional start As Integer = 0) As DateTime
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                Return DateCore.DateOf(n - WeekOffset(n, start))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekStart, New Object() {[date], start})
                Throw
            End Try
        End Function

        ''' <summary>その日を含む週の末日</summary>
        Public Shared Function WeekEnd([date] As DateTime, Optional start As Integer = 0) As DateTime
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                Return DateCore.DateOf(n - WeekOffset(n, start) + 6)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekEnd, New Object() {[date], start})
                Throw
            End Try
        End Function

        ''' <summary>ISO 週番号（1〜53）</summary>
        Public Shared Function IsoWeek([date] As DateTime) As Integer
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                Dim th As Long = n - DateCore.IsoWd(n) + 4          ' その週の木曜日
                Dim p As Ymd = DateCore.FromOrd(th)
                Return CInt((th - DateCore.ToOrd(p.Year, 1, 1)) \ 7) + 1
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsoWeek, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>ISO 週の属する年</summary>
        Public Shared Function IsoWeekYear([date] As DateTime) As Integer
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                Return DateCore.FromOrd(n - DateCore.IsoWd(n) + 4).Year
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsoWeekYear, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>1 日を含む週を第 1 週として、何週目か</summary>
        Public Shared Function WeekOfMonth([date] As DateTime, Optional start As Integer = 0) As Integer
            Try
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Dim off As Integer = WeekOffset(DateCore.ToOrd(p.Year, p.Month, 1), start)
                Return (off + p.Day - 1) \ 7 + 1
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekOfMonth, New Object() {[date], start})
                Throw
            End Try
        End Function

        ' ---------------------------------------------------------------- 年度・期

        ''' <summary>年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）</summary>
        Public Shared Function FiscalYear([date] As DateTime, Optional startMonth As Integer = 4) As Integer
            Try
                NeedStart(startMonth)
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Return If(p.Month >= startMonth, p.Year, p.Year - 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalYear, New Object() {[date], startMonth})
                Throw
            End Try
        End Function

        ''' <summary>年度の初日</summary>
        Public Shared Function FiscalYearStart(fiscalYear As Integer, Optional startMonth As Integer = 4) As DateTime
            Try
                NeedStart(startMonth)
                DateCore.NeedYear(fiscalYear)
                Return DateCore.DateOf(DateCore.ToOrd(fiscalYear, startMonth, 1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalYearStart, New Object() {fiscalYear, startMonth})
                Throw
            End Try
        End Function

        ''' <summary>年度の末日</summary>
        Public Shared Function FiscalYearEnd(fiscalYear As Integer, Optional startMonth As Integer = 4) As DateTime
            Try
                NeedStart(startMonth)
                DateCore.NeedYear(fiscalYear)
                If startMonth = 1 Then Return DateCore.DateOf(DateCore.ToOrd(fiscalYear, 12, 31))
                DateCore.NeedYear(CLng(fiscalYear) + 1)
                Return DateCore.DateOf(DateCore.ToOrd(fiscalYear + 1, startMonth, 1) - 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalYearEnd, New Object() {fiscalYear, startMonth})
                Throw
            End Try
        End Function

        ''' <summary>年度の四半期（1〜4）</summary>
        Public Shared Function FiscalQuarter([date] As DateTime, Optional startMonth As Integer = 4) As Integer
            Try
                NeedStart(startMonth)
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Return FiscalK(p.Month, startMonth) \ 3 + 1
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalQuarter, New Object() {[date], startMonth})
                Throw
            End Try
        End Function

        ''' <summary>四半期の初日</summary>
        Public Shared Function QuarterStart([date] As DateTime, Optional startMonth As Integer = 4) As DateTime
            Try
                NeedStart(startMonth)
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Dim k As Integer = FiscalK(p.Month, startMonth)
                Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, -(k Mod 3))
                Return DateCore.DateOf(DateCore.ToOrd(q.Year, q.Month, 1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcQuarterStart, New Object() {[date], startMonth})
                Throw
            End Try
        End Function

        ''' <summary>四半期の末日</summary>
        Public Shared Function QuarterEnd([date] As DateTime, Optional startMonth As Integer = 4) As DateTime
            Try
                NeedStart(startMonth)
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Dim k As Integer = FiscalK(p.Month, startMonth)
                Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, 3 - (k Mod 3))          ' 次の四半期の最初の月
                Return DateCore.DateOf(DateCore.ToOrd(q.Year, q.Month, 1) - 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcQuarterEnd, New Object() {[date], startMonth})
                Throw
            End Try
        End Function

        ''' <summary>1 上期・2 下期</summary>
        Public Shared Function FiscalHalf([date] As DateTime, Optional startMonth As Integer = 4) As Integer
            Try
                NeedStart(startMonth)
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf([date]))
                Return If(FiscalK(p.Month, startMonth) < 6, 1, 2)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalHalf, New Object() {[date], startMonth})
                Throw
            End Try
        End Function

        ' ---------------------------------------------------------------- 期間

        ''' <summary>2 つの期間（両端を含む）が重なるか。期間の始めが終わりより後なら Invalid</summary>
        Public Shared Function Overlaps(aFrom As DateTime, aTo As DateTime, bFrom As DateTime, bTo As DateTime) As Boolean
            Try
                Dim af As Integer = DateCore.OrdOf(aFrom)
                Dim at As Integer = DateCore.OrdOf(aTo)
                Dim bf As Integer = DateCore.OrdOf(bFrom)
                Dim bt As Integer = DateCore.OrdOf(bTo)
                If af > at OrElse bf > bt Then Throw DateCore.InvalidError("期間の始めが終わりより後です", DatesCalcErrorCodes.PeriodReversed)
                Return Math.Max(af, bf) <= Math.Min(at, bt)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcOverlaps, New Object() {aFrom, aTo, bFrom, bTo})
                Throw
            End Try
        End Function

        ''' <summary>2 つの期間（両端を含む）の重なる日数</summary>
        Public Shared Function OverlapDays(aFrom As DateTime, aTo As DateTime, bFrom As DateTime, bTo As DateTime) As Integer
            Try
                Dim af As Integer = DateCore.OrdOf(aFrom)
                Dim at As Integer = DateCore.OrdOf(aTo)
                Dim bf As Integer = DateCore.OrdOf(bFrom)
                Dim bt As Integer = DateCore.OrdOf(bTo)
                If af > at OrElse bf > bt Then Throw DateCore.InvalidError("期間の始めが終わりより後です", DatesCalcErrorCodes.PeriodReversed)
                Return Math.Max(0, Math.Min(at, bt) - Math.Max(af, bf) + 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcOverlapDays, New Object() {aFrom, aTo, bFrom, bTo})
                Throw
            End Try
        End Function

        ''' <summary>期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると Range</summary>
        Public Shared Function ListDays(fromDate As DateTime, toDate As DateTime, Optional weekdays As Integer = 127) As List(Of DateTime)
            Try
                Dim f As Integer = DateCore.OrdOf(fromDate)
                Dim t As Integer = DateCore.OrdOf(toDate)
                If weekdays < 1 OrElse weekdays > 127 Then Throw DateCore.InvalidError("weekdays は 1〜127 です", DatesCalcErrorCodes.BadWeekdayMask)
                Dim res As New List(Of DateTime)()
                For n As Integer = f To t
                    If (weekdays And (1 << (DateCore.IsoWd(n) - 1))) <> 0 Then
                        res.Add(DateCore.DateOf(n))
                        If res.Count > DateCore.ListLimit Then Throw DateCore.RangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.ListTooLong)
                    End If
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcListDays, New Object() {fromDate, toDate, weekdays})
                Throw
            End Try
        End Function

        ''' <summary><c>YYYY-MM-DD</c>（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら True</summary>
        Public Shared Function IsValidDate(text As String) As Boolean
            If text Is Nothing Then Return False
            Dim ord As Integer
            Return DateCore.TryParseIso(text, ord)
        End Function

        ' ---------------------------------------------------------------- 暦の周辺

        ''' <summary>元号（令和 など）。1873-01-01〜2099-12-31 の外は Range</summary>
        Public Shared Function EraOf([date] As DateTime) As String
            Try
                Return DateCore.EraOfOrd(DateCore.OrdOf([date])).Name
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiEraOf, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>元号の年（元年は 1）</summary>
        Public Shared Function EraYear([date] As DateTime) As Integer
            Try
                Return DateCore.EraYearOf(DateCore.OrdOf([date]))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiEraYear, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>元号の表 [[元号, 略記, 初日, 末日], ...]（末日の無い令和は空文字）</summary>
        Public Shared Function Eras() As List(Of String())
            Dim res As New List(Of String())()
            For Each e As EraRow In DateCore.EraTable
                res.Add(New String() {e.Name, e.Letter, DateCore.FmtDate(e.Start), If(e.End = EraRow.NoEnd, "", DateCore.FmtDate(e.End))})
            Next
            Return res
        End Function

        ''' <summary>元号（令和・R・令）と年から西暦の年。元号の期間に無い年は Invalid、1873〜2099 年の外は Range</summary>
        Public Shared Function ToSeireki(era As String, year As Integer) As Integer
            Try
                Dim e As EraRow = EraByName(era)
                If e Is Nothing OrElse year < 1 Then Throw DateCore.InvalidError("元号か年が不正です", DatesCalcErrorCodes.BadEraNameOrYear)
                Dim gy As Long = CLng(DateCore.FromOrd(e.Start).Year) + year - 1
                If e.End <> EraRow.NoEnd AndAlso gy > DateCore.FromOrd(e.End).Year Then Throw DateCore.InvalidError("その元号にない年です", DatesCalcErrorCodes.NoSuchEraYear)
                If gy < DateCore.WarekiMinYear OrElse gy > DateCore.WarekiMaxYear Then Throw DateCore.RangeError("和暦は 1873〜2099 年だけです", DatesErrorCodes.WarekiOutOfRange)
                Return CInt(gy)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiToSeireki, New Object() {era, year})
                Throw
            End Try
        End Function

        ''' <summary>元号の切り替わりのルール: 法律どおり（改元の日に切り替える）</summary>
        Public Const EraRuleLaw As Integer = 0
        ''' <summary>元号の切り替わりのルール: 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま</summary>
        Public Const EraRuleFiscal As Integer = 1

        ''' <summary>
        ''' 元号の番号つきの年 <c>GYY</c>（例 <c>"504"</c> = 令和 4 年）から西暦の年。元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。
        ''' rule は 0 法律どおり・1 年度で切り替え（1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は Parse、
        ''' 番号が 1〜5 の外・年が 00・その元号に無い年・rule が 0/1 以外は Invalid、1873〜2099 年の外は Range
        ''' </summary>
        Public Shared Function YearFromCode(text As String, Optional rule As Integer = 0) As Integer
            Try
                Dim g, yy As Integer
                SplitCode(text, 3, g, yy)
                Return CodeYear(g, yy, NeedRule(rule))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiYearFromCode, New Object() {text, rule})
                Throw
            End Try
        End Function

        ''' <summary>
        ''' 元号の番号つきの日付 <c>GYYMMDD</c>（例 <c>"5040401"</c> = 令和 4 年 4 月 1 日）を日付にする。年までは <see cref="YearFromCode"/> と同じ決まり。
        ''' 存在しない日や、そのルールでその元号にならない日（rule 0 の <c>"4310501"</c> など）は Invalid
        ''' </summary>
        Public Shared Function FromCode(text As String, Optional rule As Integer = 0) As DateTime
            Try
                Dim g, yy As Integer
                SplitCode(text, 7, g, yy)
                Dim r As Integer = NeedRule(rule)
                Dim gy As Integer = CodeYear(g, yy, r)
                Dim m As Integer = (AscW(text(3)) - AscW("0"c)) * 10 + (AscW(text(4)) - AscW("0"c))
                Dim d As Integer = (AscW(text(5)) - AscW("0"c)) * 10 + (AscW(text(6)) - AscW("0"c))
                If m < 1 OrElse m > 12 OrElse d < 1 OrElse d > DateCore.[Dim](gy, m) Then Throw DateCore.InvalidError("存在しない日です", ComErrorCodes.NoSuchDate)
                Dim n As Integer = CInt(DateCore.ToOrd(gy, m, d))
                If EraIndex(n, r) <> g Then Throw DateCore.InvalidError("その元号の期間にない日です", DatesErrorCodes.OutsideEra)
                Return DateCore.DateOf(n)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiFromCode, New Object() {text, rule})
                Throw
            End Try
        End Function

        ''' <summary>日付を元号の番号つきの 7 けた <c>GYYMMDD</c> にする（例 2022-04-01 → <c>"5040401"</c>）。1873-01-01〜2099-12-31 の外は Range</summary>
        Public Shared Function ToCode([date] As DateTime, Optional rule As Integer = 0) As String
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                DateCore.EraOfOrd(n)                                  ' 1873〜2099 年の外は Range（rule より先）
                Dim r As Integer = NeedRule(rule)
                Dim g, yy As Integer
                EraIndexYear(n, r, g, yy)
                Dim p As Ymd = DateCore.FromOrd(n)
                Return DateCore.Str(g) & DateCore.Pad(yy, 2) & DateCore.Pad(p.Month, 2) & DateCore.Pad(p.Day, 2)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiToCode, New Object() {[date], rule})
                Throw
            End Try
        End Function

        ''' <summary>元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは <see cref="FromCode"/> と同じ</summary>
        Public Shared Function CodeToYmd(text As String, Optional rule As Integer = 0) As String
            Try
                Dim p As Ymd = DateCore.FromOrd(DateCore.OrdOf(FromCode(text, rule)))
                Return DateCore.Pad(p.Year, 4) & DateCore.Pad(p.Month, 2) & DateCore.Pad(p.Day, 2)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiCodeToYmd, New Object() {text, rule})
                Throw
            End Try
        End Function

        ''' <summary>
        ''' 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
        ''' 半角数字 8 けた以外は Parse、存在しない日は Invalid、1873-01-01〜2099-12-31 の外は Range（rule より先）
        ''' </summary>
        Public Shared Function YmdToCode(text As String, Optional rule As Integer = 0) As String
            Try
                If text Is Nothing OrElse text.Length <> 8 OrElse Not DateCore.IsDig(text) Then Throw DateCore.ParseError("半角数字 8 けたで書いてください", DatesCalcErrorCodes.CodeDigits)
                Dim v As Integer = 0
                For Each c As Char In text
                    v = v * 10 + (AscW(c) - AscW("0"c))
                Next
                Dim y As Integer = v \ 10000, m As Integer = (v \ 100) Mod 100, d As Integer = v Mod 100
                If y < 1 OrElse m < 1 OrElse m > 12 OrElse d < 1 OrElse d > DateCore.[Dim](y, m) Then Throw DateCore.InvalidError("存在しない日です", ComErrorCodes.NoSuchDate)
                Return ToCode(DateCore.DateOf(CInt(DateCore.ToOrd(y, m, d))), rule)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiYmdToCode, New Object() {text, rule})
                Throw
            End Try
        End Function

        ''' <summary>
        ''' 元号の切り替わりのルールを選んで和暦の文字列にする。style は <c>Dates.Wareki.Format</c> と同じ
        ''' （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は <c>Wareki.Format</c> と同じ答え。
        ''' 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。1873-01-01〜2099-12-31 の外は Range、style・rule の範囲外は Invalid
        ''' </summary>
        Public Shared Function FormatWithRule([date] As DateTime, style As Integer, rule As Integer) As String
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                DateCore.EraOfOrd(n)                                  ' 1873〜2099 年の外は Range（style・rule より先）
                If style < 0 OrElse style > 3 Then Throw DateCore.InvalidError("style は 0〜3 です", ComErrorCodes.BadEnum)
                Dim r As Integer = NeedRule(rule)
                Dim g, ey As Integer
                EraIndexYear(n, r, g, ey)
                Dim p As Ymd = DateCore.FromOrd(n)
                Dim e As EraRow = DateCore.EraTable(g - 1)
                Dim md As String = DateCore.Str(p.Month) & "月" & DateCore.Str(p.Day) & "日"
                If style = 0 Then Return e.Name & If(ey = 1, "元", DateCore.Str(ey)) & "年" & md
                If style = 1 Then Return e.Name & DateCore.Str(ey) & "年" & md
                If style = 2 Then Return e.Letter & DateCore.Str(ey) & "." & DateCore.Str(p.Month) & "." & DateCore.Str(p.Day)
                Return e.Letter & DateCore.Pad(ey, 2) & "." & DateCore.Pad(p.Month, 2) & "." & DateCore.Pad(p.Day, 2)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiFormatWithRule, New Object() {[date], style, rule})
                Throw
            End Try
        End Function

        ''' <summary>年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）</summary>
        Public Shared Function EtoOfYear(year As Integer) As String
            Try
                DateCore.NeedYear(year)
                Dim i As Integer = CInt(DateCore.FloorMod(year - 4, 60))                      ' 4 年が甲子
                Return Stems.Substring(i Mod 10, 1) & Branches.Substring(i Mod 12, 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcEtoOfYear, New Object() {year})
                Throw
            End Try
        End Function

        ''' <summary>日の干支（60 日の周期。2000-01-01 は戊午）</summary>
        Public Shared Function EtoOfDay([date] As DateTime) As String
            Try
                Dim n As Long = DateCore.OrdOf([date])
                Dim i As Integer = CInt((n + 1721425 + 49) Mod 60)          ' 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
                Return Stems.Substring(i Mod 10, 1) & Branches.Substring(i Mod 12, 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcEtoOfDay, New Object() {[date]})
                Throw
            End Try
        End Function

        ''' <summary>基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）</summary>
        Public Shared Function SchoolGrade(birth As DateTime, [on] As DateTime) As Integer
            Try
                Dim b As Integer = DateCore.OrdOf(birth)
                Dim o As Integer = DateCore.OrdOf([on])
                If o < b Then Throw DateCore.InvalidError("基準日が生年月日より前です", DatesErrorCodes.BaseBeforeBirth)
                Dim bp As Ymd = DateCore.FromOrd(b)
                Dim op As Ymd = DateCore.FromOrd(o)
                Dim schoolYear As Integer = If(op.Month >= 4, op.Year, op.Year - 1)
                Dim entry As Integer = If((bp.Month * 100 + bp.Day) <= 401, bp.Year + 6, bp.Year + 7)
                Dim g As Integer = schoolYear - entry + 1
                If g < 1 Then Return 0
                Return If(g > 12, 13, g)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookAgesSchoolGrade, New Object() {birth, [on]})
                Throw
            End Try
        End Function

    End Class

End Namespace
