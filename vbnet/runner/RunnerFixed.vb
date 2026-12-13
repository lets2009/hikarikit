Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Fixed

Namespace HikariKitRunner

    Friend Module RunnerFixed

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "fixed.width.byte_length", "string enum", "long", Function(a) Width.ByteLength(CStr(a(0)), CInt(a(1))))
            Add(t, "fixed.width.fits", "string long enum", "bool", Function(a) Width.Fits(CStr(a(0)), CLng(a(1)), CInt(a(2))))
            Add(t, "fixed.width.truncate", "string long enum", "string", Function(a) Width.Truncate(CStr(a(0)), CLng(a(1)), CInt(a(2))))
            Add(t, "fixed.pad.ljust", "string long string enum enum", "string",
                Function(a) Pad.Ljust(CStr(a(0)), CLng(a(1)), CStr(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "fixed.pad.rjust", "string long string enum enum", "string",
                Function(a) Pad.Rjust(CStr(a(0)), CLng(a(1)), CStr(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "fixed.pad.zero_pad", "long long enum", "string", Function(a) Pad.ZeroPad(CLng(a(0)), CLng(a(1)), CInt(a(2))))
            Add(t, "fixed.record.record_length", "string", "long", Function(a) FixedRecord.RecordLength(CStr(a(0))))
            Add(t, "fixed.record.split", "string string", "table", Function(a) FixedRecord.Split(CStr(a(0)), CStr(a(1))))
            Add(t, "fixed.record.split_hex", "bytes string", "table", Function(a) FixedRecord.SplitHex(DirectCast(a(0), Byte()), CStr(a(1))))
            Add(t, "fixed.record.join_hex", "string table", "bytes", Function(a) FixedRecord.JoinHex(CStr(a(0)), ListArgs.Table(a(1))))
            Add(t, "fixed.record.join", "string table", "string", Function(a) FixedRecord.Join(CStr(a(0)), ListArgs.Table(a(1))))
        End Sub
    End Module

End Namespace
