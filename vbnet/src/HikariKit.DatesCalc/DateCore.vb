Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Runtime.InteropServices
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.DatesCalc

    ''' <summary>年・月・日の 3 つ組（<see cref="DateCore.FromOrd"/> などの戻り値）</summary>
    Public Structure Ymd
        ''' <summary>年</summary>
        Public ReadOnly Year As Integer
        ''' <summary>月</summary>
        Public ReadOnly Month As Integer
        ''' <summary>日</summary>
        Public ReadOnly Day As Integer

        ''' <summary>作る</summary>
        Public Sub New(year As Integer, month As Integer, day As Integer)
            Me.Year = year
            Me.Month = month
            Me.Day = day
        End Sub
    End Structure

    ''' <summary>元号の 1 行（名前・英字 1 字・漢字 1 字・初日と末日の通日。令和の末日は <see cref="NoEnd"/>）</summary>
    Public NotInheritable Class EraRow
        ''' <summary>末日が無いことを表す値</summary>
        Public Const NoEnd As Integer = -1

        ''' <summary>元号の名前（令和 など）</summary>
        Public ReadOnly Name As String
        ''' <summary>英字 1 字（R など）</summary>
        Public ReadOnly Letter As String
        ''' <summary>漢字 1 字（令 など）</summary>
        Public ReadOnly Kanji1 As String
        ''' <summary>初日の通日</summary>
        Public ReadOnly Start As Integer
        ''' <summary>末日の通日（無ければ <see cref="NoEnd"/>）</summary>
        Public ReadOnly [End] As Integer

        ''' <summary>作る</summary>
        Public Sub New(name As String, letter As String, kanji1 As String, start As Integer, [end] As Integer)
            Me.Name = name
            Me.Letter = letter
            Me.Kanji1 = kanji1
            Me.Start = start
            Me.End = [end]
        End Sub
    End Class

    ''' <summary>
    ''' 日付の拡充（日付の計算・読み書き・会社のカレンダー・旧暦）の共通の部品。内部用で、利用者は直接使わない。
    ''' 日付は 0001-01-01 を 1 とする通日の整数で計算する（先発グレゴリオ暦。浮動小数点・言語の日付ライブラリには頼らない）。
    ''' 公開の関数は <see cref="DateTime"/> で受け渡し、境目（<see cref="OrdOf"/>・<see cref="DateOf"/>）だけで通日と変換する。
    ''' </summary>
    Public NotInheritable Class DateCore

        Private Sub New()
        End Sub

        ''' <summary>一覧の要素・営業日を探す日数の上限</summary>
        Public Const ListLimit As Integer = 3700
        ''' <summary>祝日の最初の年</summary>
        Public Const HolMin As Integer = 1955
        ''' <summary>祝日の最後の年</summary>
        Public Const HolMax As Integer = 2099
        ''' <summary>和暦の最初の年</summary>
        Public Const WarekiMinYear As Integer = 1873
        ''' <summary>和暦の最後の年</summary>
        Public Const WarekiMaxYear As Integer = 2099
        ''' <summary>0001-01-01 の通日</summary>
        Public Const MinOrd As Integer = 1
        ''' <summary>9999-12-31 の通日</summary>
        Public Const MaxOrd As Integer = 3652059

        Private Shared ReadOnly Cum As Integer() = New Integer() {0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334}

        ''' <summary>曜日の漢字（月〜日）</summary>
        Public Const WdKanji As String = "月火水木金土日"
        ''' <summary>曜日の英語 3 文字（Mon〜Sun）</summary>
        Public Shared ReadOnly WdEn3 As String() = New String() {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"}
        ''' <summary>曜日の英語（Monday〜Sunday）</summary>
        Public Shared ReadOnly WdEn As String() = New String() {"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"}

        ''' <summary>元号の表（明治〜令和）</summary>
        Public Shared ReadOnly EraTable As EraRow() = New EraRow() {
            New EraRow("明治", "M", "明", CInt(ToOrd(1868, 1, 25)), CInt(ToOrd(1912, 7, 29))),
            New EraRow("大正", "T", "大", CInt(ToOrd(1912, 7, 30)), CInt(ToOrd(1926, 12, 24))),
            New EraRow("昭和", "S", "昭", CInt(ToOrd(1926, 12, 25)), CInt(ToOrd(1989, 1, 7))),
            New EraRow("平成", "H", "平", CInt(ToOrd(1989, 1, 8)), CInt(ToOrd(2019, 4, 30))),
            New EraRow("令和", "R", "令", CInt(ToOrd(2019, 5, 1)), EraRow.NoEnd)
        }

        ''' <summary>和暦の最初の日の通日（1873-01-01）</summary>
        Public Shared ReadOnly WarekiMinOrd As Integer = CInt(ToOrd(WarekiMinYear, 1, 1))
        ''' <summary>和暦の最後の日の通日（2099-12-31）</summary>
        Public Shared ReadOnly WarekiMaxOrd As Integer = CInt(ToOrd(WarekiMaxYear, 12, 31))

        ' ---------------------------------------------------------------- 整数の割り算（負の数は小さい方へ丸める）

        ''' <summary>切り下げの商（割る数は正）</summary>
        Public Shared Function FloorDiv(a As Long, b As Long) As Long
            Dim q As Long = a \ b
            If a Mod b <> 0 AndAlso ((a < 0) <> (b < 0)) Then q -= 1
            Return q
        End Function

        ''' <summary>切り下げの余り（割る数は正。結果は 0 以上）</summary>
        Public Shared Function FloorMod(a As Long, b As Long) As Long
            Dim r As Long = a Mod b
            If r <> 0 AndAlso ((r < 0) <> (b < 0)) Then r += b
            Return r
        End Function

        ' ---------------------------------------------------------------- エラー

        ''' <summary>範囲外のエラー</summary>
        Public Shared Function RangeError(Optional message As String = "日付が範囲外です", Optional errorCode As String = DatesErrorCodes.DateOutOfRange) As HikariKitDateException
            Return New HikariKitDateException(HikariKitDateErrorKind.Range, message, errorCode)
        End Function

        ''' <summary>不正な値のエラー</summary>
        Public Shared Function InvalidError(Optional message As String = "不正な値です", Optional errorCode As String = Nothing) As HikariKitDateException
            Return New HikariKitDateException(HikariKitDateErrorKind.Invalid, message, errorCode)
        End Function

        ''' <summary>読み取れないエラー</summary>
        Public Shared Function ParseError(Optional message As String = "読み取れません", Optional errorCode As String = Nothing) As HikariKitDateException
            Return New HikariKitDateException(HikariKitDateErrorKind.Parse, message, errorCode)
        End Function

        ' ---------------------------------------------------------------- 暦の計算

        ''' <summary>うるう年か</summary>
        Public Shared Function IsLeap(y As Long) As Boolean
            Return (y Mod 4 = 0 AndAlso y Mod 100 <> 0) OrElse y Mod 400 = 0
        End Function

        ''' <summary>月の日数</summary>
        Public Shared Function [Dim](y As Long, m As Integer) As Integer
            If m = 2 Then Return If(IsLeap(y), 29, 28)
            Return If(m = 4 OrElse m = 6 OrElse m = 9 OrElse m = 11, 30, 31)
        End Function

        ''' <summary>年月日 → 通日（0001-01-01 = 1）</summary>
        Public Shared Function ToOrd(y As Long, m As Integer, d As Integer) As Long
            Dim y1 As Long = y - 1
            Return y1 * 365 + FloorDiv(y1, 4) - FloorDiv(y1, 100) + FloorDiv(y1, 400) + Cum(m - 1) _
                + If(m > 2 AndAlso IsLeap(y), 1, 0) + d
        End Function

        ''' <summary>通日 → 年月日（通日は 1 以上）</summary>
        Public Shared Function FromOrd(n As Long) As Ymd
            Dim n0 As Long = n - 1
            Dim q400 As Long = n0 \ 146097
            Dim r As Long = n0 Mod 146097
            Dim q100 As Long = Math.Min(r \ 36524, 3L)
            r -= q100 * 36524
            Dim q4 As Long = r \ 1461
            r = r Mod 1461
            Dim q1 As Long = Math.Min(r \ 365, 3L)
            r -= q1 * 365
            Dim y As Integer = CInt(q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1)
            Dim m As Integer = 1
            While r >= [Dim](y, m)
                r -= [Dim](y, m)
                m += 1
            End While
            Return New Ymd(y, m, CInt(r) + 1)
        End Function

        ''' <summary>ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜</summary>
        Public Shared Function IsoWd(n As Long) As Integer
            Return CInt(FloorMod(n - 1, 7)) + 1
        End Function

        ''' <summary>通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら Range）</summary>
        Public Shared Function Chk(n As Long) As Integer
            If n < MinOrd OrElse n > MaxOrd Then Throw RangeError()
            Return CInt(n)
        End Function

        ''' <summary><see cref="DateTime"/>（時刻は捨てる）→ 通日</summary>
        Public Shared Function OrdOf([date] As DateTime) As Integer
            Return CInt([date].Date.Ticks \ TimeSpan.TicksPerDay) + 1
        End Function

        ''' <summary>通日 → <see cref="DateTime"/>（範囲外は Range）</summary>
        Public Shared Function DateOf(n As Long) As DateTime
            Chk(n)
            Return New DateTime((n - 1) * TimeSpan.TicksPerDay)
        End Function

        ''' <summary>通日 → <c>YYYY-MM-DD</c></summary>
        Public Shared Function FmtDate(n As Long) As String
            Dim p As Ymd = FromOrd(n)
            Return Pad(p.Year, 4) & "-" & Pad(p.Month, 2) & "-" & Pad(p.Day, 2)
        End Function

        ''' <summary>0 埋めの整数</summary>
        Public Shared Function Pad(v As Long, width As Integer) As String
            Return v.ToString("D" & width.ToString(CultureInfo.InvariantCulture), CultureInfo.InvariantCulture)
        End Function

        ''' <summary>整数を文字にする（地域設定に左右されない）</summary>
        Public Shared Function Str(v As Long) As String
            Return v.ToString(CultureInfo.InvariantCulture)
        End Function

        ''' <summary>半角の数字だけの空でない文字列か（他の文字種の数字は通さない）</summary>
        Public Shared Function IsDig(s As String) As Boolean
            If s.Length = 0 Then Return False
            For i As Integer = 0 To s.Length - 1
                If s(i) < "0"c OrElse s(i) > "9"c Then Return False
            Next
            Return True
        End Function

        ''' <summary>半角の数字だけの文字列の値（長い桁は 10 の 15 乗で頭打ち）</summary>
        Public Shared Function DigVal(s As String) As Long
            Dim v As Long = 0
            For i As Integer = 0 To s.Length - 1
                v = v * 10 + (AscW(s(i)) - AscW("0"c))
                If v > 1000000000000000L Then v = 1000000000000000L
            Next
            Return v
        End Function

        ''' <summary><c>YYYY-MM-DD</c>（ゼロ埋め必須・半角）→ 通日。形が違えば False。存在しない日・0000 年も False</summary>
        Public Shared Function TryParseIso(s As String, <Out> ByRef ord As Integer) As Boolean
            ord = 0
            If s.Length <> 10 OrElse s(4) <> "-"c OrElse s(7) <> "-"c Then Return False
            Dim ys As String = s.Substring(0, 4)
            Dim ms As String = s.Substring(5, 2)
            Dim ds As String = s.Substring(8, 2)
            If Not IsDig(ys) OrElse Not IsDig(ms) OrElse Not IsDig(ds) Then Return False
            Dim y As Integer = CInt(DigVal(ys))
            Dim m As Integer = CInt(DigVal(ms))
            Dim d As Integer = CInt(DigVal(ds))
            If y < 1 OrElse m < 1 OrElse m > 12 OrElse d < 1 OrElse d > [Dim](y, m) Then Return False
            ord = CInt(ToOrd(y, m, d))
            Return True
        End Function

        ''' <summary><c>YYYY-MM-DD</c>（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は Invalid</summary>
        Public Shared Function ParseIso(s As String) As Integer
            If s.Length <> 10 OrElse s(4) <> "-"c OrElse s(7) <> "-"c OrElse Not IsDig(s.Substring(0, 4)) _
                OrElse Not IsDig(s.Substring(5, 2)) OrElse Not IsDig(s.Substring(8, 2)) Then
                Throw InvalidError("YYYY-MM-DD の形ではありません", DatesCalcErrorCodes.DateFormat)
            End If
            Dim ord As Integer
            If Not TryParseIso(s, ord) Then Throw InvalidError("存在しない日付です", ComErrorCodes.NoSuchDate)
            Return ord
        End Function

        ''' <summary><c>YYYY-MM</c> → 年と月（Day は 1）。形の誤り・月が 1〜12 以外は Invalid、0000 年は Range</summary>
        Public Shared Function ParseYm(s As String) As Ymd
            If s.Length <> 7 OrElse s(4) <> "-"c OrElse Not IsDig(s.Substring(0, 4)) OrElse Not IsDig(s.Substring(5)) Then
                Throw InvalidError("YYYY-MM の形ではありません", DatesCalcErrorCodes.YearMonthFormat)
            End If
            Dim y As Integer = CInt(DigVal(s.Substring(0, 4)))
            Dim m As Integer = CInt(DigVal(s.Substring(5)))
            If m < 1 OrElse m > 12 Then Throw InvalidError("月は 1〜12 です", DatesCalcErrorCodes.BadMonth)
            If y < 1 Then Throw RangeError()
            Return New Ymd(y, m, 1)
        End Function

        ''' <summary>年月 → <c>YYYY-MM</c></summary>
        Public Shared Function FmtYm(y As Integer, m As Integer) As String
            Return Pad(y, 4) & "-" & Pad(m, 2)
        End Function

        ''' <summary>年月に k か月を足す（結果の年が 1〜9999 の外なら Range。Day は 1）</summary>
        Public Shared Function YmAdd(y As Integer, m As Integer, k As Long) As Ymd
            Dim t As Long = CLng(y) * 12 + (m - 1) + k
            Dim y2 As Long = FloorDiv(t, 12)
            Dim m2 As Integer = CInt(FloorMod(t, 12)) + 1
            If y2 < 1 OrElse y2 > 9999 Then Throw RangeError()
            Return New Ymd(CInt(y2), m2, 1)
        End Function

        ''' <summary>年が 1〜9999 か確かめる（外なら Range）</summary>
        Public Shared Sub NeedYear(y As Long)
            If y < 1 OrElse y > 9999 Then Throw RangeError("年は 1〜9999 です", DatesErrorCodes.YearOutOfRange)
        End Sub

        ''' <summary>月が 1〜12 か確かめる（外なら Invalid）</summary>
        Public Shared Sub NeedMonth(m As Integer)
            If m < 1 OrElse m > 12 Then Throw InvalidError("月は 1〜12 です", DatesCalcErrorCodes.BadMonth)
        End Sub

        ' ---------------------------------------------------------------- 元号

        ''' <summary>通日の元号の行（1873-01-01〜2099-12-31 の外は Range）</summary>
        Public Shared Function EraOfOrd(n As Long) As EraRow
            If n < WarekiMinOrd OrElse n > WarekiMaxOrd Then Throw RangeError("和暦は 1873-01-01〜2099-12-31 だけです", DatesErrorCodes.WarekiOutOfRange)
            For i As Integer = EraTable.Length - 1 To 1 Step -1
                If n >= EraTable(i).Start Then Return EraTable(i)
            Next
            Return EraTable(0)   ' WarekiMinOrd（1873-01-01）以後はどの日も明治以降
        End Function

        ''' <summary>通日の元号の年（元年は 1）</summary>
        Public Shared Function EraYearOf(n As Long) As Integer
            Dim e As EraRow = EraOfOrd(n)
            Return FromOrd(n).Year - FromOrd(e.Start).Year + 1
        End Function

        ' ---------------------------------------------------------------- 祝日（既存の日付モジュールの表。範囲外は Range）

        Private Shared ReadOnly HolCache As New Dictionary(Of Integer, String)()

        ''' <summary>祝日の名前。祝日でなければ Nothing。1955〜2099 年の外は Range</summary>
        Public Shared Function HolidayName(n As Long) As String
            Dim key As Integer = CInt(n)
            SyncLock HolCache
                Dim cached As String = Nothing
                If HolCache.TryGetValue(key, cached) Then Return cached
            End SyncLock
            Dim p As Ymd = FromOrd(n)
            If p.Year < HolMin OrElse p.Year > HolMax Then Throw RangeError("祝日は 1955〜2099 年だけです", DatesErrorCodes.HolidayYearOutOfRange)
            Dim name As String = Holidays.[NameOf](New DateTime(p.Year, p.Month, p.Day))
            SyncLock HolCache
                If HolCache.Count > 20000 Then HolCache.Clear()
                HolCache(key) = name
            End SyncLock
            Return name
        End Function

    End Class

End Namespace
