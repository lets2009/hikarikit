Option Strict On
Option Explicit On
Option Infer On

Imports System.Text

Namespace MileageTechno.HikariKit.Number

    ''' <summary>
    ''' 番号の検査用数字（チェックデジット）。
    ''' <para><c>IsValid*</c> は形式の検査だけを行う（実在する番号かどうかは分からない）。
    ''' 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
    ''' 必要なら先に <see cref="Normalize"/> を通す。</para>
    ''' <para><c>*CheckDigit</c> は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
    ''' 不正な入力は <see cref="HikariKitNumberException"/>。</para>
    ''' </summary>
    Public NotInheritable Class CheckDigits

        Private Sub New()
        End Sub

        Private Shared Function Digit(c As Char) As Integer
            Return AscW(c) - AscW("0"c)
        End Function

        ' ---- 個人番号（マイナンバー） ------------------------------------------

        ''' <summary>個人番号の検査用数字（番号法施行令 第 8 条）</summary>
        ''' <param name="body">先頭 11 桁</param>
        Public Shared Function MyNumberCheckDigit(body As String) As Integer
            Try
                RequireDigits(body, 11, "個人番号の先頭 11 桁")
                Dim sum As Integer = 0
                For n As Integer = 1 To 11
                    Dim p As Integer = Digit(body(11 - n))
                    Dim q As Integer = If(n <= 6, n + 1, n - 5)
                    sum += p * q
                Next
                Dim r As Integer = sum Mod 11
                Return If(r <= 1, 0, 11 - r)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsMyNumberCheckDigit, New Object() {body})
                Throw
            End Try
        End Function

        ''' <summary>個人番号（12 桁）として正しいか</summary>
        Public Shared Function IsValidMyNumber(s As String) As Boolean
            Return IsDigits(s, 12) AndAlso MyNumberCheckDigit(s.Substring(0, 11)) = Digit(s(11))
        End Function

        ' ---- 法人番号 -----------------------------------------------------------

        ''' <summary>法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる</summary>
        ''' <param name="body">基礎番号 12 桁</param>
        Public Shared Function CorporateNumberCheckDigit(body As String) As Integer
            Try
                RequireDigits(body, 12, "法人番号の基礎番号 12 桁")
                Dim sum As Integer = 0
                For n As Integer = 1 To 12
                    Dim p As Integer = Digit(body(12 - n))
                    sum += p * If(n Mod 2 = 1, 1, 2)
                Next
                Return 9 - (sum Mod 9)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsCorporateNumberCheckDigit, New Object() {body})
                Throw
            End Try
        End Function

        ''' <summary>法人番号（13 桁）として正しいか</summary>
        Public Shared Function IsValidCorporateNumber(s As String) As Boolean
            Return IsDigits(s, 13) AndAlso CorporateNumberCheckDigit(s.Substring(1)) = Digit(s(0))
        End Function

        ''' <summary>適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ</summary>
        Public Shared Function IsValidInvoiceNumber(s As String) As Boolean
            Return s IsNot Nothing AndAlso s.Length = 14 AndAlso s(0) = "T"c AndAlso IsValidCorporateNumber(s.Substring(1))
        End Function

        ' ---- GTIN（JAN など） ----------------------------------------------------

        ''' <summary>GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字</summary>
        ''' <param name="body">検査用数字を除いた 7・11・12・13 桁</param>
        Public Shared Function GtinCheckDigit(body As String) As Integer
            Try
                RequireDigits(body, -1, "GTIN")
                Dim length As Integer = body.Length
                If length <> 7 AndAlso length <> 11 AndAlso length <> 12 AndAlso length <> 13 Then
                    Throw New HikariKitNumberException("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）", NumberErrorCodes.BadGtinLength)
                End If
                Dim sum As Integer = 0
                For n As Integer = 1 To length
                    Dim p As Integer = Digit(body(length - n))
                    sum += p * If(n Mod 2 = 1, 3, 1)
                Next
                Return (10 - (sum Mod 10)) Mod 10
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsGtinCheckDigit, New Object() {body})
                Throw
            End Try
        End Function

        ''' <summary>GTIN（8・12・13・14 桁）として正しいか</summary>
        Public Shared Function IsValidGtin(s As String) As Boolean
            If Not IsDigits(s, -1) Then
                Return False
            End If
            Dim length As Integer = s.Length
            If length <> 8 AndAlso length <> 12 AndAlso length <> 13 AndAlso length <> 14 Then
                Return False
            End If
            Return GtinCheckDigit(s.Substring(0, length - 1)) = Digit(s(length - 1))
        End Function

        ' ---- Luhn ---------------------------------------------------------------

        ''' <summary>Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上</summary>
        Public Shared Function LuhnCheckDigit(body As String) As Integer
            Try
                RequireDigits(body, -1, "Luhn")
                Dim length As Integer = body.Length
                Dim sum As Integer = 0
                For n As Integer = 1 To length
                    Dim x As Integer = Digit(body(length - n))
                    If n Mod 2 = 1 Then
                        x *= 2
                        If x > 9 Then
                            x -= 9
                        End If
                    End If
                    sum += x
                Next
                Return (10 - (sum Mod 10)) Mod 10
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsLuhnCheckDigit, New Object() {body})
                Throw
            End Try
        End Function

        ''' <summary>Luhn で正しいか（2 桁以上）</summary>
        Public Shared Function IsValidLuhn(s As String) As Boolean
            If Not IsDigits(s, -1) OrElse s.Length < 2 Then
                Return False
            End If
            Return LuhnCheckDigit(s.Substring(0, s.Length - 1)) = Digit(s(s.Length - 1))
        End Function

        ' ---- 正規化 ---------------------------------------------------------------

        ''' <summary>全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。null は null</summary>
        Public Shared Function Normalize(s As String) As String
            If s Is Nothing Then
                Return Nothing
            End If
            Dim sb As New StringBuilder(s.Length)
            For Each ch As Char In s
                Dim c As Char = ch
                Select Case c
                    Case " "c, "　"c, "-"c, "‐"c, "−"c, "ー"c, "－"c, "―"c
                        Continue For
                End Select
                If (c >= "０"c AndAlso c <= "９"c) OrElse (c >= "Ａ"c AndAlso c <= "Ｚ"c) OrElse (c >= "ａ"c AndAlso c <= "ｚ"c) Then
                    c = ChrW(AscW(c) - &HFEE0)
                End If
                sb.Append(c)
            Next
            Return sb.ToString()
        End Function

        ' ---- 内部 -----------------------------------------------------------------

        ''' <summary>半角数字だけで、len 桁（len&lt;0 なら 1 桁以上）</summary>
        Private Shared Function IsDigits(s As String, len As Integer) As Boolean
            If String.IsNullOrEmpty(s) OrElse (len >= 0 AndAlso s.Length <> len) Then
                Return False
            End If
            For Each c As Char In s
                If c < "0"c OrElse c > "9"c Then
                    Return False
                End If
            Next
            Return True
        End Function

        Private Shared Sub RequireDigits(s As String, len As Integer, what As String)
            If Not IsDigits(s, len) Then
                Throw New HikariKitNumberException(what & "は半角数字" & If(len >= 0, len & " 桁", "") & "で指定してください", NumberErrorCodes.BadDigits)
            End If
        End Sub

    End Class

End Namespace
