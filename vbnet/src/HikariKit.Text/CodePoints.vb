Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports System.Text

Namespace MileageTechno.HikariKit.Text

    ''' <summary>コードポイント単位で文字列を扱う補助（Java の codePointAt などに相当）。対になっていないサロゲートはそのまま 1 文字として返す。</summary>
    Friend NotInheritable Class CodePoints

        Private Sub New()
        End Sub

        ''' <summary>位置 i のコードポイント。長さ（UTF-16 の単位数）は <see cref="Length"/></summary>
        Friend Shared Function At(s As String, i As Integer) As Integer
            Dim c As Char = s(i)
            If Char.IsHighSurrogate(c) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then
                Return Char.ConvertToUtf32(c, s(i + 1))
            End If
            Return AscW(c)
        End Function

        ''' <summary>コードポイントの UTF-16 での長さ（1 か 2）</summary>
        Friend Shared Function Length(cp As Integer) As Integer
            Return If(cp >= &H10000, 2, 1)
        End Function

        ''' <summary>コードポイントを末尾に足す（対になっていないサロゲートもそのまま）</summary>
        Friend Shared Sub Append(sb As StringBuilder, cp As Integer)
            If cp >= &H10000 Then
                sb.Append(Char.ConvertFromUtf32(cp))
            Else
                sb.Append(ChrW(cp))
            End If
        End Sub

        ''' <summary>コードポイントの文字列</summary>
        Friend Shared Function ToStr(cp As Integer) As String
            Dim sb As New StringBuilder(2)
            Append(sb, cp)
            Return sb.ToString()
        End Function

        ''' <summary>文字列をコードポイントの配列にする</summary>
        Friend Shared Function ToArray(s As String) As Integer()
            Dim list As New List(Of Integer)(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                Dim cp As Integer = At(s, i)
                list.Add(cp)
                i += Length(cp)
            End While
            Return list.ToArray()
        End Function

        ''' <summary>配列の [fromIndex, toIndex) を文字列にする</summary>
        Friend Shared Function FromArray(cps As Integer(), fromIndex As Integer, toIndex As Integer) As String
            Dim sb As New StringBuilder()
            For i As Integer = fromIndex To toIndex - 1
                Append(sb, cps(i))
            Next
            Return sb.ToString()
        End Function

    End Class

End Namespace
