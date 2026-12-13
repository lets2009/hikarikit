Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Numtext

Namespace HikariKitRunner

    Friend Module RunnerNumtext

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "numtext.parse.amount", "string enum", "long", Function(a) Parse.Amount(CStr(a(0)), CInt(a(1))))
            Add(t, "numtext.parse.fixed", "string int enum", "long", Function(a) Parse.Fixed(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "numtext.kanji.parse", "string", "long", Function(a) Kanji.Parse(CStr(a(0))))
            Add(t, "numtext.kanji.to_positional", "long", "string", Function(a) Kanji.ToPositional(CLng(a(0))))
            Add(t, "numtext.format.fixed", "long int bool", "string", Function(a) Format.Fixed(CLng(a(0)), CInt(a(1)), CBool(a(2))))
            Add(t, "numtext.format.negative", "long enum", "string", Function(a) Format.Negative(CLng(a(0)), CInt(a(1))))
            Add(t, "numtext.format.man_oku", "long enum", "string", Function(a) Format.ManOku(CLng(a(0)), CInt(a(1))))
            Add(t, "numtext.format.to_unit", "long enum int enum", "long", Function(a) Format.ToUnit(CLng(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "numtext.format.from_unit", "long int enum enum", "long", Function(a) Format.FromUnit(CLng(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "numtext.fixed.rescale", "long int int enum", "long", Function(a) Fixed.Rescale(CLng(a(0)), CInt(a(1)), CInt(a(2)), CInt(a(3))))
        End Sub
    End Module

End Namespace
