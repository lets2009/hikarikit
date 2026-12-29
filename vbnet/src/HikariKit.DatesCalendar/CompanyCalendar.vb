Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.DatesCalendar

    ''' <summary>
    ''' 会社のカレンダー：文字で書いた定義（<c>base=std;weekly=wed;dates=…</c>）から営業日を数える・探す・動かす／営業時間で期限を求める。
    ''' 最後の引数 <c>calendar</c> が定義の文字列。定義の誤りは <see cref="HikariKitCalendarException"/>（Where に場所）。
    ''' 祝日を使う定義（<c>holiday=jp</c>・<c>base</c> が std・bank・gov）は 1955〜2099 年だけ（外は Range）。
    ''' 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ Range。関数 id は <c>dates.calendar.*</c>。
    ''' </summary>
    Public NotInheritable Class CompanyCalendar

        Private Sub New()
        End Sub

        ''' <summary>adjust の寄せ方: そのまま</summary>
        Public Const AdjustNone As Integer = 0
        ''' <summary>adjust の寄せ方: 翌営業日</summary>
        Public Const AdjustNext As Integer = 1
        ''' <summary>adjust の寄せ方: 前営業日</summary>
        Public Const AdjustPrev As Integer = 2
        ''' <summary>adjust の寄せ方: 翌営業日（月をまたぐなら前営業日）</summary>
        Public Const AdjustNextOrPrev As Integer = 3
        ''' <summary>adjust の寄せ方: 前営業日（月をまたぐなら翌営業日）</summary>
        Public Const AdjustPrevOrNext As Integer = 4

        Private Shared ReadOnly Ws As String = " " & vbTab & vbCr & vbLf & ChrW(&H3000)
        Private Shared ReadOnly CalWd As String() = New String() {"mon", "tue", "wed", "thu", "fri", "sat", "sun"}
        Private Shared ReadOnly CalNames As String() = New String() {"base", "weekly", "nth", "yearly", "holiday", "dates", "work"}
        Private Shared ReadOnly CalBases As String() = New String() {"none", "std", "bank", "gov"}
        Private Shared ReadOnly NthHeads As String() = New String() {"1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5"}

        ''' <summary>読み込んだカレンダーの定義</summary>
        Public NotInheritable Class Cal
            ''' <summary>土台の種類（none・std・bank・gov）</summary>
            Public Base As String = "none"
            ''' <summary>毎週の休みの曜日（ISO の曜日 1〜7）</summary>
            Public ReadOnly Weekly As Boolean() = New Boolean(7) {}
            ''' <summary>第 n 曜日の休み</summary>
            Public Nth As New List(Of Integer())()                              ' {n, 曜日}
            ''' <summary>毎年の休み（月日の範囲）</summary>
            Public Yearly As New List(Of Integer())()                           ' {月*100+日 の始め, 終わり}
            ''' <summary>祝日の扱い</summary>
            Public Holiday As String = "none"
            ''' <summary>指定した休みの日（通日の範囲）</summary>
            Public Dates As New List(Of Long())()                               ' {通日の始め, 終わり}
            ''' <summary>指定した出勤の日（通日の範囲）</summary>
            Public Work As New List(Of Long())()
            ''' <summary>元の定義の文字列</summary>
            Public Text As String = ""
            ''' <summary>祝日を使うか</summary>
            Public UsesHoliday As Boolean
        End Class

        Private Shared ReadOnly CalCache As New Dictionary(Of String, Cal)()

        Friend Shared Function InvalidAt(Optional where As String = Nothing, Optional message As String = "カレンダーの定義が不正です", Optional errorCode As String = Nothing) As HikariKitCalendarException
            Return New HikariKitCalendarException(message & If(String.IsNullOrEmpty(where), "", "（" & where & "）"), where, errorCode)
        End Function

        Private Shared Function Items(value As String) As String()
            Return If(value.Length <> 0, value.Split(","c), New String() {})
        End Function

        Private Shared Function ParseMd(t As String, name As String, idx As Integer) As Integer
            Dim where As String = name & ":" & DateCore.Str(idx)
            If t.Length <> 5 OrElse t(2) <> "-"c OrElse Not DateCore.IsDig(t.Substring(0, 2)) OrElse Not DateCore.IsDig(t.Substring(3)) Then
                Throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadYearlyItem)
            End If
            Dim m As Integer = CInt(DateCore.DigVal(t.Substring(0, 2)))
            Dim d As Integer = CInt(DateCore.DigVal(t.Substring(3)))
            If m < 1 OrElse m > 12 OrElse d < 1 OrElse d > DateCore.[Dim](2000, m) Then Throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadYearlyItem)      ' 2/29 は書いてよい（うるう年だけ休み）
            Return m * 100 + d
        End Function

        Private Shared Function ParseDateItem(t As String, name As String, idx As Integer) As Long()
            Dim where As String = name & ":" & DateCore.Str(idx)
            Dim parts As String() = t.Split(New String() {".."}, StringSplitOptions.None)
            If parts.Length > 2 Then Throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem)
            Dim a As Integer
            Dim b As Integer
            If Not DateCore.TryParseIso(parts(0), a) Then Throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem)
            b = a
            If parts.Length = 2 AndAlso Not DateCore.TryParseIso(parts(1), b) Then Throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem)
            If a > b Then Throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem)
            Return New Long() {a, b}
        End Function

        Private Shared Function CompareIntPairs(x As Integer(), y As Integer()) As Integer
            Return If(x(0) <> y(0), x(0).CompareTo(y(0)), x(1).CompareTo(y(1)))
        End Function

        Private Shared Function CompareNth(x As Integer(), y As Integer()) As Integer
            Return If(x(1) <> y(1), x(1).CompareTo(y(1)), x(0).CompareTo(y(0)))
        End Function

        Private Shared Function CompareLongPairs(x As Long(), y As Long()) As Integer
            Return If(x(0) <> y(0), x(0).CompareTo(y(0)), x(1).CompareTo(y(1)))
        End Function

        Private Shared Sub SortDistinct(list As List(Of Integer()), cmp As Comparison(Of Integer()))
            list.Sort(cmp)
            For i As Integer = list.Count - 1 To 1 Step -1
                If cmp(list(i), list(i - 1)) = 0 Then list.RemoveAt(i)
            Next
        End Sub

        Private Shared Sub SortDistinctLong(list As List(Of Long()))
            list.Sort(AddressOf CompareLongPairs)
            For i As Integer = list.Count - 1 To 1 Step -1
                If CompareLongPairs(list(i), list(i - 1)) = 0 Then list.RemoveAt(i)
            Next
        End Sub

        Private Shared Function FmtMd(md As Integer) As String
            Return DateCore.Pad(md \ 100, 2) & "-" & DateCore.Pad(md Mod 100, 2)
        End Function

        Private Shared Function FmtRanges(rs As List(Of Long())) As String
            Dim sb As New StringBuilder()
            For i As Integer = 0 To rs.Count - 1
                If i > 0 Then sb.Append(","c)
                sb.Append(DateCore.FmtDate(rs(i)(0)))
                If rs(i)(0) <> rs(i)(1) Then sb.Append("..").Append(DateCore.FmtDate(rs(i)(1)))
            Next
            Return sb.ToString()
        End Function

        ''' <summary>
        ''' カレンダーの定義を読む。決め: 空の区切り（末尾の <c>;</c> など）は無視。<c>名前</c> だけで <c>=</c> が無いものは Invalid（場所は名前）。
        ''' 値が空の <c>weekly=</c> などの並びは「なし」、<c>base=</c>・<c>holiday=</c> は Invalid（場所は名前）。
        ''' </summary>
        Private Shared Function ParseCalendarUncached(text As String) As Cal
            Dim cal As New Cal()
            Dim clean As New StringBuilder()
            For Each c As Char In text
                If Ws.IndexOf(c) < 0 Then clean.Append(c)
            Next
            Dim seen As New HashSet(Of String)()
            For Each seg As String In clean.ToString().Split(";"c)
                If seg.Length = 0 Then Continue For
                Dim eqi As Integer = seg.IndexOf("="c)
                Dim name As String = If(eqi < 0, seg, seg.Substring(0, eqi))
                Dim value As String = If(eqi < 0, "", seg.Substring(eqi + 1))
                If Array.IndexOf(CalNames, name) < 0 Then Throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.UnknownOrDuplicateName)
                If Not seen.Add(name) Then Throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.UnknownOrDuplicateName)
                If eqi < 0 Then Throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.MissingEquals)
                If name = "base" Then
                    If Array.IndexOf(CalBases, value) < 0 Then Throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadBaseOrHoliday)
                    cal.Base = value
                ElseIf name = "holiday" Then
                    If value <> "jp" AndAlso value <> "none" Then Throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadBaseOrHoliday)
                    cal.Holiday = value
                ElseIf name = "weekly" Then
                    Dim its As String() = Items(value)
                    For i As Integer = 0 To its.Length - 1
                        Dim w As Integer = Array.IndexOf(CalWd, its(i))
                        If w < 0 Then Throw InvalidAt("weekly:" & DateCore.Str(i + 1), "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadWeeklyOrNth)
                        cal.Weekly(w + 1) = True
                    Next
                ElseIf name = "nth" Then
                    Dim its As String() = Items(value)
                    For i As Integer = 0 To its.Length - 1
                        Dim t As String = its(i)
                        Dim wd As String = If(t.Length >= 3, t.Substring(t.Length - 3), t)
                        Dim head As String = If(t.Length > 3, t.Substring(0, t.Length - 3), "")
                        Dim w As Integer = Array.IndexOf(CalWd, wd)
                        If w < 0 OrElse Array.IndexOf(NthHeads, head) < 0 Then Throw InvalidAt("nth:" & DateCore.Str(i + 1), "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadWeeklyOrNth)
                        cal.Nth.Add(New Integer() {Integer.Parse(head, CultureInfo.InvariantCulture), w + 1})
                    Next
                ElseIf name = "yearly" Then
                    Dim its As String() = Items(value)
                    For i As Integer = 0 To its.Length - 1
                        Dim parts As String() = its(i).Split(New String() {".."}, StringSplitOptions.None)
                        If parts.Length > 2 Then Throw InvalidAt("yearly:" & DateCore.Str(i + 1), "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadYearlyItem)
                        Dim a As Integer = ParseMd(parts(0), "yearly", i + 1)
                        Dim b As Integer = If(parts.Length = 1, a, ParseMd(parts(1), "yearly", i + 1))
                        cal.Yearly.Add(New Integer() {a, b})
                    Next
                Else
                    Dim its As String() = Items(value)
                    Dim got As List(Of Long()) = If(name = "dates", cal.Dates, cal.Work)
                    For i As Integer = 0 To its.Length - 1
                        got.Add(ParseDateItem(its(i), name, i + 1))
                    Next
                End If
            Next
            SortDistinct(cal.Nth, AddressOf CompareNth)
            SortDistinct(cal.Yearly, AddressOf CompareIntPairs)
            SortDistinctLong(cal.Dates)
            SortDistinctLong(cal.Work)
            cal.UsesHoliday = cal.Base <> "none" OrElse cal.Holiday = "jp"
            ' 決まった形
            Dim out As New List(Of String)()
            If seen.Contains("base") Then out.Add("base=" & cal.Base)
            Dim wk As New List(Of String)()
            For w As Integer = 1 To 7
                If cal.Weekly(w) Then wk.Add(CalWd(w - 1))
            Next
            If wk.Count > 0 Then out.Add("weekly=" & String.Join(",", wk.ToArray()))
            If cal.Nth.Count > 0 Then
                Dim ns As New List(Of String)()
                For Each x As Integer() In cal.Nth
                    ns.Add(DateCore.Str(x(0)) & CalWd(x(1) - 1))
                Next
                out.Add("nth=" & String.Join(",", ns.ToArray()))
            End If
            If cal.Yearly.Count > 0 Then
                Dim ys As New List(Of String)()
                For Each x As Integer() In cal.Yearly
                    ys.Add(If(x(0) = x(1), FmtMd(x(0)), FmtMd(x(0)) & ".." & FmtMd(x(1))))
                Next
                out.Add("yearly=" & String.Join(",", ys.ToArray()))
            End If
            If seen.Contains("holiday") Then out.Add("holiday=" & cal.Holiday)
            If cal.Dates.Count > 0 Then out.Add("dates=" & FmtRanges(cal.Dates))
            If cal.Work.Count > 0 Then out.Add("work=" & FmtRanges(cal.Work))
            cal.Text = String.Join(";", out.ToArray())
            Return cal
        End Function

        ''' <summary>定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）</summary>
        Public Shared Function ParseCalendar(text As String) As Cal
            SyncLock CalCache
                Dim c As Cal = Nothing
                If CalCache.TryGetValue(text, c) Then Return c
            End SyncLock
            Dim cal As Cal = ParseCalendarUncached(text)
            SyncLock CalCache
                If CalCache.Count >= 256 Then CalCache.Clear()
                CalCache(text) = cal
            End SyncLock
            Return cal
        End Function

        Private Shared Function InRanges(n As Long, rs As List(Of Long())) As Boolean
            For i As Integer = 0 To rs.Count - 1
                If rs(i)(0) <= n AndAlso n <= rs(i)(1) Then Return True
            Next
            Return False
        End Function

        Private Shared Function ClosedReasonOf(cal As Cal, n As Long) As String
            If InRanges(n, cal.Work) Then Return Nothing                     ' 決め: work に当たれば祝日の範囲も見ずに営業日
            Dim p As Ymd = DateCore.FromOrd(n)
            Dim y As Integer = p.Year
            Dim m As Integer = p.Month
            Dim d As Integer = p.Day
            If cal.UsesHoliday AndAlso (y < DateCore.HolMin OrElse y > DateCore.HolMax) Then Throw DateCore.RangeError("祝日は 1955〜2099 年だけです", DatesErrorCodes.HolidayYearOutOfRange)
            Dim w As Integer = DateCore.IsoWd(n)
            If cal.Base <> "none" Then
                If w = 6 Then Return "土曜"
                If w = 7 Then Return "日曜"
            End If
            If cal.UsesHoliday Then
                Dim h As String = DateCore.HolidayName(n)
                If h IsNot Nothing Then Return h
            End If
            If cal.Base = "bank" AndAlso ((m = 12 AndAlso d = 31) OrElse (m = 1 AndAlso d <= 3)) Then Return "年末年始"
            If cal.Base = "gov" AndAlso ((m = 12 AndAlso d >= 29) OrElse (m = 1 AndAlso d <= 3)) Then Return "年末年始"
            If cal.Weekly(w) Then Return "毎週"
            If cal.Nth.Count > 0 Then
                Dim k As Integer = (d - 1) \ 7 + 1
                Dim back As Integer = (DateCore.[Dim](y, m) - d) \ 7 + 1
                Dim wk As String = DateCore.WdKanji.Substring(w - 1, 1)
                For Each x As Integer() In cal.Nth
                    Dim nn As Integer = x(0)
                    Dim ww As Integer = x(1)
                    If ww = w AndAlso (k = nn OrElse back = -nn) Then
                        If nn > 0 Then Return "第" & DateCore.Str(nn) & wk & "曜"
                        If nn = -1 Then Return "最終" & wk & "曜"
                        Return "後ろから第" & DateCore.Str(-nn) & wk & "曜"
                    End If
                Next
            End If
            Dim md As Integer = m * 100 + d
            For Each x As Integer() In cal.Yearly
                Dim a As Integer = x(0)
                Dim b As Integer = x(1)
                If If(a <= b, (a <= md AndAlso md <= b), (md >= a OrElse md <= b)) Then Return "毎年"
            Next
            If InRanges(n, cal.Dates) Then Return "指定日"
            Return Nothing
        End Function

        Public Shared Function IsBd(cal As Cal, n As Long) As Boolean
            Return ClosedReasonOf(cal, n) Is Nothing
        End Function

        ''' <summary>n の次（direction=1）か前（-1）の営業日。上限の日数探して無ければ Range</summary>
        Public Shared Function [Step](cal As Cal, n As Long, direction As Integer) As Long
            Dim c As Long = n
            For i As Integer = 0 To DateCore.ListLimit - 1
                c += direction
                If c < DateCore.MinOrd OrElse c > DateCore.MaxOrd Then Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.DateOutOfRange)
                If IsBd(cal, c) Then Return c
            Next
            Throw DateCore.RangeError("3,700 日探しても営業日がありません", DatesCalendarErrorCodes.NoBusinessDayInLimit)
        End Function

        Private Shared Function AdjustOrd(n As Long, mode As Integer, text As String) As Long
            If mode < 0 OrElse mode > 4 Then Throw InvalidAt(Nothing, "カレンダーの定義が不正です", ComErrorCodes.BadEnum)                   ' 列挙の番号の誤りは、定義の誤りより先
            Dim cal As Cal = ParseCalendar(text)
            If mode = 0 OrElse IsBd(cal, n) Then Return n
            If mode = 1 Then Return [Step](cal, n, 1)
            If mode = 2 Then Return [Step](cal, n, -1)
            Dim p As Ymd = DateCore.FromOrd(n)
            If mode = 3 Then
                Dim f As Long = [Step](cal, n, 1)
                Dim fp As Ymd = DateCore.FromOrd(f)
                Return If(fp.Year = p.Year AndAlso fp.Month = p.Month, f, [Step](cal, n, -1))
            End If
            Dim q As Long = [Step](cal, n, -1)
            Dim qp As Ymd = DateCore.FromOrd(q)
            Return If(qp.Year = p.Year AndAlso qp.Month = p.Month, q, [Step](cal, n, 1))
        End Function

        Public Shared Function MonthDays(y As Integer, m As Integer) As List(Of Long)
            DateCore.NeedMonth(m)
            DateCore.NeedYear(y)
            Dim first As Long = DateCore.ToOrd(y, m, 1)
            Dim days As New List(Of Long)()
            For i As Integer = 0 To DateCore.[Dim](y, m) - 1
                days.Add(first + i)
            Next
            Return days
        End Function

        Public Shared Function NthBd(cal As Cal, y As Integer, m As Integer, k As Integer) As Long
            If k = 0 Then Throw InvalidAt(Nothing, "何番目かに 0 は渡せません", DatesErrorCodes.BadNthOrMonth)
            Dim days As List(Of Long) = MonthDays(y, m)
            If k < 0 Then days.Reverse()
            Dim target As Long = Math.Abs(CLng(k))
            Dim c As Long = 0
            For Each n As Long In days
                If IsBd(cal, n) Then
                    c += 1
                    If c = target Then Return n
                End If
            Next
            Throw InvalidAt(Nothing, "その月に指定した番目の営業日がありません", DatesErrorCodes.NotEnoughBusinessDays)
        End Function

        ' ---- 営業時間

        ''' <summary>
        ''' 営業時間の定義 <c>09:00-12:00,13:00-18:00</c> → {開始の分, 終了の分} の並び。誤りは Invalid。
        ''' 決め: 空白は許さない。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
        ''' </summary>
        Friend Shared Function ParseHours(text As String) As List(Of Integer())
            If text.Length = 0 Then Throw InvalidAt(Nothing, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadHours)
            Dim res As New List(Of Integer())()
            For Each part As String In text.Split(","c)
                If part.Length <> 11 OrElse part(5) <> "-"c Then Throw InvalidAt(Nothing, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadHours)
                Dim a As Integer = Hm(part.Substring(0, 5), False, DatesCalendarErrorCodes.BadHours)
                Dim b As Integer = Hm(part.Substring(6), True, DatesCalendarErrorCodes.BadHours)
                If a >= b OrElse (res.Count > 0 AndAlso a < res(res.Count - 1)(1)) Then Throw InvalidAt(Nothing, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadHours)
                res.Add(New Integer() {a, b})
            Next
            Return res
        End Function

        Friend Shared Function Hm(t As String, allow24 As Boolean, errorCode As String) As Integer
            If t.Length <> 5 OrElse t(2) <> ":"c OrElse Not DateCore.IsDig(t.Substring(0, 2)) OrElse Not DateCore.IsDig(t.Substring(3)) Then
                Throw InvalidAt(Nothing, "HH:MM の形ではありません", errorCode)
            End If
            Dim h As Integer = CInt(DateCore.DigVal(t.Substring(0, 2)))
            Dim mi As Integer = CInt(DateCore.DigVal(t.Substring(3)))
            If mi > 59 OrElse h > 24 OrElse (h = 24 AndAlso (mi <> 0 OrElse Not allow24)) Then Throw InvalidAt(Nothing, "時刻が不正です", errorCode)
            Return h * 60 + mi
        End Function

        ''' <summary><c>YYYY-MM-DD HH:MM</c> → {通日, 0 時からの分}。形の誤りは Invalid</summary>
        Friend Shared Function ParseDt(s As String) As Long()
            s = OneCharPairs(s)
            If s.Length <> 16 OrElse s(10) <> " "c Then Throw InvalidAt(Nothing, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDatetime)
            Dim n As Long = DateCore.ParseIso(s.Substring(0, 10))
            Dim minutes As Long = Hm(s.Substring(11), False, DatesCalendarErrorCodes.BadDatetime)
            Return New Long() {n, minutes}
        End Function

        ''' <summary>サロゲートペア（UTF-16 で 2 つ）を 1 文字に数える（長さと位置を、手本の 1 文字ずつの数え方にそろえる）。日付や時刻としては読めない文字なので、1 文字の別の文字に置く</summary>
        Private Shared Function OneCharPairs(s As String) As String
            Dim any As Boolean = False
            For Each ch As Char In s
                If Char.IsHighSurrogate(ch) Then
                    any = True
                    Exit For
                End If
            Next
            If Not any Then Return s
            Dim sb As New StringBuilder(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                If Char.IsHighSurrogate(s(i)) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then
                    sb.Append(ChrW(&HFFFD))
                    i += 1
                Else
                    sb.Append(s(i))
                End If
                i += 1
            End While
            Return sb.ToString()
        End Function

        Friend Shared Function FmtDt(n As Long, hm As Long) As String
            If hm >= 1440 Then
                n += 1
                hm -= 1440
                DateCore.Chk(n)
            End If
            Return DateCore.FmtDate(n) & " " & DateCore.Pad(hm \ 60, 2) & ":" & DateCore.Pad(hm Mod 60, 2)
        End Function

        ' ---------------------------------------------------------------- 公開

        ''' <summary>定義を検査して決まった形に並べ直す。誤りは <see cref="HikariKitCalendarException"/>（Where に場所）</summary>
        Public Shared Function Normalize(calendar As String) As String
            Try
                Return ParseCalendar(calendar).Text
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarNormalize, New Object() {calendar})
                Throw
            End Try
        End Function

        ''' <summary>営業日か</summary>
        Public Shared Function IsBusinessDay([date] As DateTime, calendar As String) As Boolean
            Try
                Return IsBd(ParseCalendar(calendar), DateCore.OrdOf([date]))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarIsBusinessDay, New Object() {[date], calendar})
                Throw
            End Try
        End Function

        ''' <summary>休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら Nothing</summary>
        Public Shared Function ClosedReason([date] As DateTime, calendar As String) As String
            Try
                Return ClosedReasonOf(ParseCalendar(calendar), DateCore.OrdOf([date]))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarClosedReason, New Object() {[date], calendar})
                Throw
            End Try
        End Function

        ''' <summary>翌営業日（その日は含まない）</summary>
        Public Shared Function NextBusinessDay([date] As DateTime, calendar As String) As DateTime
            Try
                Return DateCore.DateOf([Step](ParseCalendar(calendar), DateCore.OrdOf([date]), 1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarNextBusinessDay, New Object() {[date], calendar})
                Throw
            End Try
        End Function

        ''' <summary>前営業日（その日は含まない）</summary>
        Public Shared Function PrevBusinessDay([date] As DateTime, calendar As String) As DateTime
            Try
                Return DateCore.DateOf([Step](ParseCalendar(calendar), DateCore.OrdOf([date]), -1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarPrevBusinessDay, New Object() {[date], calendar})
                Throw
            End Try
        End Function

        ''' <summary>n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）</summary>
        Public Shared Function AddBusinessDays([date] As DateTime, n As Integer, calendar As String) As DateTime
            Try
                Dim day As Long = DateCore.OrdOf([date])
                Dim cal As Cal = ParseCalendar(calendar)
                Dim s As Integer = If(n >= 0, 1, -1)
                Dim count As Long = Math.Abs(CLng(n))
                For i As Long = 0 To count - 1
                    day = [Step](cal, day, s)
                Next
                Return DateCore.DateOf(day)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarAddBusinessDays, New Object() {[date], n, calendar})
                Throw
            End Try
        End Function

        ''' <summary>休みの日を寄せる（mode: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌））</summary>
        Public Shared Function Adjust([date] As DateTime, mode As Integer, calendar As String) As DateTime
            Try
                Return DateCore.DateOf(AdjustOrd(DateCore.OrdOf([date]), mode, calendar))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarAdjust, New Object() {[date], mode, calendar})
                Throw
            End Try
        End Function

        ''' <summary>両端を含む営業日数。from が後なら負</summary>
        Public Shared Function CountBusinessDays(fromDate As DateTime, toDate As DateTime, calendar As String) As Integer
            Try
                Dim a As Integer = DateCore.OrdOf(fromDate)
                Dim b As Integer = DateCore.OrdOf(toDate)
                Dim cal As Cal = ParseCalendar(calendar)
                Dim sign As Integer = 1
                If a > b Then
                    Dim t As Integer = a
                    a = b
                    b = t
                    sign = -1
                End If
                Dim c As Integer = 0
                For n As Integer = a To b
                    If IsBd(cal, n) Then c += 1
                Next
                Return c * sign
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarCountBusinessDays, New Object() {fromDate, toDate, calendar})
                Throw
            End Try
        End Function

        ''' <summary>両端を含む営業日の一覧。3,700 個を超えると Range</summary>
        Public Shared Function ListBusinessDays(fromDate As DateTime, toDate As DateTime, calendar As String) As List(Of DateTime)
            Try
                Dim a As Integer = DateCore.OrdOf(fromDate)
                Dim b As Integer = DateCore.OrdOf(toDate)
                Dim cal As Cal = ParseCalendar(calendar)
                Dim res As New List(Of DateTime)()
                For n As Integer = a To b
                    If IsBd(cal, n) Then
                        res.Add(DateCore.DateOf(n))
                        If res.Count > DateCore.ListLimit Then Throw DateCore.RangeError("日付が範囲外です", DatesCalcErrorCodes.ListTooLong)
                    End If
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarListBusinessDays, New Object() {fromDate, toDate, calendar})
                Throw
            End Try
        End Function

        ''' <summary>休みの日と理由の表 [[YYYY-MM-DD, 理由], ...]。3,700 行を超えると Range</summary>
        Public Shared Function ListClosedDays(fromDate As DateTime, toDate As DateTime, calendar As String) As List(Of String())
            Try
                Dim a As Integer = DateCore.OrdOf(fromDate)
                Dim b As Integer = DateCore.OrdOf(toDate)
                Dim cal As Cal = ParseCalendar(calendar)
                Dim res As New List(Of String())()
                For n As Integer = a To b
                    Dim r As String = ClosedReasonOf(cal, n)
                    If r IsNot Nothing Then
                        res.Add(New String() {DateCore.FmtDate(n), r})
                        If res.Count > DateCore.ListLimit Then Throw DateCore.RangeError("日付が範囲外です", DatesCalcErrorCodes.ListTooLong)
                    End If
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarListClosedDays, New Object() {fromDate, toDate, calendar})
                Throw
            End Try
        End Function

        ''' <summary>月の営業日数</summary>
        Public Shared Function BusinessDaysInMonth(year As Integer, month As Integer, calendar As String) As Integer
            Try
                Dim cal As Cal = ParseCalendar(calendar)
                Dim c As Integer = 0
                For Each n As Long In MonthDays(year, month)
                    If IsBd(cal, n) Then c += 1
                Next
                Return c
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarBusinessDaysInMonth, New Object() {year, month, calendar})
                Throw
            End Try
        End Function

        ''' <summary>月の n 番目の営業日（1 は月初、-1 は月末）。無ければ Invalid</summary>
        Public Shared Function NthBusinessDay(year As Integer, month As Integer, n As Integer, calendar As String) As DateTime
            Try
                Return DateCore.DateOf(NthBd(ParseCalendar(calendar), year, month, n))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarNthBusinessDay, New Object() {year, month, n, calendar})
                Throw
            End Try
        End Function

        ''' <summary>月の最後の営業日</summary>
        Public Shared Function LastBusinessDay(year As Integer, month As Integer, calendar As String) As DateTime
            Try
                Return DateCore.DateOf(NthBd(ParseCalendar(calendar), year, month, -1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarLastBusinessDay, New Object() {year, month, calendar})
                Throw
            End Try
        End Function

        ''' <summary>営業時間だけを数えて minutes 分後の日時（<c>YYYY-MM-DD HH:MM</c>）。hours は <c>09:00-12:00,13:00-18:00</c> の形</summary>
        Public Shared Function AddBusinessMinutes(datetimeText As String, minutes As Integer, hours As String, calendar As String) As String
            Try
                Dim dt As Long() = ParseDt(datetimeText)
                If minutes < 0 Then Throw InvalidAt(Nothing, "カレンダーの定義が不正です", DatesCalendarErrorCodes.NegativeMinutes)
                Dim periods As List(Of Integer()) = ParseHours(hours)
                Dim cal As Cal = ParseCalendar(calendar)
                Dim day As Long = dt(0)
                Dim t As Long = dt(1)
                If Not IsBd(cal, day) Then
                    day = [Step](cal, day, 1)
                    t = 0
                End If
                Dim remaining As Long = minutes
                While True
                    For Each p As Integer() In periods
                        Dim s As Long = p(0)
                        Dim e As Long = p(1)
                        If e <= t Then Continue For                    ' もう終わった時間帯
                        Dim start As Long = Math.Max(s, t)
                        If remaining <= e - start Then Return FmtDt(day, start + remaining)
                        remaining -= e - start
                    Next
                    day = [Step](cal, day, 1)
                    t = 0
                End While
                Return Nothing
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarAddBusinessMinutes, New Object() {datetimeText, minutes, hours, calendar})
                Throw
            End Try
        End Function

        ''' <summary>2 つの日時（<c>YYYY-MM-DD HH:MM</c>）の間の営業時間（分）。from が後なら負</summary>
        Public Shared Function BusinessMinutesBetween(fromDatetime As String, toDatetime As String, hours As String, calendar As String) As Long
            Try
                Dim a As Long() = ParseDt(fromDatetime)
                Dim b As Long() = ParseDt(toDatetime)
                Dim periods As List(Of Integer()) = ParseHours(hours)
                Dim cal As Cal = ParseCalendar(calendar)
                Dim sign As Long = 1
                If a(0) > b(0) OrElse (a(0) = b(0) AndAlso a(1) > b(1)) Then
                    Dim tmp As Long() = a
                    a = b
                    b = tmp
                    sign = -1
                End If
                Dim total As Long = 0
                For n As Long = a(0) To b(0)
                    If Not IsBd(cal, n) Then Continue For
                    Dim lo As Long = If(n = a(0), a(1), 0L)
                    Dim hi As Long = If(n = b(0), b(1), 1440L)
                    For Each p As Integer() In periods
                        total += Math.Max(0L, Math.Min(CLng(p(1)), hi) - Math.Max(CLng(p(0)), lo))
                    Next
                Next
                Return total * sign
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarBusinessMinutesBetween, New Object() {fromDatetime, toDatetime, hours, calendar})
                Throw
            End Try
        End Function

    End Class

End Namespace
