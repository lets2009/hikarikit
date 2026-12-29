Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>拡充の新しいモジュールのエラーの種類（実行役では <c>!RANGE</c> などと書く）</summary>
    Public Enum HikariKitErrorKind
        ''' <summary>扱える範囲の外（金額・件数・日付など）</summary>
        Range
        ''' <summary>値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など）</summary>
        Invalid
        ''' <summary>文字列を読み取れない（書き方の誤り）</summary>
        Parse
        ''' <summary>表（table）の行の列の数が、関数の決まった形と違う（実行役では !PROTOCOL）</summary>
        Protocol
    End Enum

    ''' <summary>拡充の新しいモジュールの例外。<see cref="Kind"/> が種類、<see cref="Where"/> が場所（無ければ Nothing。空文字と区別する）</summary>
    <Serializable>
    Public Class HikariKitException
        Inherits Exception

        Private ReadOnly _kind As HikariKitErrorKind
        Private ReadOnly _where As String

        ''' <summary>エラーの種類</summary>
        Public ReadOnly Property Kind As HikariKitErrorKind
            Get
                Return _kind
            End Get
        End Property

        ''' <summary>場所（<c>!INVALID@場所</c> の場所）。無ければ Nothing</summary>
        Public ReadOnly Property [Where] As String
            Get
                Return _where
            End Get
        End Property

        ''' <summary>例外を作る（errorCode は省略できる）</summary>
        Public Sub New(kind As HikariKitErrorKind, message As String, [where] As String, Optional errorCode As String = Nothing)
            MyBase.New(If(errorCode IsNot Nothing, "[" & errorCode & "] " & message, message))
            _kind = kind
            _where = [where]
            Me.ErrorCode = errorCode
        End Sub

        ''' <summary>エラー番号（<c>HK-CSV-0001</c> など。一覧は docs/error-codes.md）。無ければ Nothing。文面の先頭にも付く</summary>
        Public ReadOnly Property ErrorCode As String

        ''' <summary>実行役の書き方（<c>!RANGE</c>・<c>!INVALID@spec</c> など）</summary>
        Public ReadOnly Property Code As String
            Get
                Return "!" & _kind.ToString().ToUpperInvariant() & If(_where IsNot Nothing, "@" & _where, "")
            End Get
        End Property

        ''' <summary>エラーの文（公開の関数の出入口で「（引数 名前: 形）」が付いていれば、それを含む）</summary>
        Public Overrides ReadOnly Property Message As String
            Get
                Return MileageTechno.HikariKit.ErrorLook.Text(Me, MyBase.Message)
            End Get
        End Property
    End Class

    ''' <summary>例外を作る小さな部品</summary>
    Public NotInheritable Class Fail

        Private Sub New()
        End Sub

        ''' <summary>範囲の外（場所は付けない）</summary>
        Public Shared Function Range(Optional message As String = "範囲の外です", Optional errorCode As String = Nothing) As HikariKitException
            Return New HikariKitException(HikariKitErrorKind.Range, message, Nothing, errorCode)
        End Function

        ''' <summary>不正な値（場所は Nothing か文字列）</summary>
        Public Shared Function Invalid(Optional [where] As String = Nothing, Optional message As String = "不正な値です", Optional errorCode As String = Nothing) As HikariKitException
            Return New HikariKitException(HikariKitErrorKind.Invalid,
                message & If(Not String.IsNullOrEmpty([where]), "（" & [where] & "）", ""), [where], errorCode)
        End Function

        ''' <summary>読み取れない</summary>
        Public Shared Function Parse(Optional message As String = "読み取れません", Optional [where] As String = Nothing, Optional errorCode As String = Nothing) As HikariKitException
            Return New HikariKitException(HikariKitErrorKind.Parse, message, [where], errorCode)
        End Function

        ''' <summary>表の列の数が違う（!PROTOCOL）</summary>
        Public Shared Function Shape(Optional message As String = "表の列の数が違います") As HikariKitException
            Return New HikariKitException(HikariKitErrorKind.Protocol, message, Nothing)
        End Function
    End Class

End Namespace
