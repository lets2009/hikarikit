Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Money

    ''' <summary>範囲外の金額・不正な税率や端数処理の指定</summary>
    <Serializable>
    Public Class HikariKitMoneyException
        Inherits ArgumentException

        ''' <summary>例外を作る</summary>
        Public Sub New(message As String)
            MyBase.New(message)
        End Sub
    End Class

End Namespace
