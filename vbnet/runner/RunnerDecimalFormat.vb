Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.DecimalFormat

Namespace HikariKitRunner

    Friend Module RunnerDecimalFormat

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "decimal_format.packed.encode", "long int bool enum enum", "bytes",
                Function(a) Packed.Encode(CLng(a(0)), CInt(a(1)), CBool(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "decimal_format.packed.decode", "bytes enum bool", "long", Function(a) Packed.Decode(DirectCast(a(0), Byte()), CInt(a(1)), CBool(a(2))))
            Add(t, "decimal_format.packed.is_valid", "bytes enum bool", "bool", Function(a) Packed.IsValid(DirectCast(a(0), Byte()), CInt(a(1)), CBool(a(2))))
            Add(t, "decimal_format.zoned.encode", "long int bool enum enum enum", "bytes",
                Function(a) Zoned.Encode(CLng(a(0)), CInt(a(1)), CBool(a(2)), CInt(a(3)), CInt(a(4)), CInt(a(5))))
            Add(t, "decimal_format.zoned.decode", "bytes enum bool", "long", Function(a) Zoned.Decode(DirectCast(a(0), Byte()), CInt(a(1)), CBool(a(2))))
            Add(t, "decimal_format.zoned.is_valid", "bytes enum bool", "bool", Function(a) Zoned.IsValid(DirectCast(a(0), Byte()), CInt(a(1)), CBool(a(2))))
            Add(t, "decimal_format.binary.size", "int enum", "int", Function(a) Binary.Size(CInt(a(0)), CInt(a(1))))
            Add(t, "decimal_format.binary.encode", "long int bool enum enum enum", "bytes",
                Function(a) Binary.Encode(CLng(a(0)), CInt(a(1)), CBool(a(2)), CInt(a(3)), CInt(a(4)), CInt(a(5))))
            Add(t, "decimal_format.binary.decode", "bytes int bool enum enum bool", "long",
                Function(a) Binary.Decode(DirectCast(a(0), Byte()), CInt(a(1)), CBool(a(2)), CInt(a(3)), CInt(a(4)), CBool(a(5))))
        End Sub
    End Module

End Namespace
