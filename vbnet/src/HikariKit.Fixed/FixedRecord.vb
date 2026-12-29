Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Runtime.InteropServices
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.CharEncoding

Namespace MileageTechno.HikariKit.Fixed

    ''' <summary>
    ''' 固定長のレコード（関数 id は <c>fixed.record.*</c>。xUnit の <c>Record</c> などと紛れないよう <c>FixedRecord</c> にした）。spec は <c>名前:位置:長さ:種類</c> を <c>,</c> でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。
    ''' 名前が <c>_</c> で始まる項目は読み飛ばす）
    ''' </summary>
    Public NotInheritable Class FixedRecord

        Private Sub New()
        End Sub

        Private NotInheritable Class Field
            Friend Name As String
            Friend Pos As Integer
            Friend Len As Integer
            Friend Kind As Char
        End Class

        Private Shared Function Al(c As Char) As Boolean
            Return (c >= "A"c AndAlso c <= "Z"c) OrElse (c >= "a"c AndAlso c <= "z"c)
        End Function

        Private Shared Function IsName(n As String) As Boolean
            If n.Length = 0 OrElse Not (Al(n(0)) OrElse n(0) = "_"c) Then Return False
            For Each c As Char In n
                If Not (Al(c) OrElse (c >= "0"c AndAlso c <= "9"c) OrElse c = "_"c) Then Return False
            Next
            Return True
        End Function

        Private Shared Function Digits(x As String) As Boolean
            If x.Length = 0 Then Return False
            For Each c As Char In x
                If c < "0"c OrElse c > "9"c Then Return False
            Next
            Return True
        End Function

        Private Shared Function CompareFields(o As List(Of Field), x As Integer, y As Integer) As Integer
            Dim c As Integer = o(x).Pos.CompareTo(o(y).Pos)
            If c <> 0 Then Return c
            c = (o(x).Pos + o(x).Len).CompareTo(o(y).Pos + o(y).Len)
            Return If(c <> 0, c, x.CompareTo(y))
        End Function

        ''' <summary>→ 項目の並び。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE</summary>
        Private Shared Function ParseSpec(spec As String) As List(Of Field)
            If spec.Length = 0 Then Throw Fail.Invalid("1", "1", FixedErrorCodes.SpecEmpty)
            Dim items As String() = spec.Split(","c)
            If items.Length > Limits.MaxFields Then Throw Fail.Range("項目が多すぎます", FixedErrorCodes.TooManyFields)
            Dim o As New List(Of Field)()
            Dim names As New HashSet(Of String)()
            For n As Integer = 1 To items.Length
                Dim p As String() = items(n - 1).Split(":"c)
                Dim wh As String = Num.Str(n)
                If p.Length <> 4 OrElse Not IsName(p(0)) OrElse (p(3) <> "X" AndAlso p(3) <> "M" AndAlso p(3) <> "C" AndAlso p(3) <> "9" AndAlso p(3) <> "S") Then
                    Throw Fail.Invalid(wh, "不正な値です", FixedErrorCodes.BadFieldDefinition)
                End If
                If Not Digits(p(1)) OrElse p(1).Length > 9 OrElse Not Digits(p(2)) OrElse p(2).Length > 9 Then Throw Fail.Invalid(wh, "不正な値です", FixedErrorCodes.BadFieldDefinition)
                Dim pos As Integer = Integer.Parse(p(1), System.Globalization.CultureInfo.InvariantCulture)
                Dim ln As Integer = Integer.Parse(p(2), System.Globalization.CultureInfo.InvariantCulture)
                If pos < 1 OrElse ln < 1 Then Throw Fail.Invalid(wh, "不正な値です", FixedErrorCodes.BadFieldDefinition)
                If CLng(pos) + ln - 1 > Limits.MaxWidth Then Throw Fail.Range("レコードが長すぎます", FixedErrorCodes.RecordTooLong)
                If p(3) = "M" AndAlso ln Mod 2 <> 0 Then Throw Fail.Invalid(wh, "不正な値です", FixedErrorCodes.BadFieldDefinition)
                If p(0)(0) <> "_"c Then
                    If names.Contains(p(0)) Then Throw Fail.Invalid(wh, "不正な値です", FixedErrorCodes.BadFieldDefinition)
                    names.Add(p(0))
                End If
                Dim fld As New Field()
                fld.Name = p(0)
                fld.Pos = pos
                fld.Len = ln
                fld.Kind = p(3)(0)
                o.Add(fld)
            Next
            Dim order As New List(Of Integer)()
            For i As Integer = 0 To o.Count - 1
                order.Add(i)
            Next
            order.Sort(Function(x As Integer, y As Integer) CompareFields(o, x, y))
            For i As Integer = 0 To order.Count - 2
                Dim a As Field = o(order(i))
                Dim b As Field = o(order(i + 1))
                If b.Pos <= a.Pos + a.Len - 1 Then Throw Fail.Invalid(Num.Str(Math.Max(order(i), order(i + 1)) + 1), "不正な値です", FixedErrorCodes.BadFieldDefinition)
            Next
            Return o
        End Function

        Private Shared Function RecLen(fields As List(Of Field)) As Integer
            Dim m As Integer = 0
            For Each f As Field In fields
                m = Math.Max(m, f.Pos + f.Len - 1)
            Next
            Return m
        End Function

        Private Shared Function TrimEndChar(s As String, c As Char) As String
            Dim e As Integer = s.Length
            While e > 0 AndAlso s(e - 1) = c
                e -= 1
            End While
            Return s.Substring(0, e)
        End Function

        ''' <summary>バイト列 → 値。形が合わなければ !PARSE</summary>
        Private Shared Function DecodeField(raw As Byte(), kind As Char) As String
            Dim sb As New StringBuilder()
            Dim anyNot1 As Boolean = False
            Dim anyNot2 As Boolean = False
            Dim i As Integer = 0
            While i < raw.Length
                Dim n As Integer
                Dim c As Integer = DecodeOne(raw, i, n)
                If c < 0 Then Throw Fail.Parse("CP932 として読めません", Nothing, FixedErrorCodes.BadCp932Bytes)
                If n <> 1 Then anyNot1 = True
                If n <> 2 Then anyNot2 = True
                sb.Append(ChrW(c))
                i += n
            End While
            If kind = "X"c Then
                If anyNot1 Then Throw Fail.Parse("半角の項目に全角があります", Nothing, FixedErrorCodes.FieldKindMismatch)
                Return TrimEndChar(sb.ToString(), " "c)
            End If
            If kind = "M"c Then
                If anyNot2 Then Throw Fail.Parse("全角の項目に半角があります", Nothing, FixedErrorCodes.FieldKindMismatch)
                Return TrimEndChar(sb.ToString(), ChrW(&H3000))
            End If
            If kind = "C"c Then Return TrimEndChar(sb.ToString(), " "c)
            For Each b As Byte In raw
                If b >= &H80 Then Throw Fail.Parse("数字の項目に半角英数以外があります", Nothing, FixedErrorCodes.NotANumber)
            Next
            Dim t As String = AsciiString(raw)
            If t.Trim(" "c).Length = 0 Then Return ""
            ' 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
            Dim neg As Boolean = False
            If kind = "S"c AndAlso (t(0) = "-"c OrElse t(0) = "+"c) Then
                neg = t(0) = "-"c
                t = t.Substring(1)
            End If
            If Not Digits(t) Then Throw Fail.Parse("数字の項目が数字ではありません", Nothing, FixedErrorCodes.NotANumber)
            t = t.TrimStart("0"c)
            If t.Length = 0 Then t = "0"
            Return If(neg AndAlso t <> "0", "-" & t, t)
        End Function

        Private Shared Function AsciiString(raw As Byte()) As String
            Dim sb As New StringBuilder()
            For Each b As Byte In raw
                sb.Append(ChrW(b))
            Next
            Return sb.ToString()
        End Function

        Private Shared Function DecodeOne(raw As Byte(), i As Integer, <Out> ByRef n As Integer) As Integer
            Dim c As Cp932Char = Cp932.DecodeAt(raw, i)
            n = c.Length
            Return If(c.Text Is Nothing, -1, AscW(c.Text(0)) And &HFFFF)
        End Function

        Private Shared Function SplitBytes(data As Byte(), spec As String) As List(Of String())
            Dim fields As List(Of Field) = ParseSpec(spec)
            If data.Length <> RecLen(fields) Then Throw Fail.Parse("レコードの長さが定義と違います", Nothing, FixedErrorCodes.RecordLengthMismatch)
            Dim o As New List(Of String())()
            For Each f As Field In fields
                If f.Name(0) = "_"c Then Continue For
                Dim raw(f.Len - 1) As Byte
                System.Array.Copy(data, f.Pos - 1, raw, 0, f.Len)
                o.Add(New String() {f.Name, DecodeField(raw, f.Kind)})
            Next
            Return o
        End Function

        Private Shared Function LineBytes(line As String) As Byte()
            Dim o As New List(Of Byte)()
            Dim cps As Integer() = CodePoints.ToArray(line)
            For i As Integer = 0 To cps.Length - 1
                Dim b As Byte() = Cp932.EncodeChar(cps(i))
                If b Is Nothing Then Throw Fail.Invalid(Num.Str(i), "不正な値です", FixedErrorCodes.CharNotInCp932)
                o.AddRange(b)
            Next
            Return o.ToArray()
        End Function

        Private Shared Function AsciiBytes(s As String) As Byte()
            Dim b(s.Length - 1) As Byte
            For i As Integer = 0 To b.Length - 1
                b(i) = CByte(AscW(s(i)) And &HFF)
            Next
            Return b
        End Function

        ''' <summary>値 → ちょうど ln バイト</summary>
        Private Shared Function EncodeField(name As String, value As String, ln As Integer, kind As Char) As Byte()
            Dim b As Byte() = Nothing
            Try
                b = LineBytes(value)
            Catch ex As HikariKitException
                Throw Fail.Invalid(name, errorCode:=ex.ErrorCode)
            End Try
            Dim nch As Integer = CodePoints.Length(value)
            Dim padding As Byte() = Nothing
            If kind = "X"c Then
                For Each x As Byte In b
                    If x >= &H80 AndAlso Not (x >= &HA1 AndAlso x <= &HDF) Then Throw Fail.Invalid(name, "不正な値です", FixedErrorCodes.ValueKindMismatch)
                Next
                padding = New Byte() {&H20}
            ElseIf kind = "M"c Then
                If b.Length <> 2 * nch Then Throw Fail.Invalid(name, "不正な値です", FixedErrorCodes.ValueKindMismatch)
                padding = Cp932.EncodeChar(&H3000)
            ElseIf kind = "C"c Then
                padding = New Byte() {&H20}
            Else
                If value.Length = 0 Then
                    b = New Byte(ln - 1) {}
                    For i As Integer = 0 To ln - 1
                        b(i) = &H20
                    Next
                    Return b
                End If
                Dim t As String = value
                Dim neg As Boolean = False
                If kind = "S"c AndAlso t(0) = "-"c Then
                    neg = True
                    t = t.Substring(1)
                End If
                If Not Digits(t) Then Throw Fail.Invalid(name, "不正な値です", FixedErrorCodes.ValueNotANumber)
                t = t.TrimStart("0"c)
                If t.Length = 0 Then t = "0"
                If t = "0" Then neg = False
                Dim dlen As Integer = If(neg, 1, 0) + t.Length
                If dlen > ln Then Throw Fail.Range("桁があふれます", FixedErrorCodes.DigitsOverflow)
                Dim zeros As String = New String("0"c, ln - dlen)
                Return AsciiBytes(If(neg, "-" & zeros & t, zeros & t))
            End If
            If b.Length > ln Then Throw Fail.Range("項目の長さを超えています", FixedErrorCodes.ValueTooLong)
            Dim o(ln - ((ln - b.Length) Mod padding.Length) - 1) As Byte
            System.Array.Copy(b, o, b.Length)
            Dim k As Integer = b.Length
            While k < o.Length
                System.Array.Copy(padding, 0, o, k, padding.Length)
                k += padding.Length
            End While
            Return o
        End Function

        Private Shared Function JoinBytes(spec As String, table As IList(Of String())) As Byte()
            Tables.NeedColumns(table, 2)       ' 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
            Dim fields As List(Of Field) = ParseSpec(spec)
            Dim vals As New Dictionary(Of String, String)()
            Dim order As New List(Of String)()
            For Each row As String() In table
                If vals.ContainsKey(row(0)) Then Throw Fail.Invalid(row(0), "不正な値です", FixedErrorCodes.FieldNameMismatch)
                vals(row(0)) = row(1)
                order.Add(row(0))
            Next
            Dim names As New HashSet(Of String)()
            For Each f As Field In fields
                If f.Name(0) <> "_"c Then names.Add(f.Name)
            Next
            For Each k As String In order
                If Not names.Contains(k) Then Throw Fail.Invalid(k, "不正な値です", FixedErrorCodes.FieldNameMismatch)
            Next
            Dim buf(RecLen(fields) - 1) As Byte
            For i As Integer = 0 To buf.Length - 1
                buf(i) = &H20
            Next
            For Each f As Field In fields
                If f.Name(0) = "_"c Then Continue For
                Dim v As String = Nothing
                If Not vals.TryGetValue(f.Name, v) Then Throw Fail.Invalid(f.Name, "不正な値です", FixedErrorCodes.FieldNameMismatch)
                Dim enc As Byte() = EncodeField(f.Name, v, f.Len, f.Kind)
                System.Array.Copy(enc, 0, buf, f.Pos - 1, enc.Length)
            Next
            Return buf
        End Function

        ''' <summary>レコードの長さ（バイト）</summary>
        Public Shared Function RecordLength(spec As String) As Long
            Try
                Return RecLen(ParseSpec(spec))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordRecordLength, New Object() {spec})
                Throw
            End Try
        End Function

        ''' <summary>1 行（文字列）を項目に切る → [[名前, 値], …]（名前が <c>_</c> で始まる項目は含めない）。CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE</summary>
        Public Shared Function Split(line As String, spec As String) As List(Of String())
            Try
                ParseSpec(spec)
                Return SplitBytes(LineBytes(line), spec)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordSplit, New Object() {line, spec})
                Throw
            End Try
        End Function

        ''' <summary>1 レコード（CP932 のバイト列）を項目に切る</summary>
        Public Shared Function SplitHex(data As Byte(), spec As String) As List(Of String())
            Try
                Return SplitBytes(data, spec)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordSplitHex, New Object() {data, spec})
                Throw
            End Try
        End Function

        ''' <summary>項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前</summary>
        Public Shared Function JoinHex(spec As String, table As IList(Of String())) As Byte()
            Try
                Return JoinBytes(spec, table)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordJoinHex, New Object() {spec, table})
                Throw
            End Try
        End Function

        ''' <summary>項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）</summary>
        Public Shared Function Join(spec As String, table As IList(Of String())) As String
            Try
                Dim b As Byte() = JoinBytes(spec, table)
                Dim sb As New StringBuilder()
                Dim i As Integer = 0
                While i < b.Length
                    Dim c As Cp932Char = Cp932.DecodeAt(b, i)
                    sb.Append(c.Text)
                    i += c.Length
                End While
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordJoin, New Object() {spec, table})
                Throw
            End Try
        End Function
    End Class

End Namespace
