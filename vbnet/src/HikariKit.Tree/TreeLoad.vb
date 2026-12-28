Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Tree

    ''' <summary>読み込んだ親子の表。Ids は出てきた順の id（重複は最初の行だけ）、Par は親（根なら null）、Kids は子（表の順）</summary>
    Friend NotInheritable Class Loaded
        Public Ids As List(Of String) = New List(Of String)()

        Public Row As Dictionary(Of String, String()) = New Dictionary(Of String, String())()

        Public Dups As Dictionary(Of String, Integer) = New Dictionary(Of String, Integer)()

        Public RawPar As Dictionary(Of String, String) = New Dictionary(Of String, String)()

        Public Par As Dictionary(Of String, String) = New Dictionary(Of String, String)()

        Public Orphans As List(Of String) = New List(Of String)()

        Public Cyc As HashSet(Of String)

        Public Kids As Dictionary(Of String, List(Of String)) = New Dictionary(Of String, List(Of String))()

        Public Roots As List(Of String) = New List(Of String)()
    End Class

    ''' <summary>親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない</summary>
    Friend NotInheritable Class TreeLoad

        Private Sub New()
        End Sub

        ''' <summary>
        ''' 親子の表 <c>子|親|…</c> を読む。tolerant なら重複・循環があっても読む（診断用）。
        ''' 重複した id は最初の行を採る。親が表に無い行は orphans に入れ、根として扱う。tolerant でなくて重複・循環があれば !INVALID
        ''' </summary>
        Public Shared Function Load(rows As IList(Of String()), Optional tolerant As Boolean = False) As Loaded
            Dim t As Loaded = New Loaded()
            For Each r As String() In rows
                If (r.Length < 2) OrElse (String.Equals(r(0), "")) Then
                    Throw Fail.Invalid(Nothing, "行の形が不正です（子|親|…）", TreeErrorCodes.BadRow)
                End If
            Next
            For Each r As String() In rows
                Dim k As String = r(0)
                If t.Row.ContainsKey(k) Then
                    Dim c As Integer
                    t.Dups.TryGetValue(k, c)
                    t.Dups(k) = (If(c = 0, 1, c)) + 1
                    Continue For
                End If
                t.Row(k) = r
                t.Ids.Add(k)
                t.RawPar(k) = r(1)
            Next
            For Each k As String In t.Ids
                Dim p As String = t.RawPar(k)
                If String.Equals(p, "") Then
                    t.Par(k) = Nothing
                ElseIf t.Row.ContainsKey(p) Then
                    t.Par(k) = p
                Else
                    t.Par(k) = Nothing
                    t.Orphans.Add(k)
                End If
            Next
            t.Cyc = CycleSet(t.Ids, t.Par)
            If (Not tolerant) AndAlso ((t.Dups.Count > 0) OrElse (t.Cyc.Count > 0)) Then
                Throw Fail.Invalid(Nothing, "id の重複か循環があります", TreeErrorCodes.DupOrCycle)
            End If
            For Each k As String In t.Ids
                t.Kids(k) = New List(Of String)()
            Next
            For Each k As String In t.Ids
                Dim p As String = t.Par(k)
                If p Is Nothing Then
                    t.Roots.Add(k)
                Else
                    t.Kids(p).Add(k)
                End If
            Next
            Return t
        End Function

        ''' <summary>親をたどる辺でできる循環に含まれる id の集合</summary>
        Public Shared Function CycleSet(ids As IList(Of String), par As Dictionary(Of String, String)) As HashSet(Of String)
            Dim state As Dictionary(Of String, Integer) = New Dictionary(Of String, Integer)()
            Dim cyc As HashSet(Of String) = New HashSet(Of String)()
            For Each s As String In ids
                If state.ContainsKey(s) Then
                    Continue For
                End If
                Dim path As List(Of String) = New List(Of String)()
                Dim u As String = s
                While (u IsNot Nothing) AndAlso (Not state.ContainsKey(u))
                    state(u) = 1
                    path.Add(u)
                    u = par(u)
                End While
                Dim st As Integer
                If (u IsNot Nothing) AndAlso state.TryGetValue(u, st) AndAlso (st = 1) Then
                    Dim j As Integer = path.IndexOf(u)
                    Dim i As Integer = j
                    While i < path.Count
                        cyc.Add(path(i))
                        i += 1
                    End While
                End If
                For Each v As String In path
                    state(v) = 2
                Next
            Next
            Return cyc
        End Function
    End Class

End Namespace
