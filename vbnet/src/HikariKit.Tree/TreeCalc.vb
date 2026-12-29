Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Tree

    ''' <summary>親子の表（tree.tree.*）。表は <c>子|親|…</c>（親が空なら根。3 列目は path なら表示名・rollup なら値）</summary>
    Public NotInheritable Class TreeCalc

        Private Sub New()
        End Sub

        Private Const OutlineChars As Integer = 10000000

        Private NotInheritable Class Pre
            Public K As String

            Public Dep As Integer

            Public Num As String
        End Class

        Private Shared Function SortedCopy(v As List(Of String)) As List(Of String)
            Dim c As List(Of String) = New List(Of String)(v)
            c.Sort(AddressOf CodePointOrder.Compare)
            Return c
        End Function

        ''' <summary>[(id, 深さ（根が 1）, 番号 '1.2.3' か null)] を深さ優先（先に親）で返す</summary>
        Private Shared Function Preorder(t As Loaded, Optional sort As Integer = 0, Optional nums As Boolean = False) As List(Of TreeCalc.Pre)
            Dim roots As List(Of String) = If(sort = 0, t.Roots, SortedCopy(t.Roots))
            Dim kids As Dictionary(Of String, List(Of String)) = Nothing
            If sort = 0 Then
                kids = t.Kids
            Else
                kids = New Dictionary(Of String, List(Of String))()
                For Each kv As KeyValuePair(Of String, List(Of String)) In t.Kids
                    kids(kv.Key) = SortedCopy(kv.Value)
                Next
            End If
            Dim outp As List(Of TreeCalc.Pre) = New List(Of TreeCalc.Pre)()
            Dim stack_ As Stack(Of TreeCalc.Pre) = New Stack(Of TreeCalc.Pre)()
            Dim used As Long = 0
            For i As Integer = roots.Count - 1 To 0 Step -1
                stack_.Push(New TreeCalc.Pre() With {.K = roots(i), .Dep = 1, .Num = If(nums, (i + 1).ToString(System.Globalization.CultureInfo.InvariantCulture), CType(Nothing, String))})
            Next
            While stack_.Count > 0
                Dim p As TreeCalc.Pre = stack_.Pop()
                outp.Add(p)
                Dim ch As List(Of String) = kids(p.K)
                For i As Integer = ch.Count - 1 To 0 Step -1
                    Dim nn As String = Nothing
                    If nums Then
                        nn = (p.Num & ".") & (i + 1).ToString(System.Globalization.CultureInfo.InvariantCulture)
                        used += nn.Length
                        If used > OutlineChars Then
                            Throw Fail.Range("番号が長すぎます", TreeErrorCodes.OutlineTooLong)
                        End If
                    End If
                    stack_.Push(New TreeCalc.Pre() With {.K = ch(i), .Dep = p.Dep + 1, .Num = nn})
                Next
            End While
            Return outp
        End Function

        Private Shared Sub Need(t As Loaded, k As String)
            If Not t.Row.ContainsKey(k) Then
                Throw Fail.Invalid(Nothing, "表に無い id です", TreeErrorCodes.UnknownId)
            End If
        End Sub

        Private Shared Function LoadTree(table As IList(Of String())) As Loaded
            Scaled.NeedRows(table.Count)
            Return TreeLoad.Load(table)
        End Function

        ''' <summary>k の子孫（k を含まない）を深さ優先で</summary>
        Private Shared Function Descend(t As Loaded, k As String) As List(Of String)
            Dim outp As List(Of String) = New List(Of String)()
            Dim stack_ As Stack(Of String) = New Stack(Of String)()
            Dim ch As List(Of String) = t.Kids(k)
            For i As Integer = ch.Count - 1 To 0 Step -1
                stack_.Push(ch(i))
            Next
            While stack_.Count > 0
                Dim u As String = stack_.Pop()
                outp.Add(u)
                Dim c2 As List(Of String) = t.Kids(u)
                For i As Integer = c2.Count - 1 To 0 Step -1
                    stack_.Push(c2(i))
                Next
            End While
            Return outp
        End Function

        Private Shared Function Up(t As Loaded, k As String) As List(Of String)
            Dim outp As List(Of String) = New List(Of String)()
            Dim p As String = t.Par(k)
            While p IsNot Nothing
                outp.Add(p)
                p = t.Par(p)
            End While
            Return outp
        End Function

        Private Shared Function Need01(v As Long) As Integer
            If (v < 0) OrElse (v > 1) Then
                Throw Fail.Invalid(Nothing, "0 か 1 です", ComErrorCodes.BadEnum)
            End If
            Return CInt(v)
        End Function

        ''' <summary>診断（種類・id・詳細の行）。DUPLICATE（重複）・ORPHAN（親が表に無い）・CYCLE（循環）</summary>
        Public Shared Function Check(table As IList(Of String())) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim t As Loaded = TreeLoad.Load(table, True)
                Dim outp As List(Of String()) = New List(Of String())()
                For Each k As String In t.Ids
                    If t.Dups.ContainsKey(k) Then
                        outp.Add(New String() {"DUPLICATE", k, t.Dups(k).ToString(System.Globalization.CultureInfo.InvariantCulture)})
                    End If
                Next
                For Each k As String In t.Orphans
                    outp.Add(New String() {"ORPHAN", k, t.RawPar(k)})
                Next
                For Each k As String In t.Ids
                    If t.Cyc.Contains(k) Then
                        outp.Add(New String() {"CYCLE", k, ""})
                    End If
                Next
                Return outp
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeCheck, New Object() {table})
                Throw
            End Try
        End Function

        ''' <summary>循環があるか</summary>
        Public Shared Function HasCycle(table As IList(Of String())) As Boolean
            Try
                Scaled.NeedRows(table.Count)
                Return TreeLoad.Load(table, True).Cyc.Count > 0
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeHasCycle, New Object() {table})
                Throw
            End Try
        End Function

        ''' <summary>循環に含まれる id（表の順）</summary>
        Public Shared Function CycleMembers(table As IList(Of String())) As IList(Of String)
            Try
                Scaled.NeedRows(table.Count)
                Dim t As Loaded = TreeLoad.Load(table, True)
                Dim outp As List(Of String) = New List(Of String)()
                For Each k As String In t.Ids
                    If t.Cyc.Contains(k) Then
                        outp.Add(k)
                    End If
                Next
                Return outp
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeCycleMembers, New Object() {table})
                Throw
            End Try
        End Function

        ''' <summary>根（表の順）</summary>
        Public Shared Function Roots(table As IList(Of String())) As IList(Of String)
            Try
                Return New List(Of String)(LoadTree(table).Roots)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeRoots, New Object() {table})
                Throw
            End Try
        End Function

        ''' <summary>親が表に無い id</summary>
        Public Shared Function Orphans(table As IList(Of String())) As IList(Of String)
            Try
                Return New List(Of String)(LoadTree(table).Orphans)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeOrphans, New Object() {table})
                Throw
            End Try
        End Function

        ''' <summary>子</summary>
        Public Shared Function Children(table As IList(Of String()), id As String) As IList(Of String)
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                Return New List(Of String)(t.Kids(id))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeChildren, New Object() {table, id})
                Throw
            End Try
        End Function

        ''' <summary>子孫（深さ優先。includeSelf なら自分を先頭に）</summary>
        Public Shared Function Descendants(table As IList(Of String()), id As String, includeSelf As Boolean) As IList(Of String)
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                Dim outp As List(Of String) = New List(Of String)()
                If includeSelf Then
                    outp.Add(id)
                End If
                outp.AddRange(Descend(t, id))
                Return outp
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeDescendants, New Object() {table, id, includeSelf})
                Throw
            End Try
        End Function

        ''' <summary>祖先（親から根の順）</summary>
        Public Shared Function Ancestors(table As IList(Of String()), id As String) As IList(Of String)
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                Return Up(t, id)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeAncestors, New Object() {table, id})
                Throw
            End Try
        End Function

        ''' <summary>根から id までの経路（3 列目があれば表示名）を sep でつないだ文字列</summary>
        Public Shared Function Path(table As IList(Of String()), id As String, sep As String) As String
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                Dim chain As List(Of String) = New List(Of String)() From {id}
                chain.AddRange(Up(t, id))
                chain.Reverse()
                Dim parts As List(Of String) = New List(Of String)()
                For Each k As String In chain
                    Dim r As String() = t.Row(k)
                    parts.Add(If((r.Length >= 3) AndAlso (Not String.Equals(r(2), "")), r(2), k))
                Next
                Return String.Join(sep, parts)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreePath, New Object() {table, id, sep})
                Throw
            End Try
        End Function

        ''' <summary>深さ（根が base）</summary>
        Public Shared Function Depth(table As IList(Of String()), id As String, baseNo As Long) As Integer
            Try
                Dim t As Loaded = LoadTree(table)
                Dim b As Integer = Need01(baseNo)
                Need(t, id)
                Return Up(t, id).Count + b
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeDepth, New Object() {table, id, baseNo})
                Throw
            End Try
        End Function

        ''' <summary>葉か</summary>
        Public Shared Function IsLeaf(table As IList(Of String()), id As String) As Boolean
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                Return t.Kids(id).Count = 0
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeIsLeaf, New Object() {table, id})
                Throw
            End Try
        End Function

        ''' <summary>葉（深さ優先の順）</summary>
        Public Shared Function Leaves(table As IList(Of String())) As IList(Of String)
            Try
                Dim t As Loaded = LoadTree(table)
                Dim outp As List(Of String) = New List(Of String)()
                For Each p As TreeCalc.Pre In Preorder(t)
                    If t.Kids(p.K).Count = 0 Then
                        outp.Add(p.K)
                    End If
                Next
                Return outp
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeLeaves, New Object() {table})
                Throw
            End Try
        End Function

        ''' <summary>部分木の大きさ（自分を含む）</summary>
        Public Shared Function SubtreeSize(table As IList(Of String()), id As String) As Integer
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                Return 1 + Descend(t, id).Count
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeSubtreeSize, New Object() {table, id})
                Throw
            End Try
        End Function

        ''' <summary>id が ancestor の子孫か</summary>
        Public Shared Function IsDescendant(table As IList(Of String()), id As String, ancestor As String) As Boolean
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                Need(t, ancestor)
                Return Up(t, id).Contains(ancestor)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeIsDescendant, New Object() {table, id, ancestor})
                Throw
            End Try
        End Function

        ''' <summary>最も近い共通の祖先（自分自身を含む）。無ければ null</summary>
        Public Shared Function LowestCommonAncestor(table As IList(Of String()), a As String, b As String) As String
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, a)
                Need(t, b)
                Dim sa As HashSet(Of String) = New HashSet(Of String)(Up(t, a)) From {a}
                Dim cand As List(Of String) = New List(Of String)() From {b}
                cand.AddRange(Up(t, b))
                For Each k As String In cand
                    If sa.Contains(k) Then
                        Return k
                    End If
                Next
                Return Nothing
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeLowestCommonAncestor, New Object() {table, a, b})
                Throw
            End Try
        End Function

        ''' <summary>id の親を newParent（空なら根）に付け替えると循環するか</summary>
        Public Shared Function WouldCycle(table As IList(Of String()), id As String, newParent As String) As Boolean
            Try
                Dim t As Loaded = LoadTree(table)
                Need(t, id)
                If String.Equals(newParent, "") Then
                    Return False
                End If
                Need(t, newParent)
                Return (String.Equals(newParent, id)) OrElse Up(t, newParent).Contains(id)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeWouldCycle, New Object() {table, id, newParent})
                Throw
            End Try
        End Function

        ''' <summary>深さ優先の並び（番号・id・深さ）。sort 0: 表の順・1: id の順</summary>
        Public Shared Function DfsOrder(table As IList(Of String()), sort As Long) As IList(Of String())
            Try
                Dim t As Loaded = LoadTree(table)
                Dim s As Integer = Need01(sort)
                Dim outp As List(Of String()) = New List(Of String())()
                For Each p As TreeCalc.Pre In Preorder(t, s, True)
                    outp.Add(New String() {p.Num, p.K, p.Dep.ToString(System.Globalization.CultureInfo.InvariantCulture)})
                Next
                Return outp
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeDfsOrder, New Object() {table, sort})
                Throw
            End Try
        End Function

        ''' <summary>部分木ごとの集計（agg 0: 合計・1: 件数・2: 最大・3: 最小）。表は 子|親|値</summary>
        Public Shared Function Rollup(table As IList(Of String()), agg As Long) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                If (agg < 0) OrElse (agg > 3) Then
                    Throw Fail.Invalid(Nothing, "集計は 0〜3 です", ComErrorCodes.BadEnum)
                End If
                Dim t As Loaded = TreeLoad.Load(table)
                Dim vals As Dictionary(Of String, BigInteger) = New Dictionary(Of String, BigInteger)()
                Dim ps As List(Of KeyValuePair(Of String, Dec)) = New List(Of KeyValuePair(Of String, Dec))()
                For Each k As String In t.Ids
                    Dim r As String() = t.Row(k)
                    If (r.Length >= 3) AndAlso (Not String.Equals(r(2), "")) Then
                        ps.Add(New KeyValuePair(Of String, Dec)(k, Scaled.ParseDec(r(2))))
                    End If
                Next
                Dim s As Integer = 0
                For Each kv As KeyValuePair(Of String, Dec) In ps
                    If kv.Value.Sc > s Then
                        s = kv.Value.Sc
                    End If
                Next
                For Each kv As KeyValuePair(Of String, Dec) In ps
                    vals(kv.Key) = Scaled.Rescale(kv.Value.M, kv.Value.Sc, s)
                Next
                Dim order As List(Of TreeCalc.Pre) = Preorder(t)
                Dim cnt As Dictionary(Of String, Integer) = New Dictionary(Of String, Integer)()
                Dim tot As Dictionary(Of String, BigInteger) = New Dictionary(Of String, BigInteger)()
                Dim mx As Dictionary(Of String, BigInteger?) = New Dictionary(Of String, BigInteger?)()
                Dim mn As Dictionary(Of String, BigInteger?) = New Dictionary(Of String, BigInteger?)()
                For Each k As String In t.Ids
                    Dim v As BigInteger = Nothing
                    Dim has As Boolean = vals.TryGetValue(k, v)
                    cnt(k) = If(has, 1, 0)
                    tot(k) = If(has, v, BigInteger.Zero)
                    mx(k) = If(has, CType(v, BigInteger?), CType(Nothing, BigInteger?))
                    mn(k) = If(has, CType(v, BigInteger?), CType(Nothing, BigInteger?))
                Next
                For i As Integer = order.Count - 1 To 0 Step -1
                    Dim k As String = order(i).K
                    Dim p As String = t.Par(k)
                    If p Is Nothing Then
                        Continue For
                    End If
                    cnt(p) += cnt(k)
                    tot(p) += tot(k)
                    If mx(k).HasValue AndAlso ((Not mx(p).HasValue) OrElse (mx(k).Value > mx(p).Value)) Then
                        mx(p) = mx(k)
                    End If
                    If mn(k).HasValue AndAlso ((Not mn(p).HasValue) OrElse (mn(k).Value < mn(p).Value)) Then
                        mn(p) = mn(k)
                    End If
                Next
                Dim outp As List(Of String()) = New List(Of String())()
                For Each o As TreeCalc.Pre In order
                    Dim k As String = o.K
                    Dim own As String = If(vals.ContainsKey(k), Scaled.FmtDec(vals(k), s), "")
                    Dim tv As String = Nothing
                    If agg = 0 Then
                        tv = Scaled.FmtDec(Scaled.Ck(tot(k)), s)
                    ElseIf agg = 1 Then
                        tv = cnt(k).ToString(System.Globalization.CultureInfo.InvariantCulture)
                    ElseIf agg = 2 Then
                        tv = If(mx(k).HasValue, Scaled.FmtDec(mx(k).Value, s), "")
                    Else
                        tv = If(mn(k).HasValue, Scaled.FmtDec(mn(k).Value, s), "")
                    End If
                    outp.Add(New String() {k, own, tv})
                Next
                Return outp
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TreeErrorCodes.LookTreeRollup, New Object() {table, agg})
                Throw
            End Try
        End Function
    End Class

End Namespace
