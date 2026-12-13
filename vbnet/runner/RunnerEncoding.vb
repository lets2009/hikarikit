Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.CharEncoding

Namespace HikariKitRunner

    Friend Module RunnerEncoding

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "encoding.convert.apply_replace_table", "string string", "string", Function(a) CharConvert.ApplyReplaceTable(CStr(a(0)), CStr(a(1))))
            Add(t, "encoding.utf8.encode", "string", "bytes", Function(a) Utf8.Encode(CStr(a(0))))
            Add(t, "encoding.utf8.decode", "bytes", "string", Function(a) Utf8.Decode(DirectCast(a(0), Byte())))
            Add(t, "encoding.utf8.is_valid", "bytes", "bool", Function(a) Utf8.IsValid(DirectCast(a(0), Byte())))
            Add(t, "encoding.utf16.encode", "string enum bool", "bytes", Function(a) Utf16.Encode(CStr(a(0)), CInt(a(1)), CBool(a(2))))
            Add(t, "encoding.utf16.decode", "bytes enum", "string", Function(a) Utf16.Decode(DirectCast(a(0), Byte()), CInt(a(1))))
            Add(t, "encoding.bom.detect", "bytes", "string", Function(a) Bom.Detect(DirectCast(a(0), Byte())))
            Add(t, "encoding.bom.strip", "bytes", "bytes", Function(a) Bom.Strip(DirectCast(a(0), Byte())))
            Add(t, "encoding.cp932.encode", "string enum string", "bytes", Function(a) Cp932.Encode(CStr(a(0)), CInt(a(1)), CStr(a(2))))
            Add(t, "encoding.cp932.find_unconvertible", "string string", "long", Function(a) Cp932.FindUnconvertible(CStr(a(0)), CStr(a(1))))
            Add(t, "encoding.cp932.decode", "bytes enum", "string", Function(a) Cp932.Decode(DirectCast(a(0), Byte()), CInt(a(1))))
            Add(t, "encoding.ebcdic.encode", "string enum enum", "bytes", Function(a) Ebcdic.Encode(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "encoding.ebcdic.decode", "bytes enum enum", "string", Function(a) Ebcdic.Decode(DirectCast(a(0), Byte()), CInt(a(1)), CInt(a(2))))
            Add(t, "encoding.ebcdic.find_unconvertible", "string enum", "long", Function(a) Ebcdic.FindUnconvertible(CStr(a(0)), CInt(a(1))))
            Add(t, "encoding.ebcdic.is_valid", "bytes enum", "bool", Function(a) Ebcdic.IsValid(DirectCast(a(0), Byte()), CInt(a(1))))
            Add(t, "encoding.custom.check_table", "string", "long", Function(a) Custom.CheckTable(CStr(a(0))))
            Add(t, "encoding.custom.encode", "string string enum", "bytes", Function(a) Custom.Encode(CStr(a(0)), CStr(a(1)), CInt(a(2))))
            Add(t, "encoding.custom.decode", "bytes string enum", "string", Function(a) Custom.Decode(DirectCast(a(0), Byte()), CStr(a(1)), CInt(a(2))))
        End Sub
    End Module

End Namespace
