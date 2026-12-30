Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Text

Namespace MileageTechno.HikariKit.Tsugo

    ''' <summary>2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない。</summary>
    Public NotInheritable Class Match

        Private Sub New()
        End Sub

        Private Shared ReadOnly Statuses As String() = {"MATCH", "DIFF", "LEFT", "RIGHT", "BAD"}

        Private Enum CmpKind
            Text
            Amount
            [Date]
            Number
        End Enum

        Private NotInheritable Class Cmp
            Public LeftCol As Integer
            Public RightCol As Integer
            Public Kind As CmpKind
            Public Tol As Long
        End Class

        Private NotInheritable Class Spec
            Public ReadOnly Keys As New List(Of Integer())()
            Public ReadOnly Cmps As New List(Of Cmp)()
            Public Norm As Integer
            Public Best As Boolean
        End Class

        Private Shared Function Bad(msg As String, Optional errorCode As String = Nothing) As HikariKitTsugoException
            Return New HikariKitTsugoException(msg, errorCode)
        End Function

        ''' <summary>数字だけ（ASCII）で、先頭に 0 を付けない（allowZero なら「0」だけは可）。maxDigits 桁まで。</summary>
        Private Shared Function ReadNumber(v As String, maxDigits As Integer, allowZero As Boolean, ByRef value As Long) As Boolean
            value = 0
            If v.Length = 0 Then Return False
            If v(0) = "0"c Then
                Return allowZero AndAlso v.Length = 1
            End If
            If v.Length > maxDigits Then Return False
            For Each c As Char In v
                If c < "0"c OrElse c > "9"c Then Return False
                value = value * 10L + (AscW(c) - AscW("0"c))
            Next
            Return True
        End Function

        Private Shared Function ReadCols(s As String, ByRef leftCol As Integer, ByRef rightCol As Integer) As Boolean
            leftCol = 0
            rightCol = 0
            Dim i As Integer = s.IndexOf(":"c)
            If i < 0 Then Return False
            Dim a, b As Long
            If Not ReadNumber(s.Substring(0, i), 9, False, a) OrElse Not ReadNumber(s.Substring(i + 1), 9, False, b) Then Return False
            leftCol = CInt(a)
            rightCol = CInt(b)
            Return True
        End Function

        Private Shared Function ParseSpec(spec As String) As Spec
            Dim seen As New Dictionary(Of String, String)()
            For Each part As String In spec.Split(";"c)
                Dim i As Integer = part.IndexOf("="c)
                If i < 0 Then Throw Bad("spec は 名前=値 を ; でつなぐ", TsugoErrorCodes.SpecSyntax)
                Dim name As String = part.Substring(0, i)
                If Not (name = "key" OrElse name = "cmp" OrElse name = "norm" OrElse name = "match") OrElse seen.ContainsKey(name) Then
                    Throw Bad("spec の名前が不正です: " & name, TsugoErrorCodes.BadSpecName)
                End If
                seen(name) = part.Substring(i + 1)
            Next
            If Not seen.ContainsKey("key") Then Throw Bad("spec に key がありません", TsugoErrorCodes.MissingKey)
            Dim s As New Spec()
            For Each x As String In seen("key").Split(","c)
                Dim l, r As Integer
                If Not ReadCols(x, l, r) Then Throw Bad("key の列の組が不正です", TsugoErrorCodes.BadKey)
                s.Keys.Add(New Integer() {l, r})
            Next
            If seen.ContainsKey("cmp") Then
                For Each x As String In seen("cmp").Split(","c)
                    Dim f As String() = x.Split(":"c)
                    Dim tol As Long
                    If f.Length <> 4 OrElse Not ReadNumber(f(3), 18, True, tol) Then Throw Bad("cmp の項目が不正です", TsugoErrorCodes.BadCmp)
                    Dim kind As CmpKind
                    Select Case f(2)
                        Case "text" : kind = CmpKind.Text
                        Case "amount" : kind = CmpKind.Amount
                        Case "date" : kind = CmpKind.Date
                        Case "number" : kind = CmpKind.Number
                        Case Else : Throw Bad("cmp の種類が不正です", TsugoErrorCodes.BadCmp)
                    End Select
                    Dim l, r As Integer
                    If Not ReadCols(f(0) & ":" & f(1), l, r) Then Throw Bad("cmp の列の組が不正です", TsugoErrorCodes.BadCmp)
                    If (kind = CmpKind.Text OrElse kind = CmpKind.Number) AndAlso tol <> 0 Then Throw Bad("text・number の許容は 0", TsugoErrorCodes.BadCmp)
                    Dim c As New Cmp()
                    c.LeftCol = l
                    c.RightCol = r
                    c.Kind = kind
                    c.Tol = tol
                    s.Cmps.Add(c)
                Next
            End If
            If seen.ContainsKey("norm") Then
                Dim nv As Long
                If Not ReadNumber(seen("norm"), 3, True, nv) OrElse nv > 255 Then Throw Bad("norm は 0〜255", TsugoErrorCodes.BadNorm)
                s.Norm = CInt(nv)
            End If
            Dim match As String = If(seen.ContainsKey("match"), seen("match"), "order")
            If match <> "order" AndAlso match <> "best" Then Throw Bad("match は order か best", TsugoErrorCodes.BadMatchMode)
            s.Best = (match = "best")
            Return s
        End Function

        ''' <summary>整数（-?ASCII の数字 1〜18 桁）に読めれば True</summary>
        Private Shared Function ReadInt(s As String, ByRef value As Long) As Boolean
            value = 0
            Dim i As Integer = 0
            Dim neg As Boolean = False
            If s.Length > 0 AndAlso s(0) = "-"c Then
                neg = True
                i = 1
            End If
            Dim digits As Integer = s.Length - i
            If digits < 1 OrElse digits > 18 Then Return False
            While i < s.Length
                Dim c As Char = s(i)
                If c < "0"c OrElse c > "9"c Then Return False
                value = value * 10L + (AscW(c) - AscW("0"c))
                i += 1
            End While
            If neg Then value = -value
            Return True
        End Function

        ''' <summary>暦の日付 → 通し日数（整数だけ。グレゴリオ暦）。</summary>
        Private Shared Function DaysFromCivil(year As Long, m As Integer, d As Integer) As Long
            Dim y As Long = year
            If m <= 2 Then y -= 1
            Dim era As Long = y \ 400L
            Dim yoe As Long = y - era * 400L
            Dim doy As Long = (153L * CLng(If(m > 2, m - 3, m + 9)) + 2L) \ 5L + d - 1L
            Dim doe As Long = yoe * 365L + yoe \ 4L - yoe \ 100L + doy
            Return era * 146097L + doe - 719468L
        End Function

        Private Shared Function Dig(s As String, i As Integer) As Integer
            Return AscW(s(i)) - AscW("0"c)
        End Function

        ''' <summary>YYYY-MM-DD（ASCII の数字。暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ False。</summary>
        Private Shared Function ReadDate(s As String, ByRef days As Long) As Boolean
            days = 0
            If s.Length <> 10 OrElse s(4) <> "-"c OrElse s(7) <> "-"c Then Return False
            For i As Integer = 0 To 9
                If i = 4 OrElse i = 7 Then Continue For
                If s(i) < "0"c OrElse s(i) > "9"c Then Return False
            Next
            Dim y As Integer = Dig(s, 0) * 1000 + Dig(s, 1) * 100 + Dig(s, 2) * 10 + Dig(s, 3)
            Dim mo As Integer = Dig(s, 5) * 10 + Dig(s, 6)
            Dim d As Integer = Dig(s, 8) * 10 + Dig(s, 9)
            If y < 1 OrElse mo < 1 OrElse mo > 12 Then Return False
            Dim leap As Boolean = (y Mod 4 = 0 AndAlso y Mod 100 <> 0) OrElse y Mod 400 = 0
            Dim dm As Integer() = {31, If(leap, 29, 28), 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
            If d < 1 OrElse d > dm(mo - 1) Then Return False
            days = DaysFromCivil(y, mo, d)
            Return True
        End Function

        Private Shared Function CellOf(row As IReadOnlyList(Of String), c As Integer) As String
            If c <= row.Count Then Return If(row(c - 1), "")
            Return ""
        End Function

        Private Shared Function Nz(s As String, norm As Integer) As String
            If norm <> 0 Then Return MileageTechno.HikariKit.Nayose.Nayose.NormalizeText(s, norm)
            Return s
        End Function

        ''' <summary>キー（列ごとに「長さ:文字列」をつなげたもの）。キーの列のどれかが空なら Nothing。</summary>
        Private Shared Function KeyOf(row As IReadOnlyList(Of String), sp As Spec, side As Integer) As String
            Dim sb As New StringBuilder()
            For Each k As Integer() In sp.Keys
                Dim c As String = Nz(CellOf(row, k(side)), sp.Norm)
                If c.Length = 0 Then Return Nothing
                sb.Append(c.Length).Append(":"c).Append(c)
            Next
            Return sb.ToString()
        End Function

        ''' <summary>組 1 つの評価結果。</summary>
        Private NotInheritable Class Eval
            Public Status As String
            Public Cols As List(Of Integer)
            Public Cost As Integer
            Public LeftNo As Integer
            Public RightNo As Integer
        End Class

        Private Shared Function MakeEval(status As String, cols As List(Of Integer), cost As Integer, li As Integer, ri As Integer) As Eval
            Dim e As New Eval()
            e.Status = status
            e.Cols = cols
            e.Cost = cost
            e.LeftNo = li
            e.RightNo = ri
            Return e
        End Function

        Private Shared Function Evaluate(lrow As IReadOnlyList(Of String), rrow As IReadOnlyList(Of String), sp As Spec, li As Integer, ri As Integer) As Eval
            Dim badCols As New List(Of Integer)()
            Dim diffCols As New List(Of Integer)()
            Dim n As Integer = 0
            For Each c As Cmp In sp.Cmps
                n += 1
                Dim a As String = CellOf(lrow, c.LeftCol)
                Dim b As String = CellOf(rrow, c.RightCol)
                If c.Kind = CmpKind.Text Then
                    If Nz(a, sp.Norm) <> Nz(b, sp.Norm) Then diffCols.Add(n)
                    Continue For
                End If
                Dim x As Long = 0
                Dim y As Long = 0
                Dim ok As Boolean
                If c.Kind = CmpKind.Date Then
                    ok = ReadDate(a, x) AndAlso ReadDate(b, y)
                Else
                    ok = ReadInt(a, x) AndAlso ReadInt(b, y)
                End If
                If Not ok Then
                    badCols.Add(n)
                ElseIf Math.Abs(x - y) > c.Tol Then
                    diffCols.Add(n)
                End If
            Next
            If badCols.Count > 0 Then Return MakeEval("BAD", badCols, badCols.Count + diffCols.Count, li, ri)
            If diffCols.Count > 0 Then Return MakeEval("DIFF", diffCols, diffCols.Count, li, ri)
            Return MakeEval("MATCH", New List(Of Integer)(), 0, li, ri)
        End Function

        Private Shared Function Join(cols As List(Of Integer)) As String
            Dim sb As New StringBuilder()
            For i As Integer = 0 To cols.Count - 1
                If i > 0 Then sb.Append(","c)
                sb.Append(cols(i))
            Next
            Return sb.ToString()
        End Function

        Private Shared Function CompareEval(a As Eval, b As Eval) As Integer
            If a.Cost <> b.Cost Then Return If(a.Cost < b.Cost, -1, 1)
            If a.LeftNo <> b.LeftNo Then Return If(a.LeftNo < b.LeftNo, -1, 1)
            Return If(a.RightNo < b.RightNo, -1, If(a.RightNo > b.RightNo, 1, 0))
        End Function

        Private Shared Sub Group(keys As IReadOnlyList(Of String), by As Dictionary(Of String, List(Of Integer)))
            For i As Integer = 0 To keys.Count - 1
                If keys(i) Is Nothing Then Continue For
                Dim list As List(Of Integer) = Nothing
                If Not by.TryGetValue(keys(i), list) Then
                    list = New List(Of Integer)()
                    by(keys(i)) = list
                End If
                list.Add(i + 1)
            Next
        End Sub

        ''' <summary>
        ''' left・right（文字列の表。1 件 ＝ 列の並び）を spec に従って突き合わせる。
        ''' 結果は、左の件番号順に 1 件ずつ、そのあとに右にだけあるもの（右の件番号順）。
        ''' </summary>
        ''' <exception cref="HikariKitTsugoException">spec が不正、列の番号が表の幅を超えるとき</exception>
        Public Shared Function Reconcile(left As IReadOnlyList(Of IReadOnlyList(Of String)), right As IReadOnlyList(Of IReadOnlyList(Of String)), spec As String) As IReadOnlyList(Of MatchRow)
            Try
                If left Is Nothing Then Throw New ArgumentNullException(NameOf(left))
                If right Is Nothing Then Throw New ArgumentNullException(NameOf(right))
                If spec Is Nothing Then Throw New ArgumentNullException(NameOf(spec))
                Dim sp As Spec = ParseSpec(spec)
                Dim tbls As IReadOnlyList(Of IReadOnlyList(Of String))() = {left, right}
                For side As Integer = 0 To 1
                    Dim tbl As IReadOnlyList(Of IReadOnlyList(Of String)) = tbls(side)
                    If tbl.Count = 0 Then Continue For
                    Dim width As Integer = 0
                    For Each rw As IReadOnlyList(Of String) In tbl
                        width = Math.Max(width, rw.Count)
                    Next
                    For Each k As Integer() In sp.Keys
                        If k(side) > width Then Throw Bad("列の番号が表の幅を超えています", TsugoErrorCodes.ColumnBeyondWidth)
                    Next
                    For Each c As Cmp In sp.Cmps
                        If (If(side = 0, c.LeftCol, c.RightCol)) > width Then Throw Bad("列の番号が表の幅を超えています", TsugoErrorCodes.ColumnBeyondWidth)
                    Next
                Next
                Dim lkeys As New List(Of String)()
                Dim rkeys As New List(Of String)()
                For Each row As IReadOnlyList(Of String) In left
                    lkeys.Add(KeyOf(row, sp, 0))
                Next
                For Each row As IReadOnlyList(Of String) In right
                    rkeys.Add(KeyOf(row, sp, 1))
                Next
                Dim lby As New Dictionary(Of String, List(Of Integer))()
                Dim rby As New Dictionary(Of String, List(Of Integer))()
                Group(lkeys, lby)
                Group(rkeys, rby)
                Dim pairs As New Dictionary(Of Integer, Eval)()
                Dim usedRight As New HashSet(Of Integer)()
                For Each e As KeyValuePair(Of String, List(Of Integer)) In lby
                    Dim ls As List(Of Integer) = e.Value
                    Dim rs As List(Of Integer) = Nothing
                    If Not rby.TryGetValue(e.Key, rs) Then Continue For
                    Dim chosen As New List(Of Eval)()
                    If Not sp.Best Then
                        For t As Integer = 0 To Math.Min(ls.Count, rs.Count) - 1
                            chosen.Add(Evaluate(left(ls(t) - 1), right(rs(t) - 1), sp, ls(t), rs(t)))
                        Next
                    Else
                        Dim all As New List(Of Eval)()
                        For Each l As Integer In ls
                            For Each r As Integer In rs
                                all.Add(Evaluate(left(l - 1), right(r - 1), sp, l, r))
                            Next
                        Next
                        all.Sort(AddressOf CompareEval)
                        Dim ul As New HashSet(Of Integer)()
                        Dim ur As New HashSet(Of Integer)()
                        For Each ev As Eval In all
                            If Not ul.Contains(ev.LeftNo) AndAlso Not ur.Contains(ev.RightNo) Then
                                ul.Add(ev.LeftNo)
                                ur.Add(ev.RightNo)
                                chosen.Add(ev)
                            End If
                        Next
                    End If
                    For Each ev As Eval In chosen
                        pairs(ev.LeftNo) = ev
                        usedRight.Add(ev.RightNo)
                    Next
                Next
                Dim result As New List(Of MatchRow)()
                For i As Integer = 1 To left.Count
                    Dim ev As Eval = Nothing
                    If lkeys(i - 1) Is Nothing Then
                        result.Add(New MatchRow("BAD", i, 0, ""))
                    ElseIf pairs.TryGetValue(i, ev) Then
                        result.Add(New MatchRow(ev.Status, i, ev.RightNo, Join(ev.Cols)))
                    Else
                        result.Add(New MatchRow("LEFT", i, 0, ""))
                    End If
                Next
                For j As Integer = 1 To right.Count
                    If rkeys(j - 1) Is Nothing Then
                        result.Add(New MatchRow("BAD", 0, j, ""))
                    ElseIf Not usedRight.Contains(j) Then
                        result.Add(New MatchRow("RIGHT", 0, j, ""))
                    End If
                Next
                Return result
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TsugoErrorCodes.LookMatchReconcile, New Object() {left, right, spec})
                Throw
            End Try
        End Function

        ''' <summary>結果を数えて <c>MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数</c> にする。</summary>
        ''' <exception cref="HikariKitTsugoException">知らない状態があるとき</exception>
        Public Shared Function Summary(result As IReadOnlyList(Of MatchRow)) As String
            Try
                If result Is Nothing Then Throw New ArgumentNullException(NameOf(result))
                Dim counts(Statuses.Length - 1) As Integer
                For Each r As MatchRow In result
                    Dim i As Integer = Array.IndexOf(Statuses, r.Status)
                    If i < 0 Then Throw Bad("状態が不正です: " & r.Status, TsugoErrorCodes.BadStatus)
                    counts(i) += 1
                Next
                Dim sb As New StringBuilder()
                For i As Integer = 0 To counts.Length - 1
                    If i > 0 Then sb.Append("|"c)
                    sb.Append(Statuses(i)).Append(" "c).Append(counts(i))
                Next
                Return sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TsugoErrorCodes.LookMatchSummary, New Object() {result})
                Throw
            End Try
        End Function

    End Class

End Namespace
