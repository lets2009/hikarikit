Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が範囲外・比べる組が多すぎるときに投げる</summary>
    <Serializable>
    Public Class HikariKitDoitsuException
        Inherits ArgumentException

        ''' <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ Nothing。文面の先頭にも付く</summary>
        Public ReadOnly Property ErrorCode As String

        ''' <summary>例外を作る（errorCode は省略できる）</summary>
        Public Sub New(message As String, Optional errorCode As String = Nothing)
            MyBase.New(If(errorCode IsNot Nothing, "[" & errorCode & "] " & message, message))
            Me.ErrorCode = errorCode
        End Sub

        ''' <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        Public Overrides ReadOnly Property Message As String
            Get
                Return MileageTechno.HikariKit.ErrorLook.Text(Me, MyBase.Message)
            End Get
        End Property
    End Class

End Namespace
