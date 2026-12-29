Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Dates

    ''' <summary>年齢・学年。時刻は無視する。</summary>
    Public NotInheritable Class Ages

        Private Sub New()
        End Sub

        ''' <summary>
        ''' 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
        ''' 基準日が生年月日より前なら Invalid。
        ''' </summary>
        Public Shared Function Age(birth As DateTime, [on] As DateTime) As Integer
            Dim lookBirth = birth
            Dim lookOn = [on]
            Try
                birth = birth.Date
                [on] = [on].Date
                If [on] < birth Then
                    Throw New HikariKitDateException(HikariKitDateErrorKind.Invalid, "基準日が生年月日より前です", DatesErrorCodes.BaseBeforeBirth)
                End If
                Dim a As Integer = [on].Year - birth.Year
                If [on].Month * 100 + [on].Day < birth.Month * 100 + birth.Day Then
                    a -= 1
                End If
                Return a
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookAgesAge, New Object() {lookBirth, lookOn})
                Throw
            End Try
        End Function

        ''' <summary>小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる</summary>
        Public Shared Function SchoolEntryYear(birth As DateTime) As Integer
            Try
                Dim md As Integer = birth.Month * 100 + birth.Day
                Return If(md <= 401, birth.Year + 6, birth.Year + 7)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DatesErrorCodes.LookAgesSchoolEntryYear, New Object() {birth})
                Throw
            End Try
        End Function

    End Class

End Namespace
