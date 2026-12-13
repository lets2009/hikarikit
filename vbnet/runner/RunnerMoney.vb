Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports MileageTechno.HikariKit.Money

Namespace HikariKitRunner

    Friend Module RunnerMoney

        Private Function Mode(code As Object) As Rounding
            Return Tax.RoundingOfCode(CInt(code))
        End Function

        Private Function Invoice(rows As List(Of String()), inclusive As Boolean, m As Rounding) As Object
            Dim lines As New List(Of Tax.Line)()
            For Each r As String() In rows   ' 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
                If r.Length <> 2 Then Throw New ProtocolError("行は 税率|金額 の 2 列です")
                Dim rate As Long = CellLong(r(0), "税率")
                Dim amount As Long = CellLong(r(1), "金額")
                ' 税率の範囲の検査は製品（Tax.Invoice）に任せる。0〜100 の外は範囲外の印（101）にする
                lines.Add(New Tax.Line(If(rate < 0L OrElse rate > 100L, 101, CInt(rate)), amount))
            Next
            Dim output As New List(Of String())()
            For Each x As Tax.RateTotal In Tax.Invoice(lines, inclusive, m)
                output.Add(New String() {x.Rate.ToString(CultureInfo.InvariantCulture), x.Net.ToString(CultureInfo.InvariantCulture),
                                         x.Tax.ToString(CultureInfo.InvariantCulture), x.Gross.ToString(CultureInfo.InvariantCulture)})
            Next
            Return output
        End Function

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "money.tax.round", "long long enum", "long", Function(a) Tax.Round(CLng(a(0)), CLng(a(1)), Mode(a(2))))
            Add(t, "money.tax.tax_of_net", "long int enum", "long", Function(a) Tax.TaxOfNet(CLng(a(0)), CInt(a(1)), Mode(a(2))))
            Add(t, "money.tax.gross_of_net", "long int enum", "long", Function(a) Tax.GrossOfNet(CLng(a(0)), CInt(a(1)), Mode(a(2))))
            Add(t, "money.tax.tax_in_gross", "long int enum", "long", Function(a) Tax.TaxInGross(CLng(a(0)), CInt(a(1)), Mode(a(2))))
            Add(t, "money.tax.net_of_gross", "long int enum", "long", Function(a) Tax.NetOfGross(CLng(a(0)), CInt(a(1)), Mode(a(2))))
            Add(t, "money.tax.invoice", "table bool enum", "table",
                Function(a) Invoice(DirectCast(a(0), List(Of String())), CBool(a(1)), Mode(a(2))))
            Add(t, "money.kanji_numbers.to_kanji", "long", "string", Function(a) KanjiNumbers.ToKanji(CLng(a(0))))
            Add(t, "money.kanji_numbers.to_daiji", "long", "string", Function(a) KanjiNumbers.ToDaiji(CLng(a(0))))
            Add(t, "money.kanji_numbers.receipt_amount", "long", "string", Function(a) KanjiNumbers.ReceiptAmount(CLng(a(0))))
            Add(t, "money.kanji_numbers.with_commas", "long", "string", Function(a) KanjiNumbers.WithCommas(CLng(a(0))))
        End Sub

    End Module

End Namespace
