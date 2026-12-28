Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Runtime.InteropServices
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesCalendar

Namespace MileageTechno.HikariKit.DatesTerms

    ''' <summary>締め・支払い・契約の内部の部品（日付は 0001-01-01 を 1 とする通日で計算する）</summary>
    Friend NotInheritable Class TermsUtil

        Private Sub New()
        End Sub

        ''' <summary>一覧の要素の上限</summary>
        Public Const ListLimit As Integer = 3700
        ''' <summary>月の一覧の上限（100 年）</summary>
        Public Const MonthLimit As Integer = 1200
        ''' <summary>更新の回数の上限</summary>
        Public Const RenewLimit As Integer = 10000
        ''' <summary>期間の上限（月）</summary>
        Public Const TermMonthsMax As Long = 12000L
        ''' <summary>期間の上限（日）</summary>
        Public Const TermDaysMax As Long = 3660000L
        ''' <summary>サイトの上限（日）</summary>
        Public Const SiteDaysMax As Long = 3650L
        ''' <summary>サイトの上限（月）</summary>
        Public Const SiteMonthsMax As Long = 120L

        ''' <summary>全角英数を半角にして、空白を全部取る</summary>
        Public Shared Function Squash(text As String) As String
            Dim s As String = Tables.FullwidthAsciiToHalf(text)
            Dim sb As New System.Text.StringBuilder()
            For Each c As Char In s
                If c <> " "c AndAlso c <> ChrW(9) AndAlso c <> ChrW(13) AndAlso c <> ChrW(10) Then sb.Append(c)
            Next
            Return sb.ToString()
        End Function

        ''' <summary>s の i から ASCII の数字を読む。数字が無い・maxlen 桁を超えるときは !PARSE。次の位置を next に返す</summary>
        Public Shared Function DigitsAt(s As String, i As Integer, maxlen As Integer, <Out> ByRef [next] As Integer) As Long
            Dim j As Integer = i
            While j < s.Length AndAlso s(j) >= "0"c AndAlso s(j) <= "9"c
                j += 1
            End While
            If j = i OrElse j - i > maxlen Then Throw Fail.Parse("読み取れません", Nothing, DatesTermsErrorCodes.Unreadable)
            Dim v As Long = 0
            For k As Integer = i To j - 1
                v = v * 10 + (AscW(s(k)) - 48)
            Next
            [next] = j
            Return v
        End Function

        ''' <summary>s の i から w で始まるか</summary>
        Public Shared Function StartsAt(s As String, i As Integer, w As String) As Boolean
            Return i >= 0 AndAlso i + w.Length <= s.Length AndAlso String.CompareOrdinal(s, i, w, 0, w.Length) = 0
        End Function

        ''' <summary>y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日</summary>
        Public Shared Function CloseOf(y As Long, m As Integer, c As Long) As Long
            Dim dm As Integer = DateCore.[Dim](y, m)
            Return DateCore.ToOrd(y, m, If(c = 0 OrElse c >= dm, dm, CInt(c)))
        End Function

        ''' <summary>n 日を含む締めの期間の締め日（通日）</summary>
        Public Shared Function ClosingOrd(n As Long, c As Long) As Long
            Dim p As Ymd = DateCore.FromOrd(n)
            Dim e As Long = CloseOf(p.Year, p.Month, c)
            If n <= e Then Return e
            Dim q As Ymd = DateCore.YmAdd(p.Year, p.Month, 1)
            Return CloseOf(q.Year, q.Month, c)
        End Function

        ''' <summary>列挙の番号の確かめ（範囲の検査より先に行う）</summary>
        Public Shared Sub NeedEnum(value As Long, ParamArray allowed As Integer())
            For Each a As Integer In allowed
                If value = a Then Return
            Next
            Throw Fail.Invalid(Nothing, "番号が不正です", ComErrorCodes.BadEnum)
        End Sub

        Private Shared Function SameMonth(a As Long, b As Long) As Boolean
            Dim p As Ymd = DateCore.FromOrd(a)
            Dim q As Ymd = DateCore.FromOrd(b)
            Return p.Year = q.Year AndAlso p.Month = q.Month
        End Function

        ''' <summary>休みの日の寄せ方（0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌））</summary>
        Public Shared Function AdjustDay(cal As CompanyCalendar.Cal, n As Long, mode As Long) As Long
            If mode = 0 OrElse CompanyCalendar.IsBd(cal, n) Then Return n
            If mode = 1 Then Return CompanyCalendar.[Step](cal, n, 1)
            If mode = 2 Then Return CompanyCalendar.[Step](cal, n, -1)
            If mode = 3 Then
                Dim f As Long = CompanyCalendar.[Step](cal, n, 1)
                Return If(SameMonth(f, n), f, CompanyCalendar.[Step](cal, n, -1))
            End If
            Dim p As Long = CompanyCalendar.[Step](cal, n, -1)
            Return If(SameMonth(p, n), p, CompanyCalendar.[Step](cal, n, 1))
        End Function
    End Class

End Namespace
