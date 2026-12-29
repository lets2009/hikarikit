Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Globalization

Namespace MileageTechno.HikariKit.Number

    ''' <summary>
    ''' 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
    ''' <para><c>IsValid*</c> は形式の検査だけ（実在するかは分からない）。不正な入力は false。
    ''' <c>*CheckDigit</c> は不正な入力に <see cref="HikariKitNumberException"/>。</para>
    ''' </summary>
    Public NotInheritable Class PublicCodes

        Private Sub New()
        End Sub

        Private Shared ReadOnly Prefectures As String() = {
            "北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
            "埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
            "岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
            "鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
            "佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県"
        }

        Private Const SchoolKinds As String = "A1A2B1C1C2D1D2E1F1F2G1H1H2"

        Private Shared Function Digit(c As Char) As Integer
            Return AscW(c) - AscW("0"c)
        End Function

        ' ---- 都道府県コード ---------------------------------------------------

        ''' <summary>都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら null（Nothing）</summary>
        Public Shared Function PrefectureName(code As String) As String
            If Not IsDigits(code, 2) Then
                Return Nothing
            End If
            Dim n As Integer = Integer.Parse(code, CultureInfo.InvariantCulture)
            Return If(n >= 1 AndAlso n <= 47, Prefectures(n - 1), Nothing)
        End Function

        ' ---- 全国地方公共団体コード -------------------------------------------

        ''' <summary>全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）</summary>
        ''' <param name="body">第 1〜5 桁</param>
        Public Shared Function LocalGovernmentCodeCheckDigit(body As String) As Integer
            Try
                If Not IsDigits(body, 5) Then
                    Throw New HikariKitNumberException("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください", NumberErrorCodes.BadPublicCodeBody)
                End If
                Dim w As Integer() = {6, 5, 4, 3, 2}
                Dim sum As Integer = 0
                For i As Integer = 0 To 4
                    sum += Digit(body(i)) * w(i)
                Next
                Return (11 - (sum Mod 11)) Mod 10
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookPublicCodesLocalGovernmentCodeCheckDigit, New Object() {body})
                Throw
            End Try
        End Function

        ''' <summary>全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか</summary>
        Public Shared Function IsValidLocalGovernmentCode(code As String) As Boolean
            If Not IsDigits(code, 6) OrElse PrefectureName(code.Substring(0, 2)) Is Nothing Then
                Return False
            End If
            Return LocalGovernmentCodeCheckDigit(code.Substring(0, 5)) = Digit(code(5))
        End Function

        ' ---- 学校コード -------------------------------------------------------

        ''' <summary>
        ''' 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
        ''' 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
        ''' </summary>
        ''' <param name="body">先頭 12 桁（例 "B14821234567"）</param>
        Public Shared Function SchoolCodeCheckDigit(body As String) As Integer
            Try
                If body Is Nothing OrElse body.Length <> 12 OrElse body(0) < "A"c OrElse body(0) > "H"c _
                    OrElse Not IsDigits(body.Substring(1), 11) Then
                    Throw New HikariKitNumberException("学校コードの先頭 12 桁が不正です", NumberErrorCodes.BadPublicCodeBody)
                End If
                Return SchoolCd(body, True)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookPublicCodesSchoolCodeCheckDigit, New Object() {body})
                Throw
            End Try
        End Function

        ''' <summary>学校コード（13 桁）として正しいか（文部科学省の資料どおりの計算だけを正しいとする）</summary>
        Public Shared Function IsValidSchoolCode(code As String) As Boolean
            Return IsValidSchoolCode(code, False)
        End Function

        ''' <summary>
        ''' 学校コード（13 桁）として正しいか。
        ''' </summary>
        ''' <param name="code">学校コード</param>
        ''' <param name="lenient">true なら「積の桁を足さない計算」の検査数字も正しいとする。
        ''' 文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）</param>
        Public Shared Function IsValidSchoolCode(code As String, lenient As Boolean) As Boolean
            If code Is Nothing OrElse code.Length <> 13 OrElse Not SchoolBodyOk(code.Substring(0, 12)) Then
                Return False
            End If
            Dim c As Char = code(12)
            If c < "0"c OrElse c > "9"c Then
                Return False
            End If
            Dim cd As Integer = Digit(c)
            Return cd = SchoolCd(code, True) OrElse (lenient AndAlso cd = SchoolCd(code, False))
        End Function

        ''' <summary>学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）</summary>
        Private Shared Function SchoolBodyOk(b As String) As Boolean
            Dim k As Integer = SchoolKinds.IndexOf(b.Substring(0, 2), StringComparison.Ordinal)
            If k < 0 OrElse k Mod 2 <> 0 Then
                Return False
            End If
            If PrefectureName(b.Substring(2, 2)) Is Nothing Then
                Return False
            End If
            Dim division As Char = b(4)
            If division < "1"c OrElse division > "3"c Then
                Return False
            End If
            Return IsDigits(b.Substring(5, 7), 7) AndAlso b(5) <> "0"c
        End Function

        Private Shared Function SchoolCd(code As String, split As Boolean) As Integer
            Dim digits As String = (AscW(code(0)) - AscW("A"c) + 1).ToString("00", CultureInfo.InvariantCulture) & code.Substring(1, 11)
            Dim sum As Integer = 0
            For i As Integer = 0 To digits.Length - 1
                Dim p As Integer = Digit(digits(i)) * If(i Mod 2 = 0, 1, 2)
                sum += If(split, p \ 10 + p Mod 10, p)
            Next
            Return (10 - (sum Mod 10)) Mod 10
        End Function

        ' ---- 保険者番号 -------------------------------------------------------

        ''' <summary>保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）</summary>
        ''' <param name="body">検証番号を除いた 7 桁（国民健康保険は 5 桁）</param>
        Public Shared Function InsurerNumberCheckDigit(body As String) As Integer
            Try
                If Not IsDigits(body, 7) AndAlso Not IsDigits(body, 5) Then
                    Throw New HikariKitNumberException("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください", NumberErrorCodes.BadPublicCodeBody)
                End If
                Dim sum As Integer = 0
                For n As Integer = 1 To body.Length
                    Dim p As Integer = Digit(body(body.Length - n)) * If(n Mod 2 = 1, 2, 1)
                    sum += p \ 10 + p Mod 10
                Next
                Return (10 - (sum Mod 10)) Mod 10
            Catch lookEx As Exception When ErrorLook.Add(lookEx, NumberErrorCodes.LookPublicCodesInsurerNumberCheckDigit, New Object() {body})
                Throw
            End Try
        End Function

        ''' <summary>保険者番号（8 桁。国民健康保険は 6 桁）として正しいか</summary>
        Public Shared Function IsValidInsurerNumber(code As String) As Boolean
            If Not IsDigits(code, 8) AndAlso Not IsDigits(code, 6) Then
                Return False
            End If
            Return InsurerNumberCheckDigit(code.Substring(0, code.Length - 1)) = Digit(code(code.Length - 1))
        End Function

        Private Shared Function IsDigits(s As String, len As Integer) As Boolean
            If s Is Nothing OrElse s.Length <> len Then
                Return False
            End If
            For Each c As Char In s
                If c < "0"c OrElse c > "9"c Then
                    Return False
                End If
            Next
            Return True
        End Function

    End Class

End Namespace
