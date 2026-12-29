Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Report

    ''' <summary>キーが変わる所（report.break.*）</summary>
    Public NotInheritable Class Break

        Private Sub New()
        End Sub

        Private Shared ReadOnly BreakKnown As String() = New String() {"keys", "sum", "grand", "labelcol", "single", "detail", "g"}.Concat(Enumerable.Range(1, ReportCommon.KeyMax).[Select](Function(i As Integer) "s" & i)).ToArray()

        Private Shared ReadOnly RunKnown As String() = New String() {"keys", "sum"}

        ''' <summary>キーが変わるところに小計の行・最後に合計の行を差し込む。行の先頭に種類（D 明細・S1〜S8 小計・G 合計）を付ける</summary>
        Public Shared Function InsertTotals(table As IList(Of String()), spec As String) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim rows As IList(Of String()) = table
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, BreakKnown)
                Dim keys As List(Of Integer) = ReportCommon.Cols(ReportCommon.GetOr(sp, "keys", ""), "keys")
                Dim sums As List(Of Integer) = ReportCommon.Cols(ReportCommon.GetOr(sp, "sum", ""), "sum")
                Dim grand As Long = sp.IntOr("grand", 1, 0, 1)
                Dim [single] As Long = sp.IntOr("single", 1, 0, 1)
                Dim detail As Long = sp.IntOr("detail", 1, 0, 1)
                Dim labelcol As Integer = 0
                If sp.Has("labelcol") Then
                    Dim lcs As List(Of Integer) = ReportCommon.Cols(sp.[Get]("labelcol"), "labelcol")
                    If lcs.Count <> 1 Then
                        Throw Fail.Invalid("labelcol", "labelcol は列 1 つです", ReportErrorCodes.BadLabelColumn)
                    End If
                    labelcol = lcs(0)
                End If
                If keys.Count > ReportCommon.KeyMax Then
                    Throw Fail.Invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TooManyKeys)
                End If
                If keys.Intersect(sums).Any() Then
                    Throw Fail.Invalid("sum", "キーの列は合計できません", ReportErrorCodes.SumKeyOverlap)
                End If
                If (labelcol <> 0) AndAlso (keys.Contains(labelcol) OrElse sums.Contains(labelcol)) Then
                    Throw Fail.Invalid("labelcol", "見出しの列がキー・合計の列と重なっています", ReportErrorCodes.BadLabelColumn)
                End If
                Dim nKeys As Integer = keys.Count
                Dim labels As Dictionary(Of Integer, String) = New Dictionary(Of Integer, String)()
                For j As Integer = 1 To nKeys
                    labels(j) = ReportCommon.GetOr(sp, "s" & j, "小計")
                Next
                Dim glabel As String = ReportCommon.GetOr(sp, "g", "合計")
                For Each name As String In sp.Names
                    If name.StartsWith("s", StringComparison.Ordinal) AndAlso ReportCommon.Digits(name.Substring(1)) AndAlso (BigInteger.Parse(name.Substring(1), System.Globalization.CultureInfo.InvariantCulture) > nKeys) Then
                        Throw Fail.Invalid(name, "キーの数より大きい段の見出しです", ReportErrorCodes.BadLevelLabel)
                    End If
                Next
                Dim w As Integer = ReportCommon.Rect(rows)
                Dim all As List(Of Integer) = New List(Of Integer)(keys)
                all.AddRange(sums)
                If labelcol <> 0 Then
                    all.Add(labelcol)
                End If
                For Each c As Integer In all
                    If c > w Then
                        Throw Fail.Invalid(Nothing, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable)
                    End If
                Next
                Dim res As List(Of String()) = New List(Of String())()
                If rows.Count = 0 Then
                    Return res
                End If
                Dim sc As Dictionary(Of Integer, Integer) = New Dictionary(Of Integer, Integer)()
                Dim xs As Dictionary(Of Integer, List(Of BigInteger)) = New Dictionary(Of Integer, List(Of BigInteger))()
                For Each c As Integer In sums
                    Dim S As Integer
                    xs(c) = ReportCommon.ColValues(rows, c, S)
                    sc(c) = S
                Next
                Dim lv As List(Of Integer) = ReportCommon.Levels(rows, keys)
                Dim n As Integer = rows.Count
                Dim acc As Dictionary(Of Integer, BigInteger)() = New Dictionary(Of Integer, BigInteger)((nKeys + 1) - 1) {}
                For i As Integer = 0 To nKeys
                    acc(i) = NewAcc(sums)
                Next
                Dim cnt As Integer() = New Integer((nKeys + 1) - 1) {}

                Dim totalRow As Func(Of Integer, Integer, String()) = Function(level As Integer, iLast As Integer) As String()
                    Dim row As String() = New String(w - 1) {}
                    For i As Integer = 0 To w - 1
                        row(i) = ""
                    Next
                    For j As Integer = 0 To level - 1
                        row(keys(j) - 1) = rows(iLast)(keys(j) - 1)
                    Next
                    For Each c As Integer In sums
                        row(c - 1) = Scaled.FmtAns(acc(level)(c), sc(c))
                    Next
                    If labelcol <> 0 Then
                        row(labelcol - 1) = If(level >= 1, labels(level), glabel)
                    End If
                    Dim o As String() = New String((w + 1) - 1) {}
                    o(0) = If(level >= 1, "S" & level, "G")
                    Array.Copy(row, 0, o, 1, w)
                    Return o
                End Function
                Dim close As Action(Of Integer, Integer) = Sub(levelFrom As Integer, iLast As Integer)
                    For lev As Integer = nKeys To levelFrom Step -1
                        If (cnt(lev) >= 2) OrElse ([single] = 1) Then
                            res.Add(totalRow(lev, iLast))
                        End If
                        acc(lev) = NewAcc(sums)
                        cnt(lev) = 0
                    Next
                End Sub
                For i As Integer = 0 To n - 1
                    If (i > 0) AndAlso (lv(i) > 0) Then
                        close(lv(i), i - 1)
                    End If
                    If detail = 1 Then
                        Dim d As String() = New String((rows(i).Length + 1) - 1) {}
                        d(0) = "D"
                        Array.Copy(rows(i), 0, d, 1, rows(i).Length)
                        res.Add(d)
                    End If
                    For lev As Integer = 0 To nKeys
                        For Each c As Integer In sums
                            acc(lev)(c) += xs(c)(i)
                        Next
                        cnt(lev) += 1
                    Next
                Next
                close(1, n - 1)
                If grand = 1 Then
                    res.Add(totalRow(0, n - 1))
                End If
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookBreakInsertTotals, New Object() {table, spec})
                Throw
            End Try
        End Function

        Private Shared Function NewAcc(sums As List(Of Integer)) As Dictionary(Of Integer, BigInteger)
            Dim d As Dictionary(Of Integer, BigInteger) = New Dictionary(Of Integer, BigInteger)()
            For Each c As Integer In sums
                d(c) = BigInteger.Zero
            Next
            Return d
        End Function

        ''' <summary>各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）</summary>
        Public Shared Function BreakLevels(table As IList(Of String()), keys As String) As IList(Of Long)
            Try
                Scaled.NeedRows(table.Count)
                Dim ks As List(Of Integer) = ReportCommon.Cols(keys, "keys")
                If ks.Count > ReportCommon.KeyMax Then
                    Throw Fail.Invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TooManyKeys)
                End If
                Dim w As Integer = ReportCommon.Rect(table)
                If ks.Any(Function(k As Integer) k > w) Then
                    Throw Fail.Invalid(Nothing, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable)
                End If
                Return ReportCommon.Levels(table, ks).[Select](Function(x As Integer) CLng(x)).ToList()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookBreakBreakLevels, New Object() {table, keys})
                Throw
            End Try
        End Function

        ''' <summary>キーが変わるたびにリセットする累計</summary>
        Public Shared Function RunningTotal(table As IList(Of String()), spec As String) As IList(Of String)
            Try
                Scaled.NeedRows(table.Count)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, RunKnown)
                Dim keys As List(Of Integer) = ReportCommon.Cols(ReportCommon.GetOr(sp, "keys", ""), "keys")
                Dim sc As List(Of Integer) = ReportCommon.Cols(ReportCommon.GetOr(sp, "sum", ""), "sum")
                If sc.Count <> 1 Then
                    Throw Fail.Invalid("sum", "sum は列 1 つです", ReportErrorCodes.BadSumCount)
                End If
                If keys.Count > ReportCommon.KeyMax Then
                    Throw Fail.Invalid("keys", "キーは 8 つまでです", ReportErrorCodes.TooManyKeys)
                End If
                Dim w As Integer = ReportCommon.Rect(table)
                If keys.Concat(sc).Any(Function(k As Integer) k > w) Then
                    Throw Fail.Invalid(Nothing, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable)
                End If
                Dim res As List(Of String) = New List(Of String)()
                Dim S As Integer
                Dim xs As List(Of BigInteger) = ReportCommon.ColValues(table, sc(0), S)
                Dim lv As List(Of Integer) = ReportCommon.Levels(table, keys)
                Dim t As BigInteger = BigInteger.Zero
                Dim i As Integer = 0
                While i < xs.Count
                    If lv(i) > 0 Then
                        t = BigInteger.Zero
                    End If
                    t += xs(i)
                    res.Add(Scaled.FmtAns(t, S))
                    i += 1
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookBreakRunningTotal, New Object() {table, spec})
                Throw
            End Try
        End Function
    End Class

End Namespace
