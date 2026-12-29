Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Numerics
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Tree

Namespace MileageTechno.HikariKit.Hiercode

    ''' <summary>階層コード（hiercode.code.*）。コードの定義は spec（widths・sep・pad・chars）</summary>
    Public NotInheritable Class HierCode

        Private Sub New()
        End Sub

        Private Shared ReadOnly Seps As String() = New String() {"", "-", ".", "/", "_", ":"}

        Private Shared ReadOnly HcKnown As String() = New String() {"widths", "sep", "pad", "chars"}

        Private Const LevelMax As Integer = 8

        Private Const WidthMax As Integer = 6

        Private Const TotalMax As Integer = 24

        Private Const Alnum As String = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"

        Private NotInheritable Class Cfg
            Public W As Integer()

            Public Sep As String

            Public Pad As Integer

            Public Alnum As Boolean

            Public K As Integer
        End Class

        Private Shared Function MakeCfg(spec As String) As HierCode.Cfg
            Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, HcKnown, New String() {"widths"})
            Dim c As HierCode.Cfg = New HierCode.Cfg()
            Dim ws As String() = sp.Str("widths").Split(","c)
            For Each w As String In ws
                If Not ((w.Length = 1) AndAlso (w(0) >= "0"c) AndAlso (w(0) <= "9"c)) Then
                    Throw Fail.Invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BadWidths)
                End If
            Next
            If ws.Length > LevelMax Then
                Throw Fail.Invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BadWidths)
            End If
            c.W = New Integer((ws.Length) - 1) {}
            Dim total As Integer = 0
            Dim mn As Integer = Integer.MaxValue
            Dim mx As Integer = Integer.MinValue
            For i As Integer = 0 To (ws.Length) - 1
                c.W(i) = AscW(ws(i)(0)) - AscW("0"c)
                total += c.W(i)
                mn = Math.Min(mn, c.W(i))
                mx = Math.Max(mx, c.W(i))
            Next
            If (mn < 1) OrElse (mx > WidthMax) OrElse (total > TotalMax) Then
                Throw Fail.Invalid("widths", "widths の範囲が不正です", HiercodeErrorCodes.BadWidths)
            End If
            c.Sep = If(sp.Has("sep"), sp.[Get]("sep"), "")
            If Array.IndexOf(Seps, c.Sep) < 0 Then
                Throw Fail.Invalid("sep", "sep が不正です", HiercodeErrorCodes.BadSep)
            End If
            c.Pad = CInt(sp.IntOr("pad", 0, 0, 1))
            Dim ch As String = If(sp.Has("chars"), sp.[Get]("chars"), "digit")
            If (ch <> "digit") AndAlso (ch <> "alnum") Then
                Throw Fail.Invalid("chars", "chars は digit か alnum です", HiercodeErrorCodes.BadChars)
            End If
            c.Alnum = ch = "alnum"
            c.K = c.W.Length
            Return c
        End Function

        Private Shared Function OkSeg(s As String, w As Integer, c As HierCode.Cfg) As Boolean
            If CodePoints.Length(s) <> w Then
                Return False
            End If
            For Each ch As Char In s
                If c.Alnum Then
                    If Alnum.IndexOf(ch) < 0 Then
                        Return False
                    End If
                ElseIf Not ((ch >= "0"c) AndAlso (ch <= "9"c)) Then
                    Return False
                End If
            Next
            Return True
        End Function

        Private Shared Function Zeros(w As Integer) As String
            Return New String("0"c, w)
        End Function

        ''' <summary>コード → 段ごとの文字列のリスト。誤りは !INVALID</summary>
        Private Shared Function ParseCode(code As String, c As HierCode.Cfg) As List(Of String)
            If String.Equals(code, "") Then
                Throw Fail.Invalid(Nothing, "コードが空です", HiercodeErrorCodes.CodeEmpty)
            End If
            Dim parts As List(Of String) = New List(Of String)()
            If Not String.Equals(c.Sep, "") Then
                parts.AddRange(code.Split(New String() {c.Sep}, StringSplitOptions.None))
            Else
                Dim n As Integer = CodePoints.Length(code)
                Dim tot As Integer = 0
                Dim cuts As List(Of Integer) = New List(Of Integer)()
                For Each w As Integer In c.W
                    tot += w
                    cuts.Add(tot)
                Next
                Dim L As Integer
                If c.Pad = 1 Then
                    If n <> tot Then
                        Throw Fail.Invalid(Nothing, "コードの長さが不正です", HiercodeErrorCodes.BadCodeLength)
                    End If
                    L = c.K
                Else
                    If Not cuts.Contains(n) Then
                        Throw Fail.Invalid(Nothing, "コードの長さが不正です", HiercodeErrorCodes.BadCodeLength)
                    End If
                    L = cuts.IndexOf(n) + 1
                End If
                ' n がコードポイントの数と一致するとき、各段の文字は ASCII の英数字か、後の検査で !INVALID になる文字だけ
                Dim cps As Integer() = CodePoints.ToArray(code)
                Dim pos As Integer = 0
                For i As Integer = 0 To L - 1
                    parts.Add(CodePoints.FromArray(cps, pos, c.W(i)))
                    pos += c.W(i)
                Next
            End If
            If c.Pad = 1 Then
                If parts.Count <> c.K Then
                    Throw Fail.Invalid(Nothing, "段の数が不正です", HiercodeErrorCodes.BadLevelCount)
                End If
            ElseIf parts.Count > c.K Then
                Throw Fail.Invalid(Nothing, "段の数が不正です", HiercodeErrorCodes.BadLevelCount)
            End If
            For i As Integer = 0 To (parts.Count) - 1
                If Not OkSeg(parts(i), c.W(i), c) Then
                    Throw Fail.Invalid(Nothing, "段の書き方が不正です", HiercodeErrorCodes.BadSegment)
                End If
            Next
            Dim segs As List(Of String) = New List(Of String)(parts)
            If c.Pad = 1 Then
                While (segs.Count > 0) AndAlso (String.Equals(segs(segs.Count - 1), Zeros(c.W(segs.Count - 1))))
                    segs.RemoveAt(segs.Count - 1)
                End While
            End If
            If segs.Count = 0 Then
                Throw Fail.Invalid(Nothing, "コードが全部 0 です", HiercodeErrorCodes.ZeroSegment)
            End If
            For i As Integer = 0 To (segs.Count) - 1
                If String.Equals(segs(i), Zeros(c.W(i))) Then
                    Throw Fail.Invalid(Nothing, "段が 0 です", HiercodeErrorCodes.ZeroSegment)
                End If
            Next
            Return segs
        End Function

        Private Shared Function FmtCode(segs As IList(Of String), c As HierCode.Cfg) As String
            Dim parts As List(Of String) = New List(Of String)(segs)
            If c.Pad = 1 Then
                Dim i As Integer = parts.Count
                While i < c.K
                    parts.Add(Zeros(c.W(i)))
                    i += 1
                End While
            End If
            Return String.Join(c.Sep, parts)
        End Function

        Private Shared Function Take(segs As IList(Of String), n As Integer) As List(Of String)
            Dim r As List(Of String) = New List(Of String)()
            For i As Integer = 0 To n - 1
                r.Add(segs(i))
            Next
            Return r
        End Function

        Private Shared Function SegVal(s As String, c As HierCode.Cfg) As Long
            Dim v As Long = 0
            For Each ch As Char In s
                v = (v * (If(c.Alnum, 36, 10))) + (If(c.Alnum, Alnum.IndexOf(ch), AscW(ch) - AscW("0"c)))
            Next
            Return v
        End Function

        Private Shared Function SegStr(v As Long, w As Integer, c As HierCode.Cfg) As String
            Dim s As String = Nothing
            If c.Alnum Then
                Dim digs As StringBuilder = New StringBuilder()
                Dim x As Long = v
                While x <> 0
                    digs.Insert(0, Alnum(CInt((x Mod 36))))
                    x \= 36
                End While
                s = digs.ToString()
            Else
                s = v.ToString(System.Globalization.CultureInfo.InvariantCulture)
            End If
            If s.Length > w Then
                Throw Fail.Range("段の桁数に入りません", HiercodeErrorCodes.SegmentOverflow)
            End If
            Return s.PadLeft(w, "0"c)
        End Function

        ''' <summary>段のリストの比べ（Python のリストの比べ）</summary>
        Private Shared Function CompareSegs(a As List(Of String), b As List(Of String)) As Integer
            Dim n As Integer = Math.Min(a.Count, b.Count)
            For i As Integer = 0 To n - 1
                Dim c As Integer = CodePointOrder.Compare(a(i), b(i))
                If c <> 0 Then
                    Return c
                End If
            Next
            Return a.Count.CompareTo(b.Count)
        End Function

        ''' <summary>コードの書き方が合っているか（書き方の誤りは false。spec の誤りは例外）</summary>
        Public Shared Function Validate(code As String, spec As String) As Boolean
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Try
                    ParseCode(code, c)
                    Return True
                Catch generatedException As HikariKitException   ' ParseCode の誤りはすべて !INVALID（場所なし）
                    Return False
                End Try
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeValidate, New Object() {code, spec})
                Throw
            End Try
        End Function

        ''' <summary>段の数</summary>
        Public Shared Function Level(code As String, spec As String) As Integer
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Return ParseCode(code, c).Count
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeLevel, New Object() {code, spec})
                Throw
            End Try
        End Function

        ''' <summary>段ごとの文字列</summary>
        Public Shared Function Segments(code As String, spec As String) As IList(Of String)
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Return ParseCode(code, c)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeSegments, New Object() {code, spec})
                Throw
            End Try
        End Function

        ''' <summary>段からコードを組み立てる</summary>
        Public Shared Function Join(segments As IList(Of String), spec As String) As String
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Scaled.NeedList(segments.Count)
                If (segments.Count = 0) OrElse (segments.Count > c.K) Then
                    Throw Fail.Invalid(Nothing, "段の数が不正です", HiercodeErrorCodes.BadLevelCount)
                End If
                For i As Integer = 0 To (segments.Count) - 1
                    If (Not OkSeg(segments(i), c.W(i), c)) OrElse (String.Equals(segments(i), Zeros(c.W(i)))) Then
                        Throw Fail.Invalid(Nothing, "段の書き方が不正です", HiercodeErrorCodes.BadSegment)
                    End If
                Next
                Return FmtCode(segments, c)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeJoin, New Object() {segments, spec})
                Throw
            End Try
        End Function

        ''' <summary>親のコード（根なら null）</summary>
        Public Shared Function Parent(code As String, spec As String) As String
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Dim segs As List(Of String) = ParseCode(code, c)
                If segs.Count = 1 Then
                    Return Nothing
                End If
                Return FmtCode(Take(segs, segs.Count - 1), c)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeParent, New Object() {code, spec})
                Throw
            End Try
        End Function

        ''' <summary>祖先のコード（親から根の順）</summary>
        Public Shared Function Ancestors(code As String, spec As String) As IList(Of String)
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Dim segs As List(Of String) = ParseCode(code, c)
                Dim res As List(Of String) = New List(Of String)()
                For k As Integer = segs.Count - 1 To 1 Step -1
                    res.Add(FmtCode(Take(segs, k), c))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeAncestors, New Object() {code, spec})
                Throw
            End Try
        End Function

        ''' <summary>a は b の祖先か</summary>
        Public Shared Function IsAncestor(a As String, b As String, spec As String) As Boolean
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Dim sa As List(Of String) = ParseCode(a, c)
                Dim sb As List(Of String) = ParseCode(b, c)
                If Not (sa.Count < sb.Count) Then
                    Return False
                End If
                For i As Integer = 0 To (sa.Count) - 1
                    If Not String.Equals(sa(i), sb(i)) Then
                        Return False
                    End If
                Next
                Return True
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeIsAncestor, New Object() {a, b, spec})
                Throw
            End Try
        End Function

        ''' <summary>段の順に並べる（同じなら入力の順）</summary>
        Public Shared Function Sort(codes As IList(Of String), spec As String) As IList(Of String)
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Scaled.NeedList(codes.Count)
                Dim keyed As List(Of KeyValuePair(Of List(Of String), Integer)) = New List(Of KeyValuePair(Of List(Of String), Integer))()
                Dim i As Integer = 0
                While i < codes.Count
                    keyed.Add(New KeyValuePair(Of List(Of String), Integer)(ParseCode(codes(i), c), i))
                    i += 1
                End While
                keyed.Sort(Function(x As KeyValuePair(Of List(Of String), Integer), y As KeyValuePair(Of List(Of String), Integer)) As Integer
                    Dim r As Integer = CompareSegs(x.Key, y.Key)
                    Return If(r <> 0, r, x.Value.CompareTo(y.Value))
                End Function)
                Dim res As List(Of String) = New List(Of String)()
                For Each kv As KeyValuePair(Of List(Of String), Integer) In keyed
                    res.Add(codes(kv.Value))
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeSort, New Object() {codes, spec})
                Throw
            End Try
        End Function

        ''' <summary>コードの一覧を 子|親 の表にする</summary>
        Public Shared Function ToTable(codes As IList(Of String), spec As String) As IList(Of String())
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Scaled.NeedList(codes.Count)
                Dim res As List(Of String()) = New List(Of String())()
                For Each x As String In codes
                    Dim segs As List(Of String) = ParseCode(x, c)
                    res.Add(New String() {x, If(segs.Count > 1, FmtCode(Take(segs, segs.Count - 1), c), "")})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeToTable, New Object() {codes, spec})
                Throw
            End Try
        End Function

        ''' <summary>親子の表（子|親|…）にコードを振る</summary>
        Public Shared Function FromTable(table As IList(Of String()), spec As String) As IList(Of String())
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                Scaled.NeedRows(table.Count)
                Dim t As Loaded = TreeLoad.Load(table)
                Dim res As List(Of String()) = New List(Of String())()
                Dim sk As List(Of String) = New List(Of String)()
                Dim sn As List(Of Integer) = New List(Of Integer)()
                Dim sp As List(Of List(Of String)) = New List(Of List(Of String))()
                For i As Integer = t.Roots.Count - 1 To 0 Step -1
                    sk.Add(t.Roots(i))
                    sn.Add(i + 1)
                    sp.Add(New List(Of String)())
                Next
                While sk.Count > 0
                    Dim top As Integer = sk.Count - 1
                    Dim k As String = sk(top)
                    Dim no As Integer = sn(top)
                    Dim psegs As List(Of String) = sp(top)
                    sk.RemoveAt(top)
                    sn.RemoveAt(top)
                    sp.RemoveAt(top)
                    Dim L As Integer = psegs.Count + 1
                    If L > c.K Then
                        Throw Fail.Range("段の数が多すぎます", HiercodeErrorCodes.TooManyLevels)
                    End If
                    Dim segs As List(Of String) = New List(Of String)(psegs) From {SegStr(no, c.W(L - 1), c)}
                    res.Add(New String() {k, FmtCode(segs, c)})
                    Dim ch As List(Of String) = t.Kids(k)
                    For i As Integer = ch.Count - 1 To 0 Step -1
                        sk.Add(ch(i))
                        sn.Add(i + 1)
                        sp.Add(segs)
                    Next
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeFromTable, New Object() {table, spec})
                Throw
            End Try
        End Function

        ''' <summary>parent（空なら最上段）の下の、次の兄弟のコード。fill 0: いちばん大きい番号の次・1: 空いている最小の番号</summary>
        Public Shared Function NextSibling(codes As IList(Of String), parent As String, spec As String, fill As Long) As String
            Try
                Dim c As HierCode.Cfg = MakeCfg(spec)
                If (fill < 0) OrElse (fill > 1) Then
                    Throw Fail.Invalid(Nothing, "fill は 0 か 1 です", ComErrorCodes.BadEnum)
                End If
                Scaled.NeedList(codes.Count)
                Dim cs As List(Of List(Of String)) = New List(Of List(Of String))()
                For Each x As String In codes
                    cs.Add(ParseCode(x, c))
                Next
                Dim psegs As List(Of String) = If(String.Equals(parent, ""), New List(Of String)(), ParseCode(parent, c))
                Dim L As Integer = psegs.Count + 1
                If L > c.K Then
                    Throw Fail.Range("段の数が多すぎます", HiercodeErrorCodes.TooManyLevels)
                End If
                Dim used As HashSet(Of Long) = New HashSet(Of Long)()
                For Each s As List(Of String) In cs
                    If s.Count <> L Then
                        Continue For
                    End If
                    Dim same As Boolean = True
                    Dim i As Integer = 0
                    While i < (L - 1)
                        If Not String.Equals(s(i), psegs(i)) Then
                            same = False
                        End If
                        i += 1
                    End While
                    If same Then
                        used.Add(SegVal(s(s.Count - 1), c))
                    End If
                Next
                Dim v As Long
                If fill = 0 Then
                    Dim mx As Long = 0
                    For Each u As Long In used
                        If u > mx Then
                            mx = u
                        End If
                    Next
                    v = mx + 1
                Else
                    v = 1
                    While used.Contains(v)
                        v += 1
                    End While
                End If
                Dim segs As List(Of String) = New List(Of String)(psegs) From {SegStr(v, c.W(L - 1), c)}
                Return FmtCode(segs, c)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeNextSibling, New Object() {codes, parent, spec, fill})
                Throw
            End Try
        End Function
    End Class

End Namespace
