Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Numerics
Imports System.Runtime.InteropServices
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesCalendar

Namespace MileageTechno.HikariKit.DatesTerms

    ''' <summary>日割りの計算。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。</summary>
    Public NotInheritable Class Prorate

        Private Sub New()
        End Sub

        Private Const AmountMax As Long = 1000000000000L

        Private Shared Sub Args(amount As Long, a As Long, b As Long, <Out> ByRef y As Integer, <Out> ByRef m As Integer, <Out> ByRef da As Integer, <Out> ByRef db As Integer)
            If amount < 0 Then Throw Fail.Invalid(Nothing, "金額が負です", DatesTermsErrorCodes.NegativeAmount)
            If amount > AmountMax Then Throw Fail.Range("金額は 10^12 までです", DatesTermsErrorCodes.AmountTooLarge)
            If a > b Then Throw Fail.Invalid(Nothing, "開始が終了より後です", DatesCalcErrorCodes.EndBeforeStart)
            Dim pa As Ymd = DateCore.FromOrd(a)
            Dim pb As Ymd = DateCore.FromOrd(b)
            If pa.Year <> pb.Year OrElse pa.Month <> pb.Month Then Throw Fail.Invalid(Nothing, "開始と終了は同じ月です", DatesTermsErrorCodes.NotSameMonth)
            y = pa.Year
            m = pa.Month
            da = pa.Day
            db = pb.Day
        End Sub

        ''' <summary>月額 amount を from〜to の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。月の初日から末日までなら amount そのまま</summary>
        Public Shared Function ProrateAmount(amount As Long, fromDate As DateTime, toDate As DateTime, basis As Integer, mode As Integer) As Long
            Try
                TermsUtil.NeedEnum(basis, 0, 1)
                TermsUtil.NeedEnum(mode, 0, 1, 2, 3)
                Dim a As Long = DateCore.OrdOf(fromDate)
                Dim b As Long = DateCore.OrdOf(toDate)
                Dim y As Integer
                Dim m As Integer
                Dim da As Integer
                Dim db As Integer
                Args(amount, a, b, y, m, da, db)
                Dim dm As Integer = DateCore.[Dim](y, m)
                If da = 1 AndAlso db = dm Then Return amount
                Dim days As Long = b - a + 1
                If basis = 0 Then Return CLng(Num.RoundDiv(New BigInteger(amount) * days, dm, mode))
                Return CLng(Num.RoundDiv(New BigInteger(amount) * Math.Min(days, 30L), 30, mode))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsProrate, New Object() {amount, fromDate, toDate, basis, mode})
                Throw
            End Try
        End Function

        ''' <summary>月額 amount を営業日の数で日割りする（その月の営業日のうち from〜to にある日数 ÷ その月の営業日数）</summary>
        Public Shared Function ProrateBusiness(amount As Long, fromDate As DateTime, toDate As DateTime, calendar As String, mode As Integer) As Long
            Try
                TermsUtil.NeedEnum(mode, 0, 1, 2, 3)
                Dim a As Long = DateCore.OrdOf(fromDate)
                Dim b As Long = DateCore.OrdOf(toDate)
                Dim y As Integer
                Dim m As Integer
                Dim da As Integer
                Dim db As Integer
                Args(amount, a, b, y, m, da, db)
                Dim cal As CompanyCalendar.Cal = CompanyCalendar.ParseCalendar(calendar)
                Dim first As Long = DateCore.ToOrd(y, m, 1)
                Dim last As Long = DateCore.ToOrd(y, m, DateCore.[Dim](y, m))
                Dim den As Long = 0
                For n As Long = first To last
                    If CompanyCalendar.IsBd(cal, n) Then den += 1
                Next
                If den = 0 Then Throw Fail.Invalid(Nothing, "その月に営業日がありません", DatesTermsErrorCodes.NoBusinessDayInMonth)
                Dim numr As Long = 0
                For n As Long = a To b
                    If CompanyCalendar.IsBd(cal, n) Then numr += 1
                Next
                Return CLng(Num.RoundDiv(New BigInteger(amount) * numr, den, mode))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsProrateBusiness, New Object() {amount, fromDate, toDate, calendar, mode})
                Throw
            End Try
        End Function
    End Class

End Namespace
