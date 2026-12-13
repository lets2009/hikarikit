Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Text

Namespace MileageTechno.HikariKit.Text

    ''' <summary>
    ''' CP932（Windows の Shift_JIS）で表せない文字の検出。
    ''' 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
    ''' 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
    ''' Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
    ''' <see cref="ToCp932Safe"/> で化けない字に置き換えられる。
    ''' </summary>
    Public NotInheritable Class Cp932

        Private Sub New()
        End Sub

        Private Shared ReadOnly Bits As Byte() = Convert.FromBase64String(Cp932Table.BitsBase64)

        ' 化けやすい 7 文字と、その置き換え先
        Private Const UnsafeChars As String = "〜−‖¢£¬—"
        Private Const SafeChars As String = "～－∥￠￡￢―"

        ''' <summary>そのコードポイントを CP932 で表せるか</summary>
        Public Shared Function IsCp932Char(codePoint As Integer) As Boolean
            If codePoint < 0 OrElse codePoint > &HFFFF Then
                Return False
            End If
            Return (Bits(codePoint >> 3) And (1 << (codePoint And 7))) <> 0
        End Function

        ''' <summary>全部 CP932 で表せるなら true</summary>
        Public Shared Function IsCp932(s As String) As Boolean
            Return FindNonCp932(s) < 0
        End Function

        ''' <summary>CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1</summary>
        Public Shared Function FindNonCp932(s As String) As Integer
            If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
            Dim idx As Integer = 0
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Integer = CodePoints.At(s, i)
                If Not IsCp932Char(c) Then
                    Return idx
                End If
                i += CodePoints.Length(c)
                idx += 1
            End While
            Return -1
        End Function

        ''' <summary>化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える</summary>
        Public Shared Function ToCp932Safe(s As String) As String
            If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
            Dim sb As New StringBuilder(s.Length)
            For Each c As Char In s
                Dim k As Integer = UnsafeChars.IndexOf(c)
                sb.Append(If(k >= 0, SafeChars(k), c))
            Next
            Return sb.ToString()
        End Function

    End Class

End Namespace
