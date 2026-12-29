Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Numerics
Imports System.Security.Cryptography
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Migrate

Namespace MileageTechno.HikariKit.ReconcileTotals

    ''' <summary>
    ''' 移行の前後の照合: ハッシュ（SHA-256 ベース）・合計（小数も正確に）・コントロールトータル・突き合わせ（関数 id <c>reconcile_totals.total.*</c>）。
    ''' 合計は桁の多い小数なので <see cref="BigInteger"/> で持つ。
    ''' </summary>
    Public NotInheritable Class Totals

        Private Sub New()
        End Sub

        Private Shared ReadOnly Utf8 As New UTF8Encoding(False)

        Private Shared Function Sha256Bytes(b As Byte()) As Byte()
            Using h As System.Security.Cryptography.SHA256 = System.Security.Cryptography.SHA256.Create()
                Return h.ComputeHash(b)
            End Using
        End Function

        Private Shared Function S(n As Integer) As String
            Return n.ToString(CultureInfo.InvariantCulture)
        End Function

        Private Shared Function Hex(b As Byte(), count As Integer) As String
            Dim sb As New StringBuilder(count * 2)
            For i As Integer = 0 To count - 1
                sb.Append(b(i).ToString("x2", CultureInfo.InvariantCulture))
            Next
            Return sb.ToString()
        End Function

        Private Shared Sub Append([to] As List(Of Byte), b As Byte())
            [to].AddRange(b)
        End Sub

        ''' <summary>セルの符号化: UTF-8 のバイト数 ':' UTF-8 のバイト列</summary>
        Private Shared Function Enc(c As String) As Byte()
            Dim b As Byte() = Utf8.GetBytes(c)
            Dim len As Byte() = Encoding.ASCII.GetBytes(S(b.Length) & ":")
            Dim r As Byte() = New Byte(len.Length + b.Length - 1) {}
            Buffer.BlockCopy(len, 0, r, 0, len.Length)
            Buffer.BlockCopy(b, 0, r, len.Length, b.Length)
            Return r
        End Function

        ''' <summary>列のセル 1 つのダイジェスト（32 バイト）</summary>
        Private Shared Function CellDigest(c As String) As Byte()
            Dim e As Byte() = Enc(c)
            Dim r As Byte() = New Byte(e.Length) {}
            r(0) = CByte(AscW("C"c))
            Buffer.BlockCopy(e, 0, r, 1, e.Length)
            Return Sha256Bytes(r)
        End Function

        Private Shared Function RowDigest(cells As IList(Of String)) As Byte()
            Dim buf As New List(Of Byte)()
            buf.Add(CByte(AscW("R"c)))
            Append(buf, Encoding.ASCII.GetBytes(S(cells.Count) & ";"))
            For Each c As String In cells
                Append(buf, Enc(c))
            Next
            Return Sha256Bytes(buf.ToArray())
        End Function

        ''' <summary>
        ''' 順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする
        ''' </summary>
        Private Shared Function SetHash(digests As IEnumerable(Of Byte())) As String
            Dim hi As ULong = 0UL
            Dim lo As ULong = 0UL
            For Each d As Byte() In digests
                Dim h As ULong = 0UL
                Dim l As ULong = 0UL
                For i As Integer = 0 To 7
                    h = (h << 8) Or CULng(d(i))
                Next
                For i As Integer = 8 To 15
                    l = (l << 8) Or CULng(d(i))
                Next
                Dim nl As ULong = lo + l
                Dim carry As ULong = If(nl < lo, 1UL, 0UL)
                lo = nl
                hi = hi + h + carry
            Next
            Return hi.ToString("x16", CultureInfo.InvariantCulture) & lo.ToString("x16", CultureInfo.InvariantCulture)
        End Function

        ''' <summary>順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする</summary>
        Private Shared Function OrderedHash(digests As IList(Of Byte())) As String
            Using h As System.Security.Cryptography.SHA256 = System.Security.Cryptography.SHA256.Create()
                For Each d As Byte() In digests
                    h.TransformBlock(d, 0, d.Length, Nothing, 0)
                Next
                h.TransformFinalBlock(New Byte(-1) {}, 0, 0)
                Return Hex(h.Hash, 16)
            End Using
        End Function

        Private Shared Function NormCell(c As String, trim As Boolean, num As Boolean) As String
            If trim Then c = MigrateCore.Strip(c)
            If num Then
                If MigrateCore.Strip(c).Length = 0 Then Return ""
                Dim d As DecNum = MigrateCore.ReadNumber(c, 2)
                Return MigrateCore.FmtDec(d.V, d.S)
            End If
            Return c
        End Function

        Private Shared Function ColNorm(rows As List(Of NumberedRow), col As Integer, trim As Boolean, num As Boolean) As List(Of String)
            Dim output As New List(Of String)()
            For Each r As NumberedRow In rows
                Try
                    output.Add(NormCell(MigrateCore.Cell(r.Row, col), trim, num))
                Catch e As Exception When MigrateCore.IsCaught(e)
                    Throw MigrateCore.At(e, S(r.Index))
                End Try
            Next
            Return output
        End Function

        Private Shared Sub ColOpts(options As String, ByRef header As Boolean, ByRef trim As Boolean, ByRef num As Boolean)
            Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "trim", "num"})
            header = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
            trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
            num = MigrateCore.OptInt(o, "num", 0, 1, 0) <> 0
        End Sub

        Private NotInheritable Class RowOpts
            Public Header As Boolean
            Public Trim As Boolean
            Public Num As List(Of Integer)
            Public Cols As List(Of Integer)
        End Class

        Private Shared Function ReadRowOpts(options As String, allowed As String()) As RowOpts
            Dim o As Spec = MigrateCore.ParseOpts(options, allowed)
            Dim r As New RowOpts()
            r.Header = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
            r.Trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
            r.Num = If(MigrateCore.OptCols(o, "num", MigrateCore.MaxCols), New List(Of Integer)())
            r.Cols = MigrateCore.OptCols(o, "cols", MigrateCore.MaxCols)
            Return r
        End Function

        Private Shared ReadOnly RowAllowed As String() = New String() {"header", "trim", "num", "cols"}

        ''' <summary>選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か</summary>
        Private Shared Function RowCells(row As String(), cols As List(Of Integer), ncolsAll As Integer, trim As Boolean, num As List(Of Integer), ri As Integer) As List(Of String)
            Dim cs As List(Of Integer) = cols
            If cs Is Nothing Then
                cs = New List(Of Integer)()
                For c As Integer = 1 To ncolsAll
                    cs.Add(c)
                Next
            End If
            Dim output As New List(Of String)()
            For p As Integer = 1 To cs.Count
                Dim c As Integer = cs(p - 1)
                Try
                    output.Add(NormCell(MigrateCore.Cell(row, c), trim, num.Contains(p)))
                Catch e As Exception When MigrateCore.IsCaught(e)
                    Throw MigrateCore.At(e, S(ri) & ":" & S(c))
                End Try
            Next
            Return output
        End Function

        Private Shared Function Digests(table As IList(Of String()), h As Boolean, t As Boolean, num As List(Of Integer), cols As List(Of Integer)) As List(Of Byte())
            Dim rows As List(Of NumberedRow) = MigrateCore.DataRows(table, h)
            Dim w As Integer = MigrateCore.Width(table)
            Dim output As New List(Of Byte())()
            For Each r As NumberedRow In rows
                output.Add(RowDigest(RowCells(r.Row, cols, w, t, num, r.Index)))
            Next
            Return output
        End Function

        Private Shared Function ReadColNums(rows As List(Of NumberedRow), col As Integer, blankMode As Integer) As List(Of DecNum)
            Dim vals As New List(Of DecNum)()
            For Each r As NumberedRow In rows
                Dim c As String = MigrateCore.Cell(r.Row, col)
                If MigrateCore.Strip(c).Length = 0 Then
                    If blankMode = 1 Then Throw Fail.Invalid(S(r.Index), "不正な値です", ReconcileTotalsErrorCodes.BlankNumber)
                    Continue For
                End If
                Try
                    vals.Add(MigrateCore.ReadNumber(c, 0))
                Catch e As Exception When MigrateCore.IsCaught(e)
                    Throw MigrateCore.At(e, S(r.Index))
                End Try
            Next
            Return vals
        End Function

        Private Shared ReadOnly CtKinds As String() = New String() {"sum", "hash", "ordhash", "nonblank", "blank", "distinct"}

        Private NotInheritable Class CtItem
            Public Col As Integer
            Public Kind As String
        End Class

        Private Shared Function ParseCtSpec(spec As String, ByRef tk As String) As List(Of CtItem)
            Dim o As Spec = MigrateCore.ParseOpts(spec, New String() {"cols", "table"})
            Dim items As New List(Of CtItem)()
            If o.Has("cols") Then
                Dim parts As String() = o.Get("cols").Split(","c)
                If parts.Length > MigrateCore.MaxCols Then Throw Fail.Invalid("cols", "cols", ReconcileTotalsErrorCodes.BadControlSpec)
                For Each p As String In parts
                    Dim colon As Integer = p.IndexOf(":"c)
                    Dim c As String = If(colon >= 0, p.Substring(0, colon), p)
                    Dim k As String = If(colon >= 0, p.Substring(colon + 1), "")
                    If Not MigrateCore.IsDig(c) OrElse c.Length > 4 OrElse c(0) = "0"c OrElse Integer.Parse(c, CultureInfo.InvariantCulture) > MigrateCore.MaxCols _
                        OrElse Array.IndexOf(CtKinds, k) < 0 Then
                        Throw Fail.Invalid("cols", "cols", ReconcileTotalsErrorCodes.BadControlSpec)
                    End If
                    Dim item As New CtItem()
                    item.Col = Integer.Parse(c, CultureInfo.InvariantCulture)
                    item.Kind = k
                    items.Add(item)
                Next
            End If
            tk = o.Get("table")
            If tk IsNot Nothing AndAlso tk <> "hash" AndAlso tk <> "ordhash" Then Throw Fail.Invalid("table", "table", ReconcileTotalsErrorCodes.BadControlSpec)
            Return items
        End Function

        Private NotInheritable Class TotKey
            Public Col As BigInteger
            Public Kind As String
            Public Id As String
        End Class

        Private Shared Function MakeKey(r As String()) As TotKey
            Dim col As BigInteger = BigInteger.Parse(r(0), CultureInfo.InvariantCulture)   ' 呼ぶ前に r(0) が数字だけと確かめてある
            Dim cs As String = col.ToString(CultureInfo.InvariantCulture)
            Dim k As New TotKey()
            k.Col = col
            k.Kind = r(1)
            k.Id = cs & "|" & r(1)
            Return k
        End Function

        Private Shared Function CompareTotKeys(a As TotKey, b As TotKey) As Integer
            Dim c As Integer = a.Col.CompareTo(b.Col)
            Return If(c <> 0, c, MigrateCore.CompareCp(a.Kind, b.Kind))
        End Function

        ''' <summary>SHA-256 を 16 進で出す（UTF-8）</summary>
        Public Shared Function Sha256Hex(t As String) As String
            MigrateCore.SurrogateFree(t)
            Return Hex(Sha256Bytes(Utf8.GetBytes(t)), 32)
        End Function

        ''' <summary>列のハッシュ（行の順によらない）</summary>
        Public Shared Function ColumnHash(table As IList(Of String()), col As Integer, options As String) As String
            Try
                MigrateCore.NeedCol(col)
                Dim h, t, n As Boolean
                ColOpts(options, h, t, n)
                Dim vals As List(Of String) = ColNorm(MigrateCore.DataRows(table, h), col, t, n)
                Dim ds As New List(Of Byte())()
                For Each v As String In vals
                    ds.Add(CellDigest(v))
                Next
                Return SetHash(ds)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalColumnHash, New Object() {table, col, options})
                Throw
            End Try
        End Function

        ''' <summary>列のハッシュ（行の順を含む）</summary>
        Public Shared Function ColumnHashOrdered(table As IList(Of String()), col As Integer, options As String) As String
            Try
                MigrateCore.NeedCol(col)
                Dim h, t, n As Boolean
                ColOpts(options, h, t, n)
                Dim vals As List(Of String) = ColNorm(MigrateCore.DataRows(table, h), col, t, n)
                Dim ds As New List(Of Byte())()
                For Each v As String In vals
                    ds.Add(CellDigest(v))
                Next
                Return OrderedHash(ds)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalColumnHashOrdered, New Object() {table, col, options})
                Throw
            End Try
        End Function

        ''' <summary>1 行のハッシュ</summary>
        Public Shared Function RowHash(cells As IList(Of String), options As String) As String
            Try
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"trim", "num"})
                Dim t As Boolean = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
                Dim num As List(Of Integer) = If(MigrateCore.OptCols(o, "num", MigrateCore.MaxCols), New List(Of Integer)())
                If cells.Count > MigrateCore.MaxCols Then Throw Fail.Range("範囲の外です", ReconcileTotalsErrorCodes.RowTooWide)
                Dim row As String() = New String(cells.Count - 1) {}
                cells.CopyTo(row, 0)
                Return Hex(RowDigest(RowCells(row, Nothing, row.Length, t, num, 1)), 16)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalRowHash, New Object() {cells, options})
                Throw
            End Try
        End Function

        ''' <summary>表のハッシュ（行の順によらない）</summary>
        Public Shared Function TableHash(table As IList(Of String()), options As String) As String
            Try
                Dim o As RowOpts = ReadRowOpts(options, RowAllowed)
                Return SetHash(Digests(table, o.Header, o.Trim, o.Num, o.Cols))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalTableHash, New Object() {table, options})
                Throw
            End Try
        End Function

        ''' <summary>表のハッシュ（行の順を含む）</summary>
        Public Shared Function TableHashOrdered(table As IList(Of String()), options As String) As String
            Try
                Dim o As RowOpts = ReadRowOpts(options, RowAllowed)
                Return OrderedHash(Digests(table, o.Header, o.Trim, o.Num, o.Cols))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalTableHashOrdered, New Object() {table, options})
                Throw
            End Try
        End Function

        ''' <summary>列の合計（小数も正確に）</summary>
        Public Shared Function ColumnSum(table As IList(Of String()), col As Integer, options As String) As String
            Try
                MigrateCore.NeedCol(col)
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "blank"})
                Dim h As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim b As Integer = CInt(MigrateCore.OptInt(o, "blank", 0, 1, 0))
                Dim t As DecNum = MigrateCore.SumScaled(ReadColNums(MigrateCore.DataRows(table, h), col, b))
                Return MigrateCore.FmtDec(t.V, t.S)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalColumnSum, New Object() {table, col, options})
                Throw
            End Try
        End Function

        Private NotInheritable Class TotGroup
            Public Count As Integer
            Public Vals As New List(Of DecNum)()
        End Class

        ''' <summary>キーごとの件数と合計（キー|件数|合計。キーの順）</summary>
        Public Shared Function GroupTotals(table As IList(Of String()), kcol As Integer, vcol As Integer, options As String) As List(Of String())
            Try
                MigrateCore.NeedCol(kcol)
                MigrateCore.NeedCol(vcol)
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "trim"})
                Dim h As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim tr As Boolean = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
                Dim rows As List(Of NumberedRow) = MigrateCore.DataRows(table, h)
                Dim groups As New Dictionary(Of String, TotGroup)(StringComparer.Ordinal)
                Dim sc As Integer = 0
                For Each r As NumberedRow In rows
                    Dim k As String = MigrateCore.Cell(r.Row, kcol)
                    If tr Then k = MigrateCore.Strip(k)
                    Dim g As TotGroup = Nothing
                    If Not groups.TryGetValue(k, g) Then
                        g = New TotGroup()
                        groups(k) = g
                    End If
                    g.Count += 1
                    Dim c As String = MigrateCore.Cell(r.Row, vcol)
                    If MigrateCore.Strip(c).Length <> 0 Then
                        Dim v As DecNum
                        Try
                            v = MigrateCore.ReadNumber(c, 0)
                        Catch e As Exception When MigrateCore.IsCaught(e)
                            Throw MigrateCore.At(e, S(r.Index))
                        End Try
                        g.Vals.Add(v)
                        If v.S > sc Then sc = v.S
                    End If
                Next
                If sc > MigrateCore.MaxScaleSum Then Throw Fail.Range("範囲の外です", MigrateErrorCodes.ScaleTooLarge)
                Dim output As New List(Of String())()
                For Each k As String In MigrateCore.SortedCp(groups.Keys)
                    Dim g As TotGroup = groups(k)
                    Dim vs As New List(Of DecNum)(g.Vals)
                    vs.Add(New DecNum(BigInteger.Zero, sc))
                    Dim tot As DecNum = MigrateCore.SumScaled(vs)
                    output.Add(New String() {k, S(g.Count), MigrateCore.FmtDec(tot.V, sc)})
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalGroupTotals, New Object() {table, kcol, vcol, options})
                Throw
            End Try
        End Function

        ''' <summary>コントロールトータル（件数・合計・ハッシュ）を出す。列|種類|値</summary>
        Public Shared Function ControlTotals(table As IList(Of String()), spec As String, options As String) As List(Of String())
            Try
                Dim tk As String = Nothing
                Dim items As List(Of CtItem) = ParseCtSpec(spec, tk)
                Dim ro As RowOpts = ReadRowOpts(options, New String() {"header", "trim", "num"})
                Dim rows As List(Of NumberedRow) = MigrateCore.DataRows(table, ro.Header)
                Dim output As New List(Of String())()
                output.Add(New String() {"0", "rows", S(rows.Count)})
                For Each it As CtItem In items
                    Dim col As Integer = it.Col
                    Dim k As String = it.Kind
                    If k = "sum" Then
                        Dim ts As DecNum = MigrateCore.SumScaled(ReadColNums(rows, col, 0))
                        output.Add(New String() {S(col), k, MigrateCore.FmtDec(ts.V, ts.S)})
                        Continue For
                    End If
                    Dim vals As List(Of String) = ColNorm(rows, col, ro.Trim, ro.Num.Contains(col))
                    If k = "hash" OrElse k = "ordhash" Then
                        Dim ds As New List(Of Byte())()
                        For Each v As String In vals
                            ds.Add(CellDigest(v))
                        Next
                        output.Add(New String() {S(col), k, If(k = "hash", SetHash(ds), OrderedHash(ds))})
                    ElseIf k = "nonblank" OrElse k = "blank" Then
                        Dim n As Integer = 0
                        For Each v As String In vals
                            If (MigrateCore.Strip(v).Length <> 0) = (k = "nonblank") Then n += 1
                        Next
                        output.Add(New String() {S(col), k, S(n)})
                    Else
                        Dim seen As New HashSet(Of String)(StringComparer.Ordinal)
                        For Each v As String In vals
                            If MigrateCore.Strip(v).Length <> 0 Then seen.Add(v)
                        Next
                        output.Add(New String() {S(col), k, S(seen.Count)})
                    End If
                Next
                If tk IsNot Nothing Then
                    Dim ds As List(Of Byte()) = Digests(table, ro.Header, ro.Trim, ro.Num, Nothing)
                    output.Add(New String() {"0", "table" & tk, If(tk = "hash", SetHash(ds), OrderedHash(ds))})
                End If
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalControlTotals, New Object() {table, spec, options})
                Throw
            End Try
        End Function

        ''' <summary>移行の前後のコントロールトータルを突き合わせる（列|種類|前|後|判定）。表は 列|種類|値 の 3 列</summary>
        Public Shared Function CompareTotals(a As IList(Of String()), b As IList(Of String())) As List(Of String())
            Try
                Dim all As New List(Of String())(a)
                all.AddRange(b)
                For Each r As String() In all
                    If r.Length <> 3 Then Throw Fail.Shape()
                Next
                For Each r As String() In all
                    If Not MigrateCore.IsDig(r(0)) Then Throw Fail.Invalid(Nothing, "不正な値です", ReconcileTotalsErrorCodes.BadTotalColumn)
                Next
                Dim da As New Dictionary(Of String, String)(StringComparer.Ordinal)
                Dim db As New Dictionary(Of String, String)(StringComparer.Ordinal)
                Dim keys As New Dictionary(Of String, TotKey)(StringComparer.Ordinal)
                For Each r As String() In a
                    Dim k As TotKey = MakeKey(r)
                    da(k.Id) = r(2)
                    keys(k.Id) = k
                Next
                For Each r As String() In b
                    Dim k As TotKey = MakeKey(r)
                    db(k.Id) = r(2)
                    keys(k.Id) = k
                Next
                Dim sorted As New List(Of TotKey)(keys.Values)
                sorted.Sort(AddressOf CompareTotKeys)
                Dim output As New List(Of String())()
                For Each k As TotKey In sorted
                    Dim x As String = Nothing
                    Dim y As String = Nothing
                    Dim ina As Boolean = da.TryGetValue(k.Id, x)
                    Dim inb As Boolean = db.TryGetValue(k.Id, y)
                    Dim cs As String = k.Col.ToString(CultureInfo.InvariantCulture)
                    If ina AndAlso inb Then
                        y = db(k.Id)
                        Dim same As Boolean = x = y
                        If Not same AndAlso k.Kind = "sum" Then
                            Try
                                same = MigrateCore.DecCmp(MigrateCore.ReadNumber(x), MigrateCore.ReadNumber(y)) = 0
                            Catch e As Exception When MigrateCore.IsCaught(e)
                                same = False
                            End Try
                        End If
                        output.Add(New String() {cs, k.Kind, x, y, If(same, "OK", "NG")})
                    ElseIf ina Then
                        output.Add(New String() {cs, k.Kind, x, "", "前のみ"})
                    Else
                        output.Add(New String() {cs, k.Kind, "", db(k.Id), "後のみ"})
                    End If
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalCompareTotals, New Object() {a, b})
                Throw
            End Try
        End Function

        Private NotInheritable Class HashRow
            Public I As Integer
            Public Hex As String
        End Class

        Private Shared Function RowHashes(table As IList(Of String()), header As Boolean, cols As List(Of Integer), trim As Boolean, num As List(Of Integer)) As List(Of HashRow)
            Dim w As Integer = MigrateCore.Width(table)
            Dim output As New List(Of HashRow)()
            For Each r As NumberedRow In MigrateCore.DataRows(table, header)
                Dim hr As New HashRow()
                hr.I = r.Index
                hr.Hex = Totals.Hex(RowDigest(RowCells(r.Row, cols, w, trim, num, r.Index)), 16)
                output.Add(hr)
            Next
            Return output
        End Function

        ''' <summary>移行の前後で、相手のない行を特定する（前後|行|ハッシュ）</summary>
        Public Shared Function UnmatchedRows(before As IList(Of String()), after As IList(Of String()), options As String) As List(Of String())
            Try
                Dim o As Spec = MigrateCore.ParseOpts(options, New String() {"header", "trim", "num", "cols", "cols_b"})
                Dim h As Boolean = MigrateCore.OptInt(o, "header", 0, 1, 0) <> 0
                Dim t As Boolean = MigrateCore.OptInt(o, "trim", 0, 1, 0) <> 0
                Dim num As List(Of Integer) = If(MigrateCore.OptCols(o, "num", MigrateCore.MaxCols), New List(Of Integer)())
                Dim ca As List(Of Integer) = MigrateCore.OptCols(o, "cols", MigrateCore.MaxCols)
                Dim cb As List(Of Integer) = If(MigrateCore.OptCols(o, "cols_b", MigrateCore.MaxCols), ca)
                Dim da As List(Of HashRow) = RowHashes(before, h, ca, t, num)
                Dim db As List(Of HashRow) = RowHashes(after, h, cb, t, num)
                Dim cmp As Comparison(Of HashRow) =
                    Function(p As HashRow, q As HashRow) As Integer
                        Dim c As Integer = String.CompareOrdinal(p.Hex, q.Hex)
                        Return If(c <> 0, c, p.I.CompareTo(q.I))
                    End Function
                da.Sort(cmp)
                db.Sort(cmp)
                Dim i As Integer = 0
                Dim j As Integer = 0
                Dim ua As New List(Of HashRow)()
                Dim ub As New List(Of HashRow)()
                While i < da.Count AndAlso j < db.Count
                    Dim c As Integer = String.CompareOrdinal(da(i).Hex, db(j).Hex)
                    If c = 0 Then
                        i += 1
                        j += 1
                    ElseIf c < 0 Then
                        ua.Add(da(i))
                        i += 1
                    Else
                        ub.Add(db(j))
                        j += 1
                    End If
                End While
                While i < da.Count
                    ua.Add(da(i))
                    i += 1
                End While
                While j < db.Count
                    ub.Add(db(j))
                    j += 1
                End While
                ua.Sort(Function(p As HashRow, q As HashRow) p.I.CompareTo(q.I))
                ub.Sort(Function(p As HashRow, q As HashRow) p.I.CompareTo(q.I))
                Dim output As New List(Of String())()
                For Each r As HashRow In ua
                    output.Add(New String() {"前", S(r.I), r.Hex})
                Next
                For Each r As HashRow In ub
                    output.Add(New String() {"後", S(r.I), r.Hex})
                Next
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalUnmatchedRows, New Object() {before, after, options})
                Throw
            End Try
        End Function

        ''' <summary>行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）。先頭の行|最後の行|ハッシュ</summary>
        Public Shared Function BlockHashes(table As IList(Of String()), size As Integer, options As String) As List(Of String())
            Try
                If size < 1 Then Throw Fail.Invalid(Nothing, "不正な値です", ReconcileTotalsErrorCodes.BadBlockSize)
                If size > MigrateCore.MaxLen * 10 Then Throw Fail.Range("範囲の外です", ReconcileTotalsErrorCodes.BlockSizeTooLarge)
                Dim o As RowOpts = ReadRowOpts(options, RowAllowed)
                Dim rows As List(Of NumberedRow) = MigrateCore.DataRows(table, o.Header)
                Dim w As Integer = MigrateCore.Width(table)
                Dim output As New List(Of String())()
                Dim st As Integer = 0
                While st < rows.Count
                    Dim [end] As Integer = CInt(Math.Min(CLng(st) + size, CLng(rows.Count)))
                    Dim ds As New List(Of Byte())()
                    For x As Integer = st To [end] - 1
                        ds.Add(RowDigest(RowCells(rows(x).Row, o.Cols, w, o.Trim, o.Num, rows(x).Index)))
                    Next
                    output.Add(New String() {S(rows(st).Index), S(rows([end] - 1).Index), OrderedHash(ds)})
                    st += size
                End While
                Return output
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalBlockHashes, New Object() {table, size, options})
                Throw
            End Try
        End Function
    End Class

End Namespace
