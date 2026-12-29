Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports System.Runtime.InteropServices
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary>UTF-8（厳密。最短形のみ・サロゲート・U+10FFFF 超は不可）</summary>
    Public NotInheritable Class Utf8

        Private Sub New()
        End Sub

        Private Shared Function Decode0(d As Byte()) As String
            Dim sb As New StringBuilder()
            Dim i As Integer = 0
            Dim n As Integer = d.Length
            While i < n
                Dim b As Integer = d(i)
                If b < &H80 Then
                    sb.Append(ChrW(b))
                    i += 1
                    Continue While
                End If
                Dim need As Integer = 0
                Dim lo As Integer = 0
                Dim hi As Integer = 0
                If b >= &HC2 AndAlso b <= &HDF Then
                    need = 1
                    lo = &H80
                    hi = &HBF
                ElseIf b = &HE0 Then
                    need = 2
                    lo = &HA0
                    hi = &HBF
                ElseIf (b >= &HE1 AndAlso b <= &HEC) OrElse b = &HEE OrElse b = &HEF Then
                    need = 2
                    lo = &H80
                    hi = &HBF
                ElseIf b = &HED Then
                    need = 2
                    lo = &H80
                    hi = &H9F
                ElseIf b = &HF0 Then
                    need = 3
                    lo = &H90
                    hi = &HBF
                ElseIf b >= &HF1 AndAlso b <= &HF3 Then
                    need = 3
                    lo = &H80
                    hi = &HBF
                ElseIf b = &HF4 Then
                    need = 3
                    lo = &H80
                    hi = &H8F
                Else
                    Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8)
                End If
                If i + need >= n Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8)
                If d(i + 1) < lo OrElse d(i + 1) > hi Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8)
                For k As Integer = 2 To need
                    If d(i + k) < &H80 OrElse d(i + k) > &HBF Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf8)
                Next
                Dim o As Integer
                If need = 1 Then
                    o = ((b And &H1F) << 6) Or (CInt(d(i + 1)) And &H3F)
                ElseIf need = 2 Then
                    o = ((b And &HF) << 12) Or ((CInt(d(i + 1)) And &H3F) << 6) Or (CInt(d(i + 2)) And &H3F)
                Else
                    o = ((b And &H7) << 18) Or ((CInt(d(i + 1)) And &H3F) << 12) Or ((CInt(d(i + 2)) And &H3F) << 6) Or (CInt(d(i + 3)) And &H3F)
                End If
                sb.Append(CodePoints.ToStr(o))
                i += need + 1
            End While
            Return sb.ToString()
        End Function

        ''' <summary>文字列 → UTF-8 のバイト列（BOM は付けない）</summary>
        Public Shared Function Encode(s As String) As Byte()
            Dim o As New List(Of Byte)()
            For Each c As Integer In CodePoints.ToArray(s)
                If c < &H80 Then
                    o.Add(CByte(c And &HFF))
                ElseIf c < &H800 Then
                    o.Add(CByte((&HC0 Or (c >> 6)) And &HFF))
                    o.Add(CByte((&H80 Or (c And &H3F)) And &HFF))
                ElseIf c < &H10000 Then
                    o.Add(CByte((&HE0 Or (c >> 12)) And &HFF))
                    o.Add(CByte((&H80 Or ((c >> 6) And &H3F)) And &HFF))
                    o.Add(CByte((&H80 Or (c And &H3F)) And &HFF))
                Else
                    o.Add(CByte((&HF0 Or (c >> 18)) And &HFF))
                    o.Add(CByte((&H80 Or ((c >> 12) And &H3F)) And &HFF))
                    o.Add(CByte((&H80 Or ((c >> 6) And &H3F)) And &HFF))
                    o.Add(CByte((&H80 Or (c And &H3F)) And &HFF))
                End If
            Next
            Return o.ToArray()
        End Function

        ''' <summary>UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す</summary>
        Public Shared Function Decode(data As Byte()) As String
            Try
                Return Decode0(data)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookUtf8Decode, New Object() {data})
                Throw
            End Try
        End Function

        ''' <summary>UTF-8 として正しいか</summary>
        Public Shared Function IsValid(data As Byte()) As Boolean
            Try
                Decode0(data)
                Return True
            Catch ex As HikariKitException
                Return False
            End Try
        End Function
    End Class

    ''' <summary>UTF-16。endian 0 ビッグ・1 リトル（Decode だけ 2 は先頭の BOM で判定）</summary>
    Public NotInheritable Class Utf16

        Private Sub New()
        End Sub

        ''' <summary>文字列 → UTF-16 のバイト列。bom が true なら先頭に BOM（U+FEFF）を付ける</summary>
        Public Shared Function Encode(s As String, endian As Integer, bom As Boolean) As Byte()
            Try
                If endian <> 0 AndAlso endian <> 1 Then Throw Fail.Invalid(Nothing, "バイト順が不正です", ComErrorCodes.BadEnum)
                Dim units As New List(Of Integer)()
                If bom Then units.Add(&HFEFF)
                For Each c0 As Integer In CodePoints.ToArray(s)
                    Dim c As Integer = c0
                    If c >= &H10000 Then
                        c -= &H10000
                        units.Add(&HD800 Or (c >> 10))
                        units.Add(&HDC00 Or (c And &H3FF))
                    Else
                        units.Add(c)
                    End If
                Next
                Dim o As New List(Of Byte)()
                For Each u As Integer In units
                    If endian = 0 Then
                        o.Add(CByte((u >> 8) And &HFF))
                        o.Add(CByte(u And &HFF))
                    Else
                        o.Add(CByte(u And &HFF))
                        o.Add(CByte((u >> 8) And &HFF))
                    End If
                Next
                Return o.ToArray()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookUtf16Encode, New Object() {s, endian, bom})
                Throw
            End Try
        End Function

        ''' <summary>
        ''' UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
        ''' endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）
        ''' </summary>
        Public Shared Function Decode(data As Byte(), endian As Integer) As String
            Dim lookEndian = endian
            Try
                If endian < 0 OrElse endian > 2 Then Throw Fail.Invalid(Nothing, "バイト順が不正です", ComErrorCodes.BadEnum)
                Dim d As Byte() = data
                Dim start As Integer = 0
                If endian = 2 Then
                    If d.Length >= 2 AndAlso d(0) = &HFE AndAlso d(1) = &HFF Then
                        endian = 0
                    ElseIf d.Length >= 2 AndAlso d(0) = &HFF AndAlso d(1) = &HFE Then
                        endian = 1
                    Else
                        Throw Fail.Invalid("0", "不正な値です", EncodingErrorCodes.NoBom)
                    End If
                    start = 2
                End If
                Dim sb As New StringBuilder()
                Dim i As Integer = start
                Dim n As Integer = d.Length
                While i < n
                    If i + 1 >= n Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16)
                    Dim u As Integer = If(endian = 0, (CInt(d(i)) << 8) Or CInt(d(i + 1)), (CInt(d(i + 1)) << 8) Or CInt(d(i)))
                    If u >= &HD800 AndAlso u <= &HDBFF Then
                        If i + 3 >= n Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16)
                        Dim v As Integer = If(endian = 0, (CInt(d(i + 2)) << 8) Or CInt(d(i + 3)), (CInt(d(i + 3)) << 8) Or CInt(d(i + 2)))
                        If v < &HDC00 OrElse v > &HDFFF Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16)
                        sb.Append(CodePoints.ToStr(&H10000 + ((u - &HD800) << 10) + (v - &HDC00)))
                        i += 4
                    ElseIf u >= &HDC00 AndAlso u <= &HDFFF Then
                        Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.BadUtf16)
                    Else
                        sb.Append(ChrW(u))
                        i += 2
                    End If
                End While
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, EncodingErrorCodes.LookUtf16Decode, New Object() {data, lookEndian})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>バイト列の先頭の BOM</summary>
    Public NotInheritable Class Bom

        Private Sub New()
        End Sub

        Private Shared Function Starts(d As Byte(), ParamArray p As Integer()) As Boolean
            If d.Length < p.Length Then Return False
            For i As Integer = 0 To p.Length - 1
                If d(i) <> p(i) Then Return False
            Next
            Return True
        End Function

        Private Shared Function Kind(d As Byte(), <Out> ByRef len As Integer) As String
            If Starts(d, &HEF, &HBB, &HBF) Then
                len = 3
                Return "utf8"
            End If
            If Starts(d, &HFF, &HFE, &H0, &H0) Then
                len = 4
                Return "utf32le"
            End If
            If Starts(d, &H0, &H0, &HFE, &HFF) Then
                len = 4
                Return "utf32be"
            End If
            If Starts(d, &HFF, &HFE) Then
                len = 2
                Return "utf16le"
            End If
            If Starts(d, &HFE, &HFF) Then
                len = 2
                Return "utf16be"
            End If
            len = 0
            Return "none"
        End Function

        ''' <summary>BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none</summary>
        Public Shared Function Detect(data As Byte()) As String
            Dim len As Integer
            Return Kind(data, len)
        End Function

        ''' <summary>先頭の BOM を取り除く（無ければそのまま）</summary>
        Public Shared Function Strip(data As Byte()) As Byte()
            Dim len As Integer
            Kind(data, len)
            Dim r(data.Length - len - 1) As Byte
            System.Array.Copy(data, len, r, 0, r.Length)
            Return r
        End Function
    End Class

End Namespace
