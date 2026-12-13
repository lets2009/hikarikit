Option Strict On
Option Explicit On
Option Infer On

Imports System

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>文字列をコードポイントの順（Python の <c>sorted()</c> の文字列の順）で比べる。UTF-16 の順と違うのは、補助面の文字（サロゲートの組）が U+E000〜U+FFFF より後になる点だけ</summary>
    Public NotInheritable Class CodePointOrder

        Private Sub New()
        End Sub

        ''' <summary>a と b をコードポイントの順で比べる（負・0・正）</summary>
        Public Shared Function Compare(a As String, b As String) As Integer
            Dim n As Integer = Math.Min(a.Length, b.Length)
            For i As Integer = 0 To n - 1
                Dim ca As Char = a(i)
                Dim cb As Char = b(i)
                If ca = cb Then Continue For
                Dim sa As Boolean = Char.IsSurrogate(ca)
                Dim sb As Boolean = Char.IsSurrogate(cb)
                If sa <> sb Then Return If(sa, 1, -1)
                Return If(AscW(ca) < AscW(cb), -1, 1)
            Next
            If a.Length = b.Length Then Return 0
            Return If(a.Length < b.Length, -1, 1)
        End Function
    End Class

End Namespace
