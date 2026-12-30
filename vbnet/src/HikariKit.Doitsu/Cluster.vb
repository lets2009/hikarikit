Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>1 つの表の中の「同じ」を束ねる。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。</summary>
    Public NotInheritable Class Cluster

        Private Sub New()
        End Sub

        ''' <summary>しきい値以上の組</summary>
        Private NotInheritable Class Edge
            Public I As Integer
            Public J As Integer
            Public Points As Integer
            Public Per As Integer()
        End Class

        Private NotInheritable Class Prepared
            Public Spec As Score.Spec
            Public ReadOnly Norms As New List(Of Score.NormRow)()
            Public ReadOnly Edges As New List(Of Edge)()
        End Class

        Private Shared Function BlockKey(kind As String, v As String, n As Integer) As String
            Dim nv As String = Score.Normalize(kind, v)
            If nv.Length = 0 Then Return Nothing
            If kind = "phone" Then Return If(nv.Length > n, nv.Substring(nv.Length - n), nv)
            Dim cps As Integer() = Score.CodePoints(nv)
            If cps.Length <= n Then Return nv
            ' 頭の n コードポイントぶんの文字数
            Dim chars As Integer = 0
            For k As Integer = 0 To n - 1
                chars += If(cps(k) > &HFFFF, 2, 1)
            Next
            Return nv.Substring(0, chars)
        End Function

        ''' <summary>比べる組（i &lt; j、0 始まり）を (i, j) の昇順の Long（i を上位 32 ビット）で返す</summary>
        Private Shared Function Candidates(rows As IReadOnlyList(Of IReadOnlyList(Of String)), sp As Score.Spec) As Long()
            Dim n As Integer = rows.Count
            If sp.Block.Count = 0 Then
                Dim total As Long = CLng(n) * (n - 1) \ 2
                If total > sp.MaxPairs Then Throw Score.Bad("比べる組の数が max_pairs を超えています", DoitsuErrorCodes.TooManyPairs)
                Dim all(CInt(total) - 1) As Long
                Dim k As Integer = 0
                For i As Integer = 0 To n - 1
                    For j As Integer = i + 1 To n - 1
                        all(k) = (CLng(i) << 32) Or CLng(j)
                        k += 1
                    Next
                Next
                Return all
            End If
            Dim pairs As New HashSet(Of Long)()
            For Each b As Score.Fld In sp.Block
                Dim buckets As New Dictionary(Of String, List(Of Integer))(StringComparer.Ordinal)
                For i As Integer = 0 To n - 1
                    Dim key As String = BlockKey(b.Kind, Score.Cell(rows(i), b.Col), b.Num)
                    If key Is Nothing Then Continue For
                    Dim l As List(Of Integer) = Nothing
                    If Not buckets.TryGetValue(key, l) Then
                        l = New List(Of Integer)()
                        buckets(key) = l
                    End If
                    l.Add(i)
                Next
                For Each idx As List(Of Integer) In buckets.Values
                    For x As Integer = 0 To idx.Count - 1
                        For y As Integer = x + 1 To idx.Count - 1
                            pairs.Add((CLng(idx(x)) << 32) Or CLng(idx(y)))
                            If pairs.Count > sp.MaxPairs Then Throw Score.Bad("比べる組の数が max_pairs を超えています", DoitsuErrorCodes.TooManyPairs)
                        Next
                    Next
                Next
            Next
            Dim arr(pairs.Count - 1) As Long
            pairs.CopyTo(arr)
            Array.Sort(arr)
            Return arr
        End Function

        Private Shared Function Prepare(rows As IReadOnlyList(Of IReadOnlyList(Of String)), spec As String) As Prepared
            If rows Is Nothing Then Throw New ArgumentNullException(NameOf(rows))
            Dim p As New Prepared()
            p.Spec = Score.ParseSpec(spec, "fields", "threshold", "block", "max_pairs")
            If rows.Count > 0 Then
                Dim w As Integer = 0
                For Each r As IReadOnlyList(Of String) In rows
                    w = Math.Max(w, r.Count)
                Next
                For Each f As Score.Fld In p.Spec.Fields
                    If f.Col > w Then Throw Score.Bad("列の番号が表の幅を超えています", DoitsuErrorCodes.ColumnBeyondWidth)
                Next
                For Each f As Score.Fld In p.Spec.Block
                    If f.Col > w Then Throw Score.Bad("列の番号が表の幅を超えています", DoitsuErrorCodes.ColumnBeyondWidth)
                Next
            End If
            For Each r As IReadOnlyList(Of String) In rows
                p.Norms.Add(New Score.NormRow(r, p.Spec.Fields))
            Next
            For Each c As Long In Candidates(rows, p.Spec)
                Dim i As Integer = CInt(c >> 32)
                Dim j As Integer = CInt(c And &HFFFFFFFFL)
                Dim per(p.Spec.Fields.Count - 1) As Integer
                Dim s As Integer = Score.ScoreOf(p.Norms(i), p.Norms(j), p.Spec.Fields, per)
                If s >= p.Spec.Threshold Then
                    Dim e As New Edge()
                    e.I = i
                    e.J = j
                    e.Points = s
                    e.Per = per
                    p.Edges.Add(e)
                End If
            Next
            Return p
        End Function

        Private Shared Function Find(parent As Integer(), x As Integer) As Integer
            While parent(x) <> x
                parent(x) = parent(parent(x))
                x = parent(x)
            End While
            Return x
        End Function

        ''' <summary>表 <paramref name="rows" /> の各件をまとまりに束ね、件番号の順に <see cref="GroupRow" /> を返す。spec が不正なら <see cref="HikariKitDoitsuException" />。</summary>
        Public Shared Function Group(rows As IReadOnlyList(Of IReadOnlyList(Of String)), spec As String) As IReadOnlyList(Of GroupRow)
            Try
                Dim p As Prepared = Prepare(rows, spec)
                Dim n As Integer = rows.Count
                Dim parent(n - 1) As Integer
                Dim bestScore(n - 1) As Integer
                Dim bestWith(n - 1) As Integer
                For i As Integer = 0 To n - 1
                    parent(i) = i
                    bestWith(i) = -1
                Next
                For Each e As Edge In p.Edges
                    Dim ri As Integer = Find(parent, e.I)
                    Dim rj As Integer = Find(parent, e.J)
                    If ri <> rj Then
                        If ri < rj Then
                            parent(rj) = ri
                        Else
                            parent(ri) = rj
                        End If
                    End If
                    For k As Integer = 0 To 1
                        Dim a As Integer = If(k = 0, e.I, e.J)
                        Dim b As Integer = If(k = 0, e.J, e.I)
                        If bestWith(a) < 0 OrElse e.Points > bestScore(a) OrElse (e.Points = bestScore(a) AndAlso b < bestWith(a)) Then
                            bestScore(a) = e.Points
                            bestWith(a) = b
                        End If
                    Next
                Next
                Dim result As New List(Of GroupRow)()
                Dim per(p.Spec.Fields.Count - 1) As Integer
                For i As Integer = 0 To n - 1
                    Dim rep As Integer = Find(parent, i)
                    Dim rs As Integer = If(rep = i, 100, Score.ScoreOf(p.Norms(i), p.Norms(rep), p.Spec.Fields, per))
                    If bestWith(i) < 0 Then
                        result.Add(New GroupRow(i + 1, rep + 1, rep + 1, rs, 0, 0))
                    Else
                        result.Add(New GroupRow(i + 1, rep + 1, rep + 1, rs, bestWith(i) + 1, bestScore(i)))
                    End If
                Next
                Return result
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DoitsuErrorCodes.LookClusterGroup, New Object() {rows, spec})
                Throw
            End Try
        End Function

        ''' <summary>比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に <see cref="PairRow" /> で返す。spec が不正なら <see cref="HikariKitDoitsuException" />。</summary>
        Public Shared Function Pairs(rows As IReadOnlyList(Of IReadOnlyList(Of String)), spec As String) As IReadOnlyList(Of PairRow)
            Try
                Dim p As Prepared = Prepare(rows, spec)
                Dim result As New List(Of PairRow)()
                For Each e As Edge In p.Edges
                    result.Add(New PairRow(e.I + 1, e.J + 1, e.Points, Score.Detail(p.Spec.Fields, e.Per)))
                Next
                Return result
            Catch lookEx As Exception When ErrorLook.Add(lookEx, DoitsuErrorCodes.LookClusterPairs, New Object() {rows, spec})
                Throw
            End Try
        End Function

    End Class

End Namespace
