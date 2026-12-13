Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Number

    ''' <summary>検査用数字を計算できない入力、整形できない番号（桁数違い・数字以外を含む など）</summary>
    <Serializable>
    Public Class HikariKitNumberException
        Inherits ArgumentException

        ''' <summary>例外を作る</summary>
        Public Sub New(message As String)
            MyBase.New(message)
        End Sub
    End Class

End Namespace
