Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が範囲外・比べる組が多すぎるときに投げる</summary>
    <Serializable>
    Public Class HikariKitDoitsuException
        Inherits ArgumentException

        ''' <summary>例外を作る</summary>
        Public Sub New(message As String)
            MyBase.New(message)
        End Sub
    End Class

End Namespace
