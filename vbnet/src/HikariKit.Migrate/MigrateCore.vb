Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Dates

Namespace MileageTechno.HikariKit.Migrate

    ''' <summary>10 進数 1 つ（整数 V × 10^-S）。<see cref="MigrateCore.ReadNumber"/> の答え</summary>
    Public Structure DecNum
        ''' <summary>符号つきの整数</summary>
        Public V As BigInteger

        ''' <summary>小数点以下の桁数</summary>
        Public S As Integer

        ''' <summary>作る</summary>
        Public Sub New(v As BigInteger, s As Integer)
            Me.V = v
            Me.S = s
        End Sub
    End Structure

    ''' <summary>表の 1 行（元の表の行番号 1 始まりつき）</summary>
    Public NotInheritable Class NumberedRow
        ''' <summary>元の表での行番号（1 始まり）</summary>
        Public Index As Integer

        ''' <summary>行のセル</summary>
        Public Row As String()
    End Class

    ''' <summary>
    ''' 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う）。Python の <c>migrate/_core.py</c> の写し。
    ''' 数のゆれの読み取り・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
    ''' 浮動小数点は使わない。
    ''' </summary>
    Public NotInheritable Class MigrateCore

        Private Sub New()
        End Sub

        ''' <summary>表の行数の上限</summary>
        Public Const MaxRows As Integer = 2000000

        ''' <summary>列番号・定義の規則の数の上限</summary>
        Public Const MaxCols As Integer = 1000

        ''' <summary>長さ・幅・桁位置の引数の上限</summary>
        Public Const MaxLen As Integer = 1000000

        ''' <summary>小数の桁数の合計の上限</summary>
        Public Const MaxDigits As Integer = 38

        ''' <summary>合計の小数点以下の桁数の上限</summary>
        Public Const MaxScaleSum As Integer = 9

        ''' <summary>一覧の要素数の上限</summary>
        Public Const MaxList As Integer = 1000000

        ''' <summary>64 ビット符号つき整数の最大（合計の答えの範囲）</summary>
        Public Shared ReadOnly I63 As BigInteger = New BigInteger(Long.MaxValue)

        Private Shared ReadOnly WsChars As Char() = New Char() {" "c, ChrW(9), ChrW(13), ChrW(10), ChrW(&H3000)}

        ' ---------------------------------------------------------------- エラー

        ''' <summary>実行役の取り決めで !RANGE などに書き直されるエラーか（このモジュールの例外と、日付の部品の例外）</summary>
        Public Shared Function IsCaught(e As Exception) As Boolean
            Return TypeOf e Is HikariKitException OrElse TypeOf e Is HikariKitDateException
        End Function

        ''' <summary>例外が持つエラー番号（日付・このモジュール・既存のモジュールの例外。無ければ Nothing）</summary>
        Public Shared Function ErrorCodeOf(e As Exception) As String
            Dim p As System.Reflection.PropertyInfo = e.GetType().GetProperty("ErrorCode")
            Return If(p Is Nothing, Nothing, DirectCast(p.GetValue(e, Nothing), String))
        End Function

        ''' <summary>種類が Invalid か</summary>
        Public Shared Function KindIsInvalid(e As Exception) As Boolean
            Return KindOf(e) = HikariKitErrorKind.Invalid
        End Function

        Private Shared Function KindOf(e As Exception) As HikariKitErrorKind
            Dim he As HikariKitException = TryCast(e, HikariKitException)
            If he IsNot Nothing Then Return he.Kind
            Dim de As HikariKitDateException = DirectCast(e, HikariKitDateException)
            If de.Kind = HikariKitDateErrorKind.Range Then Return HikariKitErrorKind.Range
            If de.Kind = HikariKitDateErrorKind.Parse Then Return HikariKitErrorKind.Parse
            Return HikariKitErrorKind.Invalid
        End Function

        ''' <summary>エラーを実行役の書き方（<c>!INVALID@場所</c> など）にする</summary>
        Public Shared Function CodeOf(e As Exception) As String
            Dim he As HikariKitException = TryCast(e, HikariKitException)
            Dim wh As String = If(he IsNot Nothing, he.Where, Nothing)
            Return "!" & KindOf(e).ToString().ToUpperInvariant() & If(wh IsNot Nothing, "@" & wh, "")
        End Function

        ''' <summary>
        ''' 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
        ''' !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所
        ''' </summary>
        Public Shared Function At(e As Exception, [where] As String) As HikariKitException
            Dim kind As HikariKitErrorKind = KindOf(e)
            Dim code As String = ErrorCodeOf(e)
            If kind = HikariKitErrorKind.Range Then Return Fail.Range(errorCode:=code)
            ' 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
            If kind = HikariKitErrorKind.Parse Then
                kind = HikariKitErrorKind.Invalid
                code = MigrateErrorCodes.CellUnreadable
            End If
            Return New HikariKitException(kind, If(kind = HikariKitErrorKind.Invalid, "不正な値です（" & [where] & "）", "表の形が違います"), [where], code)
        End Function

        ''' <summary>
        ''' 既存のモジュールの関数を呼ぶ。そのモジュールの例外（ArgumentException の仲間）は !INVALID にする
        ''' （日付・このモジュールの例外はそのまま）
        ''' </summary>
        Public Shared Function [Lib](Of T)(f As Func(Of T)) As T
            Try
                Return f()
            Catch e As Exception When IsCaught(e)
                Throw
            Catch ex As ArgumentException
                Throw Fail.Invalid(errorCode:=ErrorCodeOf(ex))
            End Try
        End Function

        ' ---------------------------------------------------------------- spec・文字

        ''' <summary>全角の英数記号・全角空白を半角にする</summary>
        Public Shared Function FoldWidth(s As String) As String
            Return Tables.FullwidthAsciiToHalf(s)
        End Function

        ''' <summary>spec を読む（<c>名前=値;…</c>。Bizcore の spec と同じ決まり）</summary>
        Public Shared Function ParseOpts(spec As String, allowed As String(), Optional required As String() = Nothing) As Spec
            Return MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, allowed, required)
        End Function

        ''' <summary>spec の整数（-?[0-9]+・18 桁まで）。無ければ deflt。形・範囲の誤りは !INVALID@名前</summary>
        Public Shared Function OptInt(o As Spec, name As String, lo As Long, hi As Long, deflt As Long) As Long
            Return o.IntOr(name, deflt, lo, hi)
        End Function

        ''' <summary>spec の <c>1,3,5</c> の列番号の並び（1〜1000・重なりなし）。無ければ null。誤りは !INVALID@名前</summary>
        Public Shared Function OptCols(o As Spec, name As String, Optional maxn As Integer = 100) As List(Of Integer)
            If Not o.Has(name) Then Return Nothing
            Return ParseCols(o.Get(name), name, maxn)
        End Function

        ''' <summary>ASCII の 0〜9 だけの空でない文字列か</summary>
        Public Shared Function IsDig(s As String) As Boolean
            Return Num.IsAsciiDigits(s)
        End Function

        ''' <summary>前後の空白（半角の空白・タブ・改行・全角空白）を取る</summary>
        Public Shared Function Strip(s As String) As String
            Return s.Trim(WsChars)
        End Function

        ''' <summary>ASCII の英大文字だけを小文字にする</summary>
        Public Shared Function AsciiLower(s As String) As String
            Dim sb As StringBuilder = Nothing
            For i As Integer = 0 To s.Length - 1
                Dim c As Char = s(i)
                If AscW(c) >= AscW("A"c) AndAlso AscW(c) <= AscW("Z"c) Then
                    If sb Is Nothing Then sb = New StringBuilder(s)
                    sb(i) = ChrW(AscW(c) + 32)
                End If
            Next
            Return If(sb Is Nothing, s, sb.ToString())
        End Function

        ''' <summary>
        ''' 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）
        ''' </summary>
        Public Shared Function FoldKey(s As String, flags As Integer) As String
            If (flags And 2) <> 0 Then s = FoldWidth(s)
            If (flags And 1) <> 0 Then s = Strip(s)
            If (flags And 4) <> 0 Then s = AsciiLower(s)
            Return s
        End Function

        ''' <summary>列番号の並び（<c>1,3,5</c>）。誤りは !INVALID@where</summary>
        Public Shared Function ParseCols(v As String, [where] As String, Optional maxn As Integer = 100) As List(Of Integer)
            Dim parts As String() = v.Split(","c)
            If parts.Length > maxn Then Throw Fail.Invalid([where], "不正な値です", MigrateErrorCodes.BadColumnList)
            Dim output As New List(Of Integer)()
            For Each p As String In parts
                If Not IsDig(p) OrElse p.Length > 4 OrElse p(0) = "0"c Then Throw Fail.Invalid([where], "不正な値です", MigrateErrorCodes.BadColumnList)
                Dim n As Integer = Integer.Parse(p, CultureInfo.InvariantCulture)
                If n < 1 OrElse n > MaxCols OrElse output.Contains(n) Then Throw Fail.Invalid([where], "不正な値です", MigrateErrorCodes.BadColumnList)
                output.Add(n)
            Next
            Return output
        End Function

        ''' <summary>表の行数が上限を超えたら !RANGE</summary>
        Public Shared Sub CheckTable(t As IList(Of String()))
            If t.Count > MaxRows Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.TooManyRows)
        End Sub

        ''' <summary>1 始まりの列番号のセル。行が短ければ空</summary>
        Public Shared Function Cell(row As String(), c As Integer) As String
            Return If(c <= row.Length, row(c - 1), "")
        End Function

        ''' <summary>表の最大の幅</summary>
        Public Shared Function Width(t As IList(Of String())) As Integer
            Dim w As Integer = 0
            For Each r As String() In t
                If r.Length > w Then w = r.Length
            Next
            Return w
        End Function

        ''' <summary>列番号の確かめ（1 未満は !INVALID・1000 を超えると !RANGE）。c を返す</summary>
        Public Shared Function NeedCol(c As Integer) As Integer
            If c < 1 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadColumnNumber)
            If c > MaxCols Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.ColumnTooLarge)
            Return c
        End Function

        ''' <summary>見出し行を除いた（行番号つきの）データ行。表の行数も確かめる</summary>
        Public Shared Function DataRows(table As IList(Of String()), header As Boolean) As List(Of NumberedRow)
            CheckTable(table)
            Dim output As New List(Of NumberedRow)()
            For i As Integer = 1 To table.Count
                If header AndAlso i = 1 Then Continue For
                Dim nr As New NumberedRow()
                nr.Index = i
                nr.Row = table(i - 1)
                output.Add(nr)
            Next
            Return output
        End Function

        ''' <summary>文字列を Unicode のコードポイント順に比べる（Python の文字列の比べ方）</summary>
        Public Shared Function CompareCp(a As String, b As String) As Integer
            Dim n As Integer = Math.Min(a.Length, b.Length)
            For i As Integer = 0 To n - 1
                Dim x As Char = a(i)
                Dim y As Char = b(i)
                If x = y Then Continue For
                Dim sx As Boolean = Char.IsSurrogate(x)
                Dim sy As Boolean = Char.IsSurrogate(y)
                If sx AndAlso Not sy Then Return 1
                If Not sx AndAlso sy Then Return -1
                Return If(AscW(x) < AscW(y), -1, 1)
            Next
            Return If(a.Length = b.Length, 0, If(a.Length < b.Length, -1, 1))
        End Function

        ''' <summary>安定な並べ替え（等しいものは元の順のまま）。新しい一覧を返す</summary>
        Public Shared Function StableSort(Of T)(items As IList(Of T), cmp As Comparison(Of T)) As List(Of T)
            Dim idx As Integer() = New Integer(items.Count - 1) {}
            For i As Integer = 0 To idx.Length - 1
                idx(i) = i
            Next
            Array.Sort(idx, New Comparison(Of Integer)(
                Function(p As Integer, q As Integer) As Integer
                    Dim c As Integer = cmp(items(p), items(q))
                    Return If(c <> 0, c, p.CompareTo(q))
                End Function))
            Dim output As New List(Of T)(idx.Length)
            For Each i As Integer In idx
                output.Add(items(i))
            Next
            Return output
        End Function

        ''' <summary>文字列の一覧をコードポイント順に並べる（重複はそのまま）</summary>
        Public Shared Function SortedCp(items As IEnumerable(Of String)) As List(Of String)
            Dim l As New List(Of String)(items)
            l.Sort(New Comparison(Of String)(AddressOf CompareCp))
            Return l
        End Function

        ''' <summary>
        ''' 文字列の組（キー）を 1 つの文字列にする（区切りに左右されない。辞書・集合のキー用）
        ''' </summary>
        Public Shared Function JoinKey(parts As IList(Of String)) As String
            Dim sb As New StringBuilder()
            For Each p As String In parts
                sb.Append(p.Length.ToString(CultureInfo.InvariantCulture)).Append(":"c).Append(p)
            Next
            Return sb.ToString()
        End Function

        ' ---------------------------------------------------------------- 10 進数

        Private Shared Function StripLeadingZeros(s As String) As String
            Dim t As String = s.TrimStart("0"c)
            Return If(t.Length = 0, "0", t)
        End Function

        ''' <summary>
        ''' 数のゆれを読んで (符号つき整数, 小数点以下の桁数) にする。
        ''' 受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: <c>1234</c> <c>1,234</c>（3 桁区切りだけ）<c>12.50</c> <c>+5</c> <c>-5</c> <c>−5</c> <c>△5</c> <c>▲5</c>
        ''' <c>(1,234)</c> <c>¥1,234</c> <c>1,234円</c> <c>5-</c>（末尾のマイナス）<c>-¥5</c>。負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。
        ''' mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・2 小数点以下の末尾の 0 を落とす。
        ''' </summary>
        Public Shared Function ReadNumber(text As String, Optional mode As Integer = 0) As DecNum
            Dim s As String = FoldWidth(text)
            s = s.Replace("－"c, "-"c).Replace("−"c, "-"c).Replace("￥"c, "¥"c).Replace("，"c, ","c)
            s = Strip(s)
            Dim neg As Integer = 0
            If s.Length >= 2 AndAlso s(0) = "("c AndAlso s(s.Length - 1) = ")"c Then
                neg += 1
                s = Strip(s.Substring(1, s.Length - 2))
            End If
            If s.Length > 0 AndAlso (s(0) = "△"c OrElse s(0) = "▲"c) Then
                neg += 1
                s = Strip(s.Substring(1))
            End If
            If s.Length > 0 AndAlso (s(0) = "+"c OrElse s(0) = "-"c) Then
                If s(0) = "-"c Then neg += 1
                s = Strip(s.Substring(1))
            End If
            If s.Length > 0 AndAlso s(0) = "¥"c Then
                s = Strip(s.Substring(1))
                If s.Length > 0 AndAlso (s(0) = "+"c OrElse s(0) = "-"c) Then
                    If s(0) = "-"c Then neg += 1
                    s = Strip(s.Substring(1))
                End If
            End If
            If s.Length > 0 AndAlso s(s.Length - 1) = "円"c Then s = Strip(s.Substring(0, s.Length - 1))
            If s.Length > 0 AndAlso s(s.Length - 1) = "-"c Then
                neg += 1
                s = Strip(s.Substring(0, s.Length - 1))
            End If
            If neg > 1 OrElse s.Length = 0 Then Throw Fail.Parse("読み取れません", Nothing, MigrateErrorCodes.NumberUnreadable)
            Dim ip As String
            Dim fp As String
            Dim dot As Integer = s.IndexOf("."c)
            If dot >= 0 Then
                ip = s.Substring(0, dot)
                fp = s.Substring(dot + 1)
                If Not IsDig(fp) Then Throw Fail.Parse("読み取れません", Nothing, MigrateErrorCodes.NumberUnreadable)
            Else
                ip = s
                fp = ""
            End If
            If ip.IndexOf(","c) >= 0 Then
                Dim g As String() = ip.Split(","c)
                Dim ok As Boolean = g(0).Length >= 1 AndAlso g(0).Length <= 3
                Dim i As Integer = 1
                While ok AndAlso i < g.Length
                    If g(i).Length <> 3 Then ok = False
                    i += 1
                End While
                i = 0
                While ok AndAlso i < g.Length
                    If Not IsDig(g(i)) Then ok = False
                    i += 1
                End While
                If Not ok Then Throw Fail.Parse("読み取れません", Nothing, MigrateErrorCodes.NumberUnreadable)
                ip = String.Concat(g)
            End If
            If Not IsDig(ip) Then Throw Fail.Parse("読み取れません", Nothing, MigrateErrorCodes.NumberUnreadable)
            ip = StripLeadingZeros(ip)
            If mode = 2 Then
                fp = fp.TrimEnd("0"c)
            ElseIf mode = 1 Then
                If fp.Trim("0"c).Length <> 0 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.NotWholeNumber)
                fp = ""
            End If
            If If(ip = "0", 0, ip.Length) + fp.Length > MaxDigits Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.NumberTooLong)      ' 整数部が 0 だけなら 0 桁と数える
            Dim v As BigInteger = BigInteger.Parse(ip & fp, CultureInfo.InvariantCulture)
            Return New DecNum(If(neg <> 0 AndAlso Not v.IsZero, BigInteger.Negate(v), v), fp.Length)
        End Function

        ''' <summary>整数 v と小数点以下の桁数 scale から、小数の文字列（<c>-1.50</c>）にする</summary>
        Public Shared Function FmtDec(v As BigInteger, scale As Integer) As String
            Dim a As BigInteger = BigInteger.Abs(v)
            Dim s As String = a.ToString(CultureInfo.InvariantCulture).PadLeft(scale + 1, "0"c)
            Dim body As String = If(scale = 0, s, s.Substring(0, s.Length - scale) & "." & s.Substring(s.Length - scale))
            Return If(v.Sign < 0, "-" & body, body)
        End Function

        ''' <summary>小数点以下の桁数を s から newScale にする（桁が減るときは端数処理 mode）</summary>
        Public Shared Function Rescale(v As BigInteger, s As Integer, newScale As Integer, mode As Integer) As BigInteger
            If newScale >= s Then Return v * Num.Pow10(newScale - s)
            Return Num.RoundDiv(v, Num.Pow10(s - newScale), mode)
        End Function

        ''' <summary>絶対値の 10 進の桁数</summary>
        Public Shared Function NDigits(v As BigInteger) As Integer
            Return BigInteger.Abs(v).ToString(CultureInfo.InvariantCulture).Length
        End Function

        ''' <summary>2 つの数を比べる（-1・0・1）</summary>
        Public Shared Function DecCmp(a As DecNum, b As DecNum) As Integer
            Dim sc As Integer = Math.Max(a.S, b.S)
            Dim x As BigInteger = a.V * Num.Pow10(sc - a.S)
            Dim y As BigInteger = b.V * Num.Pow10(sc - b.S)
            Return If(x.CompareTo(y) < 0, -1, If(x.CompareTo(y) > 0, 1, 0))
        End Function

        ' ---------------------------------------------------------------- 空・真偽のゆれ

        Private Shared ReadOnly BlankTokens As String() = New String() {"", "null", "nil", "n/a", "-", "--", "\n"}

        Private Shared ReadOnly TrueTokens As String() = New String() {
            "1", "y", "yes", "true", "t", "on", "有", "有り", "あり", "○", "〇", "◯", "◎",
            "はい", "要", "真"}

        Private Shared ReadOnly FalseTokens As String() = New String() {
            "0", "n", "no", "false", "f", "off", "無", "無し", "なし", "×", "✕", "いいえ",
            "不要", "偽"}

        Private Shared Function Tok(s As String) As String
            Return AsciiLower(Strip(FoldWidth(s)))
        End Function

        ''' <summary>空のゆれ（空・NULL・-・n/a など）か</summary>
        Public Shared Function IsBlank(text As String) As Boolean
            Return Array.IndexOf(BlankTokens, Tok(text)) >= 0
        End Function

        ''' <summary>真偽のゆれを読む。空なら null、読めなければ !INVALID</summary>
        Public Shared Function ParseBool(text As String) As Boolean?
            Dim t As String = Tok(text)
            If Array.IndexOf(BlankTokens, t) >= 0 Then Return Nothing
            If Array.IndexOf(TrueTokens, t) >= 0 Then Return True
            If Array.IndexOf(FalseTokens, t) >= 0 Then Return False
            Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadBool)
        End Function

        ' ---------------------------------------------------------------- 長さ・文字

        ''' <summary>長さの数え方: 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数。CP932 で表せない文字があれば !INVALID</summary>
        Public Shared Function CharLen(cp As Integer, unit As Integer) As Integer
            If unit = 0 Then Return 1
            If unit = 2 Then Return If(cp < &H80, 1, If(cp < &H800, 2, If(cp < &H10000, 3, 4)))
            If Not MileageTechno.HikariKit.Text.Cp932.IsCp932Char(cp) Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.CharNotCp932)
            Return If(cp <= &H7F OrElse (cp >= &HFF61 AndAlso cp <= &HFF9F), 1, 2)
        End Function

        ''' <summary>文字列の長さ（unit は <see cref="CharLen"/> と同じ）</summary>
        Public Shared Function TextLength(s As String, unit As Integer) As Integer
            Dim total As Integer = 0
            For Each cp As Integer In CodePoints.ToArray(s)
                total += CharLen(cp, unit)
            Next
            Return total
        End Function

        ''' <summary>対になっていないサロゲートがあれば !INVALID</summary>
        Public Shared Sub SurrogateFree(s As String)
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If Char.IsHighSurrogate(c) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then
                    i += 2
                    Continue While
                End If
                If Char.IsSurrogate(c) Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.SurrogateChar)
                i += 1
            End While
        End Sub

        ''' <summary>
        ''' (整数, 桁数) の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
        ''' check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE（答えだけを確かめる）。
        ''' check でない（等しいかを調べるだけの）ときは大きさを見ない。
        ''' </summary>
        Public Shared Function SumScaled(vals As IList(Of DecNum), Optional check As Boolean = True) As DecNum
            Dim sc As Integer = 0
            For Each d As DecNum In vals
                If d.S > sc Then sc = d.S
            Next
            If sc > MaxScaleSum Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.ScaleTooLarge)
            Dim total As BigInteger = BigInteger.Zero
            For Each d As DecNum In vals
                total += d.V * Num.Pow10(sc - d.S)
            Next
            If check AndAlso BigInteger.Abs(total) > I63 Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.SumOutOfRange)
            Return New DecNum(total, sc)
        End Function
    End Class

End Namespace
