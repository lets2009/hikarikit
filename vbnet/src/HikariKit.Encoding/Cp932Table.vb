Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Runtime.InteropServices

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary>
    ''' CP932（Windows の Shift_JIS）の表と 1 文字の変換（Python の <c>_cp932.py</c> の写し）。表は <c>EncodingTables.vb</c>（tools/embed_encoding.py の生成物）から読む。
    ''' 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
    ''' 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→ IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う。
    ''' </summary>
    Friend NotInheritable Class Cp932Table

        Private Sub New()
        End Sub

        ''' <summary>2 バイトのコード → Unicode の 1 文字（BMP）</summary>
        Friend Shared ReadOnly Dec As New Dictionary(Of Integer, Integer)()

        ''' <summary>Unicode → 2 バイトのコード（同じ字は上の順で最初のもの）</summary>
        Friend Shared ReadOnly Enc As New Dictionary(Of Integer, Integer)()

        Shared Sub New()
            Dim lines As String() = String.Concat(Cp932Data.Parts).Split(ChrW(10))
            For Each line As String In lines
                If line.Length = 0 OrElse line(0) = "#"c Then Continue For
                Dim p As String() = line.Split(" "c)
                Dim code As Integer = Integer.Parse(p(0), NumberStyles.HexNumber, CultureInfo.InvariantCulture)
                Dim uni As Integer = Integer.Parse(p(1), NumberStyles.HexNumber, CultureInfo.InvariantCulture)
                Dim n As Integer = Integer.Parse(p(2), NumberStyles.None, CultureInfo.InvariantCulture)
                For k As Integer = 0 To n - 1
                    Dec(code + k) = uni + k
                Next
            Next
            ' 順位（rank, code）の小さいものを残す
            For Each kv As KeyValuePair(Of Integer, Integer) In Dec
                Dim old As Integer = 0
                If Not Enc.TryGetValue(kv.Value, old) OrElse Less(kv.Key, old) Then Enc(kv.Value) = kv.Key
            Next
        End Sub

        Private Shared Function Rank(code As Integer) As Integer
            Dim a As Integer = code >> 8
            If a = &H87 Then Return 1
            If a >= &HFA AndAlso a <= &HFC Then Return 2
            If a = &HED OrElse a = &HEE Then Return 3
            Return 0
        End Function

        Private Shared Function Less(a As Integer, b As Integer) As Boolean
            Dim ra As Integer = Rank(a)
            Dim rb As Integer = Rank(b)
            Return ra < rb OrElse (ra = rb AndAlso a < b)
        End Function

        ''' <summary>1 文字（コードポイント）→ CP932 のバイト列（表せなければ null）</summary>
        Friend Shared Function EncodeChar(o As Integer) As Byte()
            If o < &H80 Then Return New Byte() {CByte(o And &HFF)}
            If o >= &HFF61 AndAlso o <= &HFF9F Then Return New Byte() {CByte((o - &HFF61 + &HA1) And &HFF)}
            Dim code As Integer = 0
            If Not Enc.TryGetValue(o, code) Then Return Nothing
            Return New Byte() {CByte((code >> 8) And &HFF), CByte(code And &HFF)}
        End Function

        ''' <summary>CP932 のバイト数（1 か 2）。表せない文字は 0</summary>
        Friend Shared Function Width(o As Integer) As Integer
            If o < &H80 OrElse (o >= &HFF61 AndAlso o <= &HFF9F) Then Return 1
            Return If(Enc.ContainsKey(o), 2, 0)
        End Function

        Private Shared Function IsLead(b As Integer) As Boolean
            Return (b >= &H81 AndAlso b <= &H9F) OrElse (b >= &HE0 AndAlso b <= &HFC)
        End Function

        Private Shared Function IsTrail(b As Integer) As Boolean
            Return (b >= &H40 AndAlso b <= &H7E) OrElse (b >= &H80 AndAlso b <= &HFC)
        End Function

        ''' <summary>data[i] からの先頭の 1 文字のコードポイント（読めなければ −1）。length は使うバイト数（読めないときは読み飛ばす長さ）</summary>
        Friend Shared Function DecodeAt(data As Byte(), i As Integer, <Out> ByRef length As Integer) As Integer
            Dim b As Integer = data(i)
            If b < &H80 Then
                length = 1
                Return b
            End If
            If b >= &HA1 AndAlso b <= &HDF Then
                length = 1
                Return b - &HA1 + &HFF61
            End If
            If IsLead(b) Then
                If i + 1 >= data.Length Then
                    length = 1
                    Return -1
                End If
                Dim t As Integer = data(i + 1)
                If Not IsTrail(t) Then
                    length = 1
                    Return -1
                End If
                Dim u As Integer = 0
                If Not Dec.TryGetValue((b << 8) Or t, u) Then
                    length = 2
                    Return -1
                End If
                length = 2
                Return u
            End If
            length = 1
            Return -1
        End Function
    End Class

End Namespace
