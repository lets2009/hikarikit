Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>
    ''' spec（<c>名前=値;名前=値</c>）の読み取り結果。決まり:
    ''' 空の文字列は空の指定。要素は <c>;</c> で区切る。空の要素（<c>;;</c>・末尾の <c>;</c>）は読み飛ばす。空白は取り除かない（値の一部）。
    ''' <c>=</c> の無い要素・名前が空の要素は <c>!INVALID@spec</c>。知らない名前・同じ名前が 2 回は <c>!INVALID@名前</c>。
    ''' 値の誤り・必須の名前が無いときは <c>!INVALID@名前</c>。数は ASCII の数字だけ。
    ''' </summary>
    Public NotInheritable Class Spec

        Private ReadOnly _values As New Dictionary(Of String, String)(StringComparer.Ordinal)
        Private ReadOnly _names As New List(Of String)()

        Private Sub New()
        End Sub

        ''' <summary>spec を読む（allowed は受ける名前、required は必須の名前）</summary>
        Public Shared Function Parse(text As String, allowed As IEnumerable(Of String), Optional required As IEnumerable(Of String) = Nothing, Optional [where] As String = "spec") As Spec
            Dim ok As New HashSet(Of String)(allowed, StringComparer.Ordinal)
            Dim sp As New Spec()
            If Not String.IsNullOrEmpty(text) Then
                For Each part As String In text.Split(";"c)
                    If part.Length = 0 Then Continue For
                    Dim eq As Integer = part.IndexOf("="c)
                    If eq <= 0 Then Throw Fail.Invalid([where], "spec の書き方が不正です", BizcoreErrorCodes.SpecSyntax)
                    Dim name As String = part.Substring(0, eq)
                    If Not ok.Contains(name) OrElse sp._values.ContainsKey(name) Then Throw Fail.Invalid(name, "spec の名前が不正です", BizcoreErrorCodes.SpecUnknownName)
                    sp._values(name) = part.Substring(eq + 1)
                    sp._names.Add(name)
                Next
            End If
            If required IsNot Nothing Then
                For Each name As String In required
                    If Not sp._values.ContainsKey(name) Then Throw Fail.Invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SpecMissingName)
                Next
            End If
            Return sp
        End Function

        ''' <summary>書いた順の名前</summary>
        Public ReadOnly Property Names As IList(Of String)
            Get
                Return _names
            End Get
        End Property

        ''' <summary>その名前があるか</summary>
        Public Function Has(name As String) As Boolean
            Return _values.ContainsKey(name)
        End Function

        ''' <summary>値の文字列（無ければ Nothing）</summary>
        Public Function [Get](name As String) As String
            Dim v As String = Nothing
            Return If(_values.TryGetValue(name, v), v, Nothing)
        End Function

        ''' <summary>値の文字列。無ければ !INVALID@名前</summary>
        Public Function Str(name As String) As String
            Dim v As String = Nothing
            If Not _values.TryGetValue(name, v) Then Throw Fail.Invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SpecMissingName)
            Return v
        End Function

        ''' <summary>整数。無ければ !INVALID@名前。形・範囲の誤りは !INVALID@名前（rangeIsError なら hi を超えたときだけ !RANGE）</summary>
        Public Function [Int](name As String, Optional lo As Long? = Nothing, Optional hi As Long? = Nothing, Optional rangeIsError As Boolean = False) As Long
            Return Num.ParseAsciiInt(Str(name), lo, hi, name, rangeIsError)
        End Function

        ''' <summary>整数。無ければ deflt</summary>
        Public Function IntOr(name As String, deflt As Long, Optional lo As Long? = Nothing, Optional hi As Long? = Nothing, Optional rangeIsError As Boolean = False) As Long
            If Not _values.ContainsKey(name) Then Return deflt
            Return [Int](name, lo, hi, rangeIsError)
        End Function
    End Class

End Namespace
