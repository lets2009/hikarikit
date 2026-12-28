Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.DatesCalc

    ''' <summary>
    ''' 場所（定義のどの部分か）つきの日付の誤り。<see cref="HikariKitDateException"/> の一種で、<see cref="Where"/> に場所が入る。
    ''' 会社のカレンダーの定義の誤り（<c>HikariKitCalendarException</c>）の土台。
    ''' </summary>
    <Serializable>
    Public Class HikariKitLocatedDateException
        Inherits HikariKitDateException

        Private ReadOnly _where As String

        ''' <summary>誤りの場所（<c>yearly:2</c> や <c>weekly</c> など）。無ければ Nothing</summary>
        Public ReadOnly Property [Where] As String
            Get
                Return _where
            End Get
        End Property

        ''' <summary>例外を作る</summary>
        Public Sub New(kind As HikariKitDateErrorKind, message As String, [where] As String, Optional errorCode As String = Nothing)
            MyBase.New(kind, message, errorCode)
            _where = [where]
        End Sub

        ''' <summary>種類が Invalid の例外を作る</summary>
        Public Sub New(message As String, [where] As String, Optional errorCode As String = Nothing)
            Me.New(HikariKitDateErrorKind.Invalid, message, [where], errorCode)
        End Sub
    End Class

End Namespace
