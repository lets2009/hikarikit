Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Text
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.DatesText

    ''' <summary>
    ''' 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
    ''' 読み取りの誤りは、読めない形が Parse、形は読めるが存在しない日・元号の期間外・曜日の食い違いが Invalid、
    ''' 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が Range。関数 id は <c>dates.text.*</c>。
    ''' </summary>
    Public NotInheritable Class DateText

        Private Sub New()
        End Sub

        ''' <summary>format_range の書式: 2026年4月1日〜2027年3月31日</summary>
        Public Const RangeSeireki As Integer = 0
        ''' <summary>format_range の書式: 2026年4月1日〜30日（同じ年・月を省く）</summary>
        Public Const RangeSeirekiShort As Integer = 1
        ''' <summary>format_range の書式: 令和8年4月1日〜令和9年3月31日</summary>
        Public Const RangeWareki As Integer = 2
        ''' <summary>format_range の書式: 令和8年4月1日〜30日（同じ元号・年・月を省く）</summary>
        Public Const RangeWarekiShort As Integer = 3
        ''' <summary>format_year_month の書式: 2026年12月</summary>
        Public Const YmSeireki As Integer = 0
        ''' <summary>format_year_month の書式: 令和8年12月</summary>
        Public Const YmWareki As Integer = 1
        ''' <summary>format_year_month の書式: R8.12</summary>
        Public Const YmAbbr As Integer = 2
        ''' <summary>format_year_month の書式: R08.12</summary>
        Public Const YmAbbrZero As Integer = 3

        Private Shared ReadOnly Ws As String = " " & vbTab & vbCr & vbLf & ChrW(&H3000)
        Private Const Kpos As String = "〇一二三四五六七八九"
        Private Const Kall As String = "〇一二三四五六七八九十百千"
        Private Const Cap As Long = 1000000000000000L

        ''' <summary>数の読み取り結果（アラビア数字か漢数字か・値・形）</summary>
        Private NotInheritable Class Num
            Public Arabic As Boolean
            Public Value As Long        ' 10 の 15 乗で頭打ち
            Public Mod400 As Integer    ' 本当の値を 400 で割った余り
            Public Digits As Integer    ' アラビア数字の桁数
            Public Pos As Boolean       ' 漢数字の並べ書き（二〇二六）
            Public PosLen As Integer
            Public HasSen As Boolean    ' 位取りに千がある
            Public [Next] As Integer
        End Class

        Private NotInheritable Class Scanned
            Public Era As EraRow
            Public Year As Num
            Public Month As Long
            Public Day As Long
        End Class

        Private Shared Function Norm(text As String) As String
            Dim sb As New StringBuilder(text.Length)
            For Each c As Char In text
                If c >= ChrW(&HFF01) AndAlso c <= ChrW(&HFF5E) Then
                    sb.Append(ChrW(AscW(c) - &HFEE0))
                Else
                    sb.Append(c)
                End If
            Next
            Return sb.ToString()
        End Function

        Private Shared Function StripWs(s As String) As String
            Dim i As Integer = 0
            Dim j As Integer = s.Length
            While i < j AndAlso Ws.IndexOf(s(i)) >= 0
                i += 1
            End While
            While j > i AndAlso Ws.IndexOf(s(j - 1)) >= 0
                j -= 1
            End While
            Return s.Substring(i, j - i)
        End Function

        Private Shared Function AsciiLower(s As String) As String
            Dim sb As New StringBuilder(s.Length)
            For Each c As Char In s
                If c >= "A"c AndAlso c <= "Z"c Then
                    sb.Append(ChrW(AscW(c) + 32))
                Else
                    sb.Append(c)
                End If
            Next
            Return sb.ToString()
        End Function

        Private Shared Function StartsAt(s As String, i As Integer, prefix As String) As Boolean
            Return i >= 0 AndAlso i + prefix.Length <= s.Length AndAlso String.CompareOrdinal(s, i, prefix, 0, prefix.Length) = 0
        End Function

        ''' <summary>曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0</summary>
        Private Shared Function WeekdayToken(tok As String) As Integer
            If tok.Length = 1 AndAlso DateCore.WdKanji.IndexOf(tok(0)) >= 0 Then Return DateCore.WdKanji.IndexOf(tok(0)) + 1
            If tok.Length = 3 AndAlso DateCore.WdKanji.IndexOf(tok(0)) >= 0 AndAlso tok.Substring(1) = "曜日" Then
                Return DateCore.WdKanji.IndexOf(tok(0)) + 1
            End If
            Dim low As String = AsciiLower(tok)
            For i As Integer = 0 To 6
                If low = AsciiLower(DateCore.WdEn3(i)) OrElse low = AsciiLower(DateCore.WdEn(i)) Then Return i + 1
            Next
            Return 0
        End Function

        Private Shared Function IsKall(c As Char) As Boolean
            Return Kall.IndexOf(c) >= 0
        End Function

        ''' <summary>語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（<c>20 26</c>）に空白があれば Parse</summary>
        Private Shared Function SqueezeWs(s As String) As String
            Dim sb As New StringBuilder(s.Length)
            For i As Integer = 0 To s.Length - 1
                Dim c As Char = s(i)
                If Ws.IndexOf(c) >= 0 Then
                    If i > 0 AndAlso i < s.Length - 1 Then
                        Dim a As Char = s(i - 1)
                        Dim j As Integer = i + 1
                        While j < s.Length AndAlso Ws.IndexOf(s(j)) >= 0
                            j += 1
                        End While
                        Dim aNum As Boolean = (a >= "0"c AndAlso a <= "9"c) OrElse IsKall(a)
                        ' 末尾は空の文字として「含まれる」扱い（手本と同じ）
                        Dim bNum As Boolean = j >= s.Length OrElse (s(j) >= "0"c AndAlso s(j) <= "9"c) OrElse IsKall(s(j))
                        If aNum AndAlso bNum Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                    End If
                Else
                    sb.Append(c)
                End If
            Next
            Return sb.ToString()
        End Function

        ''' <summary>
        ''' 末尾の曜日を取り除く。決め: <c>(月)</c> <c>(月曜日)</c> <c>(Mon)</c> <c>(Monday)</c> のかっこつきと、かっこなしの <c>月曜日</c> だけ。
        ''' 日付と曜日の間の空白は可。英語は大文字小文字を区別しない。曜日が無ければ 0
        ''' </summary>
        Private Shared Function StripWeekday(s As String, ByRef wd As Integer) As String
            wd = 0
            If s.EndsWith(")", StringComparison.Ordinal) Then
                Dim i As Integer = s.LastIndexOf("("c)
                If i >= 0 Then
                    Dim w As Integer = WeekdayToken(s.Substring(i + 1, s.Length - 1 - (i + 1)))
                    If w <> 0 Then
                        wd = w
                        Return StripWs(s.Substring(0, i))
                    End If
                End If
            End If
            If s.Length >= 3 AndAlso s.EndsWith("曜日", StringComparison.Ordinal) AndAlso DateCore.WdKanji.IndexOf(s(s.Length - 3)) >= 0 Then
                wd = DateCore.WdKanji.IndexOf(s(s.Length - 3)) + 1
                Return StripWs(s.Substring(0, s.Length - 3))
            End If
            Return s
        End Function

        ''' <summary>
        ''' 漢数字の並びの値。位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない（Nothing）
        ''' </summary>
        Private Shared Function KanjiValue(tok As String) As Num
            Dim allPos As Boolean = True
            For Each c As Char In tok
                If Kpos.IndexOf(c) < 0 Then
                    allPos = False
                    Exit For
                End If
            Next
            Dim r As New Num()
            If allPos Then
                Dim v As Long = 0
                Dim m As Integer = 0
                For Each c As Char In tok
                    Dim d As Integer = Kpos.IndexOf(c)
                    v = v * 10 + d
                    If v > Cap Then v = Cap
                    m = (m * 10 + d) Mod 400
                Next
                r.Value = v
                r.Mod400 = m
                r.Pos = True
                r.PosLen = tok.Length
                Return r
            End If
            Const Digits1 As String = "一二三四五六七八九"
            Dim units As String = "千百十"
            Dim mults As Integer() = New Integer() {1000, 100, 10}
            Dim pos As Integer = 0
            Dim total As Long = 0
            Dim hasSen As Boolean = False
            For u As Integer = 0 To 2
                Dim unit As Char = units(u)
                If pos + 1 < tok.Length AndAlso Digits1.IndexOf(tok(pos)) >= 0 AndAlso tok(pos + 1) = unit Then
                    total += Kpos.IndexOf(tok(pos)) * mults(u)
                    pos += 2
                    hasSen = hasSen OrElse unit = "千"c
                ElseIf pos < tok.Length AndAlso tok(pos) = unit Then
                    total += mults(u)
                    pos += 1
                    hasSen = hasSen OrElse unit = "千"c
                End If
            Next
            If pos < tok.Length AndAlso Digits1.IndexOf(tok(pos)) >= 0 Then
                total += Kpos.IndexOf(tok(pos))
                pos += 1
            End If
            If pos <> tok.Length Then Return Nothing
            r.Value = total
            r.Mod400 = CInt(total Mod 400)
            r.Pos = False
            r.HasSen = hasSen
            Return r
        End Function

        ''' <summary>数を読む。数でなければ Nothing。漢数字の文法違反は Parse</summary>
        Private Shared Function ReadNum(s As String, i As Integer) As Num
            If i >= s.Length Then Return Nothing
            Dim c As Char = s(i)
            If c >= "0"c AndAlso c <= "9"c Then
                Dim j As Integer = i
                Dim v As Long = 0
                Dim m As Integer = 0
                While j < s.Length AndAlso s(j) >= "0"c AndAlso s(j) <= "9"c
                    Dim d As Integer = AscW(s(j)) - AscW("0"c)
                    v = v * 10 + d
                    If v > Cap Then v = Cap
                    m = (m * 10 + d) Mod 400
                    j += 1
                End While
                Dim a As New Num()
                a.Arabic = True
                a.Value = v
                a.Mod400 = m
                a.Digits = j - i
                a.[Next] = j
                Return a
            End If
            If IsKall(c) Then
                Dim j As Integer = i
                While j < s.Length AndAlso IsKall(s(j))
                    j += 1
                End While
                Dim r As Num = KanjiValue(s.Substring(i, j - i))
                If r Is Nothing Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                r.[Next] = j
                Return r
            End If
            Return Nothing
        End Function

        ''' <summary>元号の書き出し。読んだ長さを返す（読めなければ 0・era は Nothing）</summary>
        Private Shared Function ReadEraPrefix(s As String, ByRef era As EraRow) As Integer
            For Each e As EraRow In DateCore.EraTable
                If StartsAt(s, 0, e.Name) Then
                    era = e
                    Return 2
                End If
            Next
            For Each e As EraRow In DateCore.EraTable
                If StartsAt(s, 0, e.Kanji1) Then
                    era = e
                    Return 1
                End If
            Next
            If s.Length > 0 AndAlso ((s(0) >= "A"c AndAlso s(0) <= "Z"c) OrElse (s(0) >= "a"c AndAlso s(0) <= "z"c)) Then
                Dim u As Char = s(0)
                If u >= "a"c Then u = ChrW(AscW(u) - 32)
                For Each e As EraRow In DateCore.EraTable
                    If u.ToString() = e.Letter Then
                        era = e
                        Return 1
                    End If
                Next
            End If
            era = Nothing
            Return 0
        End Function

        ''' <summary>西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → Parse）</summary>
        Private Shared Function GregYearOk(t As Num) As Boolean
            If t.Arabic Then Return t.Digits = 4
            Return If(t.Pos, t.PosLen = 4, t.HasSen)
        End Function

        Private Shared Function ArabicYear(v As Long) As Num
            Dim n As New Num()
            n.Arabic = True
            n.Value = v
            n.Digits = 4
            Return n
        End Function

        ''' <summary>日付（年月日）か年月の書き方を読む。意味の検査はしない</summary>
        Private Shared Function Scan(s As String, withDay As Boolean) As Scanned
            If withDay AndAlso s.Length = 8 AndAlso DateCore.IsDig(s) Then
                Dim r1 As New Scanned()
                r1.Era = Nothing
                r1.Year = ArabicYear(DateCore.DigVal(s.Substring(0, 4)))
                r1.Month = DateCore.DigVal(s.Substring(4, 2))
                r1.Day = DateCore.DigVal(s.Substring(6))
                Return r1
            End If
            If Not withDay AndAlso s.Length = 6 AndAlso DateCore.IsDig(s) Then
                Dim r2 As New Scanned()
                r2.Era = Nothing
                r2.Year = ArabicYear(DateCore.DigVal(s.Substring(0, 4)))
                r2.Month = DateCore.DigVal(s.Substring(4))
                r2.Day = -1
                Return r2
            End If
            Dim era As EraRow = Nothing
            Dim k As Integer = ReadEraPrefix(s, era)
            Dim i As Integer = k
            Dim gan As Boolean = False
            Dim y As Num
            If era IsNot Nothing Then
                If StartsAt(s, i, "元") Then
                    gan = True
                    y = New Num()
                    y.Arabic = False
                    y.Value = 1
                    y.Mod400 = 1
                    y.Pos = False
                    i += 1
                Else
                    Dim t As Num = ReadNum(s, i)
                    If t Is Nothing Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                    If t.Arabic AndAlso t.Digits > 3 Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                    y = t
                    i = t.[Next]
                End If
            Else
                Dim t As Num = ReadNum(s, i)
                If t Is Nothing OrElse Not GregYearOk(t) Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                y = t
                i = t.[Next]
            End If
            If i >= s.Length Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
            Dim sep As Char = s(i)
            Dim marker As Boolean
            If sep = "年"c Then
                marker = True
            ElseIf (sep = "."c OrElse sep = "/"c OrElse sep = "-"c) AndAlso Not gan AndAlso y.Arabic Then
                marker = False                           ' 記号の区切りは半角の数だけ
            Else
                Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
            End If
            i += 1
            Dim tm As Num = ReadNum(s, i)
            If tm Is Nothing OrElse (tm.Arabic AndAlso tm.Digits > 2) OrElse (Not marker AndAlso Not tm.Arabic) Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
            Dim mv As Long = tm.Value
            i = tm.[Next]
            Dim dv As Long = -1
            If marker Then
                If Not StartsAt(s, i, "月") Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                i += 1
                If withDay Then
                    Dim td As Num = ReadNum(s, i)
                    If td Is Nothing OrElse (td.Arabic AndAlso td.Digits > 2) Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                    dv = td.Value
                    i = td.[Next]
                    If Not StartsAt(s, i, "日") Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                    i += 1
                End If
            ElseIf withDay Then
                If i >= s.Length OrElse s(i) <> sep Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                Dim td As Num = ReadNum(s, i + 1)
                If td Is Nothing OrElse Not td.Arabic OrElse td.Digits > 2 Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
                dv = td.Value
                i = td.[Next]
            End If
            If i <> s.Length Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
            Dim res As New Scanned()
            res.Era = era
            res.Year = y
            res.Month = mv
            res.Day = dv
            Return res
        End Function

        Private Shared Function ResolveDate(sc As Scanned) As Integer
            Dim m As Long = sc.Month
            Dim d As Long = sc.Day
            Dim era As EraRow = sc.Era
            Dim yv As Num = sc.Year
            If era Is Nothing Then
                If m < 1 OrElse m > 12 OrElse d < 1 OrElse d > DateCore.[Dim](yv.Value, CInt(m)) Then Throw DateCore.InvalidError("存在しない日付です", ComErrorCodes.NoSuchDate)
                If yv.Value < 1 OrElse yv.Value > 9999 Then Throw DateCore.RangeError("年は 1〜9999 です", DatesErrorCodes.YearOutOfRange)
                Return CInt(DateCore.ToOrd(yv.Value, CInt(m), CInt(d)))
            End If
            If yv.Value < 1 Then Throw DateCore.InvalidError("和暦の年は 1 以上です", DatesErrorCodes.BadEraYear)
            Dim eraYear As Long = DateCore.FromOrd(era.Start).Year
            Dim gy As Long = eraYear + yv.Value - 1
            ' うるう年かどうかは年を 400 で割った余りだけで決まる（長い並べ書きで頭打ちになっても正しく判定できる）
            Dim g400 As Long = DateCore.FloorMod(eraYear + yv.Mod400 - 1, 400)
            If m < 1 OrElse m > 12 OrElse d < 1 OrElse d > DateCore.[Dim](g400, CInt(m)) Then Throw DateCore.InvalidError("存在しない日付です", ComErrorCodes.NoSuchDate)
            Dim n As Long = DateCore.ToOrd(gy, CInt(m), CInt(d))
            If n < DateCore.WarekiMinOrd Then Throw DateCore.RangeError("和暦は 1873-01-01〜2099-12-31 だけです", DatesErrorCodes.WarekiOutOfRange)
            If n < era.Start OrElse (era.End <> EraRow.NoEnd AndAlso n > era.End) Then Throw DateCore.InvalidError("その元号の期間にない日です", DatesErrorCodes.OutsideEra)
            If n > DateCore.WarekiMaxOrd Then Throw DateCore.RangeError("和暦は 1873-01-01〜2099-12-31 だけです", DatesErrorCodes.WarekiOutOfRange)
            Return CInt(n)
        End Function

        Private Shared Function ParseDateOrd(text As String) As Integer
            Dim s As String = StripWs(Norm(text))
            Dim wd As Integer
            s = StripWeekday(s, wd)
            If s.Length = 0 Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
            s = SqueezeWs(s)
            Dim sc As Scanned = Scan(s, True)
            Dim n As Integer = ResolveDate(sc)
            If wd <> 0 AndAlso DateCore.IsoWd(n) <> wd Then Throw DateCore.InvalidError("曜日が日付と合いません", DatesTextErrorCodes.WeekdayMismatch)      ' 曜日が日付と合わない
            Return n
        End Function

        Private Shared Function FmtEraYear(ey As Integer) As String
            Return If(ey = 1, "元", DateCore.Str(ey))
        End Function

        ' 長い記号から先に読む（同じ長さの中の順は問わない）
        Private Shared ReadOnly Tokens As String() = New String() {
            "yyyy", "dddd", "aaaa", "ddd", "ggg", "aaa", "yy", "mm", "dd", "gg", "ee", "m", "d", "g", "e", "E"
        }

        Private Shared Function FormatDateOrd(n As Integer, pattern As String) As String
            Dim p As Ymd = DateCore.FromOrd(n)
            Dim wd As Integer = DateCore.IsoWd(n) - 1
            Dim sb As New StringBuilder()
            Dim i As Integer = 0
            While i < pattern.Length
                Dim c As Char = pattern(i)
                If c = """"c Then
                    Dim j As Integer = pattern.IndexOf(""""c, i + 1)
                    If j < 0 Then Throw DateCore.InvalidError("引用符が閉じていません", DatesTextErrorCodes.UnclosedQuote)          ' 決め: 閉じていない引用符は Invalid
                    sb.Append(pattern, i + 1, j - i - 1)
                    i = j + 1
                    Continue While
                End If
                Dim tok As String = Nothing
                For Each t As String In Tokens
                    If StartsAt(pattern, i, t) Then
                        tok = t
                        Exit For
                    End If
                Next
                If tok Is Nothing Then
                    sb.Append(c)
                    i += 1
                    Continue While
                End If
                i += tok.Length
                Select Case tok
                    Case "yyyy"
                        sb.Append(DateCore.Pad(p.Year, 4))
                    Case "yy"
                        sb.Append(DateCore.Pad(p.Year Mod 100, 2))
                    Case "m"
                        sb.Append(DateCore.Str(p.Month))
                    Case "mm"
                        sb.Append(DateCore.Pad(p.Month, 2))
                    Case "d"
                        sb.Append(DateCore.Str(p.Day))
                    Case "dd"
                        sb.Append(DateCore.Pad(p.Day, 2))
                    Case "dddd"
                        sb.Append(DateCore.WdEn(wd))
                    Case "ddd"
                        sb.Append(DateCore.WdEn3(wd))
                    Case "aaaa"
                        sb.Append(DateCore.WdKanji.Substring(wd, 1)).Append("曜日")
                    Case "aaa"
                        sb.Append(DateCore.WdKanji.Substring(wd, 1))
                    Case Else
                        Dim era As EraRow = DateCore.EraOfOrd(n)
                        Dim ey As Integer = DateCore.EraYearOf(n)
                        Select Case tok
                            Case "ggg"
                                sb.Append(era.Name)
                            Case "gg"
                                sb.Append(era.Kanji1)
                            Case "g"
                                sb.Append(era.Letter)
                            Case "e"
                                sb.Append(DateCore.Str(ey))
                            Case "ee"
                                sb.Append(DateCore.Pad(ey, 2))
                            Case Else
                                sb.Append(FmtEraYear(ey))
                        End Select
                End Select
            End While
            Return sb.ToString()
        End Function

        Private Shared Function FormatRangeOrd(a As Integer, b As Integer, style As Integer) As String
            If style < 0 OrElse style > 3 Then Throw DateCore.InvalidError("書式の番号が不正です", ComErrorCodes.BadEnum)
            If a > b Then Throw DateCore.InvalidError("終了日が開始日より前です", DatesCalcErrorCodes.EndBeforeStart)
            If style = 0 OrElse style = 1 Then
                Dim ap As Ymd = DateCore.FromOrd(a)
                Dim bp As Ymd = DateCore.FromOrd(b)
                Dim left As String = DateCore.Str(ap.Year) & "年" & DateCore.Str(ap.Month) & "月" & DateCore.Str(ap.Day) & "日"
                If style = 1 AndAlso a = b Then Return left                     ' 同じ日なら日付 1 つだけ
                Dim right As String
                If style = 0 OrElse ap.Year <> bp.Year Then
                    right = DateCore.Str(bp.Year) & "年" & DateCore.Str(bp.Month) & "月" & DateCore.Str(bp.Day) & "日"
                ElseIf ap.Month <> bp.Month Then
                    right = DateCore.Str(bp.Month) & "月" & DateCore.Str(bp.Day) & "日"
                Else
                    right = DateCore.Str(bp.Day) & "日"
                End If
                Return left & "〜" & right
            End If
            Dim ea As EraRow = DateCore.EraOfOrd(a)
            Dim eya As Integer = DateCore.EraYearOf(a)
            Dim eb As EraRow = DateCore.EraOfOrd(b)
            Dim eyb As Integer = DateCore.EraYearOf(b)
            Dim am As Ymd = DateCore.FromOrd(a)
            Dim bm As Ymd = DateCore.FromOrd(b)
            Dim l2 As String = ea.Name & FmtEraYear(eya) & "年" & DateCore.Str(am.Month) & "月" & DateCore.Str(am.Day) & "日"
            If style = 3 AndAlso a = b Then Return l2
            Dim r2 As String
            If style = 2 OrElse Not Object.ReferenceEquals(ea, eb) OrElse eya <> eyb Then
                r2 = eb.Name & FmtEraYear(eyb) & "年" & DateCore.Str(bm.Month) & "月" & DateCore.Str(bm.Day) & "日"
            ElseIf am.Month <> bm.Month Then
                r2 = DateCore.Str(bm.Month) & "月" & DateCore.Str(bm.Day) & "日"
            Else
                r2 = DateCore.Str(bm.Day) & "日"
            End If
            Return l2 & "〜" & r2
        End Function

        Private Shared Function ParseYearMonthText(text As String) As String
            Dim s As String = StripWs(Norm(text))
            s = SqueezeWs(s)
            If s.Length > 1 AndAlso (s(s.Length - 1) = "分"c OrElse s(s.Length - 1) = "度"c) Then      ' 決め: 分 度 はどの書き方の後ろにもつけてよい
                s = s.Substring(0, s.Length - 1)
            End If
            If s.Length = 0 Then Throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable)
            Dim sc As Scanned = Scan(s, False)
            Dim m As Long = sc.Month
            If m < 1 OrElse m > 12 Then Throw DateCore.InvalidError("不正な値です", DatesCalcErrorCodes.BadMonth)
            Dim yv As Num = sc.Year
            If sc.Era Is Nothing Then
                If yv.Value < 1 OrElse yv.Value > 9999 Then Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.YearOutOfRange)
                Return DateCore.FmtYm(CInt(yv.Value), CInt(m))
            End If
            Dim era As EraRow = sc.Era
            If yv.Value < 1 Then Throw DateCore.InvalidError("不正な値です", DatesErrorCodes.BadEraYear)
            Dim gy As Long = DateCore.FromOrd(era.Start).Year + yv.Value - 1
            Dim first As Long = DateCore.ToOrd(gy, CInt(m), 1)
            Dim last As Long = DateCore.ToOrd(gy, CInt(m), DateCore.[Dim](gy, CInt(m)))
            If last < DateCore.WarekiMinOrd Then Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.WarekiOutOfRange)
            ' 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
            If last < era.Start OrElse (era.End <> EraRow.NoEnd AndAlso first > era.End) Then Throw DateCore.InvalidError("不正な値です", DatesErrorCodes.OutsideEra)
            If first > DateCore.WarekiMaxOrd Then Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.WarekiOutOfRange)
            Return DateCore.FmtYm(CInt(gy), CInt(m))
        End Function

        Private Shared Function FormatYearMonthText(ym As String, style As Integer) As String
            Dim p As Ymd = DateCore.ParseYm(ym)
            If style = 0 Then Return DateCore.Str(p.Year) & "年" & DateCore.Str(p.Month) & "月"
            If style < 1 OrElse style > 3 Then Throw DateCore.InvalidError("不正な値です", ComErrorCodes.BadEnum)
            Dim last As Long = DateCore.ToOrd(p.Year, p.Month, DateCore.[Dim](p.Year, p.Month))    ' 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
            Dim e As EraRow = DateCore.EraOfOrd(last)
            Dim ey As Integer = DateCore.EraYearOf(last)
            If style = 1 Then Return e.Name & FmtEraYear(ey) & "年" & DateCore.Str(p.Month) & "月"
            If style = 2 Then Return e.Letter & DateCore.Str(ey) & "." & DateCore.Str(p.Month)
            Return e.Letter & DateCore.Pad(ey, 2) & "." & DateCore.Pad(p.Month, 2)
        End Function

        ''' <summary>西暦・和暦・漢数字・曜日つきの日付を読んで <see cref="DateTime"/> にする</summary>
        Public Shared Function ParseDate(text As String) As DateTime
            Try
                Return DateCore.DateOf(ParseDateOrd(text))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextParseDate, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く</summary>
        Public Shared Function FormatDate([date] As DateTime, pattern As String) As String
            Try
                Return FormatDateOrd(DateCore.OrdOf([date]), pattern)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextFormatDate, New Object() {[date], pattern})
                Throw
            End Try
        End Function

        ''' <summary>期間を文字にする。from が後なら Invalid</summary>
        Public Shared Function FormatRange(fromDate As DateTime, toDate As DateTime, Optional style As Integer = 0) As String
            Try
                Return FormatRangeOrd(DateCore.OrdOf(fromDate), DateCore.OrdOf(toDate), style)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextFormatRange, New Object() {fromDate, toDate, style})
                Throw
            End Try
        End Function

        ''' <summary>年月を読んで <c>YYYY-MM</c> にする</summary>
        Public Shared Function ParseYearMonth(text As String) As String
            Try
                Return ParseYearMonthText(text)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextParseYearMonth, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary><c>YYYY-MM</c> を文字にする（元号をまたぐ月は月末の日の元号）</summary>
        Public Shared Function FormatYearMonth(ym As String, Optional style As Integer = 0) As String
            Try
                Return FormatYearMonthText(ym, style)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextFormatYearMonth, New Object() {ym, style})
                Throw
            End Try
        End Function

    End Class

End Namespace
