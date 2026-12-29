Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports System.Numerics
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Report

    ''' <summary>改ページ（report.page.*）</summary>
    Public NotInheritable Class Page

        Private Sub New()
        End Sub

        Private Shared ReadOnly PageKnown As String() = New String() {"head", "keep", "newpage"}

        Private Shared Function Kinds(ks As IList(Of String)) As IList(Of String)
            For Each k As String In ks
                If Not ((k = "D") OrElse (k = "G") OrElse ((CodePoints.Length(k) = 2) AndAlso (k(0) = "S"c) AndAlso (k(1) >= "1"c) AndAlso (k(1) <= "8"c))) Then
                    Throw Fail.Invalid(Nothing, "行の種類が不正です", ReportErrorCodes.BadRowKind)
                End If
            Next
            Return ks
        End Function

        Private Shared Function PageStarts(kinds As IList(Of String), perPage As Long, sp As Spec) As List(Of Integer)
            Dim head As Long = sp.IntOr("head", 0, 0, ReportCommon.PerPageMax)
            Dim keep As Long = sp.IntOr("keep", 1, 0, 1)
            Dim newpage As Long = sp.IntOr("newpage", 0, 0, ReportCommon.KeyMax)
            Dim cap As Long = perPage - head
            If cap < 1 Then
                Throw Fail.Invalid("head", "見出しの行数が 1 ページの行数以上です", ReportErrorCodes.HeadTooLarge)
            End If
            Dim n As Integer = kinds.Count
            Dim starts As List(Of Integer) = New List(Of Integer)()
            If n = 0 Then
                Return starts
            End If
            Dim pageStart As Integer = 0
            starts.Add(0)
            Dim forced As Boolean = False
            For i As Integer = 0 To n - 1
                If i > pageStart Then
                    Dim cnt As Integer = i - pageStart
                    Dim newp As Boolean = False
                    Dim j As Integer = 0
                    If forced Then
                        newp = True
                        j = i
                    ElseIf cnt >= cap Then
                        newp = True
                        j = i
                        If (keep = 1) AndAlso (kinds(i) <> "D") Then
                            Dim t As Integer = i
                            While (t > (pageStart + 1)) AndAlso (kinds(t) <> "D")
                                t -= 1
                            End While
                            If kinds(t) = "D" Then
                                j = t
                            End If
                        End If
                    End If
                    If newp Then
                        starts.Add(j)
                        pageStart = j
                    End If
                End If
                Dim k As String = kinds(i)
                forced = (newpage > 0) AndAlso (k(0) = "S"c) AndAlso ((AscW(k(1)) - AscW("0"c)) <= newpage)
            Next
            Return starts
        End Function

        Private Shared Function PerPage(v As Long) As Long
            If v < 1 Then
                Throw Fail.Invalid(Nothing, "1 ページの行数は 1 以上です", ReportErrorCodes.PerPageTooSmall)
            End If
            If v > ReportCommon.PerPageMax Then
                Throw Fail.Range("1 ページの行数は 1000 までです", ReportErrorCodes.PerPageTooLarge)
            End If
            Return v
        End Function

        ''' <summary>改ページの行（1 始まり）。kinds は行の種類（D・S1〜S8・G）</summary>
        Public Shared Function Breaks(kinds As IList(Of String), perPage As Long, spec As String) As IList(Of Long)
            Try
                Scaled.NeedList(kinds.Count)
                Dim ks As IList(Of String) = Page.Kinds(kinds)
                Dim pp As Long = Page.PerPage(perPage)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, PageKnown)
                Return PageStarts(ks, pp, sp).[Select](Function(s As Integer) CLng((s + 1))).ToList()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookPageBreaks, New Object() {kinds, perPage, spec})
                Throw
            End Try
        End Function

        ''' <summary>各行のページ番号（1 始まり）</summary>
        Public Shared Function Numbers(kinds As IList(Of String), perPage As Long, spec As String) As IList(Of Long)
            Try
                Scaled.NeedList(kinds.Count)
                Dim ks As IList(Of String) = Page.Kinds(kinds)
                Dim pp As Long = Page.PerPage(perPage)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, PageKnown)
                Dim starts As List(Of Integer) = PageStarts(ks, pp, sp)
                Dim res As List(Of Long) = New List(Of Long)()
                Dim pg As Integer = 0
                Dim nxt As Integer = 0
                Dim i As Integer = 0
                While i < ks.Count
                    While (nxt < starts.Count) AndAlso (starts(nxt) <= i)
                        pg += 1
                        nxt += 1
                    End While
                    res.Add(pg)
                    i += 1
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookPageNumbers, New Object() {kinds, perPage, spec})
                Throw
            End Try
        End Function

        ''' <summary>ページごとの繰越（ページ番号・前ページからの繰越・このページの計・次ページへの繰越）</summary>
        Public Shared Function Carry(amounts As IList(Of String), pages As IList(Of Long)) As IList(Of String())
            Try
                Scaled.NeedList(amounts.Count)
                Scaled.NeedList(pages.Count)
                Dim res As List(Of String()) = New List(Of String())()
                If amounts.Count <> pages.Count Then
                    Throw Fail.Invalid(Nothing, "件数が違います", ReportErrorCodes.CountMismatch)
                End If
                If pages.Count = 0 Then
                    Return res
                End If
                Dim bad As Boolean = pages(0) <> 1
                Dim i_ As Integer = 0
                While ((i_ + 1) < pages.Count) AndAlso (Not bad)
                    Dim diff As Long = pages(i_ + 1) - pages(i_)
                    If (diff <> 0) AndAlso (diff <> 1) Then
                        bad = True
                    End If
                    i_ += 1
                End While
                If bad Then
                    Throw Fail.Invalid(Nothing, "ページ番号は 1 から 0 か 1 ずつ増えます", ReportErrorCodes.BadPageNumbers)
                End If
                Dim parsed As List(Of Dec?) = New List(Of Dec?)()
                For Each a As String In amounts
                    parsed.Add(If(Not String.Equals(a, ""), CType(Scaled.ParseDec(a), Dec?), CType(Nothing, Dec?)))
                Next
                Dim S As Integer = 0
                For Each p As Dec? In parsed
                    If p.HasValue AndAlso (p.Value.Sc > S) Then
                        S = p.Value.Sc
                    End If
                Next
                Dim xs As List(Of BigInteger) = New List(Of BigInteger)()
                For Each p As Dec? In parsed
                    xs.Add(If(p.HasValue, Scaled.Rescale(p.Value.M, p.Value.Sc, S), BigInteger.Zero))
                Next
                Dim npage As Integer = CInt(pages(pages.Count - 1))
                Dim tot As BigInteger() = New BigInteger((npage + 1) - 1) {}
                For i As Integer = 0 To (pages.Count) - 1
                    tot(CInt(pages(i))) += xs(i)
                Next
                Dim cin As BigInteger = BigInteger.Zero
                For p As Integer = 1 To npage
                    Dim cout As BigInteger = cin + tot(p)
                    res.Add(New String() {ReportCommon.Str(p), Scaled.FmtAns(cin, S), Scaled.FmtAns(tot(p), S), Scaled.FmtAns(cout, S)})
                    cin = cout
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookPageCarry, New Object() {amounts, pages})
                Throw
            End Try
        End Function
    End Class

End Namespace
