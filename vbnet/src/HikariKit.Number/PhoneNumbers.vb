Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text

Namespace MileageTechno.HikariKit.Number

    ''' <summary>
    ''' 電話番号・郵便番号の整形。
    ''' <para>電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
    ''' 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
    ''' （まだ使われていない番号の範囲など）はエラーにする。</para>
    ''' </summary>
    Public NotInheritable Class PhoneNumbers

        Private Sub New()
        End Sub

        Private Shared ReadOnly Rules As Dictionary(Of String, Integer) = BuildRules()

        Private Shared Function BuildRules() As Dictionary(Of String, Integer)
            Dim map As New Dictionary(Of String, Integer)(StringComparer.Ordinal)
            For Each r As String In PhoneAreaTable.Rules.Split(";"c)
                Dim eq As Integer = r.IndexOf("="c)
                map(r.Substring(0, eq)) = Integer.Parse(r.Substring(eq + 1), CultureInfo.InvariantCulture)
            Next
            Return map
        End Function

        ''' <summary>
        ''' 電話番号をハイフン区切りにする。
        ''' <list type="bullet">
        ''' <item><description>受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
        ''' （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）</description></item>
        ''' <item><description>固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）</description></item>
        ''' <item><description>携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678</description></item>
        ''' <item><description>0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567</description></item>
        ''' </list>
        ''' 上のどれにも当たらないものは <see cref="HikariKitNumberException"/>。
        ''' </summary>
        Public Shared Function FormatPhone(s As String) As String
            Try
                Dim d As String = PhoneDigits(s)
                If d Is Nothing OrElse Not d.StartsWith("0", StringComparison.Ordinal) Then
                    Throw Invalid(s, NumberErrorCodes.CannotFormatPhone)
                End If
                Dim n As Integer = d.Length
                If n = 11 AndAlso d.StartsWith("0800", StringComparison.Ordinal) Then
                    Return d.Substring(0, 4) & "-" & d.Substring(4, 3) & "-" & d.Substring(7)
                End If
                If n = 11 Then
                    Dim p3 As String = d.Substring(0, 3)
                    If p3 = "070" OrElse p3 = "080" OrElse p3 = "090" OrElse p3 = "060" OrElse p3 = "050" OrElse p3 = "020" Then
                        Return p3 & "-" & d.Substring(3, 4) & "-" & d.Substring(7)
                    End If
                End If
                If n = 10 Then
                    Dim p4 As String = d.Substring(0, 4)
                    If p4 = "0120" OrElse p4 = "0570" OrElse p4 = "0990" OrElse p4 = "0180" Then
                        Return p4 & "-" & d.Substring(4, 3) & "-" & d.Substring(7)
                    End If
                    If d(1) <> "0"c Then
                        For k As Integer = 6 To 2 Step -1
                            Dim length As Integer
                            If Rules.TryGetValue(d.Substring(0, k), length) Then
                                Return d.Substring(0, length) & "-" & d.Substring(length, 6 - length) & "-" & d.Substring(6)
                            End If
                        Next
                    End If
                End If
                Throw Invalid(s, NumberErrorCodes.CannotFormatPhone)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookPhoneNumbersFormatPhone, New Object() {s})
                Throw
            End Try
        End Function

        ''' <summary>電話番号として整形できれば true</summary>
        Public Shared Function IsValidPhone(s As String) As Boolean
            Try
                FormatPhone(s)
                Return True
            Catch ex As HikariKitNumberException
                Return False
            End Try
        End Function

        ''' <summary>数字だけにする（+81 は 0 に）。使えない文字があれば null（Nothing）</summary>
        Private Shared Function PhoneDigits(s As String) As String
            If s Is Nothing Then
                Return Nothing
            End If
            Dim sb As New StringBuilder()
            For Each ch As Char In s
                Dim c As Char = ch
                If c >= "０"c AndAlso c <= "９"c Then
                    c = ChrW(AscW(c) - &HFEE0)
                ElseIf c = "＋"c Then
                    c = "+"c
                End If
                If (c >= "0"c AndAlso c <= "9"c) OrElse c = "+"c Then
                    sb.Append(c)
                ElseIf " 　-‐−ー－―()（）.".IndexOf(c) < 0 Then
                    Return Nothing
                End If
            Next
            Dim d As String = sb.ToString()
            If d.StartsWith("+81", StringComparison.Ordinal) Then
                d = "0" & d.Substring(3)
            End If
            Return If(d.IndexOf("+"c) >= 0, Nothing, d)
        End Function

        ''' <summary>
        ''' 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
        ''' 7 桁でなければ <see cref="HikariKitNumberException"/>（実在するかは確かめない）。
        ''' </summary>
        Public Shared Function FormatPostalCode(s As String) As String
            Try
                If s Is Nothing Then
                    Throw Invalid(Nothing, NumberErrorCodes.CannotFormatPostal)
                End If
                Dim t As String = s
                Dim a As Integer = 0
                Dim b As Integer = t.Length
                While a < b AndAlso (t(a) = " "c OrElse t(a) = "　"c)
                    a += 1
                End While
                While b > a AndAlso (t(b - 1) = " "c OrElse t(b - 1) = "　"c)
                    b -= 1
                End While
                t = t.Substring(a, b - a)
                If t.StartsWith("〒", StringComparison.Ordinal) Then
                    t = t.Substring(1)
                End If
                t = CheckDigits.Normalize(t)
                If t.Length <> 7 Then
                    Throw Invalid(s, NumberErrorCodes.CannotFormatPostal)
                End If
                For i As Integer = 0 To 6
                    If t(i) < "0"c OrElse t(i) > "9"c Then
                        Throw Invalid(s, NumberErrorCodes.CannotFormatPostal)
                    End If
                Next
                Return t.Substring(0, 3) & "-" & t.Substring(3)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookPhoneNumbersFormatPostalCode, New Object() {s})
                Throw
            End Try
        End Function

        Private Shared Function Invalid(s As String, Optional errorCode As String = Nothing) As HikariKitNumberException
            Return New HikariKitNumberException("整形できない番号です", errorCode)
        End Function

    End Class

End Namespace
