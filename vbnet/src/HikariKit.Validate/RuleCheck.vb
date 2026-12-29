Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesText
Imports MileageTechno.HikariKit.Migrate
Imports NumberCheckDigits = MileageTechno.HikariKit.Number.CheckDigits
Imports NumberPhone = MileageTechno.HikariKit.Number.PhoneNumbers

Namespace MileageTechno.HikariKit.Validate

    ''' <summary>検査の種類の引数 1 つの仕様</summary>
    Friend NotInheritable Class RP
        Public Type As Integer                ' 0 整数・1 文字列（空は不可）・2 数・3 日付（YYYY-MM-DD）・4 マスク
        Public Lo, Hi As Long
        Public HasDefault As Boolean
        Public [Default] As Long
    End Class

    ''' <summary>検査の種類（規則）1 つ</summary>
    Friend NotInheritable Class RuleDef
        Public Params As RP()
        Public IsList As Boolean     ' in / notin（引数が 1 個以上の可変長）
        Public Code As Integer
        Public Run As Func(Of String, Object(), Boolean)       ' null は required
    End Class

    ''' <summary>検査の種類（規則）による値の検査と、検査の定義の確認（関数 id <c>validate.rule.*</c>）</summary>
    Public NotInheritable Class RuleCheck

        Private Sub New()
        End Sub

        Private Shared Function I(lo As Long, hi As Long) As RP
            Dim r As New RP()
            r.Type = 0
            r.Lo = lo
            r.Hi = hi
            Return r
        End Function

        Private Shared Function I(lo As Long, hi As Long, d As Long) As RP
            Dim r As New RP()
            r.Type = 0
            r.Lo = lo
            r.Hi = hi
            r.HasDefault = True
            r.[Default] = d
            Return r
        End Function

        Private Shared Function Mk(type As Integer) As RP
            Dim r As New RP()
            r.Type = type
            Return r
        End Function

        Private Shared ReadOnly Sn As RP = Mk(1)
        Private Shared ReadOnly Dec As RP = Mk(2)
        Private Shared ReadOnly Dat As RP = Mk(3)
        Private Shared ReadOnly Msk As RP = Mk(4)

        Private Shared Function LenOf(v As String, unit As Integer) As Integer?
            Try
                Return MigrateCore.TextLength(v, unit)
            Catch e As Exception When MigrateCore.IsCaught(e)
                Return Nothing
            End Try
        End Function

        Friend Shared Function DateIso(v As String) As String
            Try
                Return DateText.ParseDate(MigrateCore.Strip(v)).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
            Catch e As Exception When MigrateCore.IsCaught(e)
                Return Nothing
            End Try
        End Function

        Private Shared Function BoolOk(v As String) As Boolean
            Try
                Return MigrateCore.ParseBool(v).HasValue
            Catch e As Exception When MigrateCore.IsCaught(e)
                Return False
            End Try
        End Function

        ''' <summary>値を数として読んで bound と比べる。読めなければ false</summary>
        Private Shared Function NumCmp(v As String, bound As DecNum, ByRef c As Integer) As Boolean
            c = 0
            Try
                c = MigrateCore.DecCmp(MigrateCore.ReadNumber(v, 0), bound)
                Return True
            Catch e As Exception When MigrateCore.IsCaught(e)
                Return False
            End Try
        End Function

        Private Shared ReadOnly Rules As Dictionary(Of String, RuleDef) = BuildRules()

        Private Shared Sub Add(d As Dictionary(Of String, RuleDef), name As String, ps As RP(), code As Integer, run As Func(Of String, Object(), Boolean), Optional isList As Boolean = False)
            Dim rd As New RuleDef()
            rd.Params = ps
            rd.Code = code
            rd.Run = run
            rd.IsList = isList
            d(name) = rd
        End Sub

        Private Shared Function BuildRules() As Dictionary(Of String, RuleDef)
            Dim d As New Dictionary(Of String, RuleDef)(StringComparer.Ordinal)
            Dim maxLen As Integer = MigrateCore.MaxLen
            Add(d, "required", New RP() {}, 101, Nothing)
            Add(d, "int", New RP() {}, 111, Function(v As String, p As Object()) ValueCheck.IsInteger(v))
            Add(d, "decimal", New RP() {I(1, 38), I(0, 38)}, 112, Function(v As String, p As Object()) ValueCheck.IsDecimal(v, CInt(p(0)), CInt(p(1))))
            Add(d, "date", New RP() {I(0, 2, 0)}, 113, Function(v As String, p As Object()) ValueCheck.IsDate(v, CInt(p(0))))
            Add(d, "time", New RP() {I(0, 2, 0)}, 114, Function(v As String, p As Object()) ValueCheck.IsTime(v, CInt(p(0))))
            Add(d, "yearmonth", New RP() {}, 115, Function(v As String, p As Object()) ValueCheck.IsYearMonth(v))
            Add(d, "bool", New RP() {}, 116, Function(v As String, p As Object()) BoolOk(v))
            Add(d, "postal", New RP() {I(0, 1, 0)}, 117, Function(v As String, p As Object()) ValueCheck.IsPostal(v, CInt(p(0))))
            Add(d, "phone", New RP() {}, 118, Function(v As String, p As Object()) NumberPhone.IsValidPhone(v))
            Add(d, "email", New RP() {I(0, 1, 0)}, 119, Function(v As String, p As Object()) ValueCheck.IsEmail(v, CInt(p(0))))
            Add(d, "charset", New RP() {I(1, 2047)}, 120, Function(v As String, p As Object()) ValueCheck.IsCharset(v, CInt(p(0))))
            Add(d, "cp932", New RP() {}, 121, Function(v As String, p As Object()) LenOf(v, 1).HasValue)
            Add(d, "mynumber", New RP() {}, 131, Function(v As String, p As Object()) NumberCheckDigits.IsValidMyNumber(v))
            Add(d, "corpno", New RP() {}, 132, Function(v As String, p As Object()) NumberCheckDigits.IsValidCorporateNumber(v))
            Add(d, "invoice", New RP() {}, 133, Function(v As String, p As Object()) NumberCheckDigits.IsValidInvoiceNumber(v))
            Add(d, "gtin", New RP() {}, 134, Function(v As String, p As Object()) NumberCheckDigits.IsValidGtin(v))
            Add(d, "luhn", New RP() {}, 135, Function(v As String, p As Object()) NumberCheckDigits.IsValidLuhn(v))
            Add(d, "maxlen", New RP() {I(0, maxLen), I(0, 2, 0)}, 141,
                Function(v As String, p As Object()) As Boolean
                    Dim n As Integer? = LenOf(v, CInt(p(1)))
                    Return n.HasValue AndAlso n.Value <= CInt(p(0))
                End Function)
            Add(d, "minlen", New RP() {I(0, maxLen), I(0, 2, 0)}, 142,
                Function(v As String, p As Object()) As Boolean
                    Dim n As Integer? = LenOf(v, CInt(p(1)))
                    Return n.HasValue AndAlso n.Value >= CInt(p(0))
                End Function)
            Add(d, "len", New RP() {I(0, maxLen), I(0, 2, 0)}, 143,
                Function(v As String, p As Object()) As Boolean
                    Dim n As Integer? = LenOf(v, CInt(p(1)))
                    Return n.HasValue AndAlso n.Value = CInt(p(0))
                End Function)
            Add(d, "min", New RP() {Dec}, 151,
                Function(v As String, p As Object()) As Boolean
                    Dim c As Integer
                    Return NumCmp(v, DirectCast(p(0), DecNum), c) AndAlso (c = 0 OrElse c = 1)
                End Function)
            Add(d, "max", New RP() {Dec}, 152,
                Function(v As String, p As Object()) As Boolean
                    Dim c As Integer
                    Return NumCmp(v, DirectCast(p(0), DecNum), c) AndAlso (c = -1 OrElse c = 0)
                End Function)
            Add(d, "datemin", New RP() {Dat}, 153,
                Function(v As String, p As Object()) As Boolean
                    Dim iso As String = DateIso(v)
                    Return iso IsNot Nothing AndAlso String.CompareOrdinal(iso, CStr(p(0))) >= 0
                End Function)
            Add(d, "datemax", New RP() {Dat}, 154,
                Function(v As String, p As Object()) As Boolean
                    Dim iso As String = DateIso(v)
                    Return iso IsNot Nothing AndAlso String.CompareOrdinal(iso, CStr(p(0))) <= 0
                End Function)
            Add(d, "mask", New RP() {Msk}, 161, Function(v As String, p As Object()) ValueCheck.MatchesMask(v, CStr(p(0))))
            Add(d, "prefix", New RP() {Sn}, 162, Function(v As String, p As Object()) v.StartsWith(CStr(p(0)), StringComparison.Ordinal))
            Add(d, "suffix", New RP() {Sn}, 163, Function(v As String, p As Object()) v.EndsWith(CStr(p(0)), StringComparison.Ordinal))
            Add(d, "in", New RP() {}, 171, Function(v As String, p As Object()) Array.IndexOf(Of Object)(p, v) >= 0, True)
            Add(d, "notin", New RP() {}, 172, Function(v As String, p As Object()) Array.IndexOf(Of Object)(p, v) < 0, True)
            Return d
        End Function

        Friend Shared Function Find(kind As String) As RuleDef
            Dim r As RuleDef = Nothing
            If Rules.TryGetValue(kind, r) Then Return r
            Return Nothing
        End Function

        Friend Shared Function NormRuleParams(kind As String, parameters As IList(Of String)) As Object()
            Dim rd As RuleDef = Find(kind)
            If rd Is Nothing Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.UnknownRule)
            If rd.IsList Then
                If parameters.Count = 0 Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
                Dim l As Object() = New Object(parameters.Count - 1) {}
                For k As Integer = 0 To l.Length - 1
                    l(k) = parameters(k)
                Next
                Return l
            End If
            Dim spec As RP() = rd.Params
            If parameters.Count > spec.Length Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
            Dim output As Object() = New Object(spec.Length - 1) {}
            For idx As Integer = 0 To spec.Length - 1
                Dim sp As RP = spec(idx)
                If idx >= parameters.Count Then
                    If sp.Type = 0 AndAlso sp.HasDefault Then
                        output(idx) = CInt(sp.[Default])
                        Continue For
                    End If
                    Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
                End If
                Dim p As String = parameters(idx)
                If sp.Type = 2 Then
                    output(idx) = MigrateCore.ReadNumber(p, 0)
                ElseIf sp.Type = 3 Then
                    Dim y, m, dd As Integer
                    If Not ValueCheck.DateParts(p, "-", y, m, dd) Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
                    output(idx) = p
                ElseIf sp.Type = 4 Then
                    ValueCheck.MaskParse(p)
                    If p.Length = 0 Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadMask)
                    output(idx) = p
                ElseIf sp.Type = 0 Then
                    If Not MigrateCore.IsDig(p) OrElse p.Length > 9 Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
                    Dim v As Long = Long.Parse(p, CultureInfo.InvariantCulture)
                    If v < sp.Lo OrElse v > sp.Hi Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
                    output(idx) = CInt(v)
                Else
                    If p.Length = 0 Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
                    output(idx) = p
                End If
            Next
            If kind = "decimal" AndAlso CInt(output(1)) > CInt(output(0)) Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadRuleParam)
            Return output
        End Function

        Friend Shared Function RunRule(kind As String, v As String, p As Object()) As Boolean
            Return Find(kind).Run(v, p)
        End Function

        ''' <summary>規則を 1 つ走らせる。検査の部品が日付・規格の誤りを投げたら不合格（False）</summary>
        <System.Diagnostics.CodeAnalysis.ExcludeFromCodeCoverage> ' 各規則の引数は NormRuleParams で検査済みで、部品は投げない守り（正解表では起こせない）
        Friend Shared Function RunRuleSafe(kind As String, v As String, p As Object()) As Boolean
            Try
                Return RunRule(kind, v, p)
            Catch e As Exception When MigrateCore.IsCaught(e)
                Return False
            End Try
        End Function

        ''' <summary>規則の定義の表（列 → 規則の並び）</summary>
        Friend NotInheritable Class ColRule
            Public Kind As String
            Public Params As Object()
        End Class

        Friend Shared Function PrepRules(rules As IList(Of String())) As SortedDictionary(Of Integer, List(Of ColRule))
            If rules.Count > 10000 Then Throw Fail.Range("範囲の外です", ValidateErrorCodes.TooManyRules)
            Dim cols As New SortedDictionary(Of Integer, List(Of ColRule))()
            For i As Integer = 1 To rules.Count
                Dim r As String() = rules(i - 1)
                Dim w As String = "rules:" & i.ToString(CultureInfo.InvariantCulture)
                If r.Length < 2 OrElse Not MigrateCore.IsDig(r(0)) OrElse r(0).Length > 4 OrElse r(0)(0) = "0"c _
                    OrElse Integer.Parse(r(0), CultureInfo.InvariantCulture) > MigrateCore.MaxCols Then
                    Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
                End If
                Dim p As Object()
                Try
                    Dim rest As New List(Of String)()
                    For k As Integer = 2 To r.Length - 1
                        rest.Add(r(k))
                    Next
                    p = NormRuleParams(r(1), rest)
                Catch e As Exception When MigrateCore.IsCaught(e)
                    ' !INVALID の誤りは番号を引き継ぐ。!RANGE・!PARSE は種類が変わるので、この行の番号にする
                    Throw Fail.Invalid(w, errorCode:=If(MigrateCore.KindIsInvalid(e), MigrateCore.ErrorCodeOf(e), ValidateErrorCodes.BadRuleRow))
                End Try
                Dim col As Integer = Integer.Parse(r(0), CultureInfo.InvariantCulture)
                Dim l As List(Of ColRule) = Nothing
                If Not cols.TryGetValue(col, l) Then
                    l = New List(Of ColRule)()
                    cols(col) = l
                End If
                Dim cr As New ColRule()
                cr.Kind = r(1)
                cr.Params = p
                l.Add(cr)
            Next
            Return cols
        End Function

        ''' <summary>理由の番号と日本語の一覧（番号|理由）</summary>
        Public Shared Function Reasons() As List(Of String())
            Dim output As New List(Of String())()
            For Each k As Integer In ReasonTable.Codes()
                output.Add(New String() {ReasonTable.Str(k), ReasonTable.Get(k)})
            Next
            Return output
        End Function

        ''' <summary>値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）</summary>
        Public Shared Function CheckValue(text As String, kind As String, parameters As IList(Of String)) As Integer
            Try
                Dim p As Object() = NormRuleParams(kind, parameters)
                If kind = "required" Then Return If(MigrateCore.Strip(text).Length = 0, 101, 0)
                If MigrateCore.Strip(text).Length = 0 Then Return 0
                Return If(RunRuleSafe(kind, text, p), 0, Find(kind).Code)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookRuleCheckValue, New Object() {text, kind, parameters})
                Throw
            End Try
        End Function

        ''' <summary>検査の定義の誤りを調べる（規則の数を返す）</summary>
        Public Shared Function CheckRules(rules As IList(Of String())) As Integer
            Try
                PrepRules(rules)
                Return rules.Count
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookRuleCheckRules, New Object() {rules})
                Throw
            End Try
        End Function
    End Class

End Namespace
