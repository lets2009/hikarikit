Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>2 件の似ている度合いの点数。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。</summary>
    Public NotInheritable Class Score

        Private Sub New()
        End Sub

        Friend Shared ReadOnly Kinds As String() = {"exact", "company", "person", "kana", "address", "phone", "postal", "similar"}

        Friend Const MaxFields As Integer = 100
        Friend Const MaxBlocks As Integer = 10
        Friend Const MaxWeight As Integer = 1000
        Friend Const MaxBlockLen As Integer = 20
        Friend Const MaxPairsLimit As Integer = 10000000
        Friend Const DefaultThreshold As Integer = 80
        Friend Const DefaultMaxPairs As Integer = 1000000

        Friend Shared Function Bad(msg As String, Optional errorCode As String = Nothing) As HikariKitDoitsuException
            Return New HikariKitDoitsuException(msg, errorCode)
        End Function

        ''' <summary>fields・block の 1 項目</summary>
        Friend NotInheritable Class Fld
            Public Col As Integer
            Public Kind As String
            Public Num As Integer
        End Class

        Friend NotInheritable Class Spec
            Public ReadOnly Fields As New List(Of Fld)()
            Public ReadOnly Block As New List(Of Fld)()
            Public Threshold As Integer = DefaultThreshold
            Public MaxPairs As Integer = DefaultMaxPairs
        End Class

        ''' <summary>s が [1-9][0-9]{0,maxDigits-1} なら値を返す。違えば -1</summary>
        Private Shared Function ParseUint(s As String, maxDigits As Integer) As Integer
            If s.Length = 0 OrElse s.Length > maxDigits OrElse s(0) < "1"c OrElse s(0) > "9"c Then Return -1
            Dim v As Long = 0
            For Each c As Char In s
                If c < "0"c OrElse c > "9"c Then Return -1
                v = v * 10L + (AscW(c) - AscW("0"c))
            Next
            Return CInt(v)
        End Function

        ''' <summary>列:種類:数 を読む</summary>
        Private Shared Function ParseFld(x As String, maxNumDigits As Integer, limit As Integer) As Fld
            Dim p As String() = x.Split(":"c)
            If p.Length <> 3 Then Return Nothing
            Dim col As Integer = ParseUint(p(0), 9)
            Dim num As Integer = ParseUint(p(2), maxNumDigits)
            If col < 0 OrElse num < 0 OrElse num > limit OrElse Array.IndexOf(Kinds, p(1)) < 0 Then Return Nothing
            Dim f As New Fld()
            f.Col = col
            f.Kind = p(1)
            f.Num = num
            Return f
        End Function

        Friend Shared Function ParseSpec(spec As String, ParamArray allowed As String()) As Spec
            If spec Is Nothing Then Throw Bad("spec が Nothing です", DoitsuErrorCodes.SpecSyntax)
            Dim seen As New Dictionary(Of String, String)()
            For Each part As String In spec.Split(";"c)
                Dim i As Integer = part.IndexOf("="c)
                If i < 0 Then Throw Bad("spec は 名前=値 を ; でつなぐ", DoitsuErrorCodes.SpecSyntax)
                Dim name As String = part.Substring(0, i)
                If Array.IndexOf(allowed, name) < 0 OrElse seen.ContainsKey(name) Then Throw Bad("spec の名前が不正です: " & name, DoitsuErrorCodes.BadSpecName)
                seen(name) = part.Substring(i + 1)
            Next
            If Not seen.ContainsKey("fields") Then Throw Bad("spec に fields がありません", DoitsuErrorCodes.MissingFields)
            Dim s As New Spec()
            For Each x As String In seen("fields").Split(","c)
                Dim f As Fld = ParseFld(x, 4, MaxWeight)
                If f Is Nothing Then Throw Bad("fields は 列:種類:重み を , でつなぐ", DoitsuErrorCodes.BadFields)
                s.Fields.Add(f)
            Next
            If s.Fields.Count > MaxFields Then Throw Bad("fields が多すぎます", DoitsuErrorCodes.TooManyFields)
            Dim v As String = Nothing
            If seen.TryGetValue("threshold", v) Then
                Dim t As Integer = ParseUint(v, 3)
                If t < 1 OrElse t > 100 Then Throw Bad("threshold は 1〜100", DoitsuErrorCodes.BadThreshold)
                s.Threshold = t
            End If
            If seen.TryGetValue("block", v) Then
                For Each x As String In v.Split(","c)
                    Dim f As Fld = ParseFld(x, 2, MaxBlockLen)
                    If f Is Nothing Then Throw Bad("block は 列:種類:長さ を , でつなぐ", DoitsuErrorCodes.BadBlock)
                    s.Block.Add(f)
                Next
                If s.Block.Count > MaxBlocks Then Throw Bad("block が多すぎます", DoitsuErrorCodes.TooManyBlocks)
            End If
            If seen.TryGetValue("max_pairs", v) Then
                Dim m As Integer = ParseUint(v, 8)
                If m < 1 OrElse m > MaxPairsLimit Then Throw Bad("max_pairs は 1〜10000000", DoitsuErrorCodes.BadMaxPairs)
                s.MaxPairs = m
            End If
            Return s
        End Function

        Friend Shared Function Cell(row As IReadOnlyList(Of String), col As Integer) As String
            If col <= row.Count Then Return If(row(col - 1), "")
            Return ""
        End Function

        Private Shared Function Digits(s As String) As String
            Dim sb As New StringBuilder()
            For Each ch As Char In s
                Dim c As Char = ch
                If c >= "０"c AndAlso c <= "９"c Then c = ChrW(AscW(c) - &HFEE0)
                If c >= "0"c AndAlso c <= "9"c Then sb.Append(c)
            Next
            Return sb.ToString()
        End Function

        ''' <summary>種類に応じた正規化。空の文字列は「比べない」。</summary>
        Friend Shared Function Normalize(kind As String, v As String) As String
            Select Case kind
                Case "exact"
                    Return v
                Case "company"
                    Return MileageTechno.HikariKit.Nayose.Nayose.NormalizeCompany(v, MileageTechno.HikariKit.Nayose.Nayose.Standard, MileageTechno.HikariKit.Nayose.Nayose.CorpRemove)
                Case "person"
                    Return MileageTechno.HikariKit.Nayose.Nayose.NormalizePerson(v, MileageTechno.HikariKit.Nayose.Nayose.Standard)
                Case "kana"
                    Return MileageTechno.HikariKit.Nayose.Nayose.NormalizeKana(v, MileageTechno.HikariKit.Nayose.Nayose.Loose)
                Case "address"
                    Return MileageTechno.HikariKit.Nayose.Nayose.NormalizeAddress(v, MileageTechno.HikariKit.Nayose.Nayose.Standard)
                Case "similar"
                    Return MileageTechno.HikariKit.Nayose.Nayose.NormalizeText(v, MileageTechno.HikariKit.Nayose.Nayose.Standard)
            End Select
            Dim d As String = Digits(v)
            If kind = "phone" Then
                Dim k As Integer = 0
                While k < v.Length AndAlso (v(k) = " "c OrElse v(k) = "　"c)
                    k += 1
                End While
                If k < v.Length AndAlso (v(k) = "+"c OrElse v(k) = "＋"c) AndAlso d.StartsWith("81", StringComparison.Ordinal) Then
                    d = "0" & d.Substring(2)
                End If
                Return d
            End If
            Return If(d.Length = 7, d, "")
        End Function

        ''' <summary>文字列をコードポイントの並びにする（対になっていないサロゲートはそのまま 1 つと数える）</summary>
        Friend Shared Function CodePoints(s As String) As Integer()
            Dim l As New List(Of Integer)(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If Char.IsHighSurrogate(c) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then
                    l.Add(Char.ConvertToUtf32(c, s(i + 1)))
                    i += 2
                Else
                    l.Add(AscW(c))
                    i += 1
                End If
            End While
            Return l.ToArray()
        End Function

        ''' <summary>レーベンシュタイン距離（コードポイント単位・O(n·m) の時間・O(min(n, m)) の領域）</summary>
        Friend Shared Function Lev(a As Integer(), b As Integer()) As Integer
            If a.Length < b.Length Then
                Dim t As Integer() = a
                a = b
                b = t
            End If
            Dim prev(b.Length) As Integer
            Dim cur(b.Length) As Integer
            For j As Integer = 0 To b.Length
                prev(j) = j
            Next
            For i As Integer = 1 To a.Length
                cur(0) = i
                For j As Integer = 1 To b.Length
                    Dim cost As Integer = If(a(i - 1) = b(j - 1), 0, 1)
                    Dim v As Integer = prev(j) + 1
                    If cur(j - 1) + 1 < v Then v = cur(j - 1) + 1
                    If prev(j - 1) + cost < v Then v = prev(j - 1) + cost
                    cur(j) = v
                Next
                Dim tmp As Integer() = prev
                prev = cur
                cur = tmp
            Next
            Return prev(b.Length)
        End Function

        Private Shared Function Similar(a As Integer(), b As Integer()) As Integer
            Dim n As Integer = Math.Max(a.Length, b.Length)
            Return 100 * (n - Lev(a, b)) \ n
        End Function

        Private Shared Function FirstDigit(s As Integer()) As Integer
            For i As Integer = 0 To s.Length - 1
                If s(i) >= AscW("0"c) AndAlso s(i) <= AscW("9"c) Then Return i
            Next
            Return s.Length
        End Function

        Private Shared Function Slice(a As Integer(), fromIndex As Integer, toIndex As Integer) As Integer()
            Dim r(toIndex - fromIndex - 1) As Integer
            Array.Copy(a, fromIndex, r, 0, r.Length)
            Return r
        End Function

        Private Shared Function Same(a As Integer(), b As Integer()) As Boolean
            If a.Length <> b.Length Then Return False
            For i As Integer = 0 To a.Length - 1
                If a(i) <> b(i) Then Return False
            Next
            Return True
        End Function

        ''' <summary>正規化ずみの空でない 2 つの値の点（0〜100）</summary>
        Friend Shared Function Points(kind As String, sa As String, sb As String, a As Integer(), b As Integer()) As Integer
            Select Case kind
                Case "exact"
                    Return If(String.Equals(sa, sb, StringComparison.Ordinal), 100, 0)
                Case "phone"
                    If String.Equals(sa, sb, StringComparison.Ordinal) Then Return 100
                    Return If(sa.Length >= 4 AndAlso sb.Length >= 4 AndAlso String.CompareOrdinal(sa, sa.Length - 4, sb, sb.Length - 4, 4) = 0, 30, 0)
                Case "postal"
                    If String.Equals(sa, sb, StringComparison.Ordinal) Then Return 100
                    Return If(String.CompareOrdinal(sa, 0, sb, 0, 3) = 0, 30, 0)
                Case "address"
                    If String.Equals(sa, sb, StringComparison.Ordinal) Then Return 100
                    Dim da As Integer = FirstDigit(a)
                    Dim db As Integer = FirstDigit(b)
                    Dim noA As Boolean = da = a.Length
                    Dim noB As Boolean = db = b.Length
                    If (noA AndAlso noB) OrElse Same(Slice(a, da, a.Length), Slice(b, db, b.Length)) Then Return Similar(a, b)
                    Return If(Same(Slice(a, 0, da), Slice(b, 0, db)), 50, 0)
                Case Else
                    Return Similar(a, b)
            End Select
        End Function

        ''' <summary>1 件ぶんの正規化ずみの値（fields の順）</summary>
        Friend NotInheritable Class NormRow
            Public ReadOnly Values As String()
            Public ReadOnly Cps As Integer()()

            Public Sub New(row As IReadOnlyList(Of String), fields As List(Of Fld))
                Values = New String(fields.Count - 1) {}
                Cps = New Integer(fields.Count - 1)() {}
                For i As Integer = 0 To fields.Count - 1
                    Dim f As Fld = fields(i)
                    Values(i) = Normalize(f.Kind, Cell(row, f.Col))
                    Cps(i) = CodePoints(Values(i))
                Next
            End Sub
        End Class

        ''' <summary>点数を返す。per に項目ごとの点（比べなかった項目は -1）</summary>
        Friend Shared Function ScoreOf(a As NormRow, b As NormRow, fields As List(Of Fld), per As Integer()) As Integer
            Dim total As Long = 0
            Dim wsum As Long = 0
            For i As Integer = 0 To per.Length - 1
                If a.Values(i).Length = 0 OrElse b.Values(i).Length = 0 Then
                    per(i) = -1
                    Continue For
                End If
                Dim f As Fld = fields(i)
                Dim p As Integer = Points(f.Kind, a.Values(i), b.Values(i), a.Cps(i), b.Cps(i))
                per(i) = p
                total += CLng(p) * f.Num
                wsum += f.Num
            Next
            If wsum = 0 Then Return 0
            Return CInt(total \ wsum)
        End Function

        Friend Shared Function Detail(columns As IList(Of Integer), points As IList(Of Integer?)) As String
            Dim sb As New StringBuilder()
            For i As Integer = 0 To columns.Count - 1
                If i > 0 Then sb.Append(","c)
                sb.Append(columns(i).ToString(CultureInfo.InvariantCulture)).Append(":"c)
                If points(i).HasValue Then
                    sb.Append(points(i).Value.ToString(CultureInfo.InvariantCulture))
                Else
                    sb.Append("-"c)
                End If
            Next
            Return sb.ToString()
        End Function

        Friend Shared Function Detail(fields As List(Of Fld), per As Integer()) As String
            Dim cols As New List(Of Integer)()
            Dim pts As New List(Of Integer?)()
            For i As Integer = 0 To per.Length - 1
                cols.Add(fields(i).Col)
                If per(i) < 0 Then
                    pts.Add(Nothing)
                Else
                    pts.Add(per(i))
                End If
            Next
            Return Detail(cols, pts)
        End Function

        ''' <summary>
        ''' 1 件 <paramref name="a" />・<paramref name="b" />（文字列の並び）を spec（<c>fields=列:種類:重み,…</c>）で比べる。
        ''' 足りない列は空として扱う。spec が不正なら <see cref="HikariKitDoitsuException" />。
        ''' </summary>
        Public Shared Function Pair(a As IReadOnlyList(Of String), b As IReadOnlyList(Of String), spec As String) As PairScore
            Try
                If a Is Nothing Then Throw New ArgumentNullException(NameOf(a))
                If b Is Nothing Then Throw New ArgumentNullException(NameOf(b))
                Dim sp As Spec = ParseSpec(spec, "fields")
                Dim per(sp.Fields.Count - 1) As Integer
                Dim s As Integer = ScoreOf(New NormRow(a, sp.Fields), New NormRow(b, sp.Fields), sp.Fields, per)
                Dim cols As New List(Of Integer)()
                Dim pts As New List(Of Integer?)()
                For i As Integer = 0 To per.Length - 1
                    cols.Add(sp.Fields(i).Col)
                    If per(i) < 0 Then
                        pts.Add(Nothing)
                    Else
                        pts.Add(per(i))
                    End If
                Next
                Return New PairScore(s, cols, pts)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DoitsuErrorCodes.LookScorePair, New Object() {a, b, spec})
                Throw
            End Try
        End Function

    End Class

End Namespace
