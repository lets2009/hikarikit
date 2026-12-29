Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Migrate

Namespace MileageTechno.HikariKit.Validate

    ''' <summary>表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id <c>validate.table.*</c>）</summary>
    Public NotInheritable Class TableCheck

        Private Sub New()
        End Sub

        Private Shared Function S(n As Integer) As String
            Return n.ToString(CultureInfo.InvariantCulture)
        End Function

        Private Shared Function KeyCols(cols As IList(Of String)) As List(Of Integer)
            If cols.Count = 0 OrElse cols.Count > 20 Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadKeyColumns)
            Dim output As New List(Of Integer)()
            For Each c As String In cols
                If Not MigrateCore.IsDig(c) OrElse c.Length > 4 OrElse c(0) = "0"c OrElse Integer.Parse(c, CultureInfo.InvariantCulture) > MigrateCore.MaxCols _
                    OrElse output.Contains(Integer.Parse(c, CultureInfo.InvariantCulture)) Then
                    Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadKeyColumns)
                End If
                output.Add(Integer.Parse(c, CultureInfo.InvariantCulture))
            Next
            Return output
        End Function

        Private Shared Function JoinCols(cols As List(Of Integer)) As String
            Dim parts As New List(Of String)()
            For Each c As Integer In cols
                parts.Add(S(c))
            Next
            Return String.Join("+", parts.ToArray())
        End Function

        ' ---- 行の間の検査
        Private Shared ReadOnly RowKinds As String() = New String() {"le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany"}

        Private NotInheritable Class RowRule
            Public K As String
            Public Cols As List(Of Integer)
            Public Extra As String
        End Class

        Private Shared Function RuleCol(x As String, w As String) As Integer
            If Not MigrateCore.IsDig(x) OrElse x.Length > 4 OrElse x(0) = "0"c OrElse Integer.Parse(x, CultureInfo.InvariantCulture) > MigrateCore.MaxCols Then Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
            Return Integer.Parse(x, CultureInfo.InvariantCulture)
        End Function

        Private Shared Function MkRule(k As String, cols As List(Of Integer), extra As String) As RowRule
            Dim r As New RowRule()
            r.K = k
            r.Cols = cols
            r.Extra = extra
            Return r
        End Function

        Private Shared Function PrepRowRules(rr As IList(Of String())) As List(Of RowRule)
            If rr.Count > 10000 Then Throw Fail.Range("範囲の外です", ValidateErrorCodes.TooManyRules)
            Dim output As New List(Of RowRule)()
            For i As Integer = 1 To rr.Count
                Dim r As String() = rr(i - 1)
                Dim w As String = "rules:" & S(i)
                If r.Length = 0 OrElse Array.IndexOf(RowKinds, r(0)) < 0 Then Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
                Dim k As String = r(0)
                If k = "le" OrElse k = "lt" OrElse k = "eq" OrElse k = "ne" Then
                    If (r.Length <> 3 AndAlso r.Length <> 4) OrElse (r.Length = 4 AndAlso r(3) <> "n" AndAlso r(3) <> "d" AndAlso r(3) <> "s") Then Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
                    Dim two As New List(Of Integer)()
                    two.Add(RuleCol(r(1), w))
                    two.Add(RuleCol(r(2), w))
                    output.Add(MkRule(k, two, If(r.Length = 4, r(3), "n")))
                ElseIf k = "sumeq" Then
                    If r.Length < 3 Then Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
                    output.Add(MkRule(k, AllCols(r, w), Nothing))
                ElseIf k = "prodeq" Then
                    If r.Length <> 4 Then Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
                    output.Add(MkRule(k, AllCols(r, w), Nothing))
                ElseIf k = "reqif" Then
                    If r.Length <> 4 Then Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
                    Dim two As New List(Of Integer)()
                    two.Add(RuleCol(r(1), w))
                    two.Add(RuleCol(r(3), w))
                    output.Add(MkRule(k, two, r(2)))
                Else
                    If r.Length < 3 Then Throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow)
                    output.Add(MkRule(k, AllCols(r, w), Nothing))
                End If
            Next
            Return output
        End Function

        Private Shared Function AllCols(r As String(), w As String) As List(Of Integer)
            Dim l As New List(Of Integer)()
            For i As Integer = 1 To r.Length - 1
                l.Add(RuleCol(r(i), w))
            Next
            Return l
        End Function

        Private NotInheritable Class CmpVal
            Public Ok As Boolean
            Public N As DecNum
            Public Str As String
        End Class

        ''' <summary>比べるための値にする。n 数・d 日付・s 文字列。読めなければ Ok が false</summary>
        Private Shared Function ReadCmp(v As String, t As String) As CmpVal
            Dim r As New CmpVal()
            If t = "n" Then
                Try
                    r.N = MigrateCore.ReadNumber(v, 0)
                    r.Ok = True
                Catch e As Exception When MigrateCore.IsCaught(e)
                    r.Ok = False
                End Try
            ElseIf t = "d" Then
                r.Str = RuleCheck.DateIso(v)
                r.Ok = r.Str IsNot Nothing
            Else
                r.Str = v
                r.Ok = True
            End If
            Return r
        End Function

        Private Shared Function Cmp(a As CmpVal, b As CmpVal, t As String) As Integer
            If t = "n" Then Return MigrateCore.DecCmp(a.N, b.N)
            Dim c As Integer = MigrateCore.CompareCp(a.Str, b.Str)
            Return If(c < 0, -1, If(c > 0, 1, 0))
        End Function

        Private Shared ReadOnly CheckOptNames As String() = New String() {"header", "trim", "nulls", "all", "max_errors"}

        ''' <summary>表を検査の定義で検査して、誤りの一覧（行|列|番号|理由|値）を返す</summary>
        Public Shared Function Check(table As IList(Of String()), rules As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As Spec = MigrateCore.ParseOpts(options, CheckOptNames)
                Dim header As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim trim As Boolean = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
                Dim nulls As Boolean = MigrateCore.OptInt(o, "nulls", 0, 1, 0) <> 0
                Dim allf As Boolean = MigrateCore.OptInt(o, "all", 0, 1, 0) <> 0
                Dim maxe As Integer = CInt(MigrateCore.OptInt(o, "max_errors", 1, 10000000, 1000000))
                Dim cols As SortedDictionary(Of Integer, List(Of RuleCheck.ColRule)) = RuleCheck.PrepRules(rules)
                MigrateCore.CheckTable(table)
                Dim output As New List(Of String())()
                For ri As Integer = 1 To table.Count
                    If header AndAlso ri = 1 Then Continue For
                    Dim row As String() = table(ri - 1)
                    For Each kv As KeyValuePair(Of Integer, List(Of RuleCheck.ColRule)) In cols
                        Dim col As Integer = kv.Key
                        Dim raw As String = MigrateCore.Cell(row, col)
                        Dim v As String = If(trim, MigrateCore.Strip(raw), raw)
                        Dim blank As Boolean = If(nulls, MigrateCore.IsBlank(v), MigrateCore.Strip(v).Length = 0)
                        For Each cr As RuleCheck.ColRule In kv.Value
                            Dim code As Integer = RuleCheck.Find(cr.Kind).Code
                            Dim bad As Boolean
                            If cr.Kind = "required" Then
                                bad = blank
                            ElseIf blank Then
                                Continue For
                            Else
                                bad = Not RuleCheck.RunRuleSafe(cr.Kind, v, cr.Params)
                            End If
                            If bad Then
                                output.Add(New String() {S(ri), S(col), S(code), ReasonTable.Get(code), raw})
                                If output.Count >= maxe Then Return output
                                If Not allf Then Exit For
                                If cr.Kind = "required" Then Exit For
                            End If
                        Next
                    Next
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheck, New Object() {table, rules, options})
                Throw
            End Try
        End Function

        ''' <summary>誤りの一覧を理由ごとに数える（番号|理由|件数）。誤りの一覧は 行|列|番号|理由|値 の 5 列</summary>
        Public Shared Function Summary(errors As IList(Of String())) As List(Of String())
            Try
                Dim cnt As New SortedDictionary(Of BigInteger, Integer)()
                For Each r As String() In errors
                    If r.Length <> 5 Then Throw Fail.Shape()
                Next
                For Each r As String() In errors
                    If Not MigrateCore.IsDig(r(2)) Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.BadErrorList)
                    Dim k As BigInteger = BigInteger.Parse(r(2), CultureInfo.InvariantCulture)
                    Dim n As Integer = 0
                    cnt.TryGetValue(k, n)
                    cnt(k) = n + 1
                Next
                Dim output As New List(Of String())()
                For Each kv As KeyValuePair(Of BigInteger, Integer) In cnt
                    Dim reason As String = ""
                    If kv.Key <= Integer.MaxValue Then reason = If(ReasonTable.Find(CInt(kv.Key)), "")
                    output.Add(New String() {kv.Key.ToString(CultureInfo.InvariantCulture), reason, S(kv.Value)})
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableSummary, New Object() {errors})
                Throw
            End Try
        End Function

        ''' <summary>キーの重複を見つける（行|先の行|キーの列…）</summary>
        Public Shared Function FindDuplicates(table As IList(Of String()), keys As IList(Of String), options As String) As List(Of String())
            Try
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "fold", "skip_blank"})
                Dim header As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim fold As Integer = CInt(MigrateCore.OptInt(o, "fold", 0, 7, 0))
                Dim skip As Boolean = MigrateCore.OptInt(o, "skip_blank", 0, 1, 0) <> 0
                Dim kc As List(Of Integer) = KeyCols(keys)
                Dim seen As New Dictionary(Of String, Integer)(StringComparer.Ordinal)
                Dim output As New List(Of String())()
                For Each nr As NumberedRow In MigrateCore.DataRows(table, header)
                    Dim cs As New List(Of String)()
                    For Each c As Integer In kc
                        cs.Add(MigrateCore.Cell(nr.Row, c))
                    Next
                    If skip AndAlso AllBlank(cs) Then Continue For
                    Dim k As String = FoldedKey(cs, fold)
                    Dim first As Integer = 0
                    If seen.TryGetValue(k, first) Then
                        Dim row As New List(Of String)()
                        row.Add(S(nr.Index))
                        row.Add(S(first))
                        row.AddRange(cs)
                        output.Add(row.ToArray())
                    Else
                        seen(k) = nr.Index
                    End If
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableFindDuplicates, New Object() {table, keys, options})
                Throw
            End Try
        End Function

        Private Shared Function AllBlank(cs As IList(Of String)) As Boolean
            For Each x As String In cs
                If MigrateCore.Strip(x).Length <> 0 Then Return False
            Next
            Return True
        End Function

        Private Shared Function FoldedKey(cs As IList(Of String), fold As Integer) As String
            Dim parts As New List(Of String)()
            For Each x As String In cs
                parts.Add(MigrateCore.FoldKey(x, fold))
            Next
            Return MigrateCore.JoinKey(parts)
        End Function

        ''' <summary>コードが別の表にあるか調べる（参照の検査）。行|列|191|理由|値</summary>
        Public Shared Function CheckRef(table As IList(Of String()), cols As IList(Of String), reference As IList(Of String()), refcols As IList(Of String), options As String) As List(Of String())
            Try
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "ref_header", "fold", "skip_blank"})
                Dim header As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim rheader As Boolean = MigrateCore.OptInt(o, "ref_header", 0, 1, 0) <> 0
                Dim fold As Integer = CInt(MigrateCore.OptInt(o, "fold", 0, 7, 0))
                Dim skip As Boolean = MigrateCore.OptInt(o, "skip_blank", 0, 1, 1) <> 0
                Dim kc As List(Of Integer) = KeyCols(cols)
                Dim rc As List(Of Integer) = KeyCols(refcols)
                If kc.Count <> rc.Count Then Throw Fail.Invalid(Nothing, "不正な値です", ValidateErrorCodes.KeyColumnCountMismatch)
                Dim keys As New HashSet(Of String)(StringComparer.Ordinal)
                For Each nr As NumberedRow In MigrateCore.DataRows(reference, rheader)
                    Dim cs As New List(Of String)()
                    For Each c As Integer In rc
                        cs.Add(MigrateCore.Cell(nr.Row, c))
                    Next
                    keys.Add(FoldedKey(cs, fold))
                Next
                Dim output As New List(Of String())()
                For Each nr As NumberedRow In MigrateCore.DataRows(table, header)
                    Dim cs As New List(Of String)()
                    For Each c As Integer In kc
                        cs.Add(MigrateCore.Cell(nr.Row, c))
                    Next
                    If skip AndAlso AllBlank(cs) Then Continue For
                    If Not keys.Contains(FoldedKey(cs, fold)) Then
                        output.Add(New String() {S(nr.Index), JoinCols(kc), "191", ReasonTable.Get(191), String.Join(",", cs.ToArray())})
                    End If
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheckRef, New Object() {table, cols, reference, refcols, options})
                Throw
            End Try
        End Function

        ''' <summary>行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）。行|列|番号|理由|値</summary>
        Public Shared Function CheckRows(table As IList(Of String()), rr As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "trim"})
                Dim header As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim trim As Boolean = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
                Dim rules As List(Of RowRule) = PrepRowRules(rr)
                Dim output As New List(Of String())()
                For Each nr As NumberedRow In MigrateCore.DataRows(table, header)
                    For Each rule As RowRule In rules
                        Dim k As String = rule.K
                        Dim vals As New List(Of String)()
                        For Each c As Integer In rule.Cols
                            Dim v As String = MigrateCore.Cell(nr.Row, c)
                            vals.Add(If(trim, MigrateCore.Strip(v), v))
                        Next
                        Dim ri As Integer = nr.Index
                        Dim curRule As RowRule = rule
                        Dim curVals As List(Of String) = vals
                        Dim err As Action(Of Integer) =
                            Sub(cd As Integer)
                                output.Add(New String() {S(ri), JoinCols(curRule.Cols), S(cd), ReasonTable.Get(cd), String.Join(",", curVals.ToArray())})
                            End Sub
                        If k = "le" OrElse k = "lt" OrElse k = "eq" OrElse k = "ne" Then
                            Dim a As String = vals(0)
                            Dim b As String = vals(1)
                            If MigrateCore.Strip(a).Length = 0 OrElse MigrateCore.Strip(b).Length = 0 Then Continue For
                            Dim x As CmpVal = ReadCmp(a, rule.Extra)
                            Dim y As CmpVal = ReadCmp(b, rule.Extra)
                            If Not x.Ok OrElse Not y.Ok Then
                                err(185)
                                Continue For
                            End If
                            Dim c As Integer = Cmp(x, y, rule.Extra)
                            Dim bad As Boolean
                            Dim code As Integer
                            If k = "le" Then
                                bad = c > 0
                                code = 181
                            ElseIf k = "lt" Then
                                bad = c >= 0
                                code = 182
                            ElseIf k = "eq" Then
                                bad = c <> 0
                                code = 183
                            Else
                                bad = c = 0
                                code = 184
                            End If
                            If bad Then err(code)
                        ElseIf k = "sumeq" Then
                            If MigrateCore.Strip(vals(0)).Length = 0 Then Continue For
                            Dim tot As DecNum = Nothing
                            Dim parts As New List(Of DecNum)()
                            Try
                                tot = MigrateCore.ReadNumber(vals(0), 0)
                                For x As Integer = 1 To vals.Count - 1
                                    If MigrateCore.Strip(vals(x)).Length <> 0 Then parts.Add(MigrateCore.ReadNumber(vals(x), 0))
                                Next
                            Catch e As Exception When MigrateCore.IsCaught(e)
                                err(185)
                                Continue For
                            End Try
                            parts.Add(New DecNum(BigInteger.Zero, 0))
                            Dim sm As DecNum = MigrateCore.SumScaled(parts, False)
                            If MigrateCore.DecCmp(tot, sm) <> 0 Then err(186)
                        ElseIf k = "prodeq" Then
                            Dim anyBlank As Boolean = False
                            For Each v As String In vals
                                If MigrateCore.Strip(v).Length = 0 Then anyBlank = True
                            Next
                            If anyBlank Then Continue For
                            Dim tot As DecNum = Nothing
                            Dim a As DecNum = Nothing
                            Dim b As DecNum = Nothing
                            Try
                                tot = MigrateCore.ReadNumber(vals(0), 0)
                                a = MigrateCore.ReadNumber(vals(1), 0)
                                b = MigrateCore.ReadNumber(vals(2), 0)
                            Catch e As Exception When MigrateCore.IsCaught(e)
                                err(185)
                                Continue For
                            End Try
                            If MigrateCore.DecCmp(tot, New DecNum(a.V * b.V, a.S + b.S)) <> 0 Then err(187)
                        ElseIf k = "reqif" Then
                            If vals(0) = rule.Extra AndAlso MigrateCore.Strip(vals(1)).Length = 0 Then err(188)
                        Else
                            If AllBlank(vals) Then err(189)
                        End If
                    Next
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheckRows, New Object() {table, rr, options})
                Throw
            End Try
        End Function

        Private Shared ReadOnly SumNames As String() = New String() {"key", "value", "tkey", "tvalue"}

        ''' <summary>合計が明細の和と合うか調べる。行|列|番号|理由|値（番号 201 合計が合わない・202 明細に対応する合計が無い・203 金額として読めない）</summary>
        Public Shared Function CheckSum(detail As IList(Of String()), totals As IList(Of String()), spec As String) As List(Of String())
            Try
                Dim o As Spec = MigrateCore.ParseOpts(spec, New String() {"key", "value", "tkey", "tvalue", "header", "total_header", "trim"}, SumNames)
                Dim cs As New List(Of Integer)()
                For Each name As String In SumNames
                    Dim v As String = o.Get(name)
                    If Not MigrateCore.IsDig(v) OrElse v.Length > 4 OrElse v(0) = "0"c OrElse Integer.Parse(v, CultureInfo.InvariantCulture) > MigrateCore.MaxCols Then Throw Fail.Invalid(name, "不正な値です", ValidateErrorCodes.BadSumColumn)
                    cs.Add(Integer.Parse(v, CultureInfo.InvariantCulture))
                Next
                Dim kcol As Integer = cs(0)
                Dim vcol As Integer = cs(1)
                Dim tkcol As Integer = cs(2)
                Dim tvcol As Integer = cs(3)
                Dim h As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim th As Boolean = MigrateCore.OptInt(o, "total_header", 0, 1, 0) <> 0
                Dim trim As Boolean = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
                Dim key As Func(Of String(), Integer, String) =
                    Function(r As String(), c As Integer) As String
                        Dim cv As String = MigrateCore.Cell(r, c)
                        Return If(trim, MigrateCore.Strip(cv), cv)
                    End Function
                Dim sums As New Dictionary(Of String, List(Of DecNum))(StringComparer.Ordinal)
                Dim badRows As New List(Of Integer)()
                For Each nr As NumberedRow In MigrateCore.DataRows(detail, h)
                    Dim k As String = key(nr.Row, kcol)
                    Dim v As String = MigrateCore.Cell(nr.Row, vcol)
                    Dim l As List(Of DecNum) = Nothing
                    If Not sums.TryGetValue(k, l) Then
                        l = New List(Of DecNum)()
                        sums(k) = l
                    End If
                    If MigrateCore.Strip(v).Length = 0 Then Continue For
                    Try
                        l.Add(MigrateCore.ReadNumber(v, 0))
                    Catch e As Exception When MigrateCore.IsCaught(e)
                        badRows.Add(nr.Index)
                    End Try
                Next
                Dim out203 As New List(Of String())()
                For Each ri As Integer In badRows
                    out203.Add(New String() {S(ri), S(vcol), "203", ReasonTable.Get(203), MigrateCore.Cell(detail(ri - 1), vcol)})
                Next
                Dim tkeys As New HashSet(Of String)(StringComparer.Ordinal)
                Dim e201 As New List(Of String())()
                Dim t203 As New List(Of String())()
                For Each nr As NumberedRow In MigrateCore.DataRows(totals, th)
                    Dim k As String = key(nr.Row, tkcol)
                    tkeys.Add(k)
                    Dim tv As String = MigrateCore.Cell(nr.Row, tvcol)
                    If MigrateCore.Strip(tv).Length = 0 Then Continue For
                    Dim t As DecNum = Nothing
                    Try
                        t = MigrateCore.ReadNumber(tv, 0)
                    Catch e As Exception When MigrateCore.IsCaught(e)
                        t203.Add(New String() {S(nr.Index), S(tvcol), "203", ReasonTable.Get(203), tv})
                        Continue For
                    End Try
                    Dim l As List(Of DecNum) = Nothing
                    Dim parts As List(Of DecNum) = If(sums.TryGetValue(k, l), New List(Of DecNum)(l), New List(Of DecNum)())
                    parts.Add(New DecNum(BigInteger.Zero, 0))
                    Dim sm As DecNum = MigrateCore.SumScaled(parts, False)
                    If MigrateCore.DecCmp(t, sm) <> 0 Then
                        e201.Add(New String() {S(nr.Index), S(tvcol), "201", ReasonTable.Get(201), tv & "/" & MigrateCore.FmtDec(sm.V, sm.S)})
                    End If
                Next
                Dim e202 As New List(Of String())()
                For Each nr As NumberedRow In MigrateCore.DataRows(detail, h)
                    If Not tkeys.Contains(key(nr.Row, kcol)) Then e202.Add(New String() {S(nr.Index), S(kcol), "202", ReasonTable.Get(202), MigrateCore.Cell(nr.Row, kcol)})
                Next
                Dim output As New List(Of String())()
                output.AddRange(e201)
                output.AddRange(e202)
                output.AddRange(out203)
                output.AddRange(t203)
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheckSum, New Object() {detail, totals, spec})
                Throw
            End Try
        End Function
    End Class

End Namespace
