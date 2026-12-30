Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic

Namespace MileageTechno.HikariKit.Tsugo

    ''' <summary>合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。</summary>
    Public NotInheritable Class Combination

        Private Sub New()
        End Sub

        Private Const AmountMax As Long = 1000000000000000L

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

        ''' <summary>
        ''' amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。見つからなければ空。
        ''' spec は <c>max=件数の上限;tol=許容（円）;limit=調べる組み合わせの上限</c>（省略可。既定は max=5・tol=0・limit=1000000）。
        ''' </summary>
        ''' <exception cref="HikariKitTsugoException">spec が不正、金額が 0〜10^15 の外のとき</exception>
        Public Shared Function Find(amounts As IReadOnlyList(Of Long), target As Long, Optional spec As String = "") As IReadOnlyList(Of Integer)
            Try
                If amounts Is Nothing Then Throw New ArgumentNullException(NameOf(amounts))
                If spec Is Nothing Then Throw New ArgumentNullException(NameOf(spec))
                Dim mx As Long = 5
                Dim tol As Long = 0
                Dim limit As Long = 1000000L
                If spec.Length > 0 Then
                    Dim seenMax As Boolean = False
                    Dim seenTol As Boolean = False
                    Dim seenLimit As Boolean = False
                    For Each part As String In spec.Split(";"c)
                        Dim i As Integer = part.IndexOf("="c)
                        If i < 0 Then Throw New HikariKitTsugoException("spec は 名前=値 を ; でつなぐ", TsugoErrorCodes.SpecSyntax)
                        Dim name As String = part.Substring(0, i)
                        Dim v As String = part.Substring(i + 1)
                        If name = "max" AndAlso Not seenMax AndAlso ReadNumber(v, 3, False, mx) Then
                            seenMax = True
                        ElseIf name = "tol" AndAlso Not seenTol AndAlso ReadNumber(v, 15, True, tol) Then
                            seenTol = True
                        ElseIf name = "limit" AndAlso Not seenLimit AndAlso ReadNumber(v, 12, False, limit) Then
                            seenLimit = True
                        Else
                            Throw New HikariKitTsugoException("spec が不正です: " & part, TsugoErrorCodes.BadFindSpec)
                        End If
                    Next
                    If mx > 100 Then Throw New HikariKitTsugoException("max は 1〜100", TsugoErrorCodes.MaxTooLarge)
                End If
                If target < 0 OrElse target > AmountMax Then Throw New HikariKitTsugoException("金額は 0〜10^15", TsugoErrorCodes.AmountOutOfRange)
                For Each a As Long In amounts
                    If a < 0 OrElse a > AmountMax Then Throw New HikariKitTsugoException("金額は 0〜10^15", TsugoErrorCodes.AmountOutOfRange)
                Next
                Dim n As Integer = amounts.Count
                Dim examined As Long = 0
                Dim kmax As Integer = CInt(Math.Min(mx, CLng(n)))
                For k As Integer = 1 To kmax
                    Dim idx(k - 1) As Integer
                    For i As Integer = 0 To k - 1
                        idx(i) = i
                    Next
                    Do
                        examined += 1
                        Dim total As Long = 0
                        For Each i As Integer In idx
                            total += amounts(i)
                        Next
                        If Math.Abs(total - target) <= tol Then
                            Dim found As New List(Of Integer)(k)
                            For Each i As Integer In idx
                                found.Add(i + 1)
                            Next
                            Return found
                        End If
                        If examined >= limit Then Return New List(Of Integer)()
                        Dim p As Integer = k - 1
                        While p >= 0 AndAlso idx(p) = n - k + p
                            p -= 1
                        End While
                        If p < 0 Then Exit Do
                        idx(p) += 1
                        For q As Integer = p + 1 To k - 1
                            idx(q) = idx(q - 1) + 1
                        Next
                    Loop
                Next
                Return New List(Of Integer)()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TsugoErrorCodes.LookCombinationFind, New Object() {amounts, target, spec})
                Throw
            End Try
        End Function

    End Class

End Namespace
