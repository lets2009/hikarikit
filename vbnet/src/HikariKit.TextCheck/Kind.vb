Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.CharEncoding

Namespace MileageTechno.HikariKit.TextCheck

    ''' <summary>
    ''' 文字の検査。<c>Is*</c> は空の文字列なら false。位置を返す関数は、無ければ −1。flags は足し合わせる整数（決めたビット以外は !INVALID）。
    ''' 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。依存は文字コード（CP932 の表。検査の 3 関数だけ）
    ''' </summary>
    Public NotInheritable Class Kind

        Private Sub New()
        End Sub

        Private Const SpaceFull As Integer = &H3000
        Private Const SpaceHalf As Integer = &H20

        Friend Shared ReadOnly Invisible As HashSet(Of Integer) = MakeInvisible()

        Private Shared Function MakeInvisible() As HashSet(Of Integer)
            Dim h As New HashSet(Of Integer)(New Integer() {&HAD, &H61C, &H180E, &HFEFF})
            For i As Integer = &H200B To &H200F
                h.Add(i)
            Next
            For i As Integer = &H202A To &H202E
                h.Add(i)
            Next
            For i As Integer = &H2060 To &H2064
                h.Add(i)
            Next
            For i As Integer = &H2066 To &H206F
                h.Add(i)
            Next
            Return h
        End Function

        Private Shared Function ZKana(o As Integer) As Boolean
            Return (o >= &H30A1 AndAlso o <= &H30FA) OrElse (o >= &H30FC AndAlso o <= &H30FE)
        End Function

        Private Shared Function HKana(o As Integer) As Boolean
            Return o >= &HFF66 AndAlso o <= &HFF9F
        End Function

        Private Shared Function Hira(o As Integer) As Boolean
            Return (o >= &H3041 AndAlso o <= &H3096) OrElse o = &H309D OrElse o = &H309E OrElse o = &H30FC
        End Function

        Friend Shared Sub FlagsOk(flags As Integer, mx As Integer)
            If flags < 0 OrElse flags > mx Then Throw Fail.Invalid(Nothing, "flags が不正です", TextCheckErrorCodes.BadFlags)
        End Sub

        Private Shared Function AlnumCh(o As Integer, width As Integer, letters As Boolean) As Boolean
            Dim half As Boolean = (o >= &H30 AndAlso o <= &H39) OrElse (letters AndAlso ((o >= &H41 AndAlso o <= &H5A) OrElse (o >= &H61 AndAlso o <= &H7A)))
            Dim full As Boolean = (o >= &HFF10 AndAlso o <= &HFF19) OrElse (letters AndAlso ((o >= &HFF21 AndAlso o <= &HFF3A) OrElse (o >= &HFF41 AndAlso o <= &HFF5A)))
            If width = 0 Then Return half
            If width = 1 Then Return full
            Return half OrElse full
        End Function

        ''' <summary>CP932 の 2 バイトのコード（無い・1 バイト文字は −1）</summary>
        Private Shared Function Cp932Code(c As Integer) As Integer
            Dim b As Byte() = Cp932.EncodeChar(c)
            If b Is Nothing OrElse b.Length <> 2 Then Return -1
            Return (CInt(b(0)) << 8) Or CInt(b(1))
        End Function

        Private Shared Function Level(o As Integer) As Integer
            If o < &H80 OrElse (o >= &HFF61 AndAlso o <= &HFF9F) Then Return 0
            Dim cd As Integer = Cp932Code(o)
            If cd < 0 Then Return -1
            Dim lead As Integer = cd >> 8
            Dim trail As Integer = cd And &HFF
            Dim row As Integer = (lead - If(lead <= &H9F, &H81, &HC1)) * 2 + 1 + If(trail >= &H9F, 1, 0)
            If row >= 1 AndAlso row <= 8 Then Return 1
            If row >= 16 AndAlso row <= 47 Then Return 2
            If row >= 48 AndAlso row <= 84 Then Return 3
            Return 4
        End Function

        Friend Shared Function IsCtl(o As Integer, flags As Integer) As Boolean
            If (flags And 1) <> 0 AndAlso ((o >= 0 AndAlso o <= &H1F AndAlso o <> 9 AndAlso o <> 10 AndAlso o <> 13) OrElse o = &H7F OrElse (o >= &H80 AndAlso o <= &H9F)) Then Return True
            If (flags And 2) <> 0 AndAlso (o = 9 OrElse o = 10 OrElse o = 13) Then Return True
            If (flags And 4) <> 0 AndAlso Invisible.Contains(o) Then Return True
            If (flags And 8) <> 0 AndAlso ((o >= &HE000 AndAlso o <= &HF8FF) OrElse (o >= &HF0000 AndAlso o <= &HFFFFD) OrElse (o >= &H100000 AndAlso o <= &H10FFFD)) Then Return True
            Return False
        End Function

        Private Shared Function PostalDigits(s As String, style As Integer) As String
            If style < 0 OrElse style > 2 Then Throw Fail.Invalid(Nothing, "形の番号が不正です", ComErrorCodes.BadEnum)
            Dim d As String
            If s.Length = 8 AndAlso s(3) = "-"c AndAlso (style = 0 OrElse style = 2) Then
                d = s.Substring(0, 3) & s.Substring(4)
            ElseIf s.Length = 7 AndAlso (style = 1 OrElse style = 2) Then
                d = s
            Else
                Return Nothing
            End If
            For Each c As Char In d
                If AscW(c) < 48 OrElse AscW(c) > 57 Then Return Nothing
            Next
            Return d
        End Function

        Private Const Atext As String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~"

        Private Shared Function IsAtext(c As Integer) As Boolean
            Return c < &H80 AndAlso Atext.IndexOf(ChrW(c)) >= 0
        End Function

        Private Shared Function IsLabelCh(c As Integer) As Boolean
            Return (c >= 65 AndAlso c <= 90) OrElse (c >= 97 AndAlso c <= 122) OrElse (c >= 48 AndAlso c <= 57) OrElse c = 45
        End Function

        ''' <summary>全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す</summary>
        Public Shared Function IsZenkakuKana(s As String, flags As Integer) As Boolean
            Try
                FlagsOk(flags, 3)
                If s.Length = 0 Then Return False
                For Each o As Integer In CodePoints.ToArray(s)
                    If ZKana(o) Then Continue For
                    If (flags And 1) <> 0 AndAlso (o = SpaceFull OrElse o = SpaceHalf) Then Continue For
                    If (flags And 2) <> 0 AndAlso o = &H30FB Then Continue For
                    Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsZenkakuKana, New Object() {s, flags})
                Throw
            End Try
        End Function

        ''' <summary>全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）</summary>
        Public Shared Function IsHankakuKana(s As String, flags As Integer) As Boolean
            Try
                FlagsOk(flags, 7)
                If s.Length = 0 Then Return False
                For Each o As Integer In CodePoints.ToArray(s)
                    If HKana(o) Then Continue For
                    If (flags And 1) <> 0 AndAlso o = SpaceHalf Then Continue For
                    If (flags And 2) <> 0 AndAlso o = &HFF65 Then Continue For
                    If (flags And 4) <> 0 AndAlso o >= &HFF61 AndAlso o <= &HFF64 Then Continue For
                    Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsHankakuKana, New Object() {s, flags})
                Throw
            End Try
        End Function

        ''' <summary>全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）</summary>
        Public Shared Function IsHiragana(s As String, flags As Integer) As Boolean
            Try
                FlagsOk(flags, 3)
                If s.Length = 0 Then Return False
                For Each o As Integer In CodePoints.ToArray(s)
                    If Hira(o) Then Continue For
                    If (flags And 1) <> 0 AndAlso (o = SpaceFull OrElse o = SpaceHalf) Then Continue For
                    If (flags And 2) <> 0 AndAlso o = &H30FB Then Continue For
                    Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsHiragana, New Object() {s, flags})
                Throw
            End Try
        End Function

        ''' <summary>英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも</summary>
        Public Shared Function IsAlnum(s As String, width As Integer) As Boolean
            Try
                If width < 0 OrElse width > 2 Then Throw Fail.Invalid(Nothing, "幅の番号が不正です", ComErrorCodes.BadEnum)
                If s.Length = 0 Then Return False
                For Each o As Integer In CodePoints.ToArray(s)
                    If Not AlnumCh(o, width, True) Then Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsAlnum, New Object() {s, width})
                Throw
            End Try
        End Function

        ''' <summary>数字だけ。width は <see cref="IsAlnum"/> と同じ</summary>
        Public Shared Function IsDigits(s As String, width As Integer) As Boolean
            Try
                If width < 0 OrElse width > 2 Then Throw Fail.Invalid(Nothing, "幅の番号が不正です", ComErrorCodes.BadEnum)
                If s.Length = 0 Then Return False
                For Each o As Integer In CodePoints.ToArray(s)
                    If Not AlnumCh(o, width, False) Then Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsDigits, New Object() {s, width})
                Throw
            End Try
        End Function

        ''' <summary>機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ −1</summary>
        Public Shared Function FindPlatformDependent(s As String) As Long
            Dim cps As Integer() = CodePoints.ToArray(s)
            For i As Integer = 0 To cps.Length - 1
                Dim cd As Integer = Cp932Code(cps(i))
                If cd >= 0 Then
                    Dim lead As Integer = cd >> 8
                    If lead = &H87 OrElse (lead >= &HFA AndAlso lead <= &HFC) Then Return i
                End If
            Next
            Return -1
        End Function

        ''' <summary>1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・−1 CP932 に無い。1 文字でなければ !INVALID</summary>
        Public Shared Function JisLevel(ch As String) As Integer
            Try
                Dim cps As Integer() = CodePoints.ToArray(ch)
                If cps.Length <> 1 Then Throw Fail.Invalid(Nothing, "1 文字ではありません", TextCheckErrorCodes.NotOneChar)
                Return Level(cps(0))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindJisLevel, New Object() {ch})
                Throw
            End Try
        End Function

        ''' <summary>全部が JIS X 0208 の字。maxLevel 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。singleByte が true なら半角（ASCII・半角カナ）も許す</summary>
        Public Shared Function IsJisX0208(s As String, maxLevel As Integer, singleByte As Boolean) As Boolean
            Try
                If maxLevel <> 1 AndAlso maxLevel <> 2 Then Throw Fail.Invalid(Nothing, "水準が不正です", TextCheckErrorCodes.BadLevel)
                If s.Length = 0 Then Return False
                For Each c As Integer In CodePoints.ToArray(s)
                    Dim lv As Integer = Level(c)
                    If lv = 0 Then
                        If Not singleByte Then Return False
                    ElseIf lv = 1 OrElse lv = 2 Then
                        ' 許す
                    ElseIf lv = 3 Then
                        If maxLevel < 2 Then Return False
                    Else
                        Return False
                    End If
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsJisX0208, New Object() {s, maxLevel, singleByte})
                Throw
            End Try
        End Function

        ''' <summary>U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ −1</summary>
        Public Shared Function FindNonbmp(s As String) As Long
            Dim cps As Integer() = CodePoints.ToArray(s)
            For i As Integer = 0 To cps.Length - 1
                If cps(i) >= &H10000 Then Return i
            Next
            Return -1
        End Function

        ''' <summary>U+10000 以上の字の数</summary>
        Public Shared Function CountNonbmp(s As String) As Long
            Dim n As Long = 0
            For Each c As Integer In CodePoints.ToArray(s)
                If c >= &H10000 Then n += 1
            Next
            Return n
        End Function

        ''' <summary>flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ −1</summary>
        Public Shared Function FindControl(s As String, flags As Integer) As Long
            Try
                FlagsOk(flags, 15)
                Dim cps As Integer() = CodePoints.ToArray(s)
                For i As Integer = 0 To cps.Length - 1
                    If IsCtl(cps(i), flags) Then Return i
                Next
                Return -1
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindFindControl, New Object() {s, flags})
                Throw
            End Try
        End Function

        ''' <summary>半角数字 3 桁＋4 桁。style 0 <c>123-4567</c>・1 <c>1234567</c>・2 どちらでも。実在は調べない</summary>
        Public Shared Function IsPostalCode(s As String, style As Integer) As Boolean
            Try
                Return PostalDigits(s, style) IsNot Nothing
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsPostalCode, New Object() {s, style})
                Throw
            End Try
        End Function

        ''' <summary>どちらの形も受けて、hyphen が true なら <c>123-4567</c>、false なら <c>1234567</c>。形が違えば !INVALID</summary>
        Public Shared Function FormatPostalCode(s As String, hyphen As Boolean) As String
            Try
                Dim d As String = PostalDigits(s, 2)
                If d Is Nothing Then Throw Fail.Invalid(Nothing, "郵便番号の形ではありません", TextCheckErrorCodes.BadPostalFormat)
                Return If(hyphen, d.Substring(0, 3) & "-" & d.Substring(3), d)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindFormatPostalCode, New Object() {s, hyphen})
                Throw
            End Try
        End Function

        ''' <summary>実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す</summary>
        Public Shared Function IsEmail(s As String, legacy As Boolean) As Boolean
            Dim cps As Integer() = CodePoints.ToArray(s)
            Dim at As Integer = -1
            Dim ats As Integer = 0
            For i As Integer = 0 To cps.Length - 1
                If cps(i) = 64 Then
                    ats += 1
                    at = i
                End If
            Next
            If ats <> 1 OrElse cps.Length > 254 Then Return False
            Dim llen As Integer = at
            Dim dlen As Integer = cps.Length - at - 1
            If llen < 1 OrElse llen > 64 OrElse dlen < 1 OrElse dlen > 253 Then Return False
            For i As Integer = 0 To llen - 1
                If cps(i) <> 46 AndAlso Not IsAtext(cps(i)) Then Return False
            Next
            If Not legacy Then
                If cps(0) = 46 OrElse cps(llen - 1) = 46 Then Return False
                For i As Integer = 0 To llen - 2
                    If cps(i) = 46 AndAlso cps(i + 1) = 46 Then Return False
                Next
            End If
            ' ドメインをドットで区切ったラベル
            Dim labels As New List(Of Integer())()
            Dim st As Integer = at + 1
            For i As Integer = at + 1 To cps.Length
                If i = cps.Length OrElse cps(i) = 46 Then
                    Dim lb(i - st - 1) As Integer
                    System.Array.Copy(cps, st, lb, 0, lb.Length)
                    labels.Add(lb)
                    st = i + 1
                End If
            Next
            If labels.Count < 2 Then Return False
            For Each lb As Integer() In labels
                If lb.Length < 1 OrElse lb.Length > 63 OrElse lb(0) = 45 OrElse lb(lb.Length - 1) = 45 Then Return False
                For Each c As Integer In lb
                    If Not IsLabelCh(c) Then Return False
                Next
            Next
            Dim last As Integer() = labels(labels.Count - 1)
            For Each c As Integer In last
                If c < 48 OrElse c > 57 Then Return True
            Next
            Return False
        End Function

        Private Shared Function Part(cps As Integer(), fromIdx As Integer, toIdx As Integer, kind As Integer) As Boolean
            If toIdx <= fromIdx Then Return False
            For i As Integer = fromIdx To toIdx - 1
                Dim o As Integer = cps(i)
                Dim ok As Boolean = If(kind = 0, ZKana(o), If(kind = 1, HKana(o), Hira(o)))
                If Not ok Then Return False
            Next
            Return True
        End Function

        ''' <summary>カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも</summary>
        Public Shared Function IsKanaName(s As String, kind As Integer, sep As Integer) As Boolean
            Try
                If kind < 0 OrElse kind > 2 OrElse sep < 0 OrElse sep > 2 Then Throw Fail.Invalid(Nothing, "種類・区切りの番号が不正です", ComErrorCodes.BadEnum)
                Dim cps As Integer() = CodePoints.ToArray(s)
                Dim spaces As New List(Of Integer)()
                For i As Integer = 0 To cps.Length - 1
                    If cps(i) = SpaceHalf OrElse cps(i) = SpaceFull Then spaces.Add(i)
                Next
                If spaces.Count = 0 Then Return (sep = 1 OrElse sep = 2) AndAlso Part(cps, 0, cps.Length, kind)
                If spaces.Count <> 1 OrElse sep = 1 Then Return False
                Dim p As Integer = spaces(0)
                Return Part(cps, 0, p, kind) AndAlso Part(cps, p + 1, cps.Length, kind)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsKanaName, New Object() {s, kind, sep})
                Throw
            End Try
        End Function
    End Class

End Namespace
