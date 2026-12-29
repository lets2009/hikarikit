Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Runtime.InteropServices
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesText
Imports MileageTechno.HikariKit.Migrate

Namespace MileageTechno.HikariKit.Validate

    ''' <summary>値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（関数 id <c>validate.value.*</c>）</summary>
    Public NotInheritable Class ValueCheck

        Private Sub New()
        End Sub

        Private Const Atext As String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-"
        Private Const Alnum As String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

        ''' <summary>日付の形（区切りが sep・無ければ 8 桁）と存在を調べる。y m d を返す</summary>
        Friend Shared Function DateParts(t As String, sep As String, <Out> ByRef y As Integer, <Out> ByRef m As Integer, <Out> ByRef d As Integer) As Boolean
            y = 0
            m = 0
            d = 0
            Dim ys, ms, ds As String
            If sep.Length > 0 Then
                If t.Length <> 10 OrElse t(4) <> sep(0) OrElse t(7) <> sep(0) Then Return False
                ys = t.Substring(0, 4)
                ms = t.Substring(5, 2)
                ds = t.Substring(8)
            Else
                If t.Length <> 8 Then Return False
                ys = t.Substring(0, 4)
                ms = t.Substring(4, 2)
                ds = t.Substring(6)
            End If
            If Not (MigrateCore.IsDig(ys) AndAlso MigrateCore.IsDig(ms) AndAlso MigrateCore.IsDig(ds)) Then Return False
            y = Integer.Parse(ys, CultureInfo.InvariantCulture)
            m = Integer.Parse(ms, CultureInfo.InvariantCulture)
            d = Integer.Parse(ds, CultureInfo.InvariantCulture)
            Return Not (y < 1 OrElse m < 1 OrElse m > 12 OrElse d < 1 OrElse d > DateCore.[Dim](y, m))
        End Function

        Private Shared Function DateOk(t As String) As Boolean
            Try
                DateText.ParseDate(t)
            Catch e As Exception When MigrateCore.IsCaught(e)
                Return False
            End Try
            Return True
        End Function

        Private Shared Function InClass(bit As Integer, o As Integer) As Boolean
            Select Case bit
                Case 1
                    Return o >= &H30 AndAlso o <= &H39
                Case 2
                    Return o >= &H41 AndAlso o <= &H5A
                Case 4
                    Return o >= &H61 AndAlso o <= &H7A
                Case 8
                    Return o >= &H21 AndAlso o <= &H7E _
                        AndAlso Not ((o >= &H30 AndAlso o <= &H39) OrElse (o >= &H41 AndAlso o <= &H5A) OrElse (o >= &H61 AndAlso o <= &H7A))
                Case 16
                    Return o = &H20
                Case 32
                    Return (o >= &H30A1 AndAlso o <= &H30F6) OrElse o = &H30FB OrElse o = &H30FC
                Case 64
                    Return (o >= &H3041 AndAlso o <= &H3096) OrElse o = &H30FC
                Case 128
                    Return o >= &HFF61 AndAlso o <= &HFF9F
                Case 256
                    Return o = &H3000
                Case 512
                    Return (o >= &HFF10 AndAlso o <= &HFF19) OrElse (o >= &HFF21 AndAlso o <= &HFF3A) OrElse (o >= &HFF41 AndAlso o <= &HFF5A)
                Case Else
                    Return (o >= &H4E00 AndAlso o <= &H9FFF) OrElse (o >= &H3400 AndAlso o <= &H4DBF) OrElse o = &H3005 OrElse o = &H3006
            End Select
        End Function

        ''' <summary>マスクの 1 要素（リテラルか文字の種類）</summary>
        Friend Structure MaskItem
            Public IsClass As Boolean
            Public Ch As Integer
        End Structure

        Friend Shared Function MaskParse(mask As String) As List(Of MaskItem)
            Dim cps As Integer() = CodePoints.ToArray(mask)
            Dim output As New List(Of MaskItem)()
            Dim i As Integer = 0
            While i < cps.Length
                Dim c As Integer = cps(i)
                If c = AscW("\"c) Then
                    If i + 1 >= cps.Length Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadMask)
                    Dim lit As New MaskItem()
                    lit.IsClass = False
                    lit.Ch = cps(i + 1)
                    output.Add(lit)
                    i += 2
                Else
                    Dim cls As Boolean = c = AscW("9"c) OrElse c = AscW("A"c) OrElse c = AscW("a"c) OrElse c = AscW("Z"c) OrElse c = AscW("N"c) OrElse c = AscW("*"c) OrElse c = AscW("K"c)
                    Dim it As New MaskItem()
                    it.IsClass = cls
                    it.Ch = c
                    output.Add(it)
                    i += 1
                End If
            End While
            Return output
        End Function

        Private Shared Function MaskOk(it As MaskItem, o As Integer) As Boolean
            If Not it.IsClass Then Return o = it.Ch
            Select Case it.Ch
                Case 57 ' 9
                    Return o >= &H30 AndAlso o <= &H39
                Case 65 ' A
                    Return o >= &H41 AndAlso o <= &H5A
                Case 97 ' a
                    Return o >= &H61 AndAlso o <= &H7A
                Case 90 ' Z
                    Return (o >= &H41 AndAlso o <= &H5A) OrElse (o >= &H61 AndAlso o <= &H7A)
                Case 78 ' N
                    Return (o >= &H30 AndAlso o <= &H39) OrElse (o >= &H41 AndAlso o <= &H5A) OrElse (o >= &H61 AndAlso o <= &H7A)
                Case 42 ' *
                    Return True
                Case Else
                    Return (o >= &H30A1 AndAlso o <= &H30F6) OrElse o = &H30FB OrElse o = &H30FC
            End Select
        End Function

        ''' <summary>整数の形か調べる（符号つき・38 桁まで）</summary>
        Public Shared Function IsInteger(t As String) As Boolean
            Dim body As String = If(t.Length > 0 AndAlso (t(0) = "+"c OrElse t(0) = "-"c), t.Substring(1), t)
            Return MigrateCore.IsDig(body) AndAlso body.Length <= 38
        End Function

        ''' <summary>DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる</summary>
        Public Shared Function IsDecimal(t As String, prec As Integer, scale As Integer) As Boolean
            Try
                If prec < 1 OrElse prec > 38 OrElse scale < 0 OrElse scale > prec Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadDecimalSpec)
                Dim body As String = If(t.Length > 0 AndAlso (t(0) = "+"c OrElse t(0) = "-"c), t.Substring(1), t)
                Dim ip As String
                Dim fp As String = ""
                Dim dot As Integer = body.IndexOf("."c)
                If dot >= 0 Then
                    ip = body.Substring(0, dot)
                    fp = body.Substring(dot + 1)
                Else
                    ip = body
                End If
                If Not MigrateCore.IsDig(ip) OrElse (dot >= 0 AndAlso Not MigrateCore.IsDig(fp)) Then Return False
                ip = ip.TrimStart("0"c)
                Return fp.Length <= scale AndAlso ip.Length <= prec - scale
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsDecimal, New Object() {t, prec, scale})
                Throw
            End Try
        End Function

        ''' <summary>日付の形か調べる（mode 0 YYYY-MM-DD・1 YYYY/MM/DD・YYYYMMDD も・2 和暦・漢数字なども読めれば）</summary>
        Public Shared Function IsDate(t As String, mode As Integer) As Boolean
            Try
                If mode < 0 OrElse mode > 2 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                If mode = 2 Then Return DateOk(t)
                Dim y, m, d As Integer
                If DateParts(t, "-", y, m, d) Then Return True
                Return mode = 1 AndAlso (DateParts(t, "/", y, m, d) OrElse DateParts(t, "", y, m, d))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsDate, New Object() {t, mode})
                Throw
            End Try
        End Function

        ''' <summary>時刻の形か調べる（mode 0 HH:MM・1 24:00 も・2 HH:MM:SS）</summary>
        Public Shared Function IsTime(t As String, mode As Integer) As Boolean
            Try
                If mode < 0 OrElse mode > 2 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                Dim n As Integer = If(mode = 2, 8, 5)
                If t.Length <> n OrElse t(2) <> ":"c OrElse (mode = 2 AndAlso t(5) <> ":"c) Then Return False
                Dim hh As String = t.Substring(0, 2)
                Dim mm As String = t.Substring(3, 2)
                Dim ss As String = If(mode = 2, t.Substring(6), "00")
                If Not (MigrateCore.IsDig(hh) AndAlso MigrateCore.IsDig(mm) AndAlso MigrateCore.IsDig(ss)) Then Return False
                Dim h As Integer = Integer.Parse(hh, CultureInfo.InvariantCulture)
                Dim m As Integer = Integer.Parse(mm, CultureInfo.InvariantCulture)
                Dim sec As Integer = Integer.Parse(ss, CultureInfo.InvariantCulture)
                If mode = 1 AndAlso h = 24 Then Return m = 0
                Return h <= 23 AndAlso m <= 59 AndAlso sec <= 59
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsTime, New Object() {t, mode})
                Throw
            End Try
        End Function

        ''' <summary>年月（YYYY-MM）の形か調べる</summary>
        Public Shared Function IsYearMonth(t As String) As Boolean
            If t.Length <> 7 OrElse t(4) <> "-"c OrElse Not MigrateCore.IsDig(t.Substring(0, 4)) OrElse Not MigrateCore.IsDig(t.Substring(5)) Then Return False
            Dim y As Integer = Integer.Parse(t.Substring(0, 4), CultureInfo.InvariantCulture)
            Dim m As Integer = Integer.Parse(t.Substring(5), CultureInfo.InvariantCulture)
            Return y >= 1 AndAlso m >= 1 AndAlso m <= 12
        End Function

        ''' <summary>郵便番号の形か調べる（存在は調べない。mode 1 はハイフン無しの 7 桁も）</summary>
        Public Shared Function IsPostal(t As String, mode As Integer) As Boolean
            Try
                If mode < 0 OrElse mode > 1 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                If t.Length = 8 AndAlso t(3) = "-"c Then Return MigrateCore.IsDig(t.Substring(0, 3)) AndAlso MigrateCore.IsDig(t.Substring(4))
                Return mode = 1 AndAlso t.Length = 7 AndAlso MigrateCore.IsDig(t)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsPostal, New Object() {t, mode})
                Throw
            End Try
        End Function

        ''' <summary>メールアドレスの形か調べる（mode 1 は先頭・末尾の . と .. も許す）</summary>
        Public Shared Function IsEmail(t As String, mode As Integer) As Boolean
            Try
                If mode < 0 OrElse mode > 1 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                If t.Length > 254 Then Return False
                Dim at As Integer = t.IndexOf("@"c)
                If at < 0 OrElse t.IndexOf("@"c, at + 1) >= 0 Then Return False
                Dim local As String = t.Substring(0, at)
                Dim domain As String = t.Substring(at + 1)
                If local.Length < 1 OrElse local.Length > 64 Then Return False
                For Each c As Char In local
                    If Atext.IndexOf(c) < 0 Then Return False
                Next
                If mode = 0 AndAlso (local(0) = "."c OrElse local(local.Length - 1) = "."c OrElse local.IndexOf("..", StringComparison.Ordinal) >= 0) Then Return False
                Dim labels As String() = domain.Split("."c)
                If labels.Length < 2 Then Return False
                For Each lb As String In labels
                    If lb.Length < 1 OrElse lb.Length > 63 OrElse lb(0) = "-"c OrElse lb(lb.Length - 1) = "-"c Then Return False
                    For Each c As Char In lb
                        If Alnum.IndexOf(c) < 0 AndAlso c <> "-"c Then Return False
                    Next
                Next
                Return Not MigrateCore.IsDig(labels(labels.Length - 1))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsEmail, New Object() {t, mode})
                Throw
            End Try
        End Function

        ''' <summary>使える文字の種類だけでできているか調べる（classes は 1〜2047 のビットの和）</summary>
        Public Shared Function IsCharset(t As String, classes As Integer) As Boolean
            Try
                If classes < 1 OrElse classes > 2047 Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadCharsetClasses)
                For Each cp As Integer In CodePoints.ToArray(t)
                    Dim ok As Boolean = False
                    Dim bit As Integer = 1
                    While bit <= 1024 AndAlso Not ok
                        If (classes And bit) <> 0 AndAlso InClass(bit, cp) Then ok = True
                        bit <<= 1
                    End While
                    If Not ok Then Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsCharset, New Object() {t, classes})
                Throw
            End Try
        End Function

        ''' <summary>型（マスク）に合うか調べる（999-9999 など。9 数字・A 英大・a 英小・Z 英字・N 英数・K カタカナ・* 何でも・\ で文字そのもの）</summary>
        Public Shared Function MatchesMask(t As String, mask As String) As Boolean
            Try
                Dim m As List(Of MaskItem) = MaskParse(mask)
                If m.Count = 0 Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadMask)
                Dim cps As Integer() = CodePoints.ToArray(t)
                If cps.Length <> m.Count Then Return False
                For i As Integer = 0 To cps.Length - 1
                    If Not MaskOk(m(i), cps(i)) Then Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueMatchesMask, New Object() {t, mask})
                Throw
            End Try
        End Function

        ''' <summary>2 つの数を比べる（-1・0・1）。読めなければ !PARSE</summary>
        Public Shared Function CompareDecimal(a As String, b As String) As Integer
            Try
                Return MigrateCore.DecCmp(MigrateCore.ReadNumber(a, 0), MigrateCore.ReadNumber(b, 0))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueCompareDecimal, New Object() {a, b})
                Throw
            End Try
        End Function
    End Class

End Namespace
