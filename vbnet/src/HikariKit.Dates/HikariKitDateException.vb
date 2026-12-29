Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Dates

    ''' <summary>原因の種類（C 版のエラー番号と対応）</summary>
    Public Enum HikariKitDateErrorKind
        ''' <summary>対応範囲の外（C 版 UF_ERR_RANGE）</summary>
        Range
        ''' <summary>存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID）</summary>
        Invalid
        ''' <summary>文字列を読み取れない（C 版 UF_ERR_PARSE）</summary>
        Parse
    End Enum

    ''' <summary>JP Hikari Kit 日付モジュールの例外。<see cref="Kind"/> で原因の種類が分かる。</summary>
    <Serializable>
    Public Class HikariKitDateException
        Inherits ArgumentException

        Private ReadOnly _kind As HikariKitDateErrorKind

        ''' <summary>原因の種類</summary>
        Public ReadOnly Property Kind As HikariKitDateErrorKind
            Get
                Return _kind
            End Get
        End Property

        ''' <summary>エラー番号（<c>HK-LAW-0012</c> など。一覧は docs/error-codes.md）。無ければ Nothing。文面の先頭にも付く</summary>
        Public ReadOnly Property ErrorCode As String

        ''' <summary>例外を作る（errorCode は省略できる）</summary>
        Public Sub New(kind As HikariKitDateErrorKind, message As String, Optional errorCode As String = Nothing)
            MyBase.New(If(errorCode IsNot Nothing, "[" & errorCode & "] " & message, message))
            Me.ErrorCode = errorCode
            _kind = kind
        End Sub

        ''' <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        Public Overrides ReadOnly Property Message As String
            Get
                Return MileageTechno.HikariKit.ErrorLook.Text(Me, MyBase.Message)
            End Get
        End Property
    End Class

End Namespace
