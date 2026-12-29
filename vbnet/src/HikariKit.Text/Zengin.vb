Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports System.Text

Namespace MileageTechno.HikariKit.Text

    ''' <summary>
    ''' 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
    ''' 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
    ''' 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
    ''' <c>ext</c> を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
    ''' <list type="bullet">
    ''' <item><description>全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。</description></item>
    ''' <item><description>小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。</description></item>
    ''' <item><description>長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .</description></item>
    ''' <item><description>それ以外の文字（漢字・、 。 , &amp; など）は <see cref="HikariKitTextException"/>。位置は Index で分かる。</description></item>
    ''' </list>
    ''' </summary>
    Public NotInheritable Class Zengin

        Private Sub New()
        End Sub

        Private Const SmallFull As String = "ァィゥェォッャュョヮヵヶヰヱ"
        Private Const LargeFull As String = "アイウエオツヤユヨワカケイエ"
        Private Const SmallHalf As String = "ｧｨｩｪｫｯｬｭｮ"
        Private Const LargeHalf As String = "ｱｲｳｴｵﾂﾔﾕﾖ"
        Private Const Dashes As String = "ーｰ-‐‑–—―−"

        ''' <summary>全銀フォーマット用の半角カナにする</summary>
        Public Shared Function ToZengin(s As String, ext As Boolean) As String
            Try
                If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
                Return ConvertText(s, ext, 0)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextErrorCodes.LookZenginToZengin, New Object() {s, ext})
                Throw
            End Try
        End Function

        ''' <summary>全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す</summary>
        Public Shared Function ToZenginBytes(s As String, ext As Boolean) As Byte()
            Try
                Dim z As String = ToZengin(s, ext)
                Dim b(z.Length - 1) As Byte
                For i As Integer = 0 To z.Length - 1
                    Dim c As Integer = AscW(z(i))
                    b(i) = CByte(If(c < &H80, c, c - &HFF61 + &HA1))
                Next
                Return b
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextErrorCodes.LookZenginToZenginBytes, New Object() {s, ext})
                Throw
            End Try
        End Function

        Private Shared Function IsDash(c As Integer) As Boolean
            Return c < &H10000 AndAlso Dashes.IndexOf(ChrW(c)) >= 0
        End Function

        Private Shared Function ConvertText(s As String, ext As Boolean, offset As Integer) As String
            Dim sb As New StringBuilder(s.Length)
            Dim idx As Integer = 0
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Integer = CodePoints.At(s, i)
                i += CodePoints.Length(c)
                Dim curIdx As Integer = idx
                idx += 1
                If c >= &HFF01 AndAlso c <= &HFF5E Then
                    c -= &HFEE0
                ElseIf c = &H3000 Then
                    c = &H20
                End If
                If c >= &H61 AndAlso c <= &H7A Then
                    c -= &H20
                End If
                If c < &H10000 Then
                    c = AscW(Kana.HiraToKata(ChrW(c)))
                End If
                If IsDash(c) Then
                    sb.Append("-"c)
                    Continue While
                End If
                If c = &H30FB OrElse c = &HFF65 Then
                    sb.Append("."c)
                    Continue While
                End If
                If c = &H5C OrElse c = &HA5 OrElse c = &HFFE5 Then
                    If Not ext Then
                        Throw Invalid(offset + curIdx, c)
                    End If
                    sb.Append("\"c)
                    Continue While
                End If
                If c = &H300C Then
                    c = &HFF62
                ElseIf c = &H300D Then
                    c = &HFF63
                End If
                ' 全角カナ: 大きい字にしてから半角へ
                Dim seq As String
                If c = &H30F8 Then
                    seq = "ｲﾞ" ' ヸ → ｲﾞ
                ElseIf c = &H30F9 Then
                    seq = "ｴﾞ" ' ヹ → ｴﾞ
                Else
                    Dim k As Integer = If(c < &H10000, SmallFull.IndexOf(ChrW(c)), -1)
                    If k >= 0 Then
                        c = AscW(LargeFull(k))
                    End If
                    Dim h As String = If(c < &H10000, Kana.HalfKana(c), Nothing)
                    seq = If(h IsNot Nothing, h, CodePoints.ToStr(c))
                End If
                For Each ch As Char In seq
                    Dim x As Char = ch
                    Dim k2 As Integer = SmallHalf.IndexOf(x)
                    If k2 >= 0 Then
                        x = LargeHalf(k2)
                    End If
                    If Not Allowed(x, ext) Then
                        Throw Invalid(offset + curIdx, c)
                    End If
                    sb.Append(x)
                Next
            End While
            Return sb.ToString()
        End Function

        Private Shared Function Allowed(x As Char, ext As Boolean) As Boolean
            Dim v As Integer = AscW(x)
            If (v >= &H30 AndAlso v <= &H39) OrElse (v >= &H41 AndAlso v <= &H5A) Then
                Return True
            End If
            If v = &H20 OrElse v = &H28 OrElse v = &H29 OrElse v = &H2D OrElse v = &H2E Then
                Return True
            End If
            If v >= &HFF66 AndAlso v <= &HFF9F AndAlso v <> &HFF70 Then
                Return True ' ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
            End If
            Return ext AndAlso (v = &H5C OrElse v = &H2F OrElse v = &HFF62 OrElse v = &HFF63)
        End Function

        Private Shared Function Invalid(index As Integer, c As Integer) As HikariKitTextException
            Return New HikariKitTextException(index,
                "全銀フォーマットで使えない文字です: 位置 " & index & " 「" & CodePoints.ToStr(c) & "」", TextErrorCodes.CharNotZengin)
        End Function

        ' ---- 口座名義の略語 --------------------------------------------------

        ''' <summary>略語の種類</summary>
        Public Enum Category
            ''' <summary>法人略語（株式会社 → ｶ など）。かっこを付ける</summary>
            Corp
            ''' <summary>営業所略語（営業所 → ｴｲ など）。かっこを付ける</summary>
            Office
            ''' <summary>事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない</summary>
            Business
        End Enum

        ''' <summary>略語表の 1 行</summary>
        Public NotInheritable Class Abbreviation

            Private ReadOnly _category As Category
            Private ReadOnly _name As String
            Private ReadOnly _kana As String

            Friend Sub New(categoryValue As Category, nameValue As String, kanaValue As String)
                _category = categoryValue
                _name = nameValue
                _kana = kanaValue
            End Sub

            ''' <summary>略語の種類</summary>
            Public ReadOnly Property Category As Category
                Get
                    Return _category
                End Get
            End Property

            ''' <summary>正式名称（漢字）</summary>
            Public ReadOnly Property Name As String
                Get
                    Return _name
                End Get
            End Property

            ''' <summary>略語（半角カナ）</summary>
            Public ReadOnly Property Kana As String
                Get
                    Return _kana
                End Get
            End Property

        End Class

        Private Shared ReadOnly Table As String()() = {
           New String() {"C", "株式会社", "カ"}, New String() {"C", "有限会社", "ユ"}, New String() {"C", "合名会社", "メ"}, New String() {"C", "合資会社", "シ"},
           New String() {"C", "合同会社", "ド"}, New String() {"C", "医療法人", "イ"}, New String() {"C", "医療法人社団", "イ"}, New String() {"C", "医療法人財団", "イ"},
           New String() {"C", "社会医療法人", "イ"}, New String() {"C", "財団法人", "ザイ"}, New String() {"C", "一般財団法人", "ザイ"},
           New String() {"C", "公益財団法人", "ザイ"}, New String() {"C", "社団法人", "シヤ"}, New String() {"C", "一般社団法人", "シヤ"},
           New String() {"C", "公益社団法人", "シヤ"}, New String() {"C", "宗教法人", "シユウ"}, New String() {"C", "学校法人", "ガク"},
           New String() {"C", "社会福祉法人", "フク"}, New String() {"C", "更生保護法人", "ホゴ"}, New String() {"C", "相互会社", "ソ"},
           New String() {"C", "特定非営利活動法人", "トクヒ"}, New String() {"C", "独立行政法人", "ドク"}, New String() {"C", "地方独立行政法人", "チドク"},
           New String() {"C", "中期目標管理法人", "モク"}, New String() {"C", "国立研究開発法人", "ケン"}, New String() {"C", "行政執行法人", "シツ"},
           New String() {"C", "弁護士法人", "ベン"}, New String() {"C", "有限責任中間法人", "チユウ"}, New String() {"C", "無限責任中間法人", "チユウ"},
           New String() {"C", "行政書士法人", "ギヨ"}, New String() {"C", "司法書士法人", "シホウ"}, New String() {"C", "税理士法人", "ゼイ"},
           New String() {"C", "国立大学法人", "ダイ"}, New String() {"C", "公立大学法人", "ダイ"}, New String() {"C", "農事組合法人", "ノウ"},
           New String() {"C", "管理組合法人", "カンリ"}, New String() {"C", "社会保険労務士法人", "ロウム"},
           New String() {"O", "営業所", "エイ"}, New String() {"O", "出張所", "シユツ"},
           New String() {"B", "連合会", "レン"}, New String() {"B", "共済組合", "キヨウサイ"}, New String() {"B", "協同組合", "キヨウクミ"},
           New String() {"B", "生命保険", "セイメイ"}, New String() {"B", "海上火災保険", "カイジヨウ"}, New String() {"B", "火災海上保険", "カサイ"},
           New String() {"B", "健康保険組合", "ケンポ"}, New String() {"B", "国民健康保険組合", "コクホ"},
           New String() {"B", "国民健康保険団体連合会", "コクホレン"}, New String() {"B", "社会保険診療報酬支払基金", "シヤホ"},
           New String() {"B", "厚生年金基金", "コウネン"}, New String() {"B", "従業員組合", "ジユウクミ"}, New String() {"B", "労働組合", "ロウクミ"},
           New String() {"B", "生活協同組合", "セイキヨウ"}, New String() {"B", "食糧販売協同組合", "シヨクハンキヨウ"},
           New String() {"B", "国家公務員共済組合連合会", "コクキヨウレン"}, New String() {"B", "農業協同組合連合会", "ノウキヨウレン"},
           New String() {"B", "経済農業協同組合連合会", "ケイザイレン"}, New String() {"B", "共済農業協同組合連合会", "キヨウサイレン"},
           New String() {"B", "漁業協同組合", "ギヨキヨウ"}, New String() {"B", "漁業協同組合連合会", "ギヨレン"},
           New String() {"B", "公共職業安定所", "シヨクアン"}, New String() {"B", "社会福祉協議会", "シヤキヨウ"},
           New String() {"B", "特別養護老人ホーム", "トクヨウ"}, New String() {"B", "有限責任事業組合", "ユウクミ"}
        }

        Private Shared ReadOnly AbbreviationList As IReadOnlyList(Of Abbreviation)
        ' 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）。同じ長さは表の順
        Private Shared ReadOnly ByLength As Abbreviation()

        Shared Sub New()
            Dim list As New List(Of Abbreviation)()
            For Each r As String() In Table
                Dim cat As Category = If(r(0) = "C", Category.Corp, If(r(0) = "O", Category.Office, Category.Business))
                list.Add(New Abbreviation(cat, r(1), ConvertText(r(2), False, 0)))
            Next
            AbbreviationList = list.AsReadOnly()
            ByLength = list.OrderByDescending(Function(a) a.Name.Length).ToArray()
        End Sub

        ''' <summary>略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）</summary>
        Public Shared ReadOnly Property Abbreviations As IReadOnlyList(Of Abbreviation)
            Get
                Return AbbreviationList
            End Get
        End Property

        ''' <summary>正式名称（漢字）から略語を探す。無ければ null（Nothing）</summary>
        Public Shared Function FindAbbreviation(name As String) As Abbreviation
            For Each a As Abbreviation In AbbreviationList
                If a.Name = name Then
                    Return a
                End If
            Next
            Return Nothing
        End Function

        Private Shared Function IsSpace(c As Integer) As Boolean
            Return c = &H20 OrElse c = &H3000
        End Function

        ''' <summary>
        ''' 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
        ''' <code>
        ''' 株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
        ''' ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
        ''' </code>
        ''' 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
        ''' 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら <see cref="HikariKitTextException"/>。
        ''' 漢字の名称（商事 など）が残っていても <see cref="HikariKitTextException"/>（名称部分はカナで渡す）。
        ''' </summary>
        Public Shared Function AccountName(s As String, ext As Boolean) As String
            Try
                If s Is Nothing Then Throw New ArgumentNullException(NameOf(s))
                Dim cps As Integer() = CodePoints.ToArray(s)
                Dim startPos As Integer = 0
                Dim endPos As Integer = cps.Length
                While startPos < endPos AndAlso IsSpace(cps(startPos))
                    startPos += 1
                End While
                While endPos > startPos AndAlso IsSpace(cps(endPos - 1))
                    endPos -= 1
                End While
                Dim output As New StringBuilder()
                Dim used As New HashSet(Of Category)()
                Dim bufStart As Integer = startPos
                Dim afterAbbrev As Boolean = False
                Dim i As Integer = startPos
                While i < endPos
                    Dim hit As Abbreviation = Nothing
                    For Each a As Abbreviation In ByLength
                        If Matches(cps, i, endPos, a.Name) Then
                            hit = a
                            Exit For
                        End If
                    Next
                    If hit Is Nothing Then
                        i += 1
                        Continue While
                    End If
                    If Not used.Add(hit.Category) Then
                        Throw New HikariKitTextException(i, "同じ種類の略語が 2 回あります: 位置 " & i & " 「" & hit.Name & "」", TextErrorCodes.DuplicateAbbreviation)
                    End If
                    AppendText(output, cps, bufStart, i, afterAbbrev, True, ext)
                    Dim len As Integer = CodePoints.ToArray(hit.Name).Length
                    Dim isHead As Boolean = (i = startPos)
                    Dim isTail As Boolean = (i + len = endPos)
                    If hit.Category = Category.Business Then
                        output.Append(hit.Kana)
                    ElseIf isHead Then
                        output.Append(hit.Kana).Append(")"c)
                    ElseIf isTail Then
                        output.Append("("c).Append(hit.Kana)
                    Else
                        output.Append("("c).Append(hit.Kana).Append(")"c)
                    End If
                    i += len
                    bufStart = i
                    afterAbbrev = True
                End While
                AppendText(output, cps, bufStart, endPos, afterAbbrev, False, ext)
                Return output.ToString()
            Catch lookEx As Exception When ErrorLook.Add(lookEx, TextErrorCodes.LookZenginAccountName, New Object() {s, ext})
                Throw
            End Try
        End Function

        Private Shared Function Matches(cps As Integer(), at As Integer, endPos As Integer, word As String) As Boolean
            Dim w As Integer() = CodePoints.ToArray(word)
            If at + w.Length > endPos Then
                Return False
            End If
            For k As Integer = 0 To w.Length - 1
                If cps(at + k) <> w(k) Then
                    Return False
                End If
            Next
            Return True
        End Function

        ' cps[fromIndex, toIndex) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
        Private Shared Sub AppendText(output As StringBuilder, cps As Integer(), fromIndex As Integer, toIndex As Integer,
                                      afterAbbrev As Boolean, beforeAbbrev As Boolean, ext As Boolean)
            If afterAbbrev Then
                While fromIndex < toIndex AndAlso IsSpace(cps(fromIndex))
                    fromIndex += 1
                End While
            End If
            If beforeAbbrev Then
                While toIndex > fromIndex AndAlso IsSpace(cps(toIndex - 1))
                    toIndex -= 1
                End While
            End If
            output.Append(ConvertText(CodePoints.FromArray(cps, fromIndex, toIndex), ext, fromIndex))
        End Sub

    End Class

End Namespace
