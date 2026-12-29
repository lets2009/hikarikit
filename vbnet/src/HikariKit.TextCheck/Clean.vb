Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.TextCheck

    ''' <summary>文字の整え。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部</summary>
    Public NotInheritable Class Clean

        Private Sub New()
        End Sub

        Private Shared ReadOnly BomChar As Char = ChrW(&HFEFF)

        Private Shared ReadOnly WsSpaces As New HashSet(Of Integer)(New Integer() {&H20, &H3000, &HA0, &H9})
        Private Shared ReadOnly WsAll As HashSet(Of Integer) = MakeWsAll()

        Private Shared Function MakeWsAll() As HashSet(Of Integer)
            Dim h As New HashSet(Of Integer)(New Integer() {&H9, &HA, &HB, &HC, &HD, &H20, &H85, &HA0, &H1680, &H2028, &H2029, &H202F, &H205F, &H3000})
            For i As Integer = &H2000 To &H200A
                h.Add(i)
            Next
            Return h
        End Function

        Private Shared Function Ws(scope As Integer) As HashSet(Of Integer)
            If scope = 0 Then Return WsSpaces
            If scope = 1 Then Return WsAll
            Throw Fail.Invalid(Nothing, "空白の範囲の番号が不正です", ComErrorCodes.BadEnum)
        End Function

        Private Shared Function Cu(c As Char) As Integer
            Return AscW(c) And &HFFFF
        End Function

        ''' <summary>前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ</summary>
        Public Shared Function Trim(s As String, scope As Integer, mode As Integer) As String
            Try
                Dim wss As HashSet(Of Integer) = Ws(scope)
                If mode < 0 OrElse mode > 2 Then Throw Fail.Invalid(Nothing, "取り除く側の番号が不正です", ComErrorCodes.BadEnum)
                Dim a As Integer = 0
                Dim b As Integer = s.Length
                If mode = 0 OrElse mode = 1 Then
                    While a < b AndAlso wss.Contains(Cu(s(a)))
                        a += 1
                    End While
                End If
                If mode = 0 OrElse mode = 2 Then
                    While b > a AndAlso wss.Contains(Cu(s(b - 1)))
                        b -= 1
                    End While
                End If
                Return s.Substring(a, b - a)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanTrim, New Object() {s, scope, mode})
                Throw
            End Try
        End Function

        ''' <summary>空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す</summary>
        Public Shared Function SqueezeSpaces(s As String, scope As Integer, keep As Integer) As String
            Try
                Dim wss As HashSet(Of Integer) = Ws(scope)
                If keep <> 0 AndAlso keep <> 1 Then Throw Fail.Invalid(Nothing, "残し方の番号が不正です", ComErrorCodes.BadEnum)
                Dim o As New StringBuilder()
                Dim i As Integer = 0
                While i < s.Length
                    If wss.Contains(Cu(s(i))) Then
                        Dim j As Integer = i
                        While j < s.Length AndAlso wss.Contains(Cu(s(j)))
                            j += 1
                        End While
                        o.Append(If(keep = 0, " "c, s(i)))
                        i = j
                    Else
                        o.Append(s(i))
                        i += 1
                    End If
                End While
                Return o.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanSqueezeSpaces, New Object() {s, scope, keep})
                Throw
            End Try
        End Function

        ''' <summary>CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない</summary>
        Public Shared Function NormalizeNewline(s As String, style As Integer) As String
            Try
                If style < 0 OrElse style > 2 Then Throw Fail.Invalid(Nothing, "改行の番号が不正です", ComErrorCodes.BadEnum)
                Dim nl As String = If(style = 0, ChrW(13) & ChrW(10), If(style = 1, ChrW(10).ToString(), ChrW(13).ToString()))
                Dim o As New StringBuilder()
                Dim i As Integer = 0
                While i < s.Length
                    Dim c As Char = s(i)
                    If c = ChrW(13) Then
                        o.Append(nl)
                        i += If(i + 1 < s.Length AndAlso s(i + 1) = ChrW(10), 2, 1)
                    ElseIf c = ChrW(10) Then
                        o.Append(nl)
                        i += 1
                    Else
                        o.Append(c)
                        i += 1
                    End If
                End While
                Return o.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanNormalizeNewline, New Object() {s, style})
                Throw
            End Try
        End Function

        ''' <summary>先頭が U+FEFF か</summary>
        Public Shared Function HasBom(s As String) As Boolean
            Return s.Length > 0 AndAlso s(0) = BomChar
        End Function

        ''' <summary>先頭の U+FEFF を 1 つだけ取り除く</summary>
        Public Shared Function StripBom(s As String) As String
            Return If(HasBom(s), s.Substring(1), s)
        End Function

        ''' <summary>先頭が U+FEFF でなければ付ける</summary>
        Public Shared Function AddBom(s As String) As String
            Return If(HasBom(s), s, BomChar.ToString() & s)
        End Function

        ''' <summary><see cref="Kind.FindControl"/> と同じ種類の文字を取り除く</summary>
        Public Shared Function RemoveControl(s As String, flags As Integer) As String
            Try
                Kind.FlagsOk(flags, 15)
                Dim o As New StringBuilder()
                For Each c As Integer In CodePoints.ToArray(s)
                    If Not Kind.IsCtl(c, flags) Then o.Append(CodePoints.ToStr(c))
                Next
                Return o.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookCleanRemoveControl, New Object() {s, flags})
                Throw
            End Try
        End Function
    End Class

End Namespace
