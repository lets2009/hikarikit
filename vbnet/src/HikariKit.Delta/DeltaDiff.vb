Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Migrate

Namespace MileageTechno.HikariKit.Delta

    ''' <summary>前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出（関数 id <c>delta.diff.*</c>）。Python の <c>Diff</c> クラス。C# ではクラスと同名のメソッド <c>diff</c> を作れないのでクラス名を <c>DeltaDiff</c> にした</summary>
    Public NotInheritable Class DeltaDiff

        Private Sub New()
        End Sub

        Private NotInheritable Class DeltaSpec
            Public Key As List(Of Integer)
            Public Cols As List(Of Integer)      ' null は「キー以外の全列」
            Public Header As Boolean
            Public DupKey As Integer
            Public Trim As Boolean
            Public Num As List(Of Integer)
        End Class

        Private NotInheritable Class Keyed
            Public K As String()
            Public I As Integer
            Public Row As String()
        End Class

        Private NotInheritable Class Ev
            Public Kind As Char       ' A 追加・D 削除・C 変更・U 変更なし
            Public Ra As String()
            Public Rb As String()
            Public Ch As List(Of Integer)
        End Class

        Private Shared Function MkEv(kind As Char, ra As String(), rb As String(), ch As List(Of Integer)) As Ev
            Dim v As New Ev()
            v.Kind = kind
            v.Ra = ra
            v.Rb = rb
            v.Ch = ch
            Return v
        End Function

        Private Shared Function ReadSpec(specText As String) As DeltaSpec
            Dim o As Spec = MigrateCore.ParseOpts(specText, New String() {"key", "cols", "header", "dupkey", "trim", "num"}, New String() {"key"})
            Dim r As New DeltaSpec()
            r.Key = MigrateCore.ParseCols(o.Get("key"), "key", 20)
            r.Cols = MigrateCore.OptCols(o, "cols", MigrateCore.MaxCols)
            If r.Cols IsNot Nothing Then
                For Each c As Integer In r.Cols
                    If r.Key.Contains(c) Then Throw Fail.Invalid("cols", "不正な値です", DeltaErrorCodes.ColsOverlapKey)
                Next
            End If
            r.Num = If(MigrateCore.OptCols(o, "num", MigrateCore.MaxCols), New List(Of Integer)())
            r.Header = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
            r.DupKey = CInt(MigrateCore.OptInt(o, "dupkey", 0, 2, 0))
            r.Trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
            Return r
        End Function

        Private Shared Function CompareKeys(a As String(), b As String()) As Integer
            For i As Integer = 0 To a.Length - 1
                Dim c As Integer = MigrateCore.CompareCp(a(i), b(i))
                If c <> 0 Then Return c
            Next
            Return 0
        End Function

        ''' <summary>キーの順に並べた行。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定</summary>
        Private Shared Function LoadKeyed(table As IList(Of String()), sp As DeltaSpec, label As String) As List(Of Keyed)
            MigrateCore.CheckTable(table)
            Dim items As New List(Of Keyed)()
            For i As Integer = 1 To table.Count
                If sp.Header AndAlso i = 1 Then Continue For
                Dim r As String() = table(i - 1)
                Dim k As String() = New String(sp.Key.Count - 1) {}
                For x As Integer = 0 To k.Length - 1
                    Dim v As String = MigrateCore.Cell(r, sp.Key(x))
                    k(x) = If(sp.Trim, MigrateCore.Strip(v), v)
                Next
                Dim kd As New Keyed()
                kd.K = k
                kd.I = i
                kd.Row = r
                items.Add(kd)
            Next
            Dim sorted As List(Of Keyed) = MigrateCore.StableSort(items, New Comparison(Of Keyed)(Function(p As Keyed, q As Keyed) CompareKeys(p.K, q.K)))
            Dim output As New List(Of Keyed)()
            Dim minDup As Integer = -1
            For Each it As Keyed In sorted
                If output.Count > 0 AndAlso CompareKeys(output(output.Count - 1).K, it.K) = 0 Then
                    If minDup < 0 OrElse it.I < minDup Then minDup = it.I
                    If sp.DupKey = 2 Then output(output.Count - 1) = it
                    Continue For
                End If
                output.Add(it)
            Next
            If minDup >= 0 AndAlso sp.DupKey = 0 Then Throw Fail.Invalid(label & ":" & minDup.ToString(CultureInfo.InvariantCulture), "不正な値です", DeltaErrorCodes.DuplicateKey)      ' 2 回目以降の行のうち、いちばん若い行
            Return output
        End Function

        Private Shared Function CellsEqual(a As String, b As String, trim As Boolean, numeric As Boolean) As Boolean
            If trim Then
                a = MigrateCore.Strip(a)
                b = MigrateCore.Strip(b)
            End If
            If numeric Then
                If a.Length = 0 AndAlso b.Length = 0 Then Return True
                Try
                    Dim x As DecNum = MigrateCore.ReadNumber(a, 0)
                    Dim y As DecNum = MigrateCore.ReadNumber(b, 0)
                    Return MigrateCore.DecCmp(x, y) = 0
                Catch e As Exception When MigrateCore.IsCaught(e)
                    Return a = b
                End Try
            End If
            Return a = b
        End Function

        Private Shared Function Compute(before As IList(Of String()), after As IList(Of String()), specText As String, ByRef key As List(Of Integer)) As List(Of Ev)
            Dim sp As DeltaSpec = ReadSpec(specText)
            key = sp.Key
            Dim la As List(Of Keyed) = LoadKeyed(before, sp, "before")
            Dim lb As List(Of Keyed) = LoadKeyed(after, sp, "after")
            Dim w As Integer = Math.Max(MigrateCore.Width(before), MigrateCore.Width(after))
            Dim cmpCols As List(Of Integer)
            If sp.Cols IsNot Nothing Then
                cmpCols = sp.Cols
            Else
                cmpCols = New List(Of Integer)()
                For c As Integer = 1 To w
                    If Not sp.Key.Contains(c) Then cmpCols.Add(c)
                Next
            End If
            Dim events As New List(Of Ev)()
            Dim i As Integer = 0
            Dim j As Integer = 0
            While i < la.Count OrElse j < lb.Count
                If j >= lb.Count OrElse (i < la.Count AndAlso CompareKeys(la(i).K, lb(j).K) < 0) Then
                    events.Add(MkEv("D"c, la(i).Row, Nothing, New List(Of Integer)()))
                    i += 1
                ElseIf i >= la.Count OrElse CompareKeys(lb(j).K, la(i).K) < 0 Then
                    events.Add(MkEv("A"c, Nothing, lb(j).Row, New List(Of Integer)()))
                    j += 1
                Else
                    Dim ra As String() = la(i).Row
                    Dim rb As String() = lb(j).Row
                    Dim ch As New List(Of Integer)()
                    For Each c As Integer In cmpCols
                        If Not CellsEqual(MigrateCore.Cell(ra, c), MigrateCore.Cell(rb, c), sp.Trim, sp.Num.Contains(c)) Then ch.Add(c)
                    Next
                    events.Add(MkEv(If(ch.Count > 0, "C"c, "U"c), ra, rb, ch))
                    i += 1
                    j += 1
                End If
            End While
            Return events
        End Function

        Private Shared Function S(n As Integer) As String
            Return n.ToString(CultureInfo.InvariantCulture)
        End Function

        ''' <summary>前後の表の差分（追加・変更の列・削除）。種別|列|前|後|キーの列…（種別は A 追加・C 変更・D 削除）</summary>
        Public Shared Function Diff(before As IList(Of String()), after As IList(Of String()), spec As String) As List(Of String())
            Try
                Dim key As List(Of Integer) = Nothing
                Dim events As List(Of Ev) = Compute(before, after, spec, key)
                Dim output As New List(Of String())()
                For Each e As Ev In events
                    Dim src As String() = If(e.Rb, e.Ra)
                    Dim keycells As New List(Of String)()
                    For Each c As Integer In key
                        keycells.Add(MigrateCore.Cell(src, c))
                    Next
                    If e.Kind = "A"c OrElse e.Kind = "D"c Then
                        Dim row As New List(Of String)() From {e.Kind.ToString(), "0", "", ""}
                        row.AddRange(keycells)
                        output.Add(row.ToArray())
                    ElseIf e.Kind = "C"c Then
                        For Each c As Integer In e.Ch
                            Dim row As New List(Of String)() From {"C", S(c), MigrateCore.Cell(e.Ra, c), MigrateCore.Cell(e.Rb, c)}
                            row.AddRange(keycells)
                            output.Add(row.ToArray())
                        Next
                    End If
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffDiff, New Object() {before, after, spec})
                Throw
            End Try
        End Function

        ''' <summary>追加された行</summary>
        Public Shared Function Added(before As IList(Of String()), after As IList(Of String()), spec As String) As List(Of String())
            Try
                Dim key As List(Of Integer) = Nothing
                Dim output As New List(Of String())()
                For Each e As Ev In Compute(before, after, spec, key)
                    If e.Kind = "A"c Then output.Add(DirectCast(e.Rb.Clone(), String()))
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffAdded, New Object() {before, after, spec})
                Throw
            End Try
        End Function

        ''' <summary>削除された行</summary>
        Public Shared Function Deleted(before As IList(Of String()), after As IList(Of String()), spec As String) As List(Of String())
            Try
                Dim key As List(Of Integer) = Nothing
                Dim output As New List(Of String())()
                For Each e As Ev In Compute(before, after, spec, key)
                    If e.Kind = "D"c Then output.Add(DirectCast(e.Ra.Clone(), String()))
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffDeleted, New Object() {before, after, spec})
                Throw
            End Try
        End Function

        ''' <summary>変更された行（後の姿）</summary>
        Public Shared Function ChangedRows(before As IList(Of String()), after As IList(Of String()), spec As String) As List(Of String())
            Try
                Dim key As List(Of Integer) = Nothing
                Dim output As New List(Of String())()
                For Each e As Ev In Compute(before, after, spec, key)
                    If e.Kind = "C"c Then output.Add(DirectCast(e.Rb.Clone(), String()))
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffChangedRows, New Object() {before, after, spec})
                Throw
            End Try
        End Function

        ''' <summary>追加・変更・削除・変更なしの件数（この順）</summary>
        Public Shared Function Summary(before As IList(Of String()), after As IList(Of String()), spec As String) As List(Of Integer)
            Try
                Dim key As List(Of Integer) = Nothing
                Dim na As Integer = 0
                Dim nc As Integer = 0
                Dim nd As Integer = 0
                Dim nu As Integer = 0
                For Each e As Ev In Compute(before, after, spec, key)
                    If e.Kind = "A"c Then
                        na += 1
                    ElseIf e.Kind = "C"c Then
                        nc += 1
                    ElseIf e.Kind = "D"c Then
                        nd += 1
                    Else
                        nu += 1
                    End If
                Next
                Return New List(Of Integer)(New Integer() {na, nc, nd, nu})
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffSummary, New Object() {before, after, spec})
                Throw
            End Try
        End Function

        ''' <summary>列ごとの変更の件数（列|件数。列の番号順）</summary>
        Public Shared Function ChangedColumns(before As IList(Of String()), after As IList(Of String()), spec As String) As List(Of String())
            Try
                Dim key As List(Of Integer) = Nothing
                Dim cnt As New SortedDictionary(Of Integer, Integer)()
                For Each e As Ev In Compute(before, after, spec, key)
                    For Each c As Integer In e.Ch
                        Dim n As Integer = 0
                        cnt.TryGetValue(c, n)
                        cnt(c) = n + 1
                    Next
                Next
                Dim output As New List(Of String())()
                For Each kv As KeyValuePair(Of Integer, Integer) In cnt
                    output.Add(New String() {S(kv.Key), S(kv.Value)})
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffChangedColumns, New Object() {before, after, spec})
                Throw
            End Try
        End Function

        ''' <summary>前後で差分が無いか</summary>
        Public Shared Function IsSame(before As IList(Of String()), after As IList(Of String()), spec As String) As Boolean
            Try
                Dim key As List(Of Integer) = Nothing
                For Each e As Ev In Compute(before, after, spec, key)
                    If e.Kind <> "U"c Then Return False
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DeltaErrorCodes.LookDiffIsSame, New Object() {before, after, spec})
                Throw
            End Try
        End Function
    End Class

End Namespace
