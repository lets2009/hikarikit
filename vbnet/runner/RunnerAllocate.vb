Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Allocate

Namespace HikariKitRunner

    Friend Module RunnerAllocate

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "allocate.split.by_ratio", "long list:long enum", "list:long", Function(a) Split.ByRatio(CLng(a(0)), ListArgs.Longs(a(1)), CInt(a(2))))
            Add(t, "allocate.split.equal", "long int enum", "list:long", Function(a) Split.Equal(CLng(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "allocate.split.discount", "list:long long enum", "list:long", Function(a) Split.Discount(ListArgs.Longs(a(0)), CLng(a(1)), CInt(a(2))))
            Add(t, "allocate.split.tax_to_lines", "list:long int enum enum", "table",
                Function(a) Split.TaxToLines(ListArgs.Longs(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "allocate.price.line_total", "string string enum", "long", Function(a) Price.LineTotal(CStr(a(0)), CStr(a(1)), CInt(a(2))))
            Add(t, "allocate.price.apply_rate", "long string enum", "long", Function(a) Price.ApplyRate(CLng(a(0)), CStr(a(1)), CInt(a(2))))
            Add(t, "allocate.price.discount", "long enum string enum", "long", Function(a) Price.Discount(CLng(a(0)), CInt(a(1)), CStr(a(2)), CInt(a(3))))
            Add(t, "allocate.price.margin_to_markup", "string int enum", "string", Function(a) Price.MarginToMarkup(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "allocate.price.markup_to_margin", "string int enum", "string", Function(a) Price.MarkupToMargin(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "allocate.price.price_from_cost", "long enum string enum", "long", Function(a) Price.PriceFromCost(CLng(a(0)), CInt(a(1)), CStr(a(2)), CInt(a(3))))
            Add(t, "allocate.average.weighted", "list:string list:string int enum", "string",
                Function(a) Average.Weighted(ListArgs.Strings(a(0)), ListArgs.Strings(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "allocate.average.moving", "table int enum", "table", Function(a) Average.Moving(ListArgs.Table(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "allocate.average.total", "table string int enum", "list:string",
                Function(a) Average.Total(ListArgs.Table(a(0)), CStr(a(1)), CInt(a(2)), CInt(a(3))))
        End Sub
    End Module

End Namespace
