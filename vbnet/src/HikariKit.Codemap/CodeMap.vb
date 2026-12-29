Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Migrate

Namespace MileageTechno.HikariKit.Codemap

    ''' <summary>
    ''' コード変換表（旧コード→新コード）の適用・検査・組み替え（関数 id <c>codemap.map.*</c>）。
    ''' 表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行）。適用（ゆれの吸収・見つからないとき・1 対多の扱い）、
    ''' 検査（空・重複・1 対多・循環・連鎖）、ひっくり返す・つなぐ。
    ''' </summary>
    Public NotInheritable Class CodeMap

        Private Sub New()
        End Sub

        Private Shared ReadOnly AllOpts As String() = New String() {"missing", "default", "dup", "fold", "header", "blank"}
        Private Shared ReadOnly CheckOpts As String() = New String() {"fold", "header"}

        Private Shared Function Reason(c As Integer) As String
            Select Case c
                Case 1
                    Return "旧コードが空です"
                Case 2
                    Return "新コードが空です"
                Case 3
                    Return "同じ行が重複しています"
                Case 4
                    Return "同じ旧コードに別の新コードがあります（1対多）"
                Case 5
                    Return "旧コードと新コードが同じです"
                Case 6
                    Return "循環しています"
                Case Else
                    Return "連鎖しています（新コードがさらに別のコードに変わります）"
            End Select
        End Function

        Private NotInheritable Class MapOpts
            Public Missing As Integer
            Public Dup As Integer
            Public Fold As Integer
            Public Header As Integer
            Public Blank As Integer
            Public Unmatched As Integer
            Public [Default] As String
        End Class

        Private NotInheritable Class Entry
            Public I As Integer
            Public Old As String
            Public [New] As String
        End Class

        Private NotInheritable Class Edge
            Public I As Integer
            Public A As String
            Public B As String
        End Class

        Private Shared Function S(n As Integer) As String
            Return n.ToString(CultureInfo.InvariantCulture)
        End Function

        Private Shared Function ReadOpts(options As String, allowed As String()) As MapOpts
            Dim o As Spec = MigrateCore.ParseOpts(options, allowed)
            Dim r As New MapOpts()
            r.Missing = CInt(MigrateCore.OptInt(o, "missing", 0, 3, 0))
            r.Dup = CInt(MigrateCore.OptInt(o, "dup", 0, 2, 0))
            r.Fold = CInt(MigrateCore.OptInt(o, "fold", 0, 7, 0))
            r.Header = CInt(MigrateCore.OptInt(o, "header", 0, 1, 0))
            r.Blank = CInt(MigrateCore.OptInt(o, "blank", 0, 1, 0))
            r.Unmatched = CInt(MigrateCore.OptInt(o, "unmatched", 0, 2, 0))
            r.[Default] = o.Get("default")
            If r.Missing = 3 AndAlso r.[Default] Is Nothing Then Throw Fail.Invalid("default", "不正な値です", CodemapErrorCodes.MissingDefault)
            Return r
        End Function

        Private Shared Function LoadMap(table As IList(Of String()), header As Integer, label As String) As List(Of Entry)
            MigrateCore.CheckTable(table)
            Dim output As New List(Of Entry)()
            For i As Integer = 1 To table.Count
                Dim r As String() = table(i - 1)
                If header <> 0 AndAlso i = 1 Then Continue For
                If r.Length < 2 Then Throw Fail.Invalid(label & ":" & S(i), "不正な値です", CodemapErrorCodes.ShortMapRow)
                Dim en As New Entry()
                en.I = i
                en.Old = r(0)
                en.[New] = r(1)
                output.Add(en)
            Next
            Return output
        End Function

        Private Shared Function Index(entries As List(Of Entry), fold As Integer) As Dictionary(Of String, List(Of String))
            Dim idx As New Dictionary(Of String, List(Of String))(StringComparer.Ordinal)
            For Each e As Entry In entries
                Dim k As String = MigrateCore.FoldKey(e.Old, fold)
                Dim l As List(Of String) = Nothing
                If Not idx.TryGetValue(k, l) Then
                    l = New List(Of String)()
                    idx(k) = l
                End If
                l.Add(e.[New])
            Next
            Return idx
        End Function

        Private Shared Function HasDistinct(news As List(Of String)) As Boolean
            For i As Integer = 1 To news.Count - 1
                If news(i) <> news(0) Then Return True
            Next
            Return False
        End Function

        Private Shared Function Lookup(code As String, idx As Dictionary(Of String, List(Of String)), o As MapOpts) As String
            If o.Blank <> 0 AndAlso MigrateCore.Strip(code).Length = 0 Then Return code
            Dim key As String = MigrateCore.FoldKey(code, o.Fold)
            Dim news As List(Of String) = Nothing
            If Not idx.TryGetValue(key, news) Then
                If o.Missing = 0 Then Throw Fail.Invalid(Nothing, "不正な値です", CodemapErrorCodes.CodeNotFound)
                If o.Missing = 1 Then Return code
                If o.Missing = 2 Then Return ""
                Return o.[Default]
            End If
            If HasDistinct(news) Then
                If o.Dup = 0 Then Throw Fail.Invalid(Nothing, "不正な値です", CodemapErrorCodes.ConflictingMapping)
                Return If(o.Dup = 1, news(0), news(news.Count - 1))
            End If
            Return news(0)
        End Function

        ''' <summary>辺 旧→新（空・自分自身は除く）</summary>
        Private Shared Function Graph(entries As List(Of Entry), fold As Integer) As List(Of Edge)
            Dim output As New List(Of Edge)()
            For Each e As Entry In entries
                Dim a As String = MigrateCore.FoldKey(e.Old, fold)
                Dim b As String = MigrateCore.FoldKey(e.[New], fold)
                If MigrateCore.Strip(e.Old).Length <> 0 AndAlso MigrateCore.Strip(e.[New]).Length <> 0 AndAlso a <> b Then
                    Dim ed As New Edge()
                    ed.I = e.I
                    ed.A = a
                    ed.B = b
                    output.Add(ed)
                End If
            Next
            Return output
        End Function

        ''' <summary>強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数</summary>
        Private Shared Sub Scc(edges As List(Of Edge), ByRef comp As Dictionary(Of String, Integer), ByRef sizes As Dictionary(Of Integer, Integer))
            Dim id As New Dictionary(Of String, Integer)(StringComparer.Ordinal)
            Dim names As New List(Of String)()
            Dim adj As New List(Of List(Of Integer))()
            Dim node As Func(Of String, Integer) =
                Function(nm As String) As Integer
                    Dim k As Integer
                    If Not id.TryGetValue(nm, k) Then
                        k = names.Count
                        id(nm) = k
                        names.Add(nm)
                        adj.Add(New List(Of Integer)())
                    End If
                    Return k
                End Function
            For Each e As Edge In edges
                Dim a As Integer = node(e.A)
                Dim b As Integer = node(e.B)
                adj(a).Add(b)
            Next
            Dim count As Integer = names.Count
            Dim index0 As Integer() = New Integer(count - 1) {}
            Dim low As Integer() = New Integer(count - 1) {}
            Dim seen As Boolean() = New Boolean(count - 1) {}
            Dim onst As Boolean() = New Boolean(count - 1) {}
            Dim compOf As Integer() = New Integer(count - 1) {}
            Dim stack As New List(Of Integer)()
            Dim counter As Integer = 0
            Dim ncomp As Integer = 0
            sizes = New Dictionary(Of Integer, Integer)()
            Dim roots As New List(Of Integer)()
            For i As Integer = 0 To count - 1
                roots.Add(i)
            Next
            roots.Sort(New Comparison(Of Integer)(Function(x As Integer, y As Integer) MigrateCore.CompareCp(names(x), names(y))))
            For Each root As Integer In roots
                If seen(root) Then Continue For
                Dim work As New List(Of Integer())()       ' (ノード, 次に見る辺の位置)
                work.Add(New Integer() {root, 0})
                seen(root) = True
                index0(root) = counter
                low(root) = counter
                counter += 1
                stack.Add(root)
                onst(root) = True
                While work.Count > 0
                    Dim top As Integer() = work(work.Count - 1)
                    Dim v As Integer = top(0)
                    Dim pi As Integer = top(1)
                    If pi < adj(v).Count Then
                        top(1) = pi + 1
                        Dim w As Integer = adj(v)(pi)
                        If Not seen(w) Then
                            seen(w) = True
                            index0(w) = counter
                            low(w) = counter
                            counter += 1
                            stack.Add(w)
                            onst(w) = True
                            work.Add(New Integer() {w, 0})
                        ElseIf onst(w) Then
                            low(v) = Math.Min(low(v), index0(w))
                        End If
                    Else
                        work.RemoveAt(work.Count - 1)
                        If work.Count > 0 Then
                            Dim u As Integer = work(work.Count - 1)(0)
                            low(u) = Math.Min(low(u), low(v))
                        End If
                        If low(v) = index0(v) Then
                            Dim n As Integer = 0
                            While True
                                Dim w As Integer = stack(stack.Count - 1)
                                stack.RemoveAt(stack.Count - 1)
                                onst(w) = False
                                compOf(w) = ncomp
                                n += 1
                                If w = v Then Exit While
                            End While
                            sizes(ncomp) = n
                            ncomp += 1
                        End If
                    End If
                End While
            Next
            comp = New Dictionary(Of String, Integer)(StringComparer.Ordinal)
            For i As Integer = 0 To count - 1
                comp(names(i)) = compOf(i)
            Next
        End Sub

        ''' <summary>変換表のキーのゆれをそろえる（fold 0〜7）</summary>
        Public Shared Function NormalizeKey(code As String, fold As Integer) As String
            Try
                If fold < 0 OrElse fold > 7 Then Throw Fail.Invalid(Nothing, "不正な値です", ComErrorCodes.BadEnum)
                Return MigrateCore.FoldKey(code, fold)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapNormalizeKey, New Object() {code, fold})
                Throw
            End Try
        End Function

        ''' <summary>旧コードを新コードに変える（見つからないときの扱いを選ぶ）</summary>
        Public Shared Function Apply(code As String, mp As IList(Of String()), options As String) As String
            Try
                Dim o As MapOpts = ReadOpts(options, AllOpts)
                Return Lookup(code, Index(LoadMap(mp, o.Header, "map"), o.Fold), o)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapApply, New Object() {code, mp, options})
                Throw
            End Try
        End Function

        ''' <summary>コードの一覧をまとめて変える</summary>
        Public Shared Function ApplyAll(codes As IList(Of String), mp As IList(Of String()), options As String) As List(Of String)
            Try
                Dim o As MapOpts = ReadOpts(options, AllOpts)
                If codes.Count > MigrateCore.MaxList Then Throw Fail.Range("範囲の外です", CodemapErrorCodes.ListTooLong)
                Dim idx As Dictionary(Of String, List(Of String)) = Index(LoadMap(mp, o.Header, "map"), o.Fold)
                Dim output As New List(Of String)()
                For i As Integer = 1 To codes.Count
                    Try
                        output.Add(Lookup(codes(i - 1), idx, o))
                    Catch e As Exception When MigrateCore.IsCaught(e)
                        Throw MigrateCore.At(e, S(i))
                    End Try
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapApplyAll, New Object() {codes, mp, options})
                Throw
            End Try
        End Function

        ''' <summary>表の 1 列のコードを変える</summary>
        Public Shared Function ApplyColumn(table As IList(Of String()), col As Integer, mp As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As MapOpts = ReadOpts(options, AllOpts)
                MigrateCore.NeedCol(col)
                ' 変換表には header を付けない（header オプションはデータ表の見出し行）
                Dim idx As Dictionary(Of String, List(Of String)) = Index(LoadMap(mp, 0, "map"), o.Fold)
                MigrateCore.CheckTable(table)
                Dim output As New List(Of String())()
                For ri As Integer = 1 To table.Count
                    Dim row As New List(Of String)(table(ri - 1))
                    If Not (o.Header <> 0 AndAlso ri = 1) Then
                        Dim v As String
                        Try
                            v = Lookup(MigrateCore.Cell(table(ri - 1), col), idx, o)
                        Catch e As Exception When MigrateCore.IsCaught(e)
                            Throw MigrateCore.At(e, S(ri) & ":" & S(col))
                        End Try
                        While row.Count < col
                            row.Add("")
                        End While
                        row(col - 1) = v
                    End If
                    output.Add(row.ToArray())
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapApplyColumn, New Object() {table, col, mp, options})
                Throw
            End Try
        End Function

        Private NotInheritable Class Problem
            Public I As Integer
            Public C As Integer
            Public Old As String
            Public [New] As String
        End Class

        Private Shared Function MkProblem(i As Integer, c As Integer, e As Entry) As Problem
            Dim p As New Problem()
            p.I = i
            p.C = c
            p.Old = e.Old
            p.[New] = e.[New]
            Return p
        End Function

        ''' <summary>変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）。行|旧|新|番号|理由</summary>
        Public Shared Function Check(mp As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As MapOpts = ReadOpts(options, CheckOpts)
                Dim ent As List(Of Entry) = LoadMap(mp, o.Header, "map")
                Dim fold As Integer = o.Fold
                Dim problems As New List(Of Problem)()
                Dim seen As New HashSet(Of String)(StringComparer.Ordinal)
                Dim newsOf As New Dictionary(Of String, HashSet(Of String))(StringComparer.Ordinal)
                For Each e As Entry In ent
                    Dim k As String = MigrateCore.FoldKey(e.Old, fold)
                    Dim hs As HashSet(Of String) = Nothing
                    If Not newsOf.TryGetValue(k, hs) Then
                        hs = New HashSet(Of String)(StringComparer.Ordinal)
                        newsOf(k) = hs
                    End If
                    hs.Add(MigrateCore.FoldKey(e.[New], fold))
                Next
                Dim edges As List(Of Edge) = Graph(ent, fold)
                Dim comp As Dictionary(Of String, Integer) = Nothing
                Dim sizes As Dictionary(Of Integer, Integer) = Nothing
                Scc(edges, comp, sizes)
                Dim outgoing As New HashSet(Of String)(StringComparer.Ordinal)
                For Each e As Edge In edges
                    outgoing.Add(e.A)
                Next
                For Each e As Entry In ent
                    Dim ko As String = MigrateCore.FoldKey(e.Old, fold)
                    Dim kn As String = MigrateCore.FoldKey(e.[New], fold)
                    Dim blankO As Boolean = MigrateCore.Strip(e.Old).Length = 0
                    Dim blankN As Boolean = MigrateCore.Strip(e.[New]).Length = 0
                    If blankO Then problems.Add(MkProblem(e.I, 1, e))
                    If blankN Then problems.Add(MkProblem(e.I, 2, e))
                    If Not blankO Then
                        Dim pair As String = MigrateCore.JoinKey(New String() {ko, kn})
                        If seen.Contains(pair) Then problems.Add(MkProblem(e.I, 3, e))
                        seen.Add(pair)
                        If newsOf(ko).Count > 1 Then problems.Add(MkProblem(e.I, 4, e))
                    End If
                    If Not blankO AndAlso Not blankN AndAlso ko = kn Then problems.Add(MkProblem(e.I, 5, e))
                    If Not blankO AndAlso Not blankN AndAlso ko <> kn Then
                        If sizes(comp(ko)) >= 2 AndAlso comp(ko) = comp(kn) Then
                            problems.Add(MkProblem(e.I, 6, e))
                        ElseIf outgoing.Contains(kn) Then
                            problems.Add(MkProblem(e.I, 7, e))
                        End If
                    End If
                Next
                Dim sorted As List(Of Problem) = MigrateCore.StableSort(problems,
                    New Comparison(Of Problem)(Function(p As Problem, q As Problem) If(p.I <> q.I, p.I.CompareTo(q.I), p.C.CompareTo(q.C))))
                Dim output As New List(Of String())()
                For Each p As Problem In sorted
                    output.Add(New String() {S(p.I), p.Old, p.[New], S(p.C), Reason(p.C)})
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapCheck, New Object() {mp, options})
                Throw
            End Try
        End Function

        ''' <summary>変換表の循環を見つける（番号|コード）</summary>
        Public Shared Function FindCycles(mp As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As MapOpts = ReadOpts(options, CheckOpts)
                Dim edges As List(Of Edge) = Graph(LoadMap(mp, o.Header, "map"), o.Fold)
                Dim comp As Dictionary(Of String, Integer) = Nothing
                Dim sizes As Dictionary(Of Integer, Integer) = Nothing
                Scc(edges, comp, sizes)
                Dim groups As New Dictionary(Of Integer, List(Of String))()
                For Each kv As KeyValuePair(Of String, Integer) In comp
                    If sizes(kv.Value) >= 2 Then
                        Dim l As List(Of String) = Nothing
                        If Not groups.TryGetValue(kv.Value, l) Then
                            l = New List(Of String)()
                            groups(kv.Value) = l
                        End If
                        l.Add(kv.Key)
                    End If
                Next
                Dim ordered As New List(Of List(Of String))()
                For Each g As List(Of String) In groups.Values
                    ordered.Add(MigrateCore.SortedCp(g))
                Next
                ordered.Sort(New Comparison(Of List(Of String))(Function(x As List(Of String), y As List(Of String)) MigrateCore.CompareCp(x(0), y(0))))
                Dim output As New List(Of String())()
                Dim n As Integer = 0
                For Each g As List(Of String) In ordered
                    n += 1
                    For Each m As String In g
                        output.Add(New String() {S(n), m})
                    Next
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapFindCycles, New Object() {mp, options})
                Throw
            End Try
        End Function

        ''' <summary>多対 1（別の旧コードが同じ新コードになる）を見つける（新|旧）</summary>
        Public Shared Function ManyToOne(mp As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As MapOpts = ReadOpts(options, CheckOpts)
                Dim byNew As New Dictionary(Of String, HashSet(Of String))(StringComparer.Ordinal)
                For Each e As Entry In LoadMap(mp, o.Header, "map")
                    Dim hs As HashSet(Of String) = Nothing
                    If Not byNew.TryGetValue(e.[New], hs) Then
                        hs = New HashSet(Of String)(StringComparer.Ordinal)
                        byNew(e.[New]) = hs
                    End If
                    hs.Add(MigrateCore.FoldKey(e.Old, o.Fold))
                Next
                Dim output As New List(Of String())()
                For Each n As String In MigrateCore.SortedCp(byNew.Keys)
                    If byNew(n).Count < 2 Then Continue For
                    For Each old As String In MigrateCore.SortedCp(byNew(n))
                        output.Add(New String() {n, old})
                    Next
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapManyToOne, New Object() {mp, options})
                Throw
            End Try
        End Function

        ''' <summary>1 対多（同じ旧コードに別の新コードがある）を見つける（旧|新）</summary>
        Public Shared Function OneToMany(mp As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As MapOpts = ReadOpts(options, CheckOpts)
                Dim byOld As New Dictionary(Of String, HashSet(Of String))(StringComparer.Ordinal)
                For Each e As Entry In LoadMap(mp, o.Header, "map")
                    Dim k As String = MigrateCore.FoldKey(e.Old, o.Fold)
                    Dim hs As HashSet(Of String) = Nothing
                    If Not byOld.TryGetValue(k, hs) Then
                        hs = New HashSet(Of String)(StringComparer.Ordinal)
                        byOld(k) = hs
                    End If
                    hs.Add(e.[New])
                Next
                Dim output As New List(Of String())()
                For Each k As String In MigrateCore.SortedCp(byOld.Keys)
                    If byOld(k).Count < 2 Then Continue For
                    For Each n As String In MigrateCore.SortedCp(byOld(k))
                        output.Add(New String() {k, n})
                    Next
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapOneToMany, New Object() {mp, options})
                Throw
            End Try
        End Function

        ''' <summary>新から旧への表にひっくり返す</summary>
        Public Shared Function Invert(mp As IList(Of String()), options As String) As List(Of String())
            Try
                Dim sp As Spec = MigrateCore.ParseOpts(options, New String() {"dup", "header"})
                Dim dup As Integer = CInt(MigrateCore.OptInt(sp, "dup", 0, 2, 0))
                Dim header As Integer = CInt(MigrateCore.OptInt(sp, "header", 0, 1, 0))
                Dim order As New List(Of String)()
                Dim olds As New Dictionary(Of String, List(Of String))(StringComparer.Ordinal)
                For Each e As Entry In LoadMap(mp, header, "map")
                    If MigrateCore.Strip(e.Old).Length = 0 OrElse MigrateCore.Strip(e.[New]).Length = 0 Then Throw Fail.Invalid("map:" & S(e.I), "不正な値です", CodemapErrorCodes.BlankCodeInMap)
                    Dim l As List(Of String) = Nothing
                    If Not olds.TryGetValue(e.[New], l) Then
                        l = New List(Of String)()
                        olds(e.[New]) = l
                        order.Add(e.[New])
                    End If
                    If Not l.Contains(e.Old) Then
                        l.Add(e.Old)
                        If l.Count > 1 AndAlso dup = 0 Then Throw Fail.Invalid("map:" & S(e.I), "不正な値です", CodemapErrorCodes.ConflictingMapping)
                    End If
                Next
                Dim output As New List(Of String())()
                For Each n As String In order
                    output.Add(New String() {n, If(dup <> 2, olds(n)(0), olds(n)(olds(n).Count - 1))})
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapInvert, New Object() {mp, options})
                Throw
            End Try
        End Function

        ''' <summary>変換表に無いコード（抜け）を探す</summary>
        Public Shared Function Unmapped(codes As IList(Of String), mp As IList(Of String()), options As String) As List(Of String)
            Try
                Dim o As MapOpts = ReadOpts(options, CheckOpts)
                If codes.Count > MigrateCore.MaxList Then Throw Fail.Range("範囲の外です", CodemapErrorCodes.ListTooLong)
                Dim keys As New HashSet(Of String)(StringComparer.Ordinal)
                For Each e As Entry In LoadMap(mp, o.Header, "map")
                    keys.Add(MigrateCore.FoldKey(e.Old, o.Fold))
                Next
                Dim output As New List(Of String)()
                Dim seen As New HashSet(Of String)(StringComparer.Ordinal)
                For Each c As String In codes
                    Dim k As String = MigrateCore.FoldKey(c, o.Fold)
                    If Not keys.Contains(k) AndAlso Not seen.Contains(k) Then
                        seen.Add(k)
                        output.Add(k)
                    End If
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapUnmapped, New Object() {codes, mp, options})
                Throw
            End Try
        End Function

        ''' <summary>使われていない旧コードを探す</summary>
        Public Shared Function Unused(codes As IList(Of String), mp As IList(Of String()), options As String) As List(Of String)
            Try
                Dim o As MapOpts = ReadOpts(options, CheckOpts)
                If codes.Count > MigrateCore.MaxList Then Throw Fail.Range("範囲の外です", CodemapErrorCodes.ListTooLong)
                Dim used As New HashSet(Of String)(StringComparer.Ordinal)
                For Each c As String In codes
                    used.Add(MigrateCore.FoldKey(c, o.Fold))
                Next
                Dim output As New List(Of String)()
                Dim seen As New HashSet(Of String)(StringComparer.Ordinal)
                For Each e As Entry In LoadMap(mp, o.Header, "map")
                    Dim k As String = MigrateCore.FoldKey(e.Old, o.Fold)
                    If Not used.Contains(k) AndAlso Not seen.Contains(k) Then
                        seen.Add(k)
                        output.Add(k)
                    End If
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapUnused, New Object() {codes, mp, options})
                Throw
            End Try
        End Function

        ''' <summary>2 つの変換表をつなぐ（旧→中間→新）</summary>
        Public Shared Function Compose(a As IList(Of String()), b As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As MapOpts = ReadOpts(options, New String() {"unmatched", "dup", "fold"})
                Dim idx As Dictionary(Of String, List(Of String)) = Index(LoadMap(b, 0, "b"), o.Fold)
                Dim output As New List(Of String())()
                For Each e As Entry In LoadMap(a, 0, "a")
                    Dim news As List(Of String) = Nothing
                    If Not idx.TryGetValue(MigrateCore.FoldKey(e.[New], o.Fold), news) Then
                        If o.Unmatched = 0 Then Continue For
                        If o.Unmatched = 1 Then
                            output.Add(New String() {e.Old, e.[New]})
                            Continue For
                        End If
                        Throw Fail.Invalid("a:" & S(e.I), "不正な値です", CodemapErrorCodes.UnmatchedMiddle)
                    End If
                    If HasDistinct(news) Then
                        If o.Dup = 0 Then Throw Fail.Invalid("a:" & S(e.I), "不正な値です", CodemapErrorCodes.ConflictingMapping)
                        output.Add(New String() {e.Old, If(o.Dup = 1, news(0), news(news.Count - 1))})
                    Else
                        output.Add(New String() {e.Old, news(0)})
                    End If
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, CodemapErrorCodes.LookMapCompose, New Object() {a, b, options})
                Throw
            End Try
        End Function
    End Class

End Namespace
