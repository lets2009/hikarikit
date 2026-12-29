Option Strict On
Option Explicit On
Option Infer On

Imports System.Text
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.CharEncoding

Namespace MileageTechno.HikariKit.Fixed

    ''' <summary>
    ''' 固定長の幅の部品（位置・長さは CP932 のバイトで数える。全角＝2・半角＝1）。
    ''' 文字の位置は「文字（コードポイント）の 0 始まり」。依存は文字コード（CP932 の表）
    ''' </summary>
    Friend NotInheritable Class Limits

        Private Sub New()
        End Sub

        ''' <summary>幅・レコードの長さの上限（バイト）</summary>
        Friend Const MaxWidth As Integer = 100000

        ''' <summary>項目の数の上限</summary>
        Friend Const MaxFields As Integer = 1000

        ''' <summary>1 文字の CP932 のバイト数。表せない文字は other 0 なら !INVALID@位置・ほかは other（1 か 2）</summary>
        Friend Shared Function W(c As Integer, other As Integer, pos As Integer) As Integer
            Dim wd As Integer? = Cp932.CharWidth(c)
            If Not wd.HasValue Then
                If other = 0 Then Throw Fail.Invalid(Num.Str(pos), "不正な値です", FixedErrorCodes.CharNotInCp932)
                Return other
            End If
            Return wd.Value
        End Function

        Friend Shared Sub OtherOk(other As Integer)
            If other < 0 OrElse other > 2 Then Throw Fail.Invalid(Nothing, "CP932 に無い文字の扱いが不正です", ComErrorCodes.BadEnum)
        End Sub

        Friend Shared Sub WidthArg(width As Long)
            If width < 0 Then Throw Fail.Invalid(Nothing, "幅が負です", FixedErrorCodes.BadWidth)
            If width > MaxWidth Then Throw Fail.Range("幅が大きすぎます", FixedErrorCodes.WidthTooLarge)
        End Sub

        Friend Shared Function ByteLength(cps As Integer(), other As Integer) As Long
            Dim n As Long = 0
            For i As Integer = 0 To cps.Length - 1
                n += W(cps(i), other, i)
            Next
            Return n
        End Function

        ''' <summary>width バイトに収まる先頭の文字数</summary>
        Friend Shared Function TruncateCount(cps As Integer(), width As Long, other As Integer) As Integer
            Dim tot As Long = 0
            For i As Integer = 0 To cps.Length - 1
                Dim wd As Integer = W(cps(i), other, i)
                If tot + wd > width Then Return i
                tot += wd
            Next
            Return cps.Length
        End Function
    End Class

    ''' <summary>文字列の幅（CP932 のバイト数）。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える</summary>
    Public NotInheritable Class Width

        Private Sub New()
        End Sub

        ''' <summary>CP932 に直したときのバイト数</summary>
        Public Shared Function ByteLength(s As String, other As Integer) As Long
            Try
                Limits.OtherOk(other)
                Return Limits.ByteLength(CodePoints.ToArray(s), other)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookWidthByteLength, New Object() {s, other})
                Throw
            End Try
        End Function

        ''' <summary>width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE</summary>
        Public Shared Function Fits(s As String, width As Long, other As Integer) As Boolean
            Try
                Limits.OtherOk(other)
                Limits.WidthArg(width)
                Return Limits.ByteLength(CodePoints.ToArray(s), other) <= width
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookWidthFits, New Object() {s, width, other})
                Throw
            End Try
        End Function

        ''' <summary>width バイトに収まる先頭の部分（全角を半分に切らない）</summary>
        Public Shared Function Truncate(s As String, width As Long, other As Integer) As String
            Try
                Limits.OtherOk(other)
                Limits.WidthArg(width)
                Dim cps As Integer() = CodePoints.ToArray(s)
                Return CodePoints.FromArray(cps, 0, Limits.TruncateCount(cps, width, other))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookWidthTruncate, New Object() {s, width, other})
                Throw
            End Try
        End Function
    End Class

End Namespace
