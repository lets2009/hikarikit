Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Dates
Imports MileageTechno.HikariKit.DatesText
Imports MileageTechno.HikariKit.Text
Imports NayoseLib = MileageTechno.HikariKit.Nayose.Nayose
Imports NumberCheckDigits = MileageTechno.HikariKit.Number.CheckDigits
Imports NumberPhone = MileageTechno.HikariKit.Number.PhoneNumbers

Namespace MileageTechno.HikariKit.Migrate

    ''' <summary>変換の種類の引数 1 つの仕様（整数・文字列・候補から選ぶ）</summary>
    Friend NotInheritable Class PSpec
        Public Type As Integer                ' 0 整数・1 文字列・2 候補
        Public Lo As Long                     ' 整数の範囲
        Public Hi As Long
        Public HasDefault As Boolean
        Public IntDefault As Long
        Public StrDefault As String
        Public AllowEmpty As Boolean          ' 文字列で空を許すか
        Public Cands As String()

        Public Shared Function I(lo As Long, hi As Long) As PSpec
            Dim r As New PSpec()
            r.Type = 0
            r.Lo = lo
            r.Hi = hi
            Return r
        End Function

        Public Shared Function I(lo As Long, hi As Long, d As Long) As PSpec
            Dim r As New PSpec()
            r.Type = 0
            r.Lo = lo
            r.Hi = hi
            r.HasDefault = True
            r.IntDefault = d
            Return r
        End Function

        Public Shared Function S() As PSpec
            Dim r As New PSpec()
            r.Type = 1
            r.AllowEmpty = True
            Return r
        End Function

        Public Shared Function S(d As String) As PSpec
            Dim r As New PSpec()
            r.Type = 1
            r.AllowEmpty = True
            r.HasDefault = True
            r.StrDefault = d
            Return r
        End Function

        Public Shared Function SN() As PSpec
            Dim r As New PSpec()
            r.Type = 1
            r.AllowEmpty = False
            Return r
        End Function

        Public Shared Function E(cands As String(), d As String) As PSpec
            Dim r As New PSpec()
            r.Type = 2
            r.Cands = cands
            r.HasDefault = True
            r.StrDefault = d
            Return r
        End Function
    End Class

    ''' <summary>変換の種類 1 つ（引数の仕様・読み取りの種類か・関数）</summary>
    Friend NotInheritable Class KindDef
        Public Spec As PSpec()
        Public Reads As Boolean       ' 空の値は変換せず空のまま
        Public Fn As Func(Of String, Object(), String)       ' null は concat（apply だけ）
    End Class

    ''' <summary>変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（関数 id <c>migrate.convert.*</c>）</summary>
    Public NotInheritable Class MigrateConvert

        Private Sub New()
        End Sub

        Private Shared Function Strip(s As String) As String
            Return MigrateCore.Strip(s)
        End Function

        Private Shared Function ParseDateStripped(t As String) As DateTime
            Return DateText.ParseDate(Strip(t))
        End Function

        Private Shared Function Iso(d As DateTime) As String
            Return d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
        End Function

        Private Shared ReadOnly KindTable As Dictionary(Of String, KindDef) = BuildKinds()

        Private Shared Sub Add(d As Dictionary(Of String, KindDef), name As String, spec As PSpec(), reads As Boolean, fn As Func(Of String, Object(), String))
            Dim k As New KindDef()
            k.Spec = spec
            k.Reads = reads
            k.Fn = fn
            d(name) = k
        End Sub

        Private Shared Function BuildKinds() As Dictionary(Of String, KindDef)
            Dim d As New Dictionary(Of String, KindDef)(StringComparer.Ordinal)
            Dim maxLen As Integer = MigrateCore.MaxLen
            Add(d, "copy", New PSpec() {}, False, Function(t As String, p As Object()) t)
            Add(d, "trim", New PSpec() {}, False, Function(t As String, p As Object()) Strip(t))
            Add(d, "const", New PSpec() {PSpec.S()}, False, Function(t As String, p As Object()) CStr(p(0)))
            Add(d, "default", New PSpec() {PSpec.S()}, False, Function(t As String, p As Object()) If(MigrateCore.IsBlank(t), CStr(p(0)), t))
            Add(d, "blank", New PSpec() {}, False, Function(t As String, p As Object()) If(MigrateCore.IsBlank(t), "", t))
            Add(d, "upper", New PSpec() {}, False,
                Function(t As String, p As Object()) As String
                    Dim cs As Char() = t.ToCharArray()
                    For i As Integer = 0 To cs.Length - 1
                        If AscW(cs(i)) >= AscW("a"c) AndAlso AscW(cs(i)) <= AscW("z"c) Then cs(i) = ChrW(AscW(cs(i)) - 32)
                    Next
                    Return New String(cs)
                End Function)
            Add(d, "lower", New PSpec() {}, False, Function(t As String, p As Object()) MigrateCore.AsciiLower(t))
            Add(d, "substr", New PSpec() {PSpec.I(1, maxLen), PSpec.I(0, maxLen)}, False,
                Function(t As String, p As Object()) MigrateValue.Substr(t, CInt(p(0)), CInt(p(1))))
            Add(d, "split", New PSpec() {PSpec.SN(), PSpec.I(1, maxLen)}, False,
                Function(t As String, p As Object()) MigrateValue.SplitPart(t, CStr(p(0)), CInt(p(1))))
            Add(d, "pad", New PSpec() {PSpec.I(0, maxLen), PSpec.S("0"), PSpec.E(New String() {"L", "R"}, "L")}, False,
                Function(t As String, p As Object()) MigrateValue.Pad(t, CInt(p(0)), CStr(p(1)), If(CStr(p(2)) = "L", 0, 1)))
            Add(d, "replace", New PSpec() {PSpec.SN(), PSpec.S()}, False, Function(t As String, p As Object()) t.Replace(CStr(p(0)), CStr(p(1))))
            Add(d, "digits", New PSpec() {}, False,
                Function(t As String, p As Object()) As String
                    Dim sb As New System.Text.StringBuilder()
                    For Each c As Char In MigrateCore.FoldWidth(t)
                        If AscW(c) >= AscW("0"c) AndAlso AscW(c) <= AscW("9"c) Then sb.Append(c)
                    Next
                    Return sb.ToString()
                End Function)
            Add(d, "fit", New PSpec() {PSpec.I(1, maxLen), PSpec.E(New String() {"chars", "cp932", "utf8"}, "chars"), PSpec.E(New String() {"cut", "error"}, "cut")}, False,
                Function(t As String, p As Object()) MigrateValue.FitText(t, CInt(p(0)), Array.IndexOf(New String() {"chars", "cp932", "utf8"}, CStr(p(1))),
                    Array.IndexOf(New String() {"cut", "error"}, CStr(p(2)))))
            Add(d, "bool", New PSpec() {PSpec.S("true"), PSpec.S("false")}, True,
                Function(t As String, p As Object()) As String
                    Dim b As Boolean? = MigrateCore.ParseBool(t)
                    Return If(b.HasValue AndAlso b.Value, CStr(p(0)), CStr(p(1)))
                End Function)
            Add(d, "number", New PSpec() {PSpec.I(0, 2, 0)}, True, Function(t As String, p As Object()) MigrateValue.ParseNumber(t, CInt(p(0))))
            Add(d, "scale", New PSpec() {PSpec.I(0, 18), PSpec.I(0, 3, 1)}, True, Function(t As String, p As Object()) MigrateValue.SetScale(t, CInt(p(0)), CInt(p(1))))
            Add(d, "decimal", New PSpec() {PSpec.I(1, 38), PSpec.I(0, 38), PSpec.I(0, 3, 1)}, True,
                Function(t As String, p As Object()) MigrateValue.FitDecimal(t, CInt(p(0)), CInt(p(1)), CInt(p(2))))
            Add(d, "int", New PSpec() {PSpec.E(New String() {"8", "16", "32", "64"}, "64"), PSpec.E(New String() {"0", "1"}, "1")}, True,
                Function(t As String, p As Object()) MigrateValue.FitInt(t, Integer.Parse(CStr(p(0)), CultureInfo.InvariantCulture), CStr(p(1)) = "1"))
            Add(d, "date", New PSpec() {}, True, Function(t As String, p As Object()) Iso(ParseDateStripped(t)))
            Add(d, "wareki", New PSpec() {}, True, Function(t As String, p As Object()) Iso(MigrateCore.[Lib](Function() Wareki.Parse(Strip(t)))))
            Add(d, "date_format", New PSpec() {PSpec.SN()}, True, Function(t As String, p As Object()) DateText.FormatDate(ParseDateStripped(t), CStr(p(0))))
            Add(d, "year_month", New PSpec() {}, True, Function(t As String, p As Object()) DateText.ParseYearMonth(Strip(t)))
            Add(d, "wareki_format", New PSpec() {PSpec.I(0, 3, 0)}, True,
                Function(t As String, p As Object()) As String
                    Dim dt As DateTime = ParseDateStripped(t)
                    Return MigrateCore.[Lib](Function() Wareki.Format(dt, CType(CInt(p(0)), WarekiStyle)))
                End Function)
            Add(d, "hankaku", New PSpec() {PSpec.I(0, 15, 15)}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() Kana.ToHankaku(t, CType(CInt(p(0)), KanaFlags))))
            Add(d, "zenkaku", New PSpec() {PSpec.I(0, 15, 15)}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() Kana.ToZenkaku(t, CType(CInt(p(0)), KanaFlags))))
            Add(d, "hira2kata", New PSpec() {}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() Kana.HiraganaToKatakana(t)))
            Add(d, "kata2hira", New PSpec() {}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() Kana.KatakanaToHiragana(t)))
            Add(d, "nayose_text", New PSpec() {PSpec.I(0, 255, 63)}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NayoseLib.NormalizeText(t, CInt(p(0)))))
            Add(d, "nayose_company", New PSpec() {PSpec.I(0, 255, 63), PSpec.I(0, 2, 0)}, False,
                Function(t As String, p As Object()) MigrateCore.[Lib](Function() NayoseLib.NormalizeCompany(t, CInt(p(0)), CInt(p(1)))))
            Add(d, "nayose_person", New PSpec() {PSpec.I(0, 255, 63)}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NayoseLib.NormalizePerson(t, CInt(p(0)))))
            Add(d, "nayose_kana", New PSpec() {PSpec.I(0, 255, 63)}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NayoseLib.NormalizeKana(t, CInt(p(0)))))
            Add(d, "nayose_address", New PSpec() {PSpec.I(0, 255, 63)}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NayoseLib.NormalizeAddress(t, CInt(p(0)))))
            Add(d, "kanji", New PSpec() {}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NayoseLib.StandardKanji(t)))
            Add(d, "phone", New PSpec() {}, True, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NumberPhone.FormatPhone(Strip(t))))
            Add(d, "postal", New PSpec() {}, True, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NumberPhone.FormatPostalCode(Strip(t))))
            Add(d, "cp932_safe", New PSpec() {}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() Cp932.ToCp932Safe(t)))
            Add(d, "code_normalize", New PSpec() {}, False, Function(t As String, p As Object()) MigrateCore.[Lib](Function() NumberCheckDigits.Normalize(t)))
            Add(d, "concat", New PSpec() {PSpec.S("")}, False, Nothing)       ' 複数の元の列をつなぐ（apply だけ）
            Return d
        End Function

        ''' <summary>種類の定義（無ければ null）。validate など同じ assembly の中で使う</summary>
        Friend Shared Function FindKind(kind As String) As KindDef
            Dim k As KindDef = Nothing
            Return If(KindTable.TryGetValue(kind, k), k, Nothing)
        End Function

        ''' <summary>引数の並びを検査して、既定値を補った型つきの並び（整数は int・ほかは string）にする。誤りは !INVALID</summary>
        Friend Shared Function NormParams(kind As String, parameters As IList(Of String)) As Object()
            Dim kd As KindDef = FindKind(kind)
            If kd Is Nothing Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
            Dim spec As PSpec() = kd.Spec
            If parameters.Count > spec.Length Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
            Dim output As Object() = New Object(spec.Length - 1) {}
            For i As Integer = 0 To spec.Length - 1
                Dim sp As PSpec = spec(i)
                If i < parameters.Count Then
                    Dim p As String = parameters(i)
                    If sp.Type = 0 Then
                        If Not MigrateCore.IsDig(p) OrElse p.Length > 9 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
                        Dim v As Long = Long.Parse(p, CultureInfo.InvariantCulture)
                        If v < sp.Lo OrElse v > sp.Hi Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
                        output(i) = CInt(v)
                    ElseIf sp.Type = 2 Then
                        If Array.IndexOf(sp.Cands, p) < 0 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
                        output(i) = p
                    Else
                        If p.Length = 0 AndAlso Not sp.AllowEmpty Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
                        output(i) = p
                    End If
                Else
                    If Not sp.HasDefault Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
                    If sp.Type = 0 Then
                        output(i) = CInt(sp.IntDefault)
                    Else
                        output(i) = sp.StrDefault
                    End If
                End If
            Next
            If kind = "decimal" AndAlso CInt(output(1)) > CInt(output(0)) Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadParam)
            Return output
        End Function

        ''' <summary>値を 1 つ、名前で選んだ変換にかける（kind を検査してから）</summary>
        Friend Shared Function ConvertValue(text As String, kind As String, parameters As IList(Of String)) As String
            Dim p As Object() = NormParams(kind, parameters)
            Dim kd As KindDef = FindKind(kind)
            If kd.Fn Is Nothing Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.ConcatNeedsTable)
            If kd.Reads AndAlso MigrateCore.IsBlank(text) Then Return ""
            MigrateCore.SurrogateFree(text)
            Return kd.Fn(text, p)
        End Function

        ''' <summary>変換の規則 1 つ（定義の表の 1 行）</summary>
        Friend NotInheritable Class Rule
            Public Name As String
            Public Srcs As List(Of Integer)
            Public Kind As String
            Public Params As Object()
        End Class

        ' ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
        Friend Shared Function PrepDefs(defs As IList(Of String()), ncols As Integer) As List(Of Rule)
            If defs.Count > MigrateCore.MaxCols Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.TooManyRules)
            If defs.Count = 0 Then Throw Fail.Invalid("defs:0", "不正な値です", MigrateErrorCodes.EmptyDefs)
            Dim rules As New List(Of Rule)()
            For i As Integer = 1 To defs.Count
                Dim r As String() = defs(i - 1)
                Dim w As String = "defs:" & i.ToString(CultureInfo.InvariantCulture)
                If r.Length < 3 Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow)
                Dim name As String = r(0)
                Dim src As String = r(1)
                Dim kind As String = r(2)
                If FindKind(kind) Is Nothing Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow)
                Dim srcs As New List(Of Integer)()
                If src = "0" Then
                    If kind <> "const" Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow)
                Else
                    Dim parts As String() = src.Split("+"c)
                    If parts.Length > 1 AndAlso kind <> "concat" Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow)
                    For Each p As String In parts
                        If Not MigrateCore.IsDig(p) OrElse p.Length > 4 OrElse p(0) = "0"c OrElse Integer.Parse(p, CultureInfo.InvariantCulture) > MigrateCore.MaxCols Then
                            Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefSource)
                        End If
                        Dim n As Integer = Integer.Parse(p, CultureInfo.InvariantCulture)
                        If ncols <> 0 AndAlso n > ncols Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefSource)
                        srcs.Add(n)
                    Next
                    If parts.Length > MigrateCore.MaxLen Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefSource)
                End If
                If kind = "const" AndAlso src <> "0" AndAlso srcs.Count <> 1 Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow)
                Dim prm As Object() = Nothing
                Try
                    Dim rest As New List(Of String)()
                    For k As Integer = 3 To r.Length - 1
                        rest.Add(r(k))
                    Next
                    prm = NormParams(kind, rest)
                Catch e As Exception When MigrateCore.IsCaught(e)
                    Throw Fail.Invalid(w, errorCode:=MigrateCore.ErrorCodeOf(e))
                End Try
                Dim rule As New Rule()
                rule.Name = name
                rule.Srcs = srcs
                rule.Kind = kind
                rule.Params = prm
                rules.Add(rule)
            Next
            Return rules
        End Function

        Private Shared Function ApplyRule(row As String(), rule As Rule) As String
            If rule.Kind = "concat" Then
                For Each c As Integer In rule.Srcs
                    MigrateCore.SurrogateFree(MigrateCore.Cell(row, c))
                Next
                Dim parts As New List(Of String)()
                For Each c As Integer In rule.Srcs
                    parts.Add(MigrateCore.Cell(row, c))
                Next
                Return String.Join(CStr(rule.Params(0)), parts.ToArray())
            End If
            Dim text As String = If(rule.Srcs.Count > 0, MigrateCore.Cell(row, rule.Srcs(0)), "")
            Dim kd As KindDef = FindKind(rule.Kind)
            If kd.Reads AndAlso MigrateCore.IsBlank(text) Then Return ""
            MigrateCore.SurrogateFree(text)
            Return kd.Fn(text, rule.Params)
        End Function

        Private Shared Function ConvertTable(table As IList(Of String()), rules As List(Of Rule), header As Boolean, onError As Integer, errs As List(Of String())) As List(Of String())
            MigrateCore.CheckTable(table)
            Dim output As New List(Of String())()
            If header AndAlso table.Count > 0 Then
                Dim h As String() = New String(rules.Count - 1) {}
                For i As Integer = 0 To h.Length - 1
                    h(i) = rules(i).Name
                Next
                output.Add(h)
            End If
            For ri As Integer = 1 To table.Count
                If header AndAlso ri = 1 Then Continue For
                Dim row As String() = table(ri - 1)
                Dim nw As New List(Of String)()
                For k As Integer = 1 To rules.Count
                    Dim rule As Rule = rules(k - 1)
                    Try
                        nw.Add(ApplyRule(row, rule))
                    Catch e As Exception When MigrateCore.IsCaught(e)
                        If errs IsNot Nothing Then
                            Dim src As String = If(rule.Srcs.Count > 0, MigrateCore.Cell(row, rule.Srcs(0)), "")
                            errs.Add(New String() {Num.Str(ri), Num.Str(k), rule.Name, MigrateCore.CodeOf(e), src})
                        End If
                        If errs Is Nothing AndAlso onError = 0 Then Throw MigrateCore.At(e, Num.Str(ri) & ":" & Num.Str(k))
                        If onError = 2 AndAlso rule.Srcs.Count > 0 Then
                            nw.Add(MigrateCore.Cell(row, rule.Srcs(0)))
                        Else
                            nw.Add("")
                        End If
                    End Try
                Next
                output.Add(nw.ToArray())
            Next
            Return output
        End Function

        Private Shared Sub ConvOpts(options As String, ByRef header As Boolean, ByRef onError As Integer)
            Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "on_error"})
            header = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
            onError = CInt(MigrateCore.OptInt(o, "on_error", 0, 2, 0))
        End Sub

        ''' <summary>値を 1 つ、名前で選んだ変換にかける</summary>
        Public Shared Function Value(text As String, kind As String, parameters As IList(Of String)) As String
            Try
                Return ConvertValue(text, kind, parameters)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertValue, New Object() {text, kind, parameters})
                Throw
            End Try
        End Function

        ''' <summary>変換の種類の一覧</summary>
        Public Shared Function Kinds() As List(Of String)
            Return MigrateCore.SortedCp(KindTable.Keys)
        End Function

        ''' <summary>表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する</summary>
        Public Shared Function Apply(table As IList(Of String()), defs As IList(Of String()), options As String) As List(Of String())
            Try
                Dim header As Boolean
                Dim onError As Integer
                ConvOpts(options, header, onError)
                Dim rules As List(Of Rule) = PrepDefs(defs, MigrateCore.Width(table))
                Return ConvertTable(table, rules, header, onError, Nothing)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertApply, New Object() {table, defs, options})
                Throw
            End Try
        End Function

        ''' <summary>変換の定義の誤りを調べる（規則の数を返す）</summary>
        Public Shared Function CheckDefs(defs As IList(Of String()), ncols As Integer) As Integer
            Try
                If ncols < 0 Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.BadArgument)
                Return PrepDefs(defs, ncols).Count
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertCheckDefs, New Object() {defs, ncols})
                Throw
            End Try
        End Function

        ''' <summary>変換で誤りになったセルの一覧（移行の報告書の材料）</summary>
        Public Shared Function Errors(table As IList(Of String()), defs As IList(Of String()), options As String) As List(Of String())
            Try
                Dim header As Boolean
                Dim onError As Integer
                ConvOpts(options, header, onError)
                Dim rules As List(Of Rule) = PrepDefs(defs, MigrateCore.Width(table))
                Dim errs As New List(Of String())()
                ConvertTable(table, rules, header, 1, errs)
                Return errs
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertErrors, New Object() {table, defs, options})
                Throw
            End Try
        End Function

        ''' <summary>表の 1 列だけを変換する</summary>
        Public Shared Function ApplyColumn(table As IList(Of String()), col As Integer, kind As String, parameters As IList(Of String), options As String) As List(Of String())
            Try
                Dim header As Boolean
                Dim onError As Integer
                ConvOpts(options, header, onError)
                MigrateCore.NeedCol(col)
                NormParams(kind, parameters)
                If FindKind(kind).Fn Is Nothing Then Throw Fail.Invalid(Nothing, "不正な値です", MigrateErrorCodes.ConcatNeedsTable)
                MigrateCore.CheckTable(table)
                Dim output As New List(Of String())()
                For ri As Integer = 1 To table.Count
                    Dim row As New List(Of String)(table(ri - 1))
                    If Not (header AndAlso ri = 1) Then
                        Dim text As String = MigrateCore.Cell(table(ri - 1), col)
                        Dim v As String
                        Try
                            v = ConvertValue(text, kind, parameters)
                        Catch e As Exception When MigrateCore.IsCaught(e)
                            If onError = 0 Then Throw MigrateCore.At(e, Num.Str(ri) & ":" & Num.Str(col))
                            v = If(onError = 2, text, "")
                        End Try
                        While row.Count < col
                            row.Add("")
                        End While
                        row(col - 1) = v
                    End If
                    output.Add(row.ToArray())
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertApplyColumn, New Object() {table, col, kind, parameters, options})
                Throw
            End Try
        End Function

        ' ---- 桁あふれ・文字数あふれの検出
        Private Shared Function LimitArity(k As String) As Integer
            Select Case k
                Case "chars", "cp932", "utf8"
                    Return 1
                Case "decimal", "int"
                    Return 2
                Case Else
                    Return -1
            End Select
        End Function

        Private NotInheritable Class Limit
            Public Col As Integer
            Public Kind As String
            Public A As Integer()
        End Class

        Private Shared Function PrepLimits(limits As IList(Of String())) As List(Of Limit)
            If limits.Count > MigrateCore.MaxCols Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.TooManyRules)
            Dim output As New List(Of Limit)()
            For i As Integer = 1 To limits.Count
                Dim r As String() = limits(i - 1)
                Dim w As String = "limits:" & i.ToString(CultureInfo.InvariantCulture)
                If r.Length < 3 OrElse Not MigrateCore.IsDig(r(0)) OrElse r(0).Length > 4 OrElse r(0)(0) = "0"c _
                    OrElse Integer.Parse(r(0), CultureInfo.InvariantCulture) > MigrateCore.MaxCols Then
                    Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow)
                End If
                Dim k As String = r(1)
                Dim arity As Integer = LimitArity(k)
                If arity < 0 OrElse r.Length <> 2 + arity Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow)
                For x As Integer = 2 To r.Length - 1
                    If Not MigrateCore.IsDig(r(x)) OrElse r(x).Length > 9 Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow)
                Next
                Dim a As Integer() = New Integer(r.Length - 3) {}
                For x As Integer = 0 To a.Length - 1
                    a(x) = Integer.Parse(r(x + 2), CultureInfo.InvariantCulture)
                Next
                If arity = 1 AndAlso Not (a(0) >= 1 AndAlso a(0) <= MigrateCore.MaxLen) Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow)
                If k = "decimal" AndAlso Not (a(0) >= 1 AndAlso a(0) <= 38 AndAlso a(1) >= 0 AndAlso a(1) <= a(0)) Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow)
                If k = "int" AndAlso Not ((a(0) = 8 OrElse a(0) = 16 OrElse a(0) = 32 OrElse a(0) = 64) AndAlso (a(1) = 0 OrElse a(1) = 1)) Then Throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow)
                Dim lm As New Limit()
                lm.Col = Integer.Parse(r(0), CultureInfo.InvariantCulture)
                lm.Kind = k
                lm.A = a
                output.Add(lm)
            Next
            Return output
        End Function

        ''' <summary>桁あふれ・文字数あふれのセルを探す</summary>
        Public Shared Function FindOverflow(table As IList(Of String()), limits As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header"})
                Dim header As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim lim As List(Of Limit) = PrepLimits(limits)
                MigrateCore.CheckTable(table)
                Dim output As New List(Of String())()
                For ri As Integer = 1 To table.Count
                    If header AndAlso ri = 1 Then Continue For
                    Dim row As String() = table(ri - 1)
                    For Each lm As Limit In lim
                        Dim t As String = MigrateCore.Cell(row, lm.Col)
                        Dim k As String = lm.Kind
                        Dim numeric As Boolean = k = "decimal" OrElse k = "int"
                        If numeric AndAlso MigrateCore.IsBlank(t) Then Continue For
                        If Not numeric AndAlso t.Length = 0 Then Continue For
                        If Not numeric Then
                            Dim unit As Integer = If(k = "chars", 0, If(k = "cp932", 1, 2))
                            Dim n As Integer = 0
                            Dim failed As Boolean = False
                            Try
                                n = MigrateCore.TextLength(t, unit)
                            Catch e As Exception When MigrateCore.IsCaught(e)
                                failed = True
                            End Try
                            If failed Then
                                output.Add(New String() {Num.Str(ri), Num.Str(lm.Col), k, "-", Num.Str(lm.A(0))})
                                Continue For
                            End If
                            If n > lm.A(0) Then output.Add(New String() {Num.Str(ri), Num.Str(lm.Col), k, Num.Str(n), Num.Str(lm.A(0))})
                        ElseIf k = "decimal" Then
                            Try
                                MigrateValue.FitDecimal(t, lm.A(0), lm.A(1), 0)      ' 小数点以下は切り捨てて入るか（整数部の桁あふれ・読めない値を見る）
                            Catch e As Exception When MigrateCore.IsCaught(e)
                                output.Add(New String() {Num.Str(ri), Num.Str(lm.Col), k, t, Num.Str(lm.A(0)) & "," & Num.Str(lm.A(1))})
                            End Try
                        Else
                            Try
                                MigrateValue.FitInt(t, lm.A(0), lm.A(1) = 1)
                            Catch e As Exception When MigrateCore.IsCaught(e)
                                output.Add(New String() {Num.Str(ri), Num.Str(lm.Col), k, t, If(lm.A(1) <> 0, "s", "u") & Num.Str(lm.A(0))})
                            End Try
                        End If
                    Next
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertFindOverflow, New Object() {table, limits, options})
                Throw
            End Try
        End Function
    End Class

End Namespace
