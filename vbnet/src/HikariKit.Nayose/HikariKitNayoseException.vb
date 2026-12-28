Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Nayose

    ''' <summary>JP Hikari Kit 名寄せモジュールの例外。flags・corpMode が範囲外のときに投げる</summary>
    <Serializable>
    Public Class HikariKitNayoseException
        Inherits ArgumentException

        ''' <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ Nothing。文面の先頭にも付く</summary>
        Public ReadOnly Property ErrorCode As String

        ''' <summary>例外を作る（errorCode は省略できる）</summary>
        Public Sub New(message As String, Optional errorCode As String = Nothing)
            MyBase.New(If(errorCode IsNot Nothing, "[" & errorCode & "] " & message, message))
            Me.ErrorCode = errorCode
        End Sub
    End Class

End Namespace
