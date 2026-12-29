Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Runtime.InteropServices
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.DecimalFormat

    ''' <summary>decimal_format の内部部品</summary>
    Friend NotInheritable Class DfCore

        Private Sub New()
        End Sub

        Public Const MaxDigits As Integer = 18
        Public Const MaxPackedBytes As Integer = 16
        Public Const MaxZonedBytes As Integer = 31
        Public Shared ReadOnly Limit18 As BigInteger = Num.Pow10(18)

        Public Shared Sub CheckDigits(digits As Integer)
            If digits < 1 OrElse digits > MaxDigits Then Throw Fail.Invalid(Nothing, "桁数が 1〜18 の外です", DecimalFormatErrorCodes.BadDigitCount)
        End Sub

        Public Shared Sub CheckEnum(v As Integer, n As Integer)
            If v < 0 OrElse v >= n Then Throw Fail.Invalid(Nothing, "番号が不正です", ComErrorCodes.BadEnum)
        End Sub

        Public Shared Function Pow10L(n As Integer) As Long
            Dim r As Long = 1
            For i As Integer = 0 To n - 1
                r *= 10
            Next
            Return r
        End Function

        ''' <summary>書き込む値 → 絶対値と負か。overflow 0 は入らなければ !RANGE、1 は桁数で上位を切り捨てる</summary>
        Public Shared Function StoreMagnitude(value As Long, digits As Integer, signed As Boolean, overflow As Integer, <Out> ByRef neg As Boolean) As Long
            Dim lim As Long = Pow10L(digits)
            neg = value < 0
            Dim a As Long = If(neg, -value, value)
            If overflow = 0 Then
                If a >= lim OrElse (neg AndAlso Not signed) Then Throw Fail.Range("桁があふれます", DecimalFormatErrorCodes.DigitsOverflow)
                Return a
            End If
            a = a Mod lim
            If Not signed Then neg = False
            If a = 0 Then neg = False
            Return a
        End Function

        Public Shared Function Hex(data As Byte()) As String
            Dim sb As New StringBuilder()
            For Each b As Byte In data
                sb.Append(b.ToString("x2", CultureInfo.InvariantCulture))
            Next
            Return sb.ToString()
        End Function

        Public Shared Function HexVal(c As Char) As Integer
            Dim ac As Integer = AscW(c)
            Return If(ac <= AscW("9"c), ac - AscW("0"c), ac - AscW("a"c) + 10)
        End Function

        Public Shared Function Finish(digits As String, neg As Boolean) As Long
            Dim v As BigInteger = BigInteger.Parse(digits, CultureInfo.InvariantCulture)
            If v >= Limit18 Then Throw Fail.Range("18 桁を超えます", DecimalFormatErrorCodes.ValueTooManyDigits)
            Return CLng(If(neg, BigInteger.Negate(v), v))
        End Function
    End Class

    ''' <summary>パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す</summary>
    Public NotInheritable Class Packed

        Private Sub New()
        End Sub

        Private Const HexDigits As String = "0123456789abcdef"

        ''' <summary>符号の半バイト → 1 負・0 正・-1 有効でない</summary>
        Private Shared Function SignOf(sg As Integer, style As Integer, signed As Boolean) As Integer
            If style = 2 Then Return If(sg = &HD, 1, 0)
            If Not signed Then Return If(sg = &HF, 0, -1)
            If style = 0 Then
                If sg = &HC OrElse sg = &HF Then Return 0
                If sg = &HD Then Return 1
                Return -1
            End If
            If sg >= &HA AndAlso sg <= &HF Then Return If(sg = &HB OrElse sg = &HD, 1, 0)
            Return -1
        End Function

        Private Shared Function Read(h As String, style As Integer, signed As Boolean, <Out> ByRef neg As Boolean) As String
            If h.Length = 0 Then Throw Fail.Parse("空です", Nothing, DecimalFormatErrorCodes.EmptyData)
            Dim n As Integer = h.Length
            For i As Integer = 0 To n - 2
                If DfCore.HexVal(h(i)) > 9 Then Throw Fail.Parse("桁に 0〜9 以外があります", Nothing, DecimalFormatErrorCodes.BadDigitByte)
            Next
            Dim sg As Integer = SignOf(DfCore.HexVal(h(n - 1)), style, signed)
            If sg < 0 Then Throw Fail.Parse("符号の半バイトが不正です", Nothing, DecimalFormatErrorCodes.BadSign)
            neg = sg = 1
            Return h.Substring(0, n - 1)
        End Function

        ''' <summary>値をパック 10 進にする。positiveSign: 0 は C・1 は F。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。符号なしは符号の半バイトが F</summary>
        Public Shared Function Encode(value As Long, digits As Integer, signed As Boolean, positiveSign As Integer, overflow As Integer) As Byte()
            Try
                DfCore.CheckEnum(positiveSign, 2)
                DfCore.CheckEnum(overflow, 2)
                Num.CheckLongArg(value)
                DfCore.CheckDigits(digits)
                Dim neg As Boolean
                Dim a As Long = DfCore.StoreMagnitude(value, digits, signed, overflow, neg)
                Dim sg As Integer
                If Not signed Then
                    sg = &HF
                ElseIf neg Then
                    sg = &HD
                Else
                    sg = If(positiveSign = 0, &HC, &HF)
                End If
                Dim nibbles As String = Num.Str(a).PadLeft(digits, "0"c)
                If digits Mod 2 = 0 Then nibbles = "0" & nibbles
                nibbles &= HexDigits(sg)
                Dim res As Byte() = New Byte(nibbles.Length \ 2 - 1) {}
                For i As Integer = 0 To res.Length - 1
                    res(i) = CByte(DfCore.HexVal(nibbles(2 * i)) * 16 + DfCore.HexVal(nibbles(2 * i + 1)))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookPackedEncode, New Object() {value, digits, signed, positiveSign, overflow})
                Throw
            End Try
        End Function

        ''' <summary>パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE</summary>
        Public Shared Function Decode(data As Byte(), style As Integer, signed As Boolean) As Long
            Try
                DfCore.CheckEnum(style, 3)
                Dim h As String = DfCore.Hex(data)
                Dim neg As Boolean
                Dim digits As String = Read(h, style, signed, neg)
                If h.Length \ 2 > DfCore.MaxPackedBytes Then Throw Fail.Range("バイト数が多すぎます", DecimalFormatErrorCodes.TooManyBytes)
                Return DfCore.Finish(digits, neg)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookPackedDecode, New Object() {data, style, signed})
                Throw
            End Try
        End Function

        ''' <summary>パック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID</summary>
        Public Shared Function IsValid(data As Byte(), style As Integer, signed As Boolean) As Boolean
            Try
                DfCore.CheckEnum(style, 3)
                Try
                    Dim neg As Boolean
                    Read(DfCore.Hex(data), style, signed, neg)
                Catch generatedException As HikariKitException   ' Read が投げるのは形の誤り（Parse）だけ
                    Return False
                End Try
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookPackedIsValid, New Object() {data, style, signed})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）</summary>
    Public NotInheritable Class Zoned

        Private Sub New()
        End Sub

        Private Const PosLetters As String = "{ABCDEFGHI"
        Private Const NegLetters As String = "}JKLMNOPQR"

        Private Shared Function Read(bs As Byte(), style As Integer, signed As Boolean, <Out> ByRef neg As Boolean) As String
            If bs.Length = 0 Then Throw Fail.Parse("空です", Nothing, DecimalFormatErrorCodes.EmptyData)
            neg = False
            Dim sb As New StringBuilder()
            For i As Integer = 0 To bs.Length - 1
                Dim b As Integer = bs(i)
                Dim last As Boolean = i = bs.Length - 1
                Dim d As Integer = 0
                If style = 0 OrElse style = 1 Then
                    Dim z As Integer = b >> 4
                    d = b And 15
                    If d > 9 Then Throw Fail.Parse("桁に 0〜9 以外があります", Nothing, DecimalFormatErrorCodes.BadDigitByte)
                    If Not last OrElse Not signed Then
                        If z <> &HF Then Throw Fail.Parse("ゾーンが F ではありません", Nothing, DecimalFormatErrorCodes.BadDigitByte)
                    Else
                        Dim sg As Integer
                        If z = &HC OrElse z = &HF Then
                            sg = 0
                        ElseIf z = &HD Then
                            sg = 1
                        ElseIf style = 1 AndAlso z >= &HA AndAlso z <= &HE Then
                            sg = If(z = &HB, 1, 0)
                        Else
                            Throw Fail.Parse("符号のゾーンが不正です", Nothing, DecimalFormatErrorCodes.BadSign)
                        End If
                        neg = sg = 1
                    End If
                ElseIf style = 2 Then
                    If b >= &H30 AndAlso b <= &H39 Then
                        d = b - &H30
                    ElseIf last AndAlso signed AndAlso b >= &H70 AndAlso b <= &H79 Then
                        d = b - &H70
                        neg = True
                    Else
                        Throw Fail.Parse("桁が不正です", Nothing, DecimalFormatErrorCodes.BadDigitByte)
                    End If
                Else
                    If last AndAlso signed Then
                        Dim ch As String = If(b < 128, ChrW(b).ToString(), "")
                        Dim p As Integer = If(ch.Length > 0, PosLetters.IndexOf(ch, StringComparison.Ordinal), -1)
                        Dim q As Integer = If(ch.Length > 0, NegLetters.IndexOf(ch, StringComparison.Ordinal), -1)
                        If p >= 0 Then
                            d = p
                        ElseIf q >= 0 Then
                            d = q
                            neg = True
                        Else
                            Throw Fail.Parse("符号の文字が不正です", Nothing, DecimalFormatErrorCodes.BadSign)
                        End If
                    ElseIf b >= &H30 AndAlso b <= &H39 Then
                        d = b - &H30
                    Else
                        Throw Fail.Parse("桁が不正です", Nothing, DecimalFormatErrorCodes.BadDigitByte)
                    End If
                End If
                sb.Append(ChrW(AscW("0"c) + d))
            Next
            Return sb.ToString()
        End Function

        ''' <summary>値をゾーン 10 進にする。style: 0 EBCDIC・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・3 ASCII の文字の符号（正 { A〜I・負 } J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）</summary>
        Public Shared Function Encode(value As Long, digits As Integer, signed As Boolean, style As Integer, positiveSign As Integer, overflow As Integer) As Byte()
            Try
                DfCore.CheckEnum(style, 4)
                DfCore.CheckEnum(positiveSign, 2)
                DfCore.CheckEnum(overflow, 2)
                Num.CheckLongArg(value)
                DfCore.CheckDigits(digits)
                Dim neg As Boolean
                Dim a As Long = DfCore.StoreMagnitude(value, digits, signed, overflow, neg)
                Dim ds As String = Num.Str(a).PadLeft(digits, "0"c)
                Dim res As Byte() = New Byte(digits - 1) {}
                Dim ebcdic As Boolean = style = 0 OrElse style = 1
                For i As Integer = 0 To digits - 1
                    Dim d As Integer = AscW(ds(i)) - AscW("0"c)
                    Dim last As Boolean = i = digits - 1
                    If ebcdic Then
                        Dim zone As Integer = &HF
                        If last AndAlso signed Then zone = If(neg, &HD, If(positiveSign = 0, &HC, &HF))
                        res(i) = CByte(zone * 16 + d)
                    ElseIf style = 2 Then
                        res(i) = CByte(If(last AndAlso signed AndAlso neg, &H70, &H30) + d)
                    ElseIf last AndAlso signed Then
                        res(i) = CByte(AscW(If(neg, NegLetters(d), PosLetters(d))))
                    Else
                        res(i) = CByte(&H30 + d)
                    End If
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookZonedEncode, New Object() {value, digits, signed, style, positiveSign, overflow})
                Throw
            End Try
        End Function

        ''' <summary>ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE</summary>
        Public Shared Function Decode(data As Byte(), style As Integer, signed As Boolean) As Long
            Try
                DfCore.CheckEnum(style, 4)
                Dim neg As Boolean
                Dim digits As String = Read(data, style, signed, neg)
                If data.Length > DfCore.MaxZonedBytes Then Throw Fail.Range("バイト数が多すぎます", DecimalFormatErrorCodes.TooManyBytes)
                Return DfCore.Finish(digits, neg)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookZonedDecode, New Object() {data, style, signed})
                Throw
            End Try
        End Function

        ''' <summary>ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID</summary>
        Public Shared Function IsValid(data As Byte(), style As Integer, signed As Boolean) As Boolean
            Try
                DfCore.CheckEnum(style, 4)
                Try
                    Dim neg As Boolean
                    Read(data, style, signed, neg)
                Catch generatedException As HikariKitException   ' Read が投げるのは形の誤り（Parse）だけ
                    Return False
                End Try
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookZonedIsValid, New Object() {data, style, signed})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）</summary>
    Public NotInheritable Class Binary

        Private Sub New()
        End Sub

        Private Shared Function BinSize(digits As Integer, table As Integer) As Integer
            If table = 0 Then Return If(digits <= 4, 2, If(digits <= 9, 4, 8))
            Return If(digits <= 2, 1, If(digits <= 4, 2, If(digits <= 9, 4, 8)))
        End Function

        ''' <summary>桁数 → バイト数</summary>
        Public Shared Function Size(digits As Integer, table As Integer) As Integer
            Try
                DfCore.CheckEnum(table, 2)
                DfCore.CheckDigits(digits)
                Return BinSize(digits, table)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookBinarySize, New Object() {digits, table})
                Throw
            End Try
        End Function

        ''' <summary>値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）</summary>
        Public Shared Function Encode(value As Long, digits As Integer, signed As Boolean, endian As Integer, table As Integer, overflow As Integer) As Byte()
            Try
                DfCore.CheckEnum(endian, 2)
                DfCore.CheckEnum(table, 2)
                DfCore.CheckEnum(overflow, 3)
                Num.CheckLongArg(value)
                DfCore.CheckDigits(digits)
                Dim sz As Integer = BinSize(digits, table)
                Dim modv As BigInteger = BigInteger.One << (sz * 8)
                Dim v As BigInteger
                If overflow = 2 Then
                    v = Num.FloorMod(value, modv)
                Else
                    Dim neg As Boolean
                    Dim a As Long = DfCore.StoreMagnitude(value, digits, signed, overflow, neg)
                    v = Num.FloorMod(If(neg, -a, a), modv)
                End If
                Dim res As Byte() = New Byte(sz - 1) {}
                For i As Integer = 0 To sz - 1
                    Dim b As Integer = CInt(v And New BigInteger(255))
                    v >>= 8
                    res(If(endian = 0, sz - 1 - i, i)) = CByte(b)
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookBinaryEncode, New Object() {value, digits, signed, endian, table, overflow})
                Throw
            End Try
        End Function

        ''' <summary>バイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE</summary>
        Public Shared Function Decode(data As Byte(), digits As Integer, signed As Boolean, endian As Integer, table As Integer, check As Boolean) As Long
            Try
                DfCore.CheckEnum(endian, 2)
                DfCore.CheckEnum(table, 2)
                DfCore.CheckDigits(digits)
                Dim sz As Integer = BinSize(digits, table)
                If data.Length <> sz Then Throw Fail.Parse("バイト数が合いません", Nothing, DecimalFormatErrorCodes.ByteLengthMismatch)
                Dim v As BigInteger = BigInteger.Zero
                For i As Integer = 0 To sz - 1
                    v = (v << 8) + data(If(endian = 0, i, sz - 1 - i))
                Next
                If signed AndAlso v >= (BigInteger.One << (sz * 8 - 1)) Then v -= BigInteger.One << (sz * 8)
                If BigInteger.Abs(v) > Long.MaxValue Then Throw Fail.Range("64 ビットに入りません", BizcoreErrorCodes.Int64Overflow)
                If check AndAlso BigInteger.Abs(v) >= Num.Pow10(digits) Then Throw Fail.Range("PICTURE の桁数に収まりません", DecimalFormatErrorCodes.PictureOverflow)
                Return CLng(v)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DecimalFormatErrorCodes.LookBinaryDecode, New Object() {data, digits, signed, endian, table, check})
                Throw
            End Try
        End Function
    End Class

End Namespace
