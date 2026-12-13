Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Nayose

    ''' <summary>JP Hikari Kit 名寄せモジュールの例外。flags・corpMode が範囲外のときに投げる</summary>
    <Serializable>
    Public Class HikariKitNayoseException
        Inherits ArgumentException

        ''' <summary>例外を作る</summary>
        Public Sub New(message As String)
            MyBase.New(message)
        End Sub
    End Class

End Namespace
