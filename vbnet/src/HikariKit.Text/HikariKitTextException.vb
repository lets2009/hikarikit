Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Text

    ''' <summary>
    ''' JP Hikari Kit 文字モジュールの例外。
    ''' <see cref="Index"/> で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
    ''' </summary>
    <Serializable>
    Public Class HikariKitTextException
        Inherits ArgumentException

        Private ReadOnly _index As Integer

        ''' <summary>変換できなかった文字の位置（コードポイント単位・0 始まり）</summary>
        Public ReadOnly Property Index As Integer
            Get
                Return _index
            End Get
        End Property

        ''' <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ Nothing。文面の先頭にも付く</summary>
        Public ReadOnly Property ErrorCode As String

        ''' <summary>例外を作る（errorCode は省略できる）</summary>
        Public Sub New(index As Integer, message As String, Optional errorCode As String = Nothing)
            MyBase.New(If(errorCode IsNot Nothing, "[" & errorCode & "] " & message, message))
            Me.ErrorCode = errorCode
            _index = index
        End Sub

        ''' <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        Public Overrides ReadOnly Property Message As String
            Get
                Return MileageTechno.HikariKit.ErrorLook.Text(Me, MyBase.Message)
            End Get
        End Property
    End Class

End Namespace
