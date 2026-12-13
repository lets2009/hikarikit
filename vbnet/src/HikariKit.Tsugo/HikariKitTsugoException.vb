Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Tsugo

    ''' <summary>JP Hikari Kit 突合モジュールの例外。spec が不正・列が範囲外・金額が範囲外のときに投げる</summary>
    <Serializable>
    Public Class HikariKitTsugoException
        Inherits ArgumentException

        ''' <summary>例外を作る</summary>
        Public Sub New(message As String)
            MyBase.New(message)
        End Sub
    End Class

End Namespace
