Option Strict On
Option Explicit On
Option Infer On

Imports System.Globalization
Imports System.Text

Namespace MileageTechno.HikariKit.Money

    ''' <summary>
    ''' 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
    ''' 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）。
    ''' 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）。
    ''' </summary>
    Public NotInheritable Class KanjiNumbers

        Private Sub New()
        End Sub

        Private Const Digits As String = "〇一二三四五六七八九"
        Private Shared ReadOnly GroupUnits As String() = {"", "万", "億", "兆"}
        Private Shared ReadOnly Pow As Long() = {1L, 10000L, 100000000L, 1000000000000L}
        Private Shared ReadOnly Vals As Integer() = {1000, 100, 10, 1}
        Private Shared ReadOnly Units As String() = {"千", "百", "十", ""}
        Private Const Max As Long = 10000000000000000L

        ''' <summary>漢数字。0 は「零」</summary>
        Public Shared Function ToKanji(n As Long) As String
            Try
                Return Build(n, False)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersToKanji, New Object() {n})
                Throw
            End Try
        End Function

        ''' <summary>大字（壱 弐 参 拾）。0 は「零」</summary>
        Public Shared Function ToDaiji(n As Long) As String
            Try
                Return Build(n, True)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersToDaiji, New Object() {n})
                Throw
            End Try
        End Function

        ''' <summary>領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上）</summary>
        Public Shared Function ReceiptAmount(n As Long) As String
            Try
                If n <= 0 OrElse n >= Max Then
                    Throw New HikariKitMoneyException("金額が範囲外です（1 以上 1 京未満）", MoneyErrorCodes.ReceiptAmountOutOfRange)
                End If
                Return "金" & ToDaiji(n) & "円也"
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersReceiptAmount, New Object() {n})
                Throw
            End Try
        End Function

        ''' <summary>3 桁区切り（-1234567 → -1,234,567）</summary>
        Public Shared Function WithCommas(n As Long) As String
            Try
                If n = Long.MinValue Then
                    Throw New HikariKitMoneyException("範囲外です", ComErrorCodes.Int64Min)
                End If
                Dim s As String = (If(n < 0, -n, n)).ToString(CultureInfo.InvariantCulture)
                Dim sb As New StringBuilder()
                Dim first As Integer = If(s.Length Mod 3 = 0, 3, s.Length Mod 3)
                sb.Append(s, 0, first)
                Dim i As Integer = first
                Do While i < s.Length
                    sb.Append(","c).Append(s, i, 3)
                    i += 3
                Loop
                Return If(n < 0, "-", "") & sb.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersWithCommas, New Object() {n})
                Throw
            End Try
        End Function

        Private Shared Function Build(n As Long, daiji As Boolean) As String
            If n < 0 OrElse n >= Max Then
                Throw New HikariKitMoneyException("範囲外です（0 以上 1 京未満）", MoneyErrorCodes.KanjiOutOfRange)
            End If
            If n = 0 Then
                Return "零"
            End If
            Dim sb As New StringBuilder()
            For gi As Integer = 3 To 0 Step -1
                Dim g As Integer = CInt((n \ Pow(gi)) Mod 10000L)
                If g = 0 Then
                    Continue For
                End If
                For k As Integer = 0 To 3
                    Dim d As Integer = (g \ Vals(k)) Mod 10
                    If d = 0 Then
                        Continue For
                    End If
                    If Not (d = 1 AndAlso k < 3 AndAlso Not daiji) Then
                        sb.Append(Digit(d, daiji))
                    End If
                    sb.Append(If(daiji AndAlso k = 2, "拾", Units(k)))
                Next
                sb.Append(GroupUnits(gi))
            Next
            Return sb.ToString()
        End Function

        Private Shared Function Digit(d As Integer, daiji As Boolean) As Char
            If daiji Then
                Select Case d
                    Case 1
                        Return "壱"c
                    Case 2
                        Return "弐"c
                    Case 3
                        Return "参"c
                End Select
            End If
            Return Digits(d)
        End Function
    End Class

End Namespace
