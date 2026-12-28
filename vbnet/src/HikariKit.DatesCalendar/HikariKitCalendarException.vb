Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports MileageTechno.HikariKit.DatesCalc

Namespace MileageTechno.HikariKit.DatesCalendar

    ''' <summary>
    ''' カレンダーの定義の誤り。<see cref="HikariKitLocatedDateException.Where"/> に場所（<c>yearly:2</c> や <c>weekly</c> など）が入る（無ければ Nothing）。
    ''' 実行役の取り決めでは <c>!INVALID@yearly:2</c> と書く。
    ''' </summary>
    <Serializable>
    Public Class HikariKitCalendarException
        Inherits HikariKitLocatedDateException

        ''' <summary>種類が Invalid の例外を作る</summary>
        Public Sub New(message As String, [where] As String, Optional errorCode As String = Nothing)
            MyBase.New(message, [where], errorCode)
        End Sub
    End Class

End Namespace
