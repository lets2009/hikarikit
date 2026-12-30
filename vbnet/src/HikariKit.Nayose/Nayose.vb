Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text
Imports PartsResult = MileageTechno.HikariKit.Nayose.CompanyParts

Namespace MileageTechno.HikariKit.Nayose

    ''' <summary>
    ''' 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
    ''' 表（幅・互換・旧字体・法人格・カナ）は <c>NayoseTables</c> に埋め込んである。
    ''' .NET の <c>String.Normalize</c> は使わない（全言語で同じ結果にするため）。
    ''' 文字は Unicode の符号位置（コードポイント）で扱うので、𠮷 のような 4 バイトの文字も 1 文字。
    ''' </summary>
    Public NotInheritable Class Nayose

        ''' <summary>英数字・記号は半角、カナは全角にそろえる</summary>
        Public Const Width As Integer = 1

        ''' <summary>囲み文字・単位記号・互換漢字などを分解する</summary>
        Public Const Compat As Integer = 2

        ''' <summary>旧字体・異体字を標準の字にする</summary>
        Public Const Kanji As Integer = 4

        ''' <summary>空白を取り除く</summary>
        Public Const Space As Integer = 8

        ''' <summary>英字を大文字にそろえる</summary>
        Public Const [Case] As Integer = 16

        ''' <summary>ハイフン・長音・ダッシュの類を 1 種類にそろえる</summary>
        Public Const Hyphen As Integer = 32

        ''' <summary>中黒・読点・括弧などの区切り記号を取り除く</summary>
        Public Const Symbol As Integer = 64

        ''' <summary>カナのゆれを吸収する</summary>
        Public Const KanaLoose As Integer = 128

        ''' <summary>Width | Compat | Kanji | Space | Case | Hyphen</summary>
        Public Const Standard As Integer = 63

        ''' <summary>全部</summary>
        Public Const Loose As Integer = 255

        ''' <summary>corpMode：法人格はそのまま</summary>
        Public Const CorpKeep As Integer = 0

        ''' <summary>corpMode：法人格を取り除く</summary>
        Public Const CorpRemove As Integer = 1

        ''' <summary>corpMode：法人格を正式名に統一する</summary>
        Public Const CorpUnify As Integer = 2

        Private NotInheritable Class CorpVariant
            Friend ReadOnly Text As Integer()
            Friend ReadOnly Id As Integer
            Friend ReadOnly Pos As Char

            Friend Sub New(text As Integer(), id As Integer, pos As Char)
                Me.Text = text
                Me.Id = id
                Me.Pos = pos
            End Sub
        End Class

        Private Shared ReadOnly CompatMap As New Dictionary(Of Integer, Integer())()
        Private Shared ReadOnly WideMap As New Dictionary(Of Integer, Integer)()
        Private Shared ReadOnly NarrowMap As New Dictionary(Of Integer, Integer)()
        Private Shared ReadOnly ComposeMap As New Dictionary(Of Long, Integer)()
        Private Shared ReadOnly KanjiMap As New Dictionary(Of Integer, Integer)()
        Private Shared ReadOnly KanaFirst As New Dictionary(Of Integer, Integer)()
        Private Shared ReadOnly KanaSmall As New Dictionary(Of Integer, Integer)()
        Private Shared ReadOnly KanaVoice As New Dictionary(Of Integer, Integer)()
        Private Shared ReadOnly Symbols As New HashSet(Of Integer)()
        Private Shared ReadOnly Hyphens As New HashSet(Of Integer)()
        Private Shared ReadOnly Spaces As New HashSet(Of Integer)()
        Private Shared ReadOnly CorpVariants As New List(Of CorpVariant)()
        Private Shared ReadOnly CorpFormal As New Dictionary(Of Integer, Integer())()

        Private Shared ReadOnly ChNo As Integer = AscW("の"c)
        Private Shared ReadOnly ChNoKana As Integer = AscW("ノ"c)
        Private Shared ReadOnly ChNoOld As Integer = AscW("之"c)
        Private Shared ReadOnly ChBan As Integer = AscW("番"c)
        Private Shared ReadOnly ChChou As Integer = AscW("丁"c)
        Private Shared ReadOnly ChMe As Integer = AscW("目"c)
        Private Shared ReadOnly ChChi As Integer = AscW("地"c)
        Private Shared ReadOnly ChGou As Integer = AscW("号"c)
        Private Shared ReadOnly ChShitsu As Integer = AscW("室"c)
        Private Shared ReadOnly ChJuu As Integer = AscW("十"c)
        Private Shared ReadOnly ChSmallKe As Integer = AscW("ヶ"c)
        Private Shared ReadOnly ChSmallKeH As Integer = AscW("ゖ"c)
        Private Shared ReadOnly ChKe As Integer = AscW("ケ"c)
        Private Shared ReadOnly ChGa As Integer = AscW("が"c)

        Shared Sub New()
            For Each line As String In NayoseTables.Compat
                Dim f As String() = line.Split(";"c)
                Dim cp As Integer = HexToInt(f(0))
                Dim [to] As Integer() = HexList(f(2))
                Select Case f(1)
                    Case "wide"
                        WideMap(cp) = [to](0)
                    Case "narrow"
                        NarrowMap(cp) = [to](0)
                    Case "compose"
                        ComposeMap((CLng([to](0)) << 32) Or CLng([to](1))) = cp
                    Case Else
                        CompatMap(cp) = [to]
                End Select
            Next
            For Each line As String In NayoseTables.Kanji
                Dim f As String() = line.Split(";"c)
                KanjiMap(HexToInt(f(0))) = HexToInt(f(1))
            Next
            For Each line As String In NayoseTables.Kana
                Dim f As String() = line.Split(";"c)
                Dim m As Dictionary(Of Integer, Integer) = If(f(0) = "first", KanaFirst, If(f(0) = "small", KanaSmall, KanaVoice))
                m(HexToInt(f(1))) = HexToInt(f(2))
            Next
            For Each line As String In NayoseTables.Corp
                Dim f As String() = line.Split(";"c)
                Dim id As Integer = Integer.Parse(f(0), CultureInfo.InvariantCulture)
                Dim formal As Integer() = HexList(f(1))
                CorpFormal(id) = formal
                Dim add As New List(Of CorpVariant)()
                add.Add(New CorpVariant(formal, id, "A"c))
                If f(2).Length > 0 Then
                    For Each sh As String In f(2).Split("|"c)
                        add.Add(New CorpVariant(Wrap(AscW("("c), HexList(sh), AscW(")"c)), id, "A"c))
                    Next
                End If
                If f(3).Length > 0 Then
                    Dim z As Integer() = HexList(f(3))
                    add.Add(New CorpVariant(Wrap(-1, z, AscW(")"c)), id, "F"c))
                    add.Add(New CorpVariant(Wrap(AscW("("c), z, -1), id, "B"c))
                End If
                For Each v As CorpVariant In add
                    ' 検出に使う形（Compat | Width | Kanji をかけたもの）
                    CorpVariants.Add(New CorpVariant(NormalizeCps(v.Text, Compat Or Width Or Kanji), v.Id, v.Pos))
                Next
            Next
            For Each c As Integer In ToCodePoints("・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》")
                Symbols.Add(c)
            Next
            For Each c As Integer In New Integer() {&H2D, &H2010, &H2011, &H2012, &H2013, &H2014, &H2015, &H2212, &HFF0D, &H30FC, &HFF70, &H2500, &H2501, &HFE58, &HFE63}
                Hyphens.Add(c)
            Next
            For Each c As Integer In New Integer() {&H9, &HA, &HB, &HC, &HD, &H20, &HA0, &H1680, &H2028, &H2029, &H202F, &H205F, &H3000}
                Spaces.Add(c)
            Next
            For c As Integer = &H2000 To &H200A
                Spaces.Add(c)
            Next
        End Sub

        Private Sub New()
        End Sub

        ' ------------------------------------------------------------ 部品

        Private Shared Function HexToInt(s As String) As Integer
            Return Integer.Parse(s, NumberStyles.AllowHexSpecifier, CultureInfo.InvariantCulture)
        End Function

        Private Shared Function HexList(s As String) As Integer()
            If s.Length = 0 Then Return New Integer() {}
            Dim p As String() = s.Split(" "c)
            Dim r(p.Length - 1) As Integer
            For i As Integer = 0 To p.Length - 1
                r(i) = HexToInt(p(i))
            Next
            Return r
        End Function

        ''' <summary>前後に 1 文字ずつ付ける（-1 なら付けない）</summary>
        Private Shared Function Wrap(before As Integer, mid As Integer(), after As Integer) As Integer()
            Dim r As New List(Of Integer)()
            If before >= 0 Then r.Add(before)
            r.AddRange(mid)
            If after >= 0 Then r.Add(after)
            Return r.ToArray()
        End Function

        ''' <summary>文字列 → 符号位置。対になっていないサロゲートはそのまま 1 つとして扱う</summary>
        Private Shared Function ToCodePoints(s As String) As Integer()
            Dim r As New List(Of Integer)(s.Length)
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If Char.IsHighSurrogate(c) AndAlso i + 1 < s.Length AndAlso Char.IsLowSurrogate(s(i + 1)) Then
                    r.Add(Char.ConvertToUtf32(c, s(i + 1)))
                    i += 2
                Else
                    r.Add(AscW(c) And &HFFFF)
                    i += 1
                End If
            End While
            Return r.ToArray()
        End Function

        Private Shared Function Str(cps As Integer()) As String
            Dim sb As New StringBuilder(cps.Length)
            For Each c As Integer In cps
                If c >= &H10000 Then
                    sb.Append(Char.ConvertFromUtf32(c))
                Else
                    sb.Append(ChrW(c))
                End If
            Next
            Return sb.ToString()
        End Function

        Private Shared Sub CheckFlags(flags As Integer)
            If flags < 0 OrElse flags > 255 Then
                Throw New HikariKitNayoseException("flags は 0〜255", NayoseErrorCodes.BadFlags)
            End If
        End Sub

        Private Shared Function IsKana(c As Integer) As Boolean
            Return (c >= &H3041 AndAlso c <= &H3096) OrElse (c >= &H309D AndAlso c <= &H309F) OrElse (c >= &H30A1 AndAlso c <= &H30FA) _
                OrElse (c >= &H30FC AndAlso c <= &H30FF) OrElse (c >= &H31F0 AndAlso c <= &H31FF) OrElse (c >= &HFF66 AndAlso c <= &HFF9F)
        End Function

        Private Shared Function IsKanji(c As Integer) As Boolean
            Return (c >= &H3400 AndAlso c <= &H4DBF) OrElse (c >= &H4E00 AndAlso c <= &H9FFF) OrElse (c >= &HF900 AndAlso c <= &HFAFF) _
                OrElse (c >= &H20000 AndAlso c <= &H2FA1F) OrElse c = &H3005
        End Function

        ' ------------------------------------------------------------ normalize_text

        Private Shared Function ApplyCompat(src As Integer()) As Integer()
            Dim out As New List(Of Integer)(src.Length)
            For Each c As Integer In src
                Dim [to] As Integer() = Nothing
                If CompatMap.TryGetValue(c, [to]) Then
                    out.AddRange([to])
                Else
                    out.Add(c)
                End If
            Next
            Return out.ToArray()
        End Function

        Private Shared Function ApplyWidth(src As Integer()) As Integer()
            Dim out As New List(Of Integer)(src.Length)
            For Each c As Integer In src
                Dim w As Integer
                If WideMap.TryGetValue(c, w) Then
                    out.Add(w)
                    Continue For
                End If
                Dim m As Integer
                If Not NarrowMap.TryGetValue(c, m) Then
                    out.Add(c)
                    Continue For
                End If
                If c = &HFF9E OrElse c = &HFF9F Then
                    Dim mark As Integer = If(c = &HFF9E, &H3099, &H309A)
                    If out.Count > 0 Then
                        Dim comp As Integer
                        If ComposeMap.TryGetValue((CLng(out(out.Count - 1)) << 32) Or CLng(mark), comp) Then
                            out(out.Count - 1) = comp
                            Continue For
                        End If
                    End If
                End If
                out.Add(m)
            Next
            Return out.ToArray()
        End Function

        Private Shared Function ApplyKanji(src As Integer()) As Integer()
            Dim out(src.Length - 1) As Integer
            For i As Integer = 0 To src.Length - 1
                Dim n As Integer
                out(i) = If(KanjiMap.TryGetValue(src(i), n), n, src(i))
            Next
            Return out
        End Function

        Private Shared Function ApplyHyphen(src As Integer()) As Integer()
            Dim out As New List(Of Integer)(src.Length)
            For Each c As Integer In src
                If Hyphens.Contains(c) Then
                    out.Add(If(out.Count > 0 AndAlso IsKana(out(out.Count - 1)), &H30FC, &H2D))
                Else
                    out.Add(c)
                End If
            Next
            Return out.ToArray()
        End Function

        Private Shared Function LooseOne(c0 As Integer) As Integer
            Dim c As Integer = c0
            Dim hira As Boolean = (c >= &H3041 AndAlso c <= &H3096) OrElse c = &H309D OrElse c = &H309E
            If hira Then c += &H60
            Dim v As Integer
            If KanaFirst.TryGetValue(c, v) Then c = v
            If KanaSmall.TryGetValue(c, v) Then c = v
            If KanaVoice.TryGetValue(c, v) Then c = v
            If hira Then c -= &H60
            Return c
        End Function

        Private Shared Function ApplyLoose(src As Integer()) As Integer()
            Dim out As New List(Of Integer)(src.Length)
            For Each c As Integer In src
                If c = &H30FC OrElse (c >= &H3099 AndAlso c <= &H309C) Then Continue For
                out.Add(LooseOne(c))
            Next
            Return out.ToArray()
        End Function

        Private Shared Function ApplyUpper(src As Integer()) As Integer()
            Dim out(src.Length - 1) As Integer
            For i As Integer = 0 To src.Length - 1
                Dim c As Integer = src(i)
                If (c >= &H61 AndAlso c <= &H7A) OrElse (c >= &HFF41 AndAlso c <= &HFF5A) Then c -= &H20
                out(i) = c
            Next
            Return out
        End Function

        Private Shared Function Remove(src As Integer(), [set] As HashSet(Of Integer)) As Integer()
            Dim out As New List(Of Integer)(src.Length)
            For Each c As Integer In src
                If Not [set].Contains(c) Then out.Add(c)
            Next
            Return out.ToArray()
        End Function

        Private Shared Function NormalizeCps(cps0 As Integer(), flags As Integer) As Integer()
            Dim cps As Integer() = cps0
            If (flags And Compat) <> 0 Then cps = ApplyCompat(cps)
            If (flags And Width) <> 0 Then cps = ApplyWidth(cps)
            If (flags And Kanji) <> 0 Then cps = ApplyKanji(cps)
            If (flags And Hyphen) <> 0 Then cps = ApplyHyphen(cps)
            If (flags And KanaLoose) <> 0 Then cps = ApplyLoose(cps)
            If (flags And Symbol) <> 0 Then cps = Remove(cps, Symbols)
            If (flags And Space) <> 0 Then cps = Remove(cps, Spaces)
            If (flags And [Case]) <> 0 Then cps = ApplyUpper(cps)
            Return cps
        End Function

        ''' <summary>
        ''' 汎用のそろえ。順番は Compat → Width → Kanji → Hyphen → KanaLoose → Symbol → Space → Case。
        ''' </summary>
        ''' <exception cref="HikariKitNayoseException">flags が 0〜255 でないとき</exception>
        Public Shared Function NormalizeText(s As String, flags As Integer) As String
            Try
                CheckFlags(flags)
                Return Str(NormalizeCps(ToCodePoints(s), flags))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeText, New Object() {s, flags})
                Throw
            End Try
        End Function

        ''' <summary>旧字体・異体字を標準の字に置き換えるだけ</summary>
        Public Shared Function StandardKanji(s As String) As String
            Return Str(ApplyKanji(ToCodePoints(s)))
        End Function

        Private Shared Function Trim(src As Integer()) As Integer()
            Dim a As Integer = 0
            Dim b As Integer = src.Length
            While a < b AndAlso Spaces.Contains(src(a))
                a += 1
            End While
            While b > a AndAlso Spaces.Contains(src(b - 1))
                b -= 1
            End While
            Return Slice(src, a, b)
        End Function

        Private Shared Function Slice(src As Integer(), a As Integer, b As Integer) As Integer()
            Dim r(b - a - 1) As Integer
            Array.Copy(src, a, r, 0, b - a)
            Return r
        End Function

        ' ------------------------------------------------------------ 会社・法人

        Private Shared Function StartsWith(s As Integer(), p As Integer()) As Boolean
            If p.Length > s.Length Then Return False
            For i As Integer = 0 To p.Length - 1
                If s(i) <> p(i) Then Return False
            Next
            Return True
        End Function

        Private Shared Function EndsWith(s As Integer(), p As Integer()) As Boolean
            If p.Length > s.Length Then Return False
            Dim off As Integer = s.Length - p.Length
            For i As Integer = 0 To p.Length - 1
                If s(off + i) <> p(i) Then Return False
            Next
            Return True
        End Function

        ''' <summary>法人格の種類・位置・本体を返す。本体は Compat・Width・Kanji をかけ、前後の空白を取り除いた形。</summary>
        Public Shared Function CompanyParts(s As String) As PartsResult
            Dim d As Integer() = Trim(NormalizeCps(ToCodePoints(s), Compat Or Width Or Kanji))
            Dim bestLen As Integer = -1
            Dim bestId As Integer = 0
            For Each v As CorpVariant In CorpVariants
                If (v.Pos = "A"c OrElse v.Pos = "F"c) AndAlso StartsWith(d, v.Text) Then
                    If v.Text.Length > bestLen OrElse (v.Text.Length = bestLen AndAlso v.Id < bestId) Then
                        bestLen = v.Text.Length
                        bestId = v.Id
                    End If
                End If
            Next
            If bestLen >= 0 Then
                Return New PartsResult(bestId, PartsResult.PositionFront, Str(Trim(Slice(d, bestLen, d.Length))))
            End If
            For Each v As CorpVariant In CorpVariants
                If (v.Pos = "A"c OrElse v.Pos = "B"c) AndAlso EndsWith(d, v.Text) Then
                    If v.Text.Length > bestLen OrElse (v.Text.Length = bestLen AndAlso v.Id < bestId) Then
                        bestLen = v.Text.Length
                        bestId = v.Id
                    End If
                End If
            Next
            If bestLen >= 0 Then
                Return New PartsResult(bestId, PartsResult.PositionBack, Str(Trim(Slice(d, 0, d.Length - bestLen))))
            End If
            Return New PartsResult(0, PartsResult.PositionNone, Str(d))
        End Function

        ''' <summary>
        ''' 会社・法人名のそろえ。corpMode が 1・2 のときは、法人格の検出のために先に Compat・Width・Kanji をかける
        ''' （flags に含まれていなくても本体に反映される）。
        ''' </summary>
        ''' <param name="s">会社名</param>
        ''' <param name="flags">0〜255</param>
        ''' <param name="corpMode">0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）</param>
        ''' <exception cref="HikariKitNayoseException">flags・corpMode が範囲外のとき</exception>
        Public Shared Function NormalizeCompany(s As String, flags As Integer, corpMode As Integer) As String
            Try
                CheckFlags(flags)
                If corpMode < 0 OrElse corpMode > 2 Then
                    Throw New HikariKitNayoseException("corp_mode は 0〜2", ComErrorCodes.BadEnum)
                End If
                If corpMode = CorpKeep Then Return NormalizeText(s, flags)
                Dim p As PartsResult = CompanyParts(s)
                Dim body As String = p.Body
                If corpMode = CorpUnify AndAlso p.Type <> 0 Then
                    Dim formal As String = Str(CorpFormal(p.Type))
                    body = If(p.Position = PartsResult.PositionFront, formal & body, body & formal)
                End If
                Return NormalizeText(body, flags)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeCompany, New Object() {s, flags, corpMode})
                Throw
            End Try
        End Function

        ' ------------------------------------------------------------ 個人・カナ・住所

        ''' <summary>個人の氏名のそろえ。前後の空白を取り除いてから <see cref="NormalizeText(String, Integer)"/>。</summary>
        Public Shared Function NormalizePerson(s As String, flags As Integer) As String
            Try
                CheckFlags(flags)
                Return Str(NormalizeCps(Trim(ToCodePoints(s)), flags))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizePerson, New Object() {s, flags})
                Throw
            End Try
        End Function

        ''' <summary>読みのカナのそろえ。ひらがな→カタカナを行い、Width を必ず付けて <see cref="NormalizeText(String, Integer)"/>。</summary>
        Public Shared Function NormalizeKana(s As String, flags As Integer) As String
            Try
                CheckFlags(flags)
                Dim cps As Integer() = ToCodePoints(s)
                For i As Integer = 0 To cps.Length - 1
                    Dim c As Integer = cps(i)
                    If (c >= &H3041 AndAlso c <= &H3096) OrElse c = &H309D OrElse c = &H309E Then cps(i) = c + &H60
                Next
                Return Str(NormalizeCps(cps, flags Or Width))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeKana, New Object() {s, flags})
                Throw
            End Try
        End Function

        Private Const KNum As String = "〇一二三四五六七八九十百千"

        Private Shared Function IsKNum(c As Integer) As Boolean
            Return c < &H10000 AndAlso KNum.IndexOf(ChrW(c)) >= 0
        End Function

        Private Shared Function IsDigit(c As Integer) As Boolean
            Return c >= &H30 AndAlso c <= &H39
        End Function

        Private Shared Function Has(t As Integer(), i As Integer, lit As String) As Boolean
            If i + lit.Length > t.Length Then Return False
            For k As Integer = 0 To lit.Length - 1
                If t(i + k) <> AscW(lit(k)) Then Return False
            Next
            Return True
        End Function

        Private Shared Function KDigit(c As Integer) As Integer
            If c >= &H10000 Then Return -1
            Return "〇一二三四五六七八九".IndexOf(ChrW(c))
        End Function

        Private Shared Function KUnit(c As Integer) As Integer
            If c = ChJuu Then Return 10
            If c = AscW("百"c) Then Return 100
            If c = AscW("千"c) Then Return 1000
            Return 0
        End Function

        ''' <summary>漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ Nothing。</summary>
        Private Shared Function KanjiNumber(t As Integer(), [from] As Integer, [to] As Integer) As String
            Dim pos As Boolean = False
            For i As Integer = [from] To [to] - 1
                If KUnit(t(i)) <> 0 Then pos = True
            Next
            If Not pos Then
                Dim sb As New StringBuilder()
                For i As Integer = [from] To [to] - 1
                    sb.Append(KDigit(t(i)).ToString(CultureInfo.InvariantCulture))
                Next
                Return sb.ToString()
            End If
            Dim total As Integer = 0
            Dim cur As Integer = -1
            Dim last As Integer = 10000
            For i As Integer = [from] To [to] - 1
                Dim c As Integer = t(i)
                Dim u As Integer = KUnit(c)
                If u = 0 Then
                    If cur <> -1 Then Return Nothing
                    cur = KDigit(c)
                Else
                    If u >= last Then Return Nothing
                    total += (If(cur = -1, 1, cur)) * u
                    cur = -1
                    last = u
                End If
            Next
            If cur <> -1 Then total += cur
            Return total.ToString(CultureInfo.InvariantCulture)
        End Function

        Private Shared Function AfterHyphen(out As List(Of Integer)) As Boolean
            Dim k As Integer = out.Count
            While k > 0 AndAlso IsDigit(out(k - 1))
                k -= 1
            End While
            Return k > 0 AndAlso out(k - 1) = &H2D
        End Function

        Private Shared Function IsNoChar(c As Integer) As Boolean
            Return c = ChNo OrElse c = ChNoKana OrElse c = ChNoOld
        End Function

        Private Shared Function AddressRules(t0 As Integer()) As Integer()
            Dim t As Integer() = t0
            ' 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
            Dim out As New List(Of Integer)()
            Dim i As Integer = 0
            While i < t.Length
                If IsKNum(t(i)) Then
                    Dim j As Integer = i
                    While j < t.Length AndAlso IsKNum(t(j))
                        j += 1
                    End While
                    Dim conv As String = Nothing
                    Dim n As Integer = out.Count
                    Dim afterNo As Boolean = n >= 2 AndAlso IsNoChar(out(n - 1)) _
                        AndAlso (out(n - 2) = ChBan _
                                 OrElse (n >= 3 AndAlso out(n - 3) = ChChou AndAlso out(n - 2) = ChMe) _
                                 OrElse (n >= 3 AndAlso out(n - 3) = ChBan AndAlso out(n - 2) = ChChi))
                    If afterNo Then
                        conv = KanjiNumber(t, i, j)
                    ElseIf Has(t, j, "丁目") OrElse Has(t, j, "番地") OrElse Has(t, j, "号") OrElse Has(t, j, "階") Then
                        conv = KanjiNumber(t, i, j)
                    ElseIf Has(t, j, "番") AndAlso Not (j - i = 1 AndAlso t(i) = ChJuu) Then
                        If j + 1 < t.Length AndAlso (IsDigit(t(j + 1)) OrElse IsKNum(t(j + 1))) Then
                            conv = KanjiNumber(t, i, j)
                        End If
                    End If
                    If conv IsNot Nothing Then
                        For k As Integer = 0 To conv.Length - 1
                            out.Add(AscW(conv(k)))
                        Next
                    Else
                        For k As Integer = i To j - 1
                            out.Add(t(k))
                        Next
                    End If
                    i = j
                Else
                    out.Add(t(i))
                    i += 1
                End If
            End While
            t = out.ToArray()
            ' 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
            out = New List(Of Integer)()
            i = 0
            While i < t.Length
                Dim c As Integer = t(i)
                If i > 0 AndAlso IsDigit(t(i - 1)) Then
                    Dim unit As String = Nothing
                    If Has(t, i, "丁目") Then
                        unit = "丁目"
                    ElseIf Has(t, i, "番地") Then
                        unit = "番地"
                    ElseIf Has(t, i, "番") Then
                        unit = "番"
                    End If
                    If unit IsNot Nothing Then
                        Dim k As Integer = i + unit.Length
                        If k < t.Length AndAlso IsDigit(t(k)) Then
                            out.Add(&H2D)
                            i = k
                            Continue While
                        End If
                        If k + 1 < t.Length AndAlso IsNoChar(t(k)) AndAlso IsDigit(t(k + 1)) Then
                            out.Add(&H2D)
                            i = k + 1
                            Continue While
                        End If
                    End If
                    If IsNoChar(c) AndAlso i + 1 < t.Length AndAlso IsDigit(t(i + 1)) Then
                        out.Add(&H2D)
                        i += 1
                        Continue While
                    End If
                    If c = ChGou AndAlso (i + 1 = t.Length OrElse (t(i + 1) <> ChShitsu AndAlso AfterHyphen(out))) Then
                        i += 1
                        Continue While
                    End If
                End If
                out.Add(c)
                i += 1
            End While
            t = out.ToArray()
            ' 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
            out = New List(Of Integer)()
            For i = 0 To t.Length - 1
                Dim c As Integer = t(i)
                Dim prevK As Boolean = i > 0 AndAlso IsKanji(t(i - 1))
                Dim nextK As Boolean = i + 1 < t.Length AndAlso IsKanji(t(i + 1))
                If c = ChSmallKe OrElse c = ChSmallKeH Then
                    out.Add(ChKe)
                ElseIf c = ChGa AndAlso prevK AndAlso nextK Then
                    out.Add(ChKe)
                ElseIf IsNoChar(c) AndAlso prevK AndAlso nextK Then
                    out.Add(ChNoKana)
                Else
                    out.Add(c)
                End If
            Next
            Return out.ToArray()
        End Function

        ''' <summary>住所のそろえ。Compat・Width・Hyphen を必ず付けて <see cref="NormalizeText(String, Integer)"/> し、漢数字・丁目番地号・ヶ・ノ をそろえる。</summary>
        Public Shared Function NormalizeAddress(s As String, flags As Integer) As String
            Try
                CheckFlags(flags)
                Return Str(AddressRules(NormalizeCps(ToCodePoints(s), flags Or Width Or Compat Or Hyphen)))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeAddress, New Object() {s, flags})
                Throw
            End Try
        End Function
    End Class

End Namespace
