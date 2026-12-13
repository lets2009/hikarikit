Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Text

Namespace MileageTechno.HikariKit.Text

    ''' <summary>変換する文字の種類（組み合わせて使う）</summary>
    <Flags>
    Public Enum KanaFlags
        ''' <summary>英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）</summary>
        Alnum = 1
        ''' <summary>英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）</summary>
        Symbol = 2
        ''' <summary>空白（全角空白 U+3000 ⇔ 半角空白）</summary>
        Space = 4
        ''' <summary>カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）</summary>
        Kana = 8
        ''' <summary>全部</summary>
        All = 15
    End Enum

    ''' <summary>
    ''' 全角⇔半角、ひらがな⇔カタカナの変換。
    ''' どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。
    ''' </summary>
    Public NotInheritable Class Kana

        Private Sub New()
        End Sub

        ' U+FF61〜U+FF9D の半角カナに対応する全角の文字
        Friend Const FullOfHalf As String =
            "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン"
        Friend Const HalfDakuten As Char = "ﾞ"c
        Friend Const HalfHandakuten As Char = "ﾟ"c

        ''' <summary>全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0</summary>
        Friend Shared Function HalfOf(full As Integer) As Char
            If full >= &H10000 Then Return ChrW(0)
            Dim i As Integer = FullOfHalf.IndexOf(ChrW(full))
            Return If(i < 0, ChrW(0), ChrW(&HFF61 + i))
        End Function

        ''' <summary>全角カナを半角にする。濁点つきは 2 文字。変換できなければ null（Nothing）</summary>
        Friend Shared Function HalfKana(c As Integer) As String
            Dim h As Char = HalfOf(c)
            If h <> ChrW(0) Then
                Return h.ToString()
            End If
            Select Case c
                Case &H30F4 : Return "ｳﾞ" ' ヴ → ｳﾞ
                Case &H30F7 : Return "ﾜﾞ" ' ヷ → ﾜﾞ
                Case &H30FA : Return "ｦﾞ" ' ヺ → ｦﾞ
                Case &H309B, &H3099 ' ゛・結合用の濁点
                    Return HalfDakuten.ToString()
                Case &H309C, &H309A ' ゜・結合用の半濁点
                    Return HalfHandakuten.ToString()
            End Select
            ' ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
            If c >= &H30AC AndAlso c <= &H30C9 AndAlso IsVoicedKa(c) Then
                Return HalfOf(c - 1).ToString() & "ﾞ"
            End If
            If c >= &H30CF AndAlso c <= &H30DD Then
                Dim k As Integer = (c - &H30CF) Mod 3
                Dim basis As Integer = c - k
                If k = 1 Then
                    Return HalfOf(basis).ToString() & "ﾞ"
                End If
                If k = 2 Then
                    Return HalfOf(basis).ToString() & "ﾟ"
                End If
            End If
            Return Nothing
        End Function

        ' カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
        Private Shared Function IsVoicedKa(c As Integer) As Boolean
            If c <= &H30C2 Then
                Return (c - &H30AB) Mod 2 = 1
            End If
            Return c = &H30C5 OrElse c = &H30C7 OrElse c = &H30C9
        End Function

        ''' <summary>半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0</summary>
        Friend Shared Function Combine(half As Char, mark As Char) As Integer
            Dim i As Integer = AscW(half) - &HFF61
            Dim full As Integer = AscW(FullOfHalf(i))
            If mark = HalfDakuten Then
                If full = &H30A6 Then Return &H30F4 ' ウ → ヴ
                If full = &H30EF Then Return &H30F7 ' ワ → ヷ
                If full = &H30F2 Then Return &H30FA ' ヲ → ヺ
                If (full >= &H30AB AndAlso full <= &H30C1 AndAlso (full - &H30AB) Mod 2 = 0) _
                    OrElse full = &H30C4 OrElse full = &H30C6 OrElse full = &H30C8 Then
                    Return full + 1
                End If
                If full >= &H30CF AndAlso full <= &H30DB AndAlso (full - &H30CF) Mod 3 = 0 Then
                    Return full + 1
                End If
            ElseIf mark = HalfHandakuten Then
                If full >= &H30CF AndAlso full <= &H30DB AndAlso (full - &H30CF) Mod 3 = 0 Then
                    Return full + 2
                End If
            End If
            Return 0
        End Function

        Private Shared Function IsAsciiAlnum(a As Integer) As Boolean
            Return (a >= &H30 AndAlso a <= &H39) OrElse (a >= &H41 AndAlso a <= &H5A) OrElse (a >= &H61 AndAlso a <= &H7A)
        End Function

        Private Shared Function Has(flags As KanaFlags, f As KanaFlags) As Boolean
            Return (flags And f) = f
        End Function

        ''' <summary>全角 → 半角。flags は Alnum・Symbol・Space・Kana の組み合わせ</summary>
        Public Shared Function ToHankaku(s As String, flags As KanaFlags) As String
            If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
            Dim sb As New StringBuilder(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Integer = CodePoints.At(s, i)
                i += CodePoints.Length(c)
                If c >= &HFF01 AndAlso c <= &HFF5E Then
                    Dim a As Integer = c - &HFEE0
                    Dim alnum As Boolean = IsAsciiAlnum(a)
                    If (alnum AndAlso Has(flags, KanaFlags.Alnum)) OrElse (Not alnum AndAlso Has(flags, KanaFlags.Symbol)) Then
                        sb.Append(ChrW(a))
                        Continue While
                    End If
                ElseIf c = &H3000 Then
                    If Has(flags, KanaFlags.Space) Then
                        sb.Append(" "c)
                        Continue While
                    End If
                ElseIf Has(flags, KanaFlags.Kana) Then
                    Dim h As String = HalfKana(c)
                    If h IsNot Nothing Then
                        sb.Append(h)
                        Continue While
                    End If
                End If
                CodePoints.Append(sb, c)
            End While
            Return sb.ToString()
        End Function

        ''' <summary>半角 → 全角。flags は Alnum・Symbol・Space・Kana の組み合わせ。ｶﾞ のような 2 文字は 1 文字にまとめる</summary>
        Public Shared Function ToZenkaku(s As String, flags As KanaFlags) As String
            If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
            Dim sb As New StringBuilder(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Integer = CodePoints.At(s, i)
                i += CodePoints.Length(c)
                If c >= &H21 AndAlso c <= &H7E Then
                    Dim alnum As Boolean = IsAsciiAlnum(c)
                    If (alnum AndAlso Has(flags, KanaFlags.Alnum)) OrElse (Not alnum AndAlso Has(flags, KanaFlags.Symbol)) Then
                        sb.Append(ChrW(c + &HFEE0))
                        Continue While
                    End If
                ElseIf c = &H20 Then
                    If Has(flags, KanaFlags.Space) Then
                        sb.Append("　"c)
                        Continue While
                    End If
                ElseIf Has(flags, KanaFlags.Kana) AndAlso c >= &HFF61 AndAlso c <= &HFF9D Then
                    If i < s.Length Then
                        Dim m As Char = s(i)
                        If m = HalfDakuten OrElse m = HalfHandakuten Then
                            Dim comb As Integer = Combine(ChrW(c), m)
                            If comb <> 0 Then
                                sb.Append(ChrW(comb))
                                i += 1
                                Continue While
                            End If
                        End If
                    End If
                    sb.Append(FullOfHalf(c - &HFF61))
                    Continue While
                ElseIf Has(flags, KanaFlags.Kana) AndAlso c = AscW(HalfDakuten) Then
                    sb.Append("゛"c)
                    Continue While
                ElseIf Has(flags, KanaFlags.Kana) AndAlso c = AscW(HalfHandakuten) Then
                    sb.Append("゜"c)
                    Continue While
                End If
                CodePoints.Append(sb, c)
            End While
            Return sb.ToString()
        End Function

        ''' <summary>ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない</summary>
        Public Shared Function HiraganaToKatakana(s As String) As String
            If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
            Dim sb As New StringBuilder(s.Length)
            For Each c As Char In s
                sb.Append(HiraToKata(c))
            Next
            Return sb.ToString()
        End Function

        ''' <summary>カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま</summary>
        Public Shared Function KatakanaToHiragana(s As String) As String
            If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
            Dim sb As New StringBuilder(s.Length)
            For Each ch As Char In s
                Dim c As Integer = AscW(ch)
                If (c >= &H30A1 AndAlso c <= &H30F6) OrElse c = &H30FD OrElse c = &H30FE Then
                    c -= &H60
                End If
                sb.Append(ChrW(c))
            Next
            Return sb.ToString()
        End Function

        Friend Shared Function HiraToKata(ch As Char) As Char
            Dim c As Integer = AscW(ch)
            If (c >= &H3041 AndAlso c <= &H3096) OrElse c = &H309D OrElse c = &H309E Then
                Return ChrW(c + &H60)
            End If
            Return ch
        End Function

    End Class

End Namespace
