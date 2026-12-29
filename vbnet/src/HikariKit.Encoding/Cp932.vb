Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary><see cref="Cp932.DecodeAt"/> の結果（1 文字と使ったバイト数）</summary>
    Public NotInheritable Class Cp932Char

        Private ReadOnly _text As String
        Private ReadOnly _length As Integer

        ''' <summary>読んだ 1 文字。読めないときは null</summary>
        Public ReadOnly Property Text As String
            Get
                Return _text
            End Get
        End Property

        ''' <summary>使うバイト数（読めないときは読み飛ばす長さ）</summary>
        Public ReadOnly Property Length As Integer
            Get
                Return _length
            End Get
        End Property

        Friend Sub New(text As String, length As Integer)
            _text = text
            _length = length
        End Sub
    End Class

    ''' <summary>CP932（Windows の Shift_JIS）。同じ字が複数のコードに当たるときは Windows と同じ（髙=FBFC・①=8740）</summary>
    Public NotInheritable Class Cp932

        Private Sub New()
        End Sub

        ''' <summary>置き換えたあとの (元の位置, 文字) の並び</summary>
        Private Shared Sub Pieces(cps As Integer(), mp As Dictionary(Of Integer, Integer()), pos As List(Of Integer), chars As List(Of Integer))
            For i As Integer = 0 To cps.Length - 1
                Dim r As Integer() = Nothing
                If Not mp.TryGetValue(cps(i), r) Then
                    pos.Add(i)
                    chars.Add(cps(i))
                Else
                    For Each rc As Integer In r
                        pos.Add(i)
                        chars.Add(rc)
                    Next
                End If
            Next
        End Sub

        ''' <summary>文字列 → CP932 のバイト列（置き換え表なし）</summary>
        Public Shared Function Encode(s As String, onError As Integer) As Byte()
            Return Encode(s, onError, "")
        End Function

        ''' <summary>
        ''' 文字列 → CP932 のバイト列。置き換え表を先に適用する。
        ''' onError（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす
        ''' </summary>
        Public Shared Function Encode(s As String, onError As Integer, replaceMap As String) As Byte()
            Try
                If onError < 0 OrElse onError > 3 Then Throw Fail.Invalid(Nothing, "変換できない文字の扱いが不正です", ComErrorCodes.BadEnum)
                Dim mp As Dictionary(Of Integer, Integer()) = CharConvert.ParseMap(replaceMap)
                Dim pos As New List(Of Integer)()
                Dim chars As New List(Of Integer)()
                Pieces(CodePoints.ToArray(s), mp, pos, chars)
                Dim o As New List(Of Byte)()
                For k As Integer = 0 To chars.Count - 1
                    Dim b As Byte() = Cp932Table.EncodeChar(chars(k))
                    If b Is Nothing Then
                        If onError = 0 Then Throw Fail.Invalid(Num.Str(pos(k)), "不正な値です", EncodingErrorCodes.CharNotConvertible)
                        If onError = 1 Then
                            b = New Byte() {&H3F}
                        ElseIf onError = 2 Then
                            b = Cp932Table.EncodeChar(&H3013)
                        Else
                            Continue For
                        End If
                    End If
                    o.AddRange(b)
                Next
                Return o.ToArray()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookCp932Encode, New Object() {s, onError, replaceMap})
                Throw
            End Try
        End Function

        ''' <summary>CP932 に変換できない最初の文字の位置（置き換え表なし）。無ければ −1</summary>
        Public Shared Function FindUnconvertible(s As String) As Long
            Return FindUnconvertible(s, "")
        End Function

        ''' <summary>CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ −1</summary>
        Public Shared Function FindUnconvertible(s As String, replaceMap As String) As Long
            Try
                Dim mp As Dictionary(Of Integer, Integer()) = CharConvert.ParseMap(replaceMap)
                Dim pos As New List(Of Integer)()
                Dim chars As New List(Of Integer)()
                Pieces(CodePoints.ToArray(s), mp, pos, chars)
                For k As Integer = 0 To chars.Count - 1
                    If Cp932Table.EncodeChar(chars(k)) Is Nothing Then Return pos(k)
                Next
                Return -1
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookCp932FindUnconvertible, New Object() {s, replaceMap})
                Throw
            End Try
        End Function

        ''' <summary>CP932 のバイト列 → 文字列。onError（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす</summary>
        Public Shared Function Decode(data As Byte(), onError As Integer) As String
            Try
                If onError < 0 OrElse onError > 2 Then Throw Fail.Invalid(Nothing, "読めないバイトの扱いが不正です", ComErrorCodes.BadEnum)
                Dim sb As New StringBuilder()
                Dim i As Integer = 0
                While i < data.Length
                    Dim n As Integer
                    Dim c As Integer = Cp932Table.DecodeAt(data, i, n)
                    If c < 0 Then
                        If onError = 0 Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadBytes)
                        If onError = 1 Then sb.Append(ChrW(&HFFFD))
                    Else
                        sb.Append(ChrW(c))
                    End If
                    i += n
                End While
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookCp932Decode, New Object() {data, onError})
                Throw
            End Try
        End Function

        Private Shared Function OneChar(ch As String) As Integer
            Dim cps As Integer() = CodePoints.ToArray(ch)
            If cps.Length <> 1 Then Throw Fail.Invalid(Nothing, "1 文字ではありません", EncodingErrorCodes.CharNotConvertible)
            Return cps(0)
        End Function

        ' ---- 固定長・文字の検査が使う 1 文字の部品

        ''' <summary>1 文字 → CP932 のバイト列（表せなければ null）。ch は 1 文字（コードポイント）</summary>
        Public Shared Function EncodeChar(ch As String) As Byte()
            Return Cp932Table.EncodeChar(OneChar(ch))
        End Function

        ''' <summary>1 文字（コードポイント）→ CP932 のバイト列（表せなければ null）</summary>
        Public Shared Function EncodeChar(codePoint As Integer) As Byte()
            Return Cp932Table.EncodeChar(codePoint)
        End Function

        ''' <summary>1 文字の CP932 のバイト数（1 か 2）。表せない文字は null</summary>
        Public Shared Function CharWidth(ch As String) As Integer?
            Return CharWidth(OneChar(ch))
        End Function

        ''' <summary>1 文字（コードポイント）の CP932 のバイト数（1 か 2）。表せない文字は null</summary>
        Public Shared Function CharWidth(codePoint As Integer) As Integer?
            Dim w As Integer = Cp932Table.Width(codePoint)
            If w = 0 Then Return Nothing
            Return w
        End Function

        ''' <summary>data[index..] の先頭の 1 文字。Text が null なら読めない（Length は読み飛ばす長さ）</summary>
        Public Shared Function DecodeAt(data As Byte(), index As Integer) As Cp932Char
            If index < 0 OrElse index >= data.Length Then Throw Fail.Invalid(Nothing, "位置が範囲の外です", EncodingErrorCodes.BadBytes)
            Dim n As Integer
            Dim c As Integer = Cp932Table.DecodeAt(data, index, n)
            Return New Cp932Char(If(c < 0, Nothing, ChrW(c).ToString()), n)
        End Function
    End Class

End Namespace
