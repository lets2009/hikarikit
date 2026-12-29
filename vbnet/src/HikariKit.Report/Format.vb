Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports System.Numerics
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Report

    ''' <summary>表示の整え（report.format.*）</summary>
    Public NotInheritable Class Format

        Private Sub New()
        End Sub

        Private Shared ReadOnly BlankKnown As String() = New String() {"cols", "mode", "starts"}

        Private Const FwDigit As String = "０１２３４５６７８９"

        Private Shared Function CpWidth(o As Integer) As Integer
            If (o < 32) OrElse (o = 127) Then
                Throw Fail.Invalid(Nothing, "制御文字は幅を決められません", ReportErrorCodes.ControlChar)
            End If
            If ((o >= 32) AndAlso (o <= 126)) OrElse ((o >= 65377) AndAlso (o <= 65439)) Then
                Return 1
            End If
            Return 2
        End Function

        Private Shared Function Width(s As String) As Integer
            Dim sum As Integer = 0
            For Each cp As Integer In CodePoints.ToArray(s)
                sum += CpWidth(cp)
            Next
            Return sum
        End Function

        Private Shared Function NeedRange(v As Long, lo As Long, hi As Long, Optional errorCode As String = ComErrorCodes.BadEnum) As Long
            If (v < lo) OrElse (v > hi) Then
                Throw Fail.Invalid(Nothing, "範囲の外です", errorCode)
            End If
            Return v
        End Function

        ''' <summary>同じ値が続くとき、2 行目以降の指定の列を空にする（mode 0: 左のキーから順に同じ間だけ・1: 列ごと）</summary>
        Public Shared Function BlankRepeats(table As IList(Of String()), spec As String) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, BlankKnown)
                Dim cols As List(Of Integer) = ReportCommon.Cols(ReportCommon.GetOr(sp, "cols", ""), "cols")
                Dim mode As Long = sp.IntOr("mode", 0, 0, 1)
                Dim st As List(Of Integer) = ReportCommon.Cols(ReportCommon.GetOr(sp, "starts", ""), "starts")
                Dim w As Integer = ReportCommon.Rect(table)
                If cols.Any(Function(c As Integer) c > w) Then
                    Throw Fail.Invalid(Nothing, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable)
                End If
                Dim starts As HashSet(Of Integer) = New HashSet(Of Integer)(st)
                Dim res As List(Of String()) = New List(Of String())()
                Dim i As Integer = 0
                While i < table.Count
                    Dim row As String() = DirectCast(table(i).Clone(), String())
                    If (i > 0) AndAlso (Not starts.Contains(i + 1)) Then
                        Dim prev As String() = table(i - 1)
                        Dim same As Boolean = True
                        For Each c_ As Integer In cols
                            Dim eq As Boolean = String.Equals(table(i)(c_ - 1), prev(c_ - 1))
                            If mode = 0 Then
                                same = same AndAlso eq
                                If same Then
                                    row(c_ - 1) = ""
                                End If
                            ElseIf eq Then
                                row(c_ - 1) = ""
                            End If
                        Next
                    End If
                    res.Add(row)
                    i += 1
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatBlankRepeats, New Object() {table, spec})
                Throw
            End Try
        End Function

        ''' <summary>表示の幅（半角 1・全角 2。制御文字は !INVALID）</summary>
        Public Shared Function DisplayWidth(text As String) As Integer
            Try
                Return Width(text)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatDisplayWidth, New Object() {text})
                Throw
            End Try
        End Function

        ''' <summary>幅 width に合わせる（align 0: 左・1: 右・2: 中央。overflow 0: 超えたら !RANGE・1: 切り捨て）</summary>
        Public Shared Function Fit(text As String, width As Long, align As Long, overflow As Long) As String
            Dim lookText = text
            Try
                Dim w As Long = NeedRange(width, 0, 1000, ReportErrorCodes.BadWidth)
                Dim al As Long = NeedRange(align, 0, 2)
                Dim ov As Long = NeedRange(overflow, 0, 1)
                Dim tw As Integer = Format.Width(text)
                If tw > w Then
                    If ov = 0 Then
                        Throw Fail.Range("幅に入りません", ReportErrorCodes.TextTooWide)
                    End If
                    Dim cut As StringBuilder = New StringBuilder()
                    Dim acc As Integer = 0
                    For Each cp As Integer In CodePoints.ToArray(text)
                        Dim cw As Integer = CpWidth(cp)
                        If (acc + cw) > w Then
                            Exit For
                        End If
                        cut.Append(CodePoints.ToStr(cp))
                        acc += cw
                    Next
                    text = cut.ToString()
                    tw = acc
                End If
                Dim extra As Integer = CInt((w - tw))
                If al = 0 Then
                    Return text & New String(" "c, extra)
                End If
                If al = 1 Then
                    Return New String(" "c, extra) & text
                End If
                Dim left As Integer = extra \ 2
                Return (New String(" "c, left) & text) & New String(" "c, extra - left)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatFit, New Object() {lookText, width, align, overflow})
                Throw
            End Try
        End Function

        ''' <summary>金額の整形。negStyle 0: −・1: ▲・2: △・3: （）・4: 末尾の −。comma: 3 桁区切り。fullwidth: 全角</summary>
        Public Shared Function Amount(value As String, width As Long, negStyle As Long, comma As Boolean, fullwidth As Boolean) As String
            Try
                Dim v As Dec = Scaled.ParseDec(value)
                Dim w As Long = NeedRange(width, 0, 1000, ReportErrorCodes.BadWidth)
                Dim ns As Long = NeedRange(negStyle, 0, 4)
                Dim neg As Boolean = v.M.Sign < 0
                Dim body As String = Scaled.FmtDec(BigInteger.Abs(v.M), v.Sc)
                Dim ip As String = Nothing
                Dim fp As String = Nothing
                Dim dot As Integer = body.IndexOf("."c)
                If dot < 0 Then
                    ip = body
                    fp = ""
                Else
                    ip = body.Substring(0, dot)
                    fp = body.Substring(dot + 1)
                End If
                If comma Then
                    Dim g As List(Of String) = New List(Of String)()
                    While ip.Length > 3
                        g.Add(ip.Substring(ip.Length - 3))
                        ip = ip.Substring(0, ip.Length - 3)
                    End While
                    g.Add(ip)
                    g.Reverse()
                    ip = String.Join(",", g)
                End If
                Dim s As String = ip & (If(fp.Length > 0, "." & fp, ""))
                If fullwidth Then
                    Dim res As StringBuilder = New StringBuilder()
                    For Each ch As Char In s
                        If ch = ","c Then
                            res.Append("，"c)
                        ElseIf ch = "."c Then
                            res.Append("．"c)
                        Else
                            res.Append(FwDigit(AscW(ch) - AscW("0"c)))
                        End If
                    Next
                    s = res.ToString()
                End If
                If neg Then
                    If ns = 0 Then
                        s = (If(fullwidth, "－", "-")) & s
                    ElseIf ns = 1 Then
                        s = "▲" & s
                    ElseIf ns = 2 Then
                        s = "△" & s
                    ElseIf ns = 3 Then
                        s = If(fullwidth, ("（" & s) & "）", ("(" & s) & ")")
                    Else
                        s = s & (If(fullwidth, "－", "-"))
                    End If
                End If
                Dim tw As Integer = Format.Width(s)
                If (tw > w) AndAlso (w > 0) Then
                    Throw Fail.Range("幅に入りません", ReportErrorCodes.TextTooWide)
                End If
                Dim pad As String = If(fullwidth, "　", " ")
                If w > 0 Then
                    Dim unit As Integer = If(fullwidth, 2, 1)
                    Dim k As Integer = CInt(((w - tw) \ unit))
                    Dim sb As StringBuilder = New StringBuilder()
                    For i As Integer = 0 To k - 1
                        sb.Append(pad)
                    Next
                    s = sb.ToString() & s
                    If ((w - tw) Mod unit) <> 0 Then
                        s = " " & s
                    End If
                End If
                Return s
            Catch lookEx As Exception When ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatAmount, New Object() {value, width, negStyle, comma, fullwidth})
                Throw
            End Try
        End Function
    End Class

End Namespace
