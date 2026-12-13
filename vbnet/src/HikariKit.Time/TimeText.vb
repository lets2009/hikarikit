Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Globalization
Imports System.Runtime.InteropServices
Imports MileageTechno.HikariKit.Bizcore

Namespace MileageTechno.HikariKit.Time

    ''' <summary>読み取りの関数が使う小さな部品（内部用）</summary>
    Friend NotInheritable Class TimeText

        Private Sub New()
        End Sub

        ''' <summary>人が書いた文字を読む前の整形: 全角英数を半角にして、前後の空白（半角空白・タブ・CR・LF）を取る</summary>
        Public Shared Function ReadText(text As String) As String
            Dim s As String = Tables.FullwidthAsciiToHalf(text)
            Dim a As Integer = 0
            Dim b As Integer = s.Length
            While a < b AndAlso IsWs(s(a))
                a += 1
            End While
            While b > a AndAlso IsWs(s(b - 1))
                b -= 1
            End While
            Return s.Substring(a, b - a)
        End Function

        Private Shared Function IsWs(c As Char) As Boolean
            Return c = " "c OrElse c = ChrW(9) OrElse c = ChrW(13) OrElse c = ChrW(10)
        End Function

        ''' <summary>ASCII の 0〜9 だけか（空は偽）</summary>
        Public Shared Function Digits(s As String) As Boolean
            Return Num.IsAsciiDigits(s)
        End Function

        ''' <summary>ASCII の数字だけの文字列（18 桁以内）の値</summary>
        Public Shared Function Val(s As String) As Long
            Dim v As Long = 0
            For i As Integer = 0 To s.Length - 1
                v = v * 10 + (AscW(s(i)) - 48)
            Next
            Return v
        End Function

        ''' <summary>整数を 0 埋めの文字にする</summary>
        Public Shared Function Pad(v As Long, width As Integer) As String
            Return v.ToString("D" & width.ToString(CultureInfo.InvariantCulture), CultureInfo.InvariantCulture)
        End Function

        ''' <summary>整数を文字にする</summary>
        Public Shared Function S(v As Long) As String
            Return v.ToString(CultureInfo.InvariantCulture)
        End Function

        ''' <summary>最初の区切りで 2 つに分ける（区切りが無ければ false）</summary>
        Public Shared Function Partition(s As String, sep As String, <Out> ByRef head As String, <Out> ByRef tail As String) As Boolean
            Dim i As Integer = s.IndexOf(sep, StringComparison.Ordinal)
            If i < 0 Then
                head = s
                tail = ""
                Return False
            End If
            head = s.Substring(0, i)
            tail = s.Substring(i + sep.Length)
            Return True
        End Function
    End Class

End Namespace
