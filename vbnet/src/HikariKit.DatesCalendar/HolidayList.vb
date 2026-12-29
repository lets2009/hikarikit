Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.DatesCalendar

    ''' <summary>祝日の一覧（関数 id <c>dates.holidays.list_year</c> ほか）。1955〜2099 年だけ（外は Range）</summary>
    Public NotInheritable Class HolidayList

        Private Sub New()
        End Sub

        Private Shared Function Rows(a As Long, b As Long) As List(Of String())
            Dim res As New List(Of String())()
            For n As Long = a To b
                Dim h As String = DateCore.HolidayName(n)
                If h IsNot Nothing Then
                    res.Add(New String() {DateCore.FmtDate(n), h})
                    If res.Count > DateCore.ListLimit Then Throw DateCore.RangeError("日付が範囲外です", DatesCalcErrorCodes.ListTooLong)
                End If
            Next
            Return res
        End Function

        ''' <summary>その年の祝日の表 [[YYYY-MM-DD, 名前], ...]（振替休日・国民の休日を含む）</summary>
        Public Shared Function ListYear(year As Integer) As List(Of String())
            Try
                If year < DateCore.HolMin OrElse year > DateCore.HolMax Then Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange)
                Return Rows(DateCore.ToOrd(year, 1, 1), DateCore.ToOrd(year, 12, 31))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookHolidaysListYear, New Object() {year})
                Throw
            End Try
        End Function

        ''' <summary>期間（両端を含む）の祝日の表。3,700 行を超えると Range</summary>
        Public Shared Function ListRange(fromDate As DateTime, toDate As DateTime) As List(Of String())
            Try
                Dim a As Integer = DateCore.OrdOf(fromDate)
                Dim b As Integer = DateCore.OrdOf(toDate)
                For Each n As Integer In New Integer() {a, b}
                    Dim y As Integer = DateCore.FromOrd(n).Year
                    If y < DateCore.HolMin OrElse y > DateCore.HolMax Then Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange)
                Next
                Return Rows(a, b)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookHolidaysListRange, New Object() {fromDate, toDate})
                Throw
            End Try
        End Function

        ''' <summary>その日より後の最初の祝日（[YYYY-MM-DD, 名前]）。2099 年を超えるなら Range</summary>
        Public Shared Function NextHoliday([date] As DateTime) As String()
            Try
                Dim n As Integer = DateCore.OrdOf([date])
                Dim y As Integer = DateCore.FromOrd(n).Year
                If y < DateCore.HolMin OrElse y > DateCore.HolMax Then Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange)
                Dim last As Long = DateCore.ToOrd(DateCore.HolMax, 12, 31)
                For c As Long = CLng(n) + 1 To last
                    Dim h As String = DateCore.HolidayName(c)
                    If h IsNot Nothing Then Return New String() {DateCore.FmtDate(c), h}
                Next
                Throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookHolidaysNextHoliday, New Object() {[date]})
                Throw
            End Try
        End Function

    End Class

End Namespace
