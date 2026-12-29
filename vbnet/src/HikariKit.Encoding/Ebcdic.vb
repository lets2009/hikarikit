Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary>
    ''' IBM の EBCDIC。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。
    ''' 漢字混在の表はシフトコード（0E で入り 0F で戻る）。表は埋め込み（実行時に data/ は読まない）
    ''' </summary>
    Public NotInheritable Class Ebcdic

        Private Sub New()
        End Sub

        ''' <summary>文字列 → EBCDIC のバイト列。onError 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす</summary>
        Public Shared Function Encode(s As String, ccsid As Integer, onError As Integer) As Byte()
            Try
                Dim c As Codec = Codec.Ebcdic(ccsid)
                If onError < 0 OrElse onError > 2 Then Throw Fail.Invalid(Nothing, "変換できない文字の扱いが不正です", ComErrorCodes.BadEnum)
                Return c.Encode(CodePoints.ToArray(s), onError)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicEncode, New Object() {s, ccsid, onError})
                Throw
            End Try
        End Function

        ''' <summary>EBCDIC のバイト列 → 文字列。onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす</summary>
        Public Shared Function Decode(data As Byte(), ccsid As Integer, onError As Integer) As String
            Try
                Dim c As Codec = Codec.Ebcdic(ccsid)
                If onError < 0 OrElse onError > 2 Then Throw Fail.Invalid(Nothing, "読めないバイトの扱いが不正です", ComErrorCodes.BadEnum)
                Return c.Decode(data, onError)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicDecode, New Object() {data, ccsid, onError})
                Throw
            End Try
        End Function

        ''' <summary>変換できない最初の文字の位置。無ければ −1</summary>
        Public Shared Function FindUnconvertible(s As String, ccsid As Integer) As Long
            Try
                Return Codec.Ebcdic(ccsid).FindUnconvertible(CodePoints.ToArray(s))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicFindUnconvertible, New Object() {s, ccsid})
                Throw
            End Try
        End Function

        ''' <summary>EBCDIC として読めるか（シフトの閉じ忘れも誤り）</summary>
        Public Shared Function IsValid(data As Byte(), ccsid As Integer) As Boolean
            Try
                Dim c As Codec = Codec.Ebcdic(ccsid)
                Try
                    c.Decode(data, 0)
                    Return True
                Catch ex As HikariKitException
                    Return False
                End Try
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookEbcdicIsValid, New Object() {data, ccsid})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>
    ''' 利用者の変換表（JEF・KEIS・JIPS などを利用者が渡す）。書き方: <c>so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1</c>
    ''' （s: は 1 バイト・d: は 2 バイト。<c>|1</c> は Unicode→バイトだけ・<c>|3</c> はバイト→Unicode だけ。省略は往復）。誤りは !INVALID@table:何番目
    ''' </summary>
    Public NotInheritable Class Custom

        Private Sub New()
        End Sub

        ''' <summary>表を読んで検査し、変換の項目数（so・si を除く）を返す</summary>
        Public Shared Function CheckTable(table As String) As Long
            Try
                Codec.ParseCustom(table)
                Dim n As Long = 0
                If table.Length <> 0 Then
                    For Each it As String In table.Split(";"c)
                        If Not it.StartsWith("so=", StringComparison.Ordinal) AndAlso Not it.StartsWith("si=", StringComparison.Ordinal) Then n += 1
                    Next
                End If
                Return n
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookCustomCheckTable, New Object() {table})
                Throw
            End Try
        End Function

        ''' <summary>文字列 → バイト列。onError 0 エラー・1 代わりの文字（3F）・2 読み飛ばす</summary>
        Public Shared Function Encode(s As String, table As String, onError As Integer) As Byte()
            Try
                Dim c As Codec = Codec.ParseCustom(table)
                If onError < 0 OrElse onError > 2 Then Throw Fail.Invalid(Nothing, "変換できない文字の扱いが不正です", ComErrorCodes.BadEnum)
                Return c.Encode(CodePoints.ToArray(s), onError)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookCustomEncode, New Object() {s, table, onError})
                Throw
            End Try
        End Function

        ''' <summary>バイト列 → 文字列。onError 0 エラー・1 U+FFFD・2 読み飛ばす</summary>
        Public Shared Function Decode(data As Byte(), table As String, onError As Integer) As String
            Try
                Dim c As Codec = Codec.ParseCustom(table)
                If onError < 0 OrElse onError > 2 Then Throw Fail.Invalid(Nothing, "読めないバイトの扱いが不正です", ComErrorCodes.BadEnum)
                Return c.Decode(data, onError)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookCustomDecode, New Object() {data, table, onError})
                Throw
            End Try
        End Function
    End Class

End Namespace
