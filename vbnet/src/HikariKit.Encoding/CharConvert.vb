Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary>
    ''' 外字の置き換え表（<c>U+XXXX=U+YYYY,U+ZZZZ;…</c>）の適用。
    ''' 文字の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
    ''' （クラス名は <c>System.Convert</c> と紛れないよう <c>CharConvert</c> にした。関数 id は <c>encoding.convert.*</c>）
    ''' </summary>
    Public NotInheritable Class CharConvert

        Private Sub New()
        End Sub

        ''' <summary>置き換え表の項目数の上限</summary>
        Friend Const MaxMap As Integer = 10000
        Private Const HexDigits As String = "0123456789abcdefABCDEF"

        Private Shared Function ParseU(tok As String) As Long
            If Not tok.StartsWith("U+", System.StringComparison.Ordinal) Then Return -1
            Dim h As String = tok.Substring(2)
            If h.Length < 4 OrElse h.Length > 6 Then Return -1
            For Each c As Char In h
                If HexDigits.IndexOf(c) < 0 Then Return -1
            Next
            Dim v As Long = System.Convert.ToInt64(h, 16)
            If v > &H10FFFFL OrElse (v >= &HD800L AndAlso v <= &HDFFFL) Then Return -1
            Return v
        End Function

        ''' <summary>置き換え表 → {元の 1 文字: 置き換えの文字の並び}。誤りは !INVALID@map:何番目（1 始まり）</summary>
        Friend Shared Function ParseMap(m As String) As Dictionary(Of Integer, Integer())
            Dim o As New Dictionary(Of Integer, Integer())()
            If m.Length = 0 Then Return o
            Dim items As String() = m.Split(";"c)
            If items.Length > MaxMap Then Throw Fail.Range("置き換え表の項目が多すぎます", EncodingErrorCodes.TableTooLarge)
            For n As Integer = 1 To items.Length
                Dim item As String = items(n - 1)
                Dim wh As String = "map:" & Num.Str(n)
                Dim eq As Integer = item.IndexOf("="c)
                If eq < 0 Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadReplaceTable)
                Dim left As String = item.Substring(0, eq)
                Dim right As String = item.Substring(eq + 1)
                Dim src As Long = ParseU(left)
                If src < 0 Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadReplaceTable)
                Dim dst As New List(Of Integer)()
                If right.Length <> 0 Then
                    For Each tok As String In right.Split(","c)
                        Dim v As Long = ParseU(tok)
                        If v < 0 Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadReplaceTable)
                        dst.Add(CInt(v))
                    Next
                End If
                If dst.Count > 8 OrElse o.ContainsKey(CInt(src)) Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadReplaceTable)
                o(CInt(src)) = dst.ToArray()
            Next
            Return o
        End Function

        ''' <summary>置き換え表（<c>U+301C=U+FF5E</c> を <c>;</c> でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目</summary>
        Public Shared Function ApplyReplaceTable(s As String, replaceMap As String) As String
            Try
                Dim mp As Dictionary(Of Integer, Integer()) = ParseMap(replaceMap)
                Dim sb As New StringBuilder()
                For Each c As Integer In CodePoints.ToArray(s)
                    Dim r As Integer() = Nothing
                    If mp.TryGetValue(c, r) Then
                        For Each x As Integer In r
                            sb.Append(CodePoints.ToStr(x))
                        Next
                    Else
                        sb.Append(CodePoints.ToStr(c))
                    End If
                Next
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookConvertApplyReplaceTable, New Object() {s, replaceMap})
                Throw
            End Try
        End Function
    End Class

End Namespace
