Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Runtime.InteropServices
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary>変換表の 1 項目（1 バイトまたは 2 バイトのコード・文字の並び・印）</summary>
    Friend NotInheritable Class Entry

        Friend Code As Integer
        Friend Cps As Integer()
        Friend Flag As Integer

        Friend Sub New(code As Integer, cps As Integer(), flag As Integer)
            Me.Code = code
            Me.Cps = cps
            Me.Flag = flag
        End Sub
    End Class

    ''' <summary>
    ''' 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通。Python の <c>_codec.py</c> の写し）。
    ''' 印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。so・si は −1（シフトなし）か 1 バイト。
    ''' </summary>
    Friend NotInheritable Class Codec

        Friend Const SubChar As Integer = &H3F
        Friend Const MaxTable As Integer = 100000

        Private ReadOnly shiftOut As Integer
        Private ReadOnly shiftIn As Integer
        Private ReadOnly stateful As Boolean
        Private ReadOnly sdec As New Dictionary(Of Integer, Integer())()
        Private ReadOnly ddec As New Dictionary(Of Integer, Integer())()
        Private ReadOnly senc As New Dictionary(Of Long, Long)()
        Private ReadOnly denc As New Dictionary(Of Long, Long)()
        Private ReadOnly leads As New HashSet(Of Integer)()
        Private ReadOnly maxseq As Integer

        Friend Sub New(sentries As IList(Of Entry), dentries As IList(Of Entry), so As Integer, si As Integer)
            shiftOut = so
            shiftIn = si
            stateful = so >= 0
            For Each e As Entry In sentries
                If e.Flag = 0 OrElse e.Flag = 3 Then
                    If Not sdec.ContainsKey(e.Code) Then sdec(e.Code) = e.Cps
                End If
                If e.Flag = 0 OrElse e.Flag = 1 Then Put(senc, e.Cps, e.Code, e.Flag)
            Next
            For Each e As Entry In dentries
                If e.Flag = 0 OrElse e.Flag = 3 Then
                    If Not ddec.ContainsKey(e.Code) Then ddec(e.Code) = e.Cps
                End If
                If e.Flag = 0 OrElse e.Flag = 1 Then Put(denc, e.Cps, e.Code, e.Flag)
            Next
            Dim mx As Integer = 1
            For Each k As Long In senc.Keys
                mx = Math.Max(mx, KeyLen(k))
            Next
            For Each k As Long In denc.Keys
                mx = Math.Max(mx, KeyLen(k))
            Next
            maxseq = mx
            For Each c As Integer In ddec.Keys
                leads.Add(c >> 8)
            Next
        End Sub

        Private Shared Function Key(a As Integer) As Long
            Return a
        End Function

        Private Shared Function Key(a As Integer, b As Integer) As Long
            Return (1L << 50) Or (CLng(a) << 21) Or CLng(b)
        End Function

        Private Shared Function KeyOf(cps As Integer()) As Long
            Return If(cps.Length = 1, Key(cps(0)), Key(cps(0), cps(1)))
        End Function

        Private Shared Function KeyLen(k As Long) As Integer
            Return If(k >= (1L << 50), 2, 1)
        End Function

        Private Shared Sub Put(enc As Dictionary(Of Long, Long), cps As Integer(), code As Integer, flag As Integer)
            Dim k As Long = KeyOf(cps)
            Dim old As Long = 0
            If Not enc.TryGetValue(k, old) Then
                enc(k) = (CLng(code) << 2) Or CLng(flag)
                Return
            End If
            Dim oldCode As Integer = CInt(old >> 2)
            Dim oldFlag As Integer = CInt(old And 3L)
            If (flag = 0 AndAlso oldFlag <> 0) OrElse (flag = oldFlag AndAlso code < oldCode) Then
                enc(k) = (CLng(code) << 2) Or CLng(flag)
            End If
        End Sub

        ''' <summary>cps[i..] の先頭から変換できる最長の並び。見つかれば true（length・two=2 バイトの表か・code）</summary>
        Private Function Find(cps As Integer(), i As Integer, <Out> ByRef length As Integer, <Out> ByRef two As Boolean, <Out> ByRef code As Integer) As Boolean
            For len As Integer = If(maxseq >= 2, 2, 1) To 1 Step -1
                If i + len > cps.Length Then Continue For
                Dim k As Long = If(len = 2, Key(cps(i), cps(i + 1)), Key(cps(i)))
                Dim v As Long = 0
                If senc.TryGetValue(k, v) Then
                    length = len
                    two = False
                    code = CInt(v >> 2)
                    Return True
                End If
                If denc.TryGetValue(k, v) Then
                    length = len
                    two = True
                    code = CInt(v >> 2)
                    Return True
                End If
            Next
            length = 0
            two = False
            code = 0
            Return False
        End Function

        ''' <summary>変換できない最初の文字の位置（無ければ −1）</summary>
        Friend Function FindUnconvertible(cps As Integer()) As Integer
            Dim i As Integer = 0
            While i < cps.Length
                Dim length As Integer
                Dim code As Integer
                Dim two As Boolean
                If Not Find(cps, i, length, two, code) Then Return i
                i += length
            End While
            Return -1
        End Function

        ''' <summary>onError 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす</summary>
        Friend Function Encode(cps As Integer(), onError As Integer) As Byte()
            Dim o As New List(Of Byte)()
            Dim shifted As Boolean = False
            Dim i As Integer = 0
            While i < cps.Length
                Dim length As Integer
                Dim code As Integer
                Dim two As Boolean
                If Not Find(cps, i, length, two, code) Then
                    If onError = 0 Then Throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.CharNotConvertible)
                    If onError = 1 Then
                        If shifted Then
                            o.Add(CByte(shiftIn And &HFF))
                            shifted = False
                        End If
                        o.Add(CByte(SubChar))
                    End If
                    i += 1
                    Continue While
                End If
                If Not two Then
                    If shifted Then
                        o.Add(CByte(shiftIn And &HFF))
                        shifted = False
                    End If
                    o.Add(CByte(code And &HFF))
                Else
                    If stateful AndAlso Not shifted Then
                        o.Add(CByte(shiftOut And &HFF))
                        shifted = True
                    End If
                    o.Add(CByte((code >> 8) And &HFF))
                    o.Add(CByte(code And &HFF))
                End If
                i += length
            End While
            If shifted Then o.Add(CByte(shiftIn And &HFF))
            Return o.ToArray()
        End Function

        Private Shared Sub Append(sb As StringBuilder, cps As Integer())
            For Each c As Integer In cps
                sb.Append(CodePoints.ToStr(c))
            Next
        End Sub

        ''' <summary>onError 0 エラー・1 U+FFFD・2 読み飛ばす</summary>
        Friend Function Decode(d As Byte(), onError As Integer) As String
            Dim sb As New StringBuilder()
            Dim shifted As Boolean = False
            Dim i As Integer = 0
            Dim n As Integer = d.Length
            While i < n
                Dim b As Integer = d(i)
                If stateful Then
                    If Not shifted AndAlso b = shiftOut Then
                        shifted = True
                        i += 1
                        Continue While
                    End If
                    If b = shiftIn Then
                        shifted = False
                        i += 1
                        Continue While
                    End If
                End If
                If shifted OrElse (Not stateful AndAlso leads.Contains(b) AndAlso Not sdec.ContainsKey(b)) Then
                    If i + 1 >= n Then
                        i += Bad(sb, onError, i, 1)
                        Continue While
                    End If
                    Dim cps2 As Integer() = Nothing
                    If Not ddec.TryGetValue((b << 8) Or CInt(d(i + 1)), cps2) Then
                        i += Bad(sb, onError, i, 2)
                    Else
                        Append(sb, cps2)
                        i += 2
                    End If
                    Continue While
                End If
                Dim cps1 As Integer() = Nothing
                If Not sdec.TryGetValue(b, cps1) Then
                    i += Bad(sb, onError, i, 1)
                Else
                    Append(sb, cps1)
                    i += 1
                End If
            End While
            If shifted AndAlso onError = 0 Then Throw Fail.Invalid(Num.Str(n), "不正な値です", EncodingErrorCodes.BadBytes)
            Return sb.ToString()
        End Function

        Private Shared Function Bad(sb As StringBuilder, onError As Integer, pos As Integer, length As Integer) As Integer
            If onError = 0 Then Throw Fail.Invalid(Num.Str(pos), "不正な値です", EncodingErrorCodes.BadBytes)
            If onError = 1 Then sb.Append(ChrW(&HFFFD))
            Return length
        End Function

        ' ---------------------------------------------------------------- EBCDIC の表（EncodingTables.vb）
        Private Shared Function ParseCps(tok As String) As Integer()
            Dim parts As String() = tok.Split("+"c)
            Dim r(parts.Length - 1) As Integer
            For i As Integer = 0 To parts.Length - 1
                r(i) = Hex(parts(i))
            Next
            Return r
        End Function

        Private Shared Function Hex(t As String) As Integer
            Return Integer.Parse(t, NumberStyles.HexNumber, CultureInfo.InvariantCulture)
        End Function

        Private Shared Function Dec(t As String) As Integer
            Return Integer.Parse(t, NumberStyles.None, CultureInfo.InvariantCulture)
        End Function

        ''' <summary>CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）</summary>
        Friend Shared ReadOnly Ccsids As Integer() = New Integer() {37, 290, 930, 939, 1390, 1399}

        Private Shared sbTables As Dictionary(Of Integer, List(Of Entry))
        Private Shared dbTables As Dictionary(Of Integer, Dictionary(Of Integer, List(Of Entry)))
        Private Shared ccSpecs As Dictionary(Of Integer, Dictionary(Of String, String))
        Private Shared ReadOnly Cache As New Dictionary(Of Integer, Codec)()
        Private Shared ReadOnly CacheLock As New Object()

        Private Shared Sub BuildEbcdic()
            sbTables = New Dictionary(Of Integer, List(Of Entry))()
            dbTables = New Dictionary(Of Integer, Dictionary(Of Integer, List(Of Entry)))()
            ccSpecs = New Dictionary(Of Integer, Dictionary(Of String, String))()
            Dim kind As String = Nothing
            Dim ccsidNum As Integer = 0
            Dim deltaSeen As New HashSet(Of Integer)()
            For Each line As String In String.Concat(EbcdicData.Parts).Split(ChrW(10))
                If line.Length = 0 OrElse line(0) = "#"c Then Continue For
                If line(0) = "["c Then
                    Dim close As Integer = line.IndexOf("]"c)
                    Dim head As String() = line.Substring(1, close - 1).Split(New Char() {" "c}, StringSplitOptions.RemoveEmptyEntries)
                    Dim rest As String() = line.Substring(close + 1).Split(New Char() {" "c}, StringSplitOptions.RemoveEmptyEntries)
                    kind = head(0)
                    ccsidNum = Dec(head(1))
                    If kind = "sbcs" Then
                        sbTables(ccsidNum) = New List(Of Entry)()
                    ElseIf kind = "dbcs" Then
                        If ccsidNum = 930 Then
                            dbTables(930) = New Dictionary(Of Integer, List(Of Entry))()
                        Else
                            Dim copy As New Dictionary(Of Integer, List(Of Entry))()
                            For Each kv As KeyValuePair(Of Integer, List(Of Entry)) In dbTables(930)
                                copy(kv.Key) = New List(Of Entry)(kv.Value)
                            Next
                            dbTables(1390) = copy
                            deltaSeen = New HashSet(Of Integer)()
                        End If
                    Else
                        Dim spec As New Dictionary(Of String, String)()
                        For Each x As String In rest
                            Dim eq As Integer = x.IndexOf("="c)
                            spec(x.Substring(0, eq)) = x.Substring(eq + 1)
                        Next
                        ccSpecs(ccsidNum) = spec
                    End If
                    Continue For
                End If
                If kind = "sbcs" Then
                    Dim p As String() = line.Split(" "c)
                    sbTables(ccsidNum).Add(New Entry(Hex(p(0)), ParseCps(p(1)), Dec(p(2))))
                    Continue For
                End If
                Dim m As Dictionary(Of Integer, List(Of Entry)) = dbTables(ccsidNum)
                If line(0) = "-"c Then
                    m.Remove(Hex(line.Substring(1)))
                    Continue For
                End If
                Dim q As String() = line.Split(" "c)
                Dim code As Integer = Hex(q(0))
                Dim n As Integer = Dec(q(2))
                Dim f As Integer = Dec(q(3))
                Dim baseCps As Integer() = ParseCps(q(1))
                For k As Integer = 0 To n - 1
                    Dim c As Integer = code + k
                    If ccsidNum = 1390 AndAlso Not deltaSeen.Contains(c) Then
                        deltaSeen.Add(c)
                        m(c) = New List(Of Entry)()
                    End If
                    Dim lst As List(Of Entry) = Nothing
                    If Not m.TryGetValue(c, lst) Then
                        lst = New List(Of Entry)()
                        m(c) = lst
                    End If
                    Dim cps(baseCps.Length - 1) As Integer
                    For j As Integer = 0 To cps.Length - 1
                        cps(j) = baseCps(j) + k
                    Next
                    lst.Add(New Entry(c, cps, f))
                Next
            Next
        End Sub

        ''' <summary>CCSID の表。最初に使うときに表を読む</summary>
        Friend Shared Function Ebcdic(ccsid As Integer) As Codec
            If Array.IndexOf(Ccsids, ccsid) < 0 Then Throw Fail.Invalid(Nothing, "CCSID が不正です", ComErrorCodes.BadEnum)
            SyncLock CacheLock
                Dim c As Codec = Nothing
                If Cache.TryGetValue(ccsid, c) Then Return c
                If sbTables Is Nothing Then BuildEbcdic()
                Dim spec As Dictionary(Of String, String) = ccSpecs(ccsid)
                Dim dn As String = spec("dbcs")
                Dim dent As New List(Of Entry)()
                If dn <> "-" Then
                    For Each kv As KeyValuePair(Of Integer, List(Of Entry)) In dbTables(Dec(dn))
                        dent.AddRange(kv.Value)
                    Next
                End If
                c = New Codec(sbTables(Dec(spec("sbcs"))), dent, If(dn <> "-", &HE, -1), If(dn <> "-", &HF, -1))
                Cache(ccsid) = c
                Return c
            End SyncLock
        End Function

        ' ---------------------------------------------------------------- 利用者の表
        Private Const HexDigits As String = "0123456789abcdefABCDEF"

        Private Shared Function HexTok(tok As String, n As Integer) As Long
            If tok.Length <> n Then Return -1
            For Each c As Char In tok
                If HexDigits.IndexOf(c) < 0 Then Return -1
            Next
            Return Hex(tok)
        End Function

        Private Shared ReadOnly CustomCache As New Dictionary(Of String, Codec)()

        ''' <summary>利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき）</summary>
        Friend Shared Function ParseCustom(table As String) As Codec
            SyncLock CustomCache
                Dim c As Codec = Nothing
                If CustomCache.TryGetValue(table, c) Then Return c
                c = ParseCustomUncached(table)
                If CustomCache.Count > 16 Then CustomCache.Clear()
                CustomCache(table) = c
                Return c
            End SyncLock
        End Function

        ''' <summary>
        ''' 書き方: <c>so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1</c>。誤りは !INVALID@table:何番目（1 始まり）
        ''' </summary>
        Private Shared Function ParseCustomUncached(table As String) As Codec
            Dim items As String() = If(table.Length <> 0, table.Split(";"c), New String() {})
            If items.Length > MaxTable Then Throw Fail.Range("変換表の項目が多すぎます", EncodingErrorCodes.TableTooLarge)
            Dim so As Integer = -1
            Dim si As Integer = -1
            Dim soSet As Boolean = False
            Dim siSet As Boolean = False
            Dim sent As New List(Of Entry)()
            Dim dent As New List(Of Entry)()
            Dim seenS As New HashSet(Of Integer)()
            Dim seenD As New HashSet(Of Integer)()
            For n As Integer = 1 To items.Length
                Dim item As String = items(n - 1)
                Dim wh As String = "table:" & Num.Str(n)
                If item.StartsWith("so=", StringComparison.Ordinal) OrElse item.StartsWith("si=", StringComparison.Ordinal) Then
                    Dim v As Long = HexTok(item.Substring(3), 2)
                    If v < 0 Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                    If item(1) = "o"c Then
                        If soSet Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                        so = CInt(v)
                        soSet = True
                    Else
                        If siSet Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                        si = CInt(v)
                        siSet = True
                    End If
                    Continue For
                End If
                If item.Length < 3 OrElse item(1) <> ":"c OrElse (item(0) <> "s"c AndAlso item(0) <> "d"c) OrElse item.IndexOf("="c) < 0 Then
                    Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                End If
                Dim kind As Char = item(0)
                Dim tail As String = item.Substring(2)
                Dim eq As Integer = tail.IndexOf("="c)
                Dim left As String = tail.Substring(0, eq)
                Dim right As String = tail.Substring(eq + 1)
                Dim flag As Integer = 0
                Dim bar As Integer = right.IndexOf("|"c)
                If bar >= 0 Then
                    Dim fl As String = right.Substring(bar + 1)
                    right = right.Substring(0, bar)
                    If fl <> "0" AndAlso fl <> "1" AndAlso fl <> "3" Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                    flag = AscW(fl(0)) - AscW("0"c)
                End If
                Dim code As Long = HexTok(left, If(kind = "s"c, 2, 4))
                If code < 0 OrElse Not right.StartsWith("U+", StringComparison.Ordinal) Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                Dim hs As String() = right.Substring(2).Split("+"c)
                Dim cps As New List(Of Integer)()
                For Each h As String In hs
                    Dim v As Long = If(h.Length >= 4 AndAlso h.Length <= 6, HexTok(h, h.Length), -1L)
                    If v < 0 OrElse v > &H10FFFFL OrElse (v >= &HD800L AndAlso v <= &HDFFFL) Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                    cps.Add(CInt(v))
                Next
                If cps.Count > 2 Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                Dim seen As HashSet(Of Integer) = If(kind = "s"c, seenS, seenD)
                If flag = 0 OrElse flag = 3 Then
                    If seen.Contains(CInt(code)) Then Throw Fail.Invalid(wh, "不正な値です", EncodingErrorCodes.BadConversionTable)
                    seen.Add(CInt(code))
                End If
                Dim target As List(Of Entry) = If(kind = "s"c, sent, dent)
                target.Add(New Entry(CInt(code), cps.ToArray(), flag))
            Next
            If soSet <> siSet OrElse (soSet AndAlso so = si) Then Throw Fail.Invalid("table:so", "不正な値です", EncodingErrorCodes.BadConversionTable)
            Dim sbytes As New HashSet(Of Integer)()
            For Each e As Entry In sent
                sbytes.Add(e.Code)
            Next
            If soSet AndAlso (sbytes.Contains(so) OrElse sbytes.Contains(si)) Then Throw Fail.Invalid("table:so", "不正な値です", EncodingErrorCodes.BadConversionTable)
            If Not soSet Then
                For Each e As Entry In dent
                    If sbytes.Contains(e.Code >> 8) Then Throw Fail.Invalid("table:lead", "不正な値です", EncodingErrorCodes.BadConversionTable)
                Next
            End If
            Return New Codec(sent, dent, If(soSet, so, -1), If(soSet, si, -1))
        End Function
    End Class

End Namespace
